"""Basic starter set: so the mannequin can be dressed from the very first photo."""

from sqlalchemy import select
from sqlalchemy.orm import Session

from .ml.colors import PALETTE
from .models import Item

BASIC_ITEMS = [
    ("top", "t-shirt", "white"),
    ("top", "t-shirt", "black"),
    ("top", "shirt", "light blue"),
    ("top", "sweater", "grey"),
    ("bottom", "jeans", "blue"),
    ("bottom", "jeans", "black"),
    ("bottom", "chinos", "beige"),
    ("bottom", "trousers", "grey"),
    ("bottom", "trousers", "navy"),
    ("bottom", "skirt", "black"),
    ("shoes", "sneakers", "white"),
    ("shoes", "sneakers", "black"),
    ("shoes", "boots", "brown"),
    ("shoes", "loafers", "black"),
    ("shoes", "boots", "black"),
]


def seed_basics(db: Session) -> None:
    has_basics = db.scalar(select(Item.id).where(Item.source == "basic").limit(1))
    if has_basics:
        return
    for slot, category, color in BASIC_ITEMS:
        db.add(Item(slot=slot, category=category, color_name=color, color_hex=PALETTE[color], source="basic"))
    db.commit()
