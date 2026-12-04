from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field

Slot = Literal["top", "bottom", "shoes"]


class ItemOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    slot: Slot
    category: str
    color_name: str
    color_hex: str
    source: str
    image_path: str | None
    created_at: datetime


class ItemUpdate(BaseModel):
    """The user fixes what the model got wrong, in one tap."""

    category: str | None = None
    color_name: str | None = None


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


class TodayOut(BaseModel):
    weather: Weather
    top: Suggestion | None
    bottom: Suggestion | None
    shoes: Suggestion | None
    explanation: str
