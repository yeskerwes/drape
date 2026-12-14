import asyncio

from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.db import Base
from app.models import Item, Look
from app.routers import recommend
from app.schemas import Weather


def _item(db, slot, category, gender="unisex"):
    item = Item(slot=slot, category=category, color_name="black", color_hex="#000", source="basic", gender=gender)
    db.add(item)
    return item


def _look(db, name, top, bottom, shoes):
    look = Look(name=name, occasion="everyday", top=top, bottom=bottom, shoes=shoes)
    db.add(look)
    return look


def _run(monkeypatch, db, temp, gender=None):
    async def fake_weather(lat, lon):
        return Weather(temperature_c=temp, description="Snow", code=73)

    monkeypatch.setattr(recommend, "current_weather", fake_weather)
    return asyncio.run(recommend.today_looks(lat=43.2, lon=76.9, gender=gender, db=db))


def test_cold_day_puts_the_warm_look_first(monkeypatch):
    engine = create_engine("sqlite://")
    Base.metadata.create_all(engine)
    with Session(engine) as db:
        summer = _look(db, "Summer", _item(db, "top", "t-shirt"), _item(db, "bottom", "shorts", "men"),
                       _item(db, "shoes", "loafers", "men"))
        winter = _look(db, "Winter", _item(db, "top", "sweater"), _item(db, "bottom", "jeans", "men"),
                       _item(db, "shoes", "boots", "men"))
        db.commit()

        out = _run(monkeypatch, db, -5)
        assert out.weather.temperature_c == -5
        assert [f.look_id for f in out.looks] == [winter.id, summer.id]
        assert "too cold" in out.looks[1].reason
        assert out.looks[1].issue == "cold" and out.looks[1].bad_slots == ["bottom", "shoes"]
        assert out.looks[0].issue is None and out.looks[0].bad_slots == []


def test_profile_hides_looks_with_the_other_profiles_pieces(monkeypatch):
    engine = create_engine("sqlite://")
    Base.metadata.create_all(engine)
    with Session(engine) as db:
        _look(db, "Dinner", _item(db, "top", "blouse", "women"), _item(db, "bottom", "skirt", "women"),
              _item(db, "shoes", "heels", "women"))
        db.commit()
        assert _run(monkeypatch, db, 10, gender="men").looks == []
        assert len(_run(monkeypatch, db, 10, gender="women").looks) == 1
