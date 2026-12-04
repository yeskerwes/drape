"""Fine-tune a clothing category classifier (EfficientNet-B0) on DeepFashion / Fashionpedia
crops plus our own photos.

Data layout (ImageFolder):
    ml/data/train/<category>/*.jpg
    ml/data/val/<category>/*.jpg
Categories must match backend/app/ml/recognizer.py CATEGORIES.

Run:
    pip install torch torchvision
    python ml/train.py --epochs 10
Exports ml/checkpoints/drape_classifier.pt (TorchScript) for the backend (MODEL_PATH).
"""

import argparse
from pathlib import Path

import torch
from torch import nn
from torch.utils.data import DataLoader
from torchvision import datasets, models, transforms


def loaders(root: Path, batch: int):
    norm = transforms.Normalize([0.485, 0.456, 0.406], [0.229, 0.224, 0.225])
    train_tf = transforms.Compose([
        transforms.RandomResizedCrop(224, scale=(0.6, 1.0)),
        transforms.RandomHorizontalFlip(),
        # Real closets: uneven light. Color must stay honest, so only brightness/contrast.
        transforms.ColorJitter(brightness=0.3, contrast=0.3),
        transforms.ToTensor(), norm,
    ])
    val_tf = transforms.Compose([transforms.Resize(256), transforms.CenterCrop(224), transforms.ToTensor(), norm])
    train = datasets.ImageFolder(root / "train", train_tf)
    val = datasets.ImageFolder(root / "val", val_tf)
    return (
        DataLoader(train, batch_size=batch, shuffle=True, num_workers=2),
        DataLoader(val, batch_size=batch, num_workers=2),
        train.classes,
    )


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", type=Path, default=Path("ml/data"))
    ap.add_argument("--epochs", type=int, default=10)
    ap.add_argument("--batch", type=int, default=32)
    ap.add_argument("--lr", type=float, default=1e-3)
    args = ap.parse_args()

    device = "cuda" if torch.cuda.is_available() else "mps" if torch.backends.mps.is_available() else "cpu"
    train_dl, val_dl, classes = loaders(args.data, args.batch)

    model = models.efficientnet_b0(weights=models.EfficientNet_B0_Weights.DEFAULT)
    model.classifier[1] = nn.Linear(model.classifier[1].in_features, len(classes))
    model.to(device)

    opt = torch.optim.AdamW(model.parameters(), lr=args.lr)
    loss_fn = nn.CrossEntropyLoss()
    best = 0.0
    out = Path("ml/checkpoints")
    out.mkdir(parents=True, exist_ok=True)

    for epoch in range(args.epochs):
        model.train()
        for x, y in train_dl:
            x, y = x.to(device), y.to(device)
            opt.zero_grad()
            loss_fn(model(x), y).backward()
            opt.step()

        model.eval()
        correct = total = 0
        with torch.no_grad():
            for x, y in val_dl:
                pred = model(x.to(device)).argmax(1).cpu()
                correct += (pred == y).sum().item()
                total += len(y)
        acc = correct / max(total, 1)
        print(f"epoch {epoch + 1}: val accuracy {acc:.3f}")  # goal: >= 0.85 on our own photos
        if acc > best:
            best = acc
            scripted = torch.jit.script(model.cpu().eval())
            scripted.save(str(out / "drape_classifier.pt"))
            (out / "classes.txt").write_text("\n".join(classes))
            model.to(device)

    print(f"best val accuracy {best:.3f}")


if __name__ == "__main__":
    main()
