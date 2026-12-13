"""Clothing recognition: category from the fine-tuned model, color from pixels.

The model (ml/train.py) tells the 4 top types apart: sweater, hoodie, shirt, t-shirt.
It is used when MODEL_PATH points to it, or when ml/checkpoints/drape_classifier.pt exists.
Without it (or for bottoms and shoes, which it does not know) the category comes from the
app's hint, so the whole flow still works.
"""

import io
import logging
from dataclasses import dataclass
from pathlib import Path

from PIL import Image

from .colors import dominant_color

log = logging.getLogger(__name__)
DEFAULT_MODEL = Path(__file__).resolve().parents[3] / "ml" / "checkpoints" / "drape_classifier.pt"
MEAN, STD = (0.485, 0.456, 0.406), (0.229, 0.224, 0.225)

# Category -> slot on the mannequin.
CATEGORIES: dict[str, str] = {
    "sweater": "top",
    "hoodie": "top",
    "shirt": "top",
    "t-shirt": "top",
    "jacket": "top",
    "blouse": "top",
    "cardigan": "top",
    "jeans": "bottom",
    "chinos": "bottom",
    "trousers": "bottom",
    "joggers": "bottom",
    "shorts": "bottom",
    "skirt": "bottom",
    "leggings": "bottom",
    "sneakers": "shoes",
    "boots": "shoes",
    "loafers": "shoes",
    "heels": "shoes",
    "flats": "shoes",
}


@dataclass
class Recognition:
    category: str
    slot: str
    confidence: float
    color_name: str
    color_hex: str
    # True when the model looked at the photo. False when the category came from the hint
    # (no model, or a bottom/shoes hint the model does not know): then confidence is 0.
    checked: bool = False

    def unsure(self, min_confidence: float) -> bool:
        """The model looked and scored under min_confidence: the photo is probably not a top."""
        return self.checked and self.confidence < min_confidence


class Recognizer:
    def __init__(self, model_path: str = "") -> None:
        self.model = None
        self.classes: list[str] = []
        path = Path(model_path) if model_path else DEFAULT_MODEL
        if not path.exists():
            if model_path:
                log.warning("Model not found at %s: using the hint", path)
            return
        try:
            import torch  # only needed when there is a model

            self.torch = torch
            self.model = torch.jit.load(str(path), map_location="cpu").eval()
            self.classes = path.with_name("classes.txt").read_text().split()
            log.info("Loaded classifier %s: %s", path, self.classes)
        except Exception:  # a broken model must not take the server down
            log.exception("Could not load the model at %s: using the hint", path)
            self.model = None

    def _tensor(self, image_bytes: bytes):
        """Same preparation as ml/train.py: white square padding, 224 x 224, ImageNet normalization."""
        img = Image.open(io.BytesIO(image_bytes))
        if img.mode in ("RGBA", "LA", "P"):
            img = img.convert("RGBA")
            bg = Image.new("RGB", img.size, "white")
            bg.paste(img, mask=img.split()[-1])
            img = bg
        img = img.convert("RGB")
        side = max(img.size)
        square = Image.new("RGB", (side, side), "white")
        square.paste(img, ((side - img.width) // 2, (side - img.height) // 2))
        square = square.resize((224, 224), Image.BILINEAR)
        t = self.torch.frombuffer(bytearray(square.tobytes()), dtype=self.torch.uint8)
        t = t.view(224, 224, 3).permute(2, 0, 1).float() / 255
        mean = self.torch.tensor(MEAN).view(3, 1, 1)
        std = self.torch.tensor(STD).view(3, 1, 1)
        return ((t - mean) / std).unsqueeze(0)

    def _predict_category(self, image_bytes: bytes, hint: str | None) -> tuple[str, float]:
        # The model only knows tops: a bottom or shoes hint is taken as is.
        if self.model is None or (hint in CATEGORIES and hint not in self.classes):
            category = hint if hint in CATEGORIES else "sweater"
            return category, 0.0
        x = self._tensor(image_bytes)
        with self.torch.no_grad():
            # Average the photo and its mirror image: a little steadier on real photos.
            probs = self.torch.softmax(self.model(self.torch.cat([x, x.flip(3)])), dim=1).mean(0)
        conf, idx = probs.max(0)
        return self.classes[int(idx)], round(float(conf), 3)

    def recognize(self, image_bytes: bytes, hint: str | None = None) -> Recognition:
        category, confidence = self._predict_category(image_bytes, hint)
        color_name, color_hex = dominant_color(image_bytes)
        return Recognition(
            category=category,
            slot=CATEGORIES[category],
            confidence=confidence,
            color_name=color_name,
            color_hex=color_hex,
            checked=confidence > 0,
        )
