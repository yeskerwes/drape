"""Clothing recognition: category from the fine-tuned model, color from pixels.

Until the trained model is ready (see /ml), category comes from a stub so the
whole app flow can be built and tested end to end.
"""

from dataclasses import dataclass

from .colors import dominant_color

# Category -> slot on the mannequin.
CATEGORIES: dict[str, str] = {
    "sweater": "top",
    "hoodie": "top",
    "shirt": "top",
    "t-shirt": "top",
    "jacket": "top",
    "jeans": "bottom",
    "chinos": "bottom",
    "trousers": "bottom",
    "joggers": "bottom",
    "shorts": "bottom",
    "skirt": "bottom",
    "sneakers": "shoes",
    "boots": "shoes",
    "loafers": "shoes",
}


@dataclass
class Recognition:
    category: str
    slot: str
    confidence: float
    color_name: str
    color_hex: str


class Recognizer:
    def __init__(self, model_path: str = "") -> None:
        self.model = None
        if model_path:
            # TODO(Aizere): load the TorchScript model exported by ml/train.py
            # import torch; self.model = torch.jit.load(model_path).eval()
            pass

    def _predict_category(self, image_bytes: bytes, hint: str | None) -> tuple[str, float]:
        if self.model is None:
            # Stub: trust the hint from the app (MVP flow starts with a top).
            category = hint if hint in CATEGORIES else "sweater"
            return category, 0.0
        raise NotImplementedError("Model inference goes here")

    def recognize(self, image_bytes: bytes, hint: str | None = None) -> Recognition:
        category, confidence = self._predict_category(image_bytes, hint)
        color_name, color_hex = dominant_color(image_bytes)
        return Recognition(
            category=category,
            slot=CATEGORIES[category],
            confidence=confidence,
            color_name=color_name,
            color_hex=color_hex,
        )
