from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import select, true
from sqlalchemy.orm import Session

from ..db import get_db
from ..models import Item, Look
from ..outfit.rules import Piece, score, weather_score
from ..schemas import ItemOut, LookFit, Recommendation, Suggestion, TodayLooksOut, TodayOut, Weather
from ..weather import current_weather

router = APIRouter(tags=["outfits"])


Profile = Literal["men", "women"]


def _for(profile: Profile | None):
    return Item.gender.in_([profile, "unisex"]) if profile else true()


def _rank(db: Session, top: Item, slot: str, temp: float | None, occasion: str, limit: int,
          bottom: Item | None = None, profile: Profile | None = None) -> list[Suggestion]:
    anchor = Piece(top.category, top.color_name)
    with_bottom = Piece(bottom.category, bottom.color_name) if bottom else None
    out = []
    for item in db.scalars(select(Item).where(Item.slot == slot, _for(profile))):
        s, reason = score(anchor, Piece(item.category, item.color_name), temp, occasion, bottom=with_bottom)
        if item.source == "photo":
            s += 0.05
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
    explanation = " ".join(dict.fromkeys(s.reason for s in (bottom, shoes) if s))
    return TodayOut(weather=weather, top=top_s, bottom=bottom, shoes=shoes, explanation=explanation)


def look_fit(look: Look, temp: float | None) -> LookFit:
    scores = [weather_score(p.category, temp) for p in (look.top, look.bottom, look.shoes)]
    worst = min(scores, key=lambda x: x[0])
    reason = worst[1] or next((r for _, r in scores if r), None)
    bad = [slot for slot, (x, _) in zip(("top", "bottom", "shoes"), scores) if x < 0.5]
    issue = ("cold" if temp is not None and temp < 8 else "hot") if bad else None
    return LookFit(look_id=look.id, score=round(sum(x for x, _ in scores) / 3, 3), reason=reason,
                   issue=issue, bad_slots=bad)


@router.get("/today/looks", response_model=TodayLooksOut)
async def today_looks(lat: float, lon: float, gender: Profile | None = None,
                      db: Session = Depends(get_db)) -> TodayLooksOut:
    weather = await current_weather(lat, lon)
    temp = weather.temperature_c if weather else None
    allowed = {profile for profile in (gender, "unisex")} if gender else None
    looks = [
        look for look in db.scalars(select(Look))
        if allowed is None or all(p.gender in allowed for p in (look.top, look.bottom, look.shoes))
    ]
    fits = sorted((look_fit(look, temp) for look in looks), key=lambda f: f.score, reverse=True)
    return TodayLooksOut(weather=weather, looks=fits)
