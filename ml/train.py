"""Fine-tune a top-type classifier (EfficientNet-B0, ImageNet weights) on product photos,
then check it on the validation split and on our own photos.

Data (built by ml/prepare_data.py, ImageFolder layout):
    ml/data/train/<category>/*.jpg
    ml/data/val/<category>/*.jpg
    ml/data/own/<category>/*.jpg     our own photos, only for the final check
Categories must match backend/app/ml/recognizer.py CATEGORIES.

Run from the repo root:
    backend/.venv/bin/python ml/train.py --epochs 8
Writes ml/checkpoints/drape_classifier.pt (TorchScript), classes.txt and metrics.json.
The backend loads the .pt when MODEL_PATH points to it.
"""

import argparse
import json
from collections import Counter
from pathlib import Path

import torch
from PIL import Image
from torch import nn
from torch.utils.data import DataLoader
from torchvision import datasets, models, transforms

MEAN, STD = [0.485, 0.456, 0.406], [0.229, 0.224, 0.225]


class PadToSquare:
    """Pads with white to a square, so a tall photo keeps its collar and hem (no center crop)."""

    def __call__(self, img: Image.Image) -> Image.Image:
        w, h = img.size
        side = max(w, h)
        out = Image.new("RGB", (side, side), "white")
        out.paste(img.convert("RGB"), ((side - w) // 2, (side - h) // 2))
        return out


class RandomLowRes:
    """Sometimes shrinks the photo to 60-120 px and back. Studio photos in the data are tiny and
    everyday ones are sharp; without this the model could tell classes apart by sharpness alone."""

    def __init__(self, p: float = 0.5) -> None:
        self.p = p

    def __call__(self, img: Image.Image) -> Image.Image:
        if torch.rand(1).item() > self.p:
            return img
        side = int(torch.randint(60, 121, (1,)).item())
        w, h = img.size
        k = side / max(w, h)
        small = img.resize((max(1, int(w * k)), max(1, int(h * k))), Image.BILINEAR)
        return small.resize((w, h), Image.BILINEAR)


def eval_tf():
    return transforms.Compose([PadToSquare(), transforms.Resize((224, 224)), transforms.ToTensor(),
                               transforms.Normalize(MEAN, STD)])


def train_tf():
    return transforms.Compose([
        PadToSquare(),
        RandomLowRes(),
        transforms.RandomResizedCrop(224, scale=(0.75, 1.0), ratio=(0.9, 1.1)),
        transforms.RandomHorizontalFlip(),
        transforms.RandomRotation(8, fill=255),
        # Real closets: uneven light. Color must stay honest, so only brightness/contrast.
        transforms.ColorJitter(brightness=0.3, contrast=0.3),
        transforms.ToTensor(),
        transforms.Normalize(MEAN, STD),
    ])


@torch.no_grad()
def evaluate(model, dl, device, n_classes):
    model.eval()
    confusion = [[0] * n_classes for _ in range(n_classes)]  # [true][predicted]
    for x, y in dl:
        pred = model(x.to(device)).argmax(1).cpu()
        for t, p in zip(y.tolist(), pred.tolist()):
            confusion[t][p] += 1
    total = sum(map(sum, confusion))
    correct = sum(confusion[i][i] for i in range(n_classes))
    per_class = [confusion[i][i] / max(sum(confusion[i]), 1) for i in range(n_classes)]
    return {
        "accuracy": correct / max(total, 1),
        "balanced_accuracy": sum(per_class) / n_classes,
        "per_class": per_class,
        "confusion": confusion,
        "n": total,
    }


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", type=Path, default=Path("ml/data"))
    ap.add_argument("--epochs", type=int, default=8)
    ap.add_argument("--batch", type=int, default=32)
    ap.add_argument("--lr", type=float, default=3e-4)
    args = ap.parse_args()
    torch.manual_seed(7)

    device = "cuda" if torch.cuda.is_available() else "mps" if torch.backends.mps.is_available() else "cpu"
    train_ds = datasets.ImageFolder(args.data / "train", train_tf())
    val_ds = datasets.ImageFolder(args.data / "val", eval_tf())
    classes = train_ds.classes
    assert val_ds.classes == classes
    train_dl = DataLoader(train_ds, batch_size=args.batch, shuffle=True, num_workers=2, persistent_workers=True)
    val_dl = DataLoader(val_ds, batch_size=64, num_workers=2)

    # Sweaters and hoodies are rarer than t-shirts and shirts: weigh their mistakes more.
    counts = Counter(train_ds.targets)
    weights = torch.tensor([len(train_ds) / (len(classes) * counts[i]) for i in range(len(classes))])

    model = models.efficientnet_b0(weights=models.EfficientNet_B0_Weights.DEFAULT)
    model.classifier[1] = nn.Linear(model.classifier[1].in_features, len(classes))
    model.to(device)

    opt = torch.optim.AdamW(model.parameters(), lr=args.lr, weight_decay=1e-4)
    sched = torch.optim.lr_scheduler.CosineAnnealingLR(opt, T_max=args.epochs)
    loss_fn = nn.CrossEntropyLoss(weight=weights.to(device), label_smoothing=0.05)
    out = Path("ml/checkpoints")
    out.mkdir(parents=True, exist_ok=True)
    best, history = -1.0, []

    print(f"device {device}, classes {classes}, train {len(train_ds)}, val {len(val_ds)}")
    for epoch in range(args.epochs):
        model.train()
        running = 0.0
        for x, y in train_dl:
            x, y = x.to(device), y.to(device)
            opt.zero_grad()
            loss = loss_fn(model(x), y)
            loss.backward()
            opt.step()
            running += loss.item() * len(y)
        sched.step()

        m = evaluate(model, val_dl, device, len(classes))
        history.append({"epoch": epoch + 1, "loss": running / len(train_ds), **{k: m[k] for k in ("accuracy", "balanced_accuracy")}})
        print(f"epoch {epoch + 1}: loss {running / len(train_ds):.3f}  val acc {m['accuracy']:.3f}  "
              f"balanced {m['balanced_accuracy']:.3f}")
        # Pick by balanced accuracy: plain accuracy would reward guessing the big classes.
        if m["balanced_accuracy"] > best:
            best = m["balanced_accuracy"]
            torch.save(model.state_dict(), out / "best_state.pth")

    model.load_state_dict(torch.load(out / "best_state.pth", map_location=device))
    val = evaluate(model, val_dl, device, len(classes))
    report = {"classes": classes, "train_size": len(train_ds), "history": history, "val": val}

    own_dir = args.data / "own"
    if own_dir.exists():
        # Our photos may miss a class; map their folders onto the model's class order.
        own_ds = datasets.ImageFolder(own_dir, eval_tf())
        own_ds.samples = [(p, classes.index(own_ds.classes[t])) for p, t in own_ds.samples]
        own_ds.targets = [t for _, t in own_ds.samples]
        own = evaluate(model, DataLoader(own_ds, batch_size=16), device, len(classes))
        report["own"] = own
        with torch.no_grad():
            report["own_predictions"] = [
                {"file": Path(p).name, "true": classes[t],
                 "predicted": classes[model(eval_tf()(Image.open(p)).unsqueeze(0).to(device)).argmax(1).item()]}
                for p, t in own_ds.samples
            ]

    model = model.cpu().eval()
    torch.jit.script(model).save(str(out / "drape_classifier.pt"))
    (out / "classes.txt").write_text("\n".join(classes))
    (out / "metrics.json").write_text(json.dumps(report, indent=2))

    print("\nvalidation (product + everyday photos):")
    print(f"  accuracy {val['accuracy']:.3f}, balanced {val['balanced_accuracy']:.3f}, n={val['n']}")
    for c, a in zip(classes, val["per_class"]):
        print(f"  {c:8s} {a:.3f}")
    print("  confusion (rows = true, cols = predicted):", classes)
    for c, row in zip(classes, val["confusion"]):
        print(f"  {c:8s} {row}")
    if "own" in report:
        print(f"\nown photos: {report['own']['accuracy']:.3f} on n={report['own']['n']}")
        for r in report["own_predictions"]:
            print(f"  {r['file']:14s} true {r['true']:8s} predicted {r['predicted']}")


if __name__ == "__main__":
    main()
