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
    ("top", "sweater", "black"),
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
    # Adds any basic item that is missing, so new basics also reach existing databases.
    have = set(db.execute(select(Item.slot, Item.category, Item.color_name).where(Item.source == "basic")).all())
    for slot, category, color in BASIC_ITEMS:
        if (slot, category, color) not in have:
            db.add(Item(slot=slot, category=category, color_name=color, color_hex=PALETTE[color], source="basic"))
    db.commit()
