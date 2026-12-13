from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import select, true
from sqlalchemy.orm import Session

from ..db import get_db
from ..models import Item
from ..outfit.rules import Piece, score, weather_score
from ..schemas import ItemOut, Recommendation, Suggestion, TodayOut, Weather
from ..weather import current_weather

router = APIRouter(tags=["outfits"])


Profile = Literal["men", "women"]


def _for(profile: Profile | None):
    """Items for this profile: its own plus unisex. No profile = everything."""
    return Item.gender.in_([profile, "unisex"]) if profile else true()


def _rank(db: Session, top: Item, slot: str, temp: float | None, occasion: str, limit: int,
          bottom: Item | None = None, profile: Profile | None = None) -> list[Suggestion]:
    """Items of `slot` for this top, best first. Shoes are also matched to `bottom` (the best bottom)."""
    anchor = Piece(top.category, top.color_name)
    with_bottom = Piece(bottom.category, bottom.color_name) if bottom else None
    out = []
    for item in db.scalars(select(Item).where(Item.slot == slot, _for(profile))):
        s, reason = score(anchor, Piece(item.category, item.color_name), temp, occasion, bottom=with_bottom)
        if item.source == "photo":
            s += 0.05  # prefer the user's own clothes over basics
        out.append(Suggestion(item=ItemOut.model_validate(item), score=round(min(s, 1.0), 3), reason=reason))
    return sorted(out, key=lambda x: x.score, reverse=True)[:limit]


@router.get("/recommend", response_model=Recommendation)
async def recommend(
    top_id: int,
    occasion: str = "everyday",
    lat: float | None = None,
    lon: float | None = None,
    limit: int = Query(10, le=50),
    gender: Profile | None = None,
    db: Session = Depends(get_db),
) -> Recommendation:
    """Bottoms and shoes for a top, best first, each with a reason."""
    top = db.get(Item, top_id)
    if top is None or top.slot != "top":
        raise HTTPException(404, "Top not found")
    temp = None
    if lat is not None and lon is not None:
        w = await current_weather(lat, lon)
        temp = w.temperature_c if w else None
    bottoms = _rank(db, top, "bottom", temp, occasion, limit, profile=gender)
    best_bottom = db.get(Item, bottoms[0].item.id) if bottoms else None
    shoes = _rank(db, top, "shoes", temp, occasion, limit, bottom=best_bottom, profile=gender)
    return Recommendation(bottoms=bottoms, shoes=shoes)


@router.get("/today", response_model=TodayOut)
async def today(lat: float, lon: float, occasion: str = "everyday", gender: Profile | None = None,
                db: Session = Depends(get_db)) -> TodayOut:
    """Home screen: weather + one look that fits it."""
    weather = await current_weather(lat, lon) or Weather(temperature_c=15, description="Unknown")
    temp = weather.temperature_c

    tops = list(db.scalars(select(Item).where(Item.slot == "top", _for(gender))))
    if not tops:
        return TodayOut(weather=weather, top=None, bottom=None, shoes=None, explanation="Add a top to get started.")
    best_top = max(tops, key=lambda t: (weather_score(t.category, temp)[0], t.source == "photo"))
    bottom = next(iter(_rank(db, best_top, "bottom", temp, occasion, 1, profile=gender)), None)
    bottom_item = db.get(Item, bottom.item.id) if bottom else None
    shoes = next(iter(_rank(db, best_top, "shoes", temp, occasion, 1, bottom=bottom_item, profile=gender)), None)
    top_s = Suggestion(item=ItemOut.model_validate(best_top), score=1.0, reason=f"Picked for {temp:.0f}°.")
    explanation = " ".join(dict.fromkeys(s.reason for s in (bottom, shoes) if s))  # no repeated sentences
    return TodayOut(weather=weather, top=top_s, bottom=bottom, shoes=shoes, explanation=explanation)
