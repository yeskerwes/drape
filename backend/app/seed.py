"""Basic starter set, for men and for women: so a look can be built from the very first photo.

Every item is for men, for women, or unisex. The app shows one profile at a time (men or women)
and always includes the unisex pieces, such as sweaters, hoodies, tees and sneakers.
"""

from sqlalchemy import inspect, select, text
from sqlalchemy.engine import Engine
from sqlalchemy.orm import Session

from .ml.colors import PALETTE
from .models import Item, Look

# Who a category is usually for. Used for items added without a gender (photos, old databases).
CATEGORY_GENDER: dict[str, str] = {
    "sweater": "unisex",
    "hoodie": "unisex",
    "t-shirt": "unisex",
    "sneakers": "unisex",
    "shirt": "men",
    "jacket": "men",
    "jeans": "men",
    "chinos": "men",
    "trousers": "men",
    "joggers": "men",
    "shorts": "men",
    "boots": "men",
    "loafers": "men",
    "blouse": "women",
    "cardigan": "women",
    "skirt": "women",
    "leggings": "women",
    "heels": "women",
    "flats": "women",
}

BASIC_ITEMS = [
    # Unisex
    ("top", "t-shirt", "white", "unisex"),
    ("top", "t-shirt", "black", "unisex"),
    ("top", "sweater", "grey", "unisex"),
    ("top", "sweater", "black", "unisex"),
    ("top", "sweater", "beige", "unisex"),
    ("top", "sweater", "navy", "unisex"),
    ("shoes", "sneakers", "white", "unisex"),
    ("shoes", "sneakers", "black", "unisex"),
    ("top", "t-shirt", "grey", "unisex"),
    ("top", "t-shirt", "navy", "unisex"),
    ("top", "hoodie", "navy", "unisex"),
    ("top", "hoodie", "beige", "unisex"),
    ("top", "sweater", "burgundy", "unisex"),
    ("top", "sweater", "olive", "unisex"),
    ("shoes", "sneakers", "beige", "unisex"),
    # Men
    ("top", "shirt", "light blue", "men"),
    ("bottom", "jeans", "blue", "men"),
    ("bottom", "jeans", "black", "men"),
    ("bottom", "chinos", "beige", "men"),
    ("bottom", "trousers", "grey", "men"),
    ("bottom", "trousers", "navy", "men"),
    ("shoes", "boots", "brown", "men"),
    ("shoes", "loafers", "black", "men"),
    ("shoes", "boots", "black", "men"),
    ("top", "shirt", "white", "men"),
    ("top", "shirt", "olive", "men"),
    ("top", "jacket", "black", "men"),
    ("top", "jacket", "brown", "men"),
    ("bottom", "jeans", "light blue", "men"),
    ("bottom", "chinos", "olive", "men"),
    ("bottom", "chinos", "navy", "men"),
    ("bottom", "trousers", "black", "men"),
    ("bottom", "joggers", "navy", "men"),
    ("bottom", "shorts", "beige", "men"),
    ("bottom", "shorts", "navy", "men"),
    ("shoes", "loafers", "brown", "men"),
    # Women
    ("top", "blouse", "white", "women"),
    ("top", "blouse", "pink", "women"),
    ("top", "cardigan", "beige", "women"),
    ("top", "cardigan", "grey", "women"),
    ("bottom", "skirt", "black", "women"),
    ("bottom", "skirt", "beige", "women"),
    ("bottom", "jeans", "light blue", "women"),
    ("bottom", "trousers", "black", "women"),
    ("bottom", "trousers", "beige", "women"),
    ("bottom", "leggings", "black", "women"),
    ("shoes", "heels", "black", "women"),
    ("shoes", "flats", "beige", "women"),
    ("shoes", "boots", "black", "women"),
    ("top", "blouse", "black", "women"),
    ("top", "blouse", "light blue", "women"),
    ("top", "cardigan", "black", "women"),
    ("top", "cardigan", "pink", "women"),
    ("bottom", "skirt", "brown", "women"),
    ("bottom", "skirt", "navy", "women"),
    ("bottom", "jeans", "blue", "women"),
    ("bottom", "jeans", "black", "women"),
    ("bottom", "trousers", "grey", "women"),
    ("bottom", "trousers", "navy", "women"),
    ("bottom", "leggings", "grey", "women"),
    ("shoes", "heels", "beige", "women"),
    ("shoes", "heels", "red", "women"),
    ("shoes", "flats", "black", "women"),
    ("shoes", "flats", "burgundy", "women"),
    ("shoes", "boots", "brown", "women"),
]

# Starter looks for the women's profile, so its home screen is not empty: (name, occasion, top, bottom, shoes).
WOMEN_LOOKS = [
    ("Office blouse", "work", ("blouse", "white"), ("trousers", "black"), ("heels", "black")),
    ("Soft study day", "study", ("cardigan", "beige"), ("jeans", "light blue"), ("sneakers", "white")),
    ("Dinner date", "date", ("blouse", "pink"), ("skirt", "black"), ("flats", "beige")),
]


def add_gender_column(engine: Engine) -> None:
    """Older databases have no gender column: add it and fill it in from the category.
    Runs before create_all can help, because create_all never changes an existing table."""
    if "items" not in inspect(engine).get_table_names():
        return
    if "gender" in {c["name"] for c in inspect(engine).get_columns("items")}:
        return
    with engine.begin() as conn:
        conn.execute(text("ALTER TABLE items ADD COLUMN gender VARCHAR(8) NOT NULL DEFAULT 'unisex'"))
        for category, gender in CATEGORY_GENDER.items():
            conn.execute(text("UPDATE items SET gender = :g WHERE category = :c AND source = 'basic'"),
                         {"g": gender, "c": category})


def seed_basics(db: Session) -> None:
    # Adds any basic item that is missing, so new basics also reach existing databases.
    have = set(db.execute(
        select(Item.slot, Item.category, Item.color_name, Item.gender).where(Item.source == "basic")).all())
    for slot, category, color, gender in BASIC_ITEMS:
        if (slot, category, color, gender) not in have:
            db.add(Item(slot=slot, category=category, color_name=color, color_hex=PALETTE[color],
                        source="basic", gender=gender))
    db.commit()
    seed_women_looks(db)


def seed_women_looks(db: Session) -> None:
    """Adds the women's starter looks once (looked up by name)."""
    names = set(db.scalars(select(Look.name)))
    basics = {(i.category, i.color_name, i.gender): i
              for i in db.scalars(select(Item).where(Item.source == "basic"))}

    def find(category: str, color: str) -> Item | None:
        return basics.get((category, color, "women")) or basics.get((category, color, "unisex"))

    for name, occasion, top, bottom, shoes in WOMEN_LOOKS:
        pieces = [find(*top), find(*bottom), find(*shoes)]
        if name in names or None in pieces:
            continue
        db.add(Look(name=name, occasion=occasion, top_id=pieces[0].id, bottom_id=pieces[1].id, shoes_id=pieces[2].id))
    db.commit()
