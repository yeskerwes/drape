from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, computed_field

from .outfit.rules import Piece, explain

Slot = Literal["top", "bottom", "shoes"]
Gender = Literal["men", "women", "unisex"]


class ItemOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    slot: Slot
    category: str
    color_name: str
    color_hex: str
    source: str
    gender: Gender = "unisex"
    image_path: str | None
    created_at: datetime


class ItemUpdate(BaseModel):

    category: str | None = None
    color_name: str | None = None
    gender: Gender | None = None


class RecognitionOut(BaseModel):
    item: ItemOut
    confidence: float


class LookIn(BaseModel):
    name: str = Field(min_length=1, max_length=80)
    occasion: str = "everyday"
    top_id: int
    bottom_id: int
    shoes_id: int


class LookOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    occasion: str
    top: ItemOut
    bottom: ItemOut
    shoes: ItemOut
    created_at: datetime

    @computed_field
    @property
    def why(self) -> list[dict[str, str | bool]]:
        piece = lambda i: Piece(i.category, i.color_name)
        return [{"kind": k, "text": t, "good": g} for k, t, g in
                explain(piece(self.top), piece(self.bottom), piece(self.shoes), self.occasion.lower())]


class Suggestion(BaseModel):
    item: ItemOut
    score: float
    reason: str


class Recommendation(BaseModel):
    bottoms: list[Suggestion]
    shoes: list[Suggestion]


class Weather(BaseModel):
    temperature_c: float
    description: str
    code: int | None = None


class LookFit(BaseModel):
    look_id: int
    score: float
    reason: str | None
    issue: Literal["cold", "hot"] | None = None
    bad_slots: list[str] = []


class TodayLooksOut(BaseModel):
    weather: Weather | None
    looks: list[LookFit]


class TodayOut(BaseModel):
    weather: Weather
    top: Suggestion | None
    bottom: Suggestion | None
    shoes: Suggestion | None
    explanation: str
