from sqlalchemy import create_engine, select, text
from sqlalchemy.orm import Session

from app.db import Base
from app.models import Item, Look
from app.routers.recommend import _rank
from app.seed import add_gender_column, seed_basics


def test_old_database_gets_gender_from_category():
    engine = create_engine("sqlite://")
    with engine.begin() as conn:
        conn.execute(text("CREATE TABLE items (id INTEGER PRIMARY KEY, slot VARCHAR, category VARCHAR, "
                          "color_name VARCHAR, color_hex VARCHAR, source VARCHAR, image_path VARCHAR, created_at DATETIME)"))
        conn.execute(text("INSERT INTO items VALUES (1,'bottom','skirt','black','#000','basic',NULL,NULL),"
                          "(2,'top','sweater','grey','#888','basic',NULL,NULL),(3,'top','shirt','white','#fff','basic',NULL,NULL)"))
    add_gender_column(engine)
    with engine.connect() as conn:
        genders = dict(conn.execute(text("SELECT category, gender FROM items")).all())
    assert genders == {"skirt": "women", "sweater": "unisex", "shirt": "men"}


def test_profiles_only_see_their_own_and_unisex_items():
    engine = create_engine("sqlite://")
    Base.metadata.create_all(engine)
    with Session(engine) as db:
        seed_basics(db)
        top = db.scalars(select(Item).where(Item.category == "sweater", Item.gender == "unisex")).first()
        women = _rank(db, top, "bottom", None, "everyday", 50, profile="women")
        men = _rank(db, top, "bottom", None, "everyday", 50, profile="men")
        assert women and all(s.item.gender in {"women", "unisex"} for s in women)
        assert men and all(s.item.gender in {"men", "unisex"} for s in men)
        assert "skirt" in {s.item.category for s in women} and "skirt" not in {s.item.category for s in men}
        # The women's starter looks are seeded once.
        seed_basics(db)
        assert db.scalars(select(Look).where(Look.name == "Dinner date")).all().__len__() == 1
