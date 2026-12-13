from datetime import datetime

from sqlalchemy import DateTime, ForeignKey, String, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .db import Base


class Item(Base):
    """One piece of clothing: from the user's photo or from the basic starter set."""

    __tablename__ = "items"

    id: Mapped[int] = mapped_column(primary_key=True)
    slot: Mapped[str] = mapped_column(String(16))  # top | bottom | shoes
    category: Mapped[str] = mapped_column(String(32))  # sweater, jeans, sneakers...
    color_name: Mapped[str] = mapped_column(String(32))
    color_hex: Mapped[str] = mapped_column(String(7))
    source: Mapped[str] = mapped_column(String(16), default="photo")  # photo | basic
    gender: Mapped[str] = mapped_column(String(8), default="unisex")  # men | women | unisex
    image_path: Mapped[str | None] = mapped_column(String(255), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class Look(Base):
    """A saved outfit: one top, one bottom, one pair of shoes."""

    __tablename__ = "looks"

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(80))
    occasion: Mapped[str] = mapped_column(String(32), default="everyday")
    top_id: Mapped[int] = mapped_column(ForeignKey("items.id", ondelete="CASCADE"))
    bottom_id: Mapped[int] = mapped_column(ForeignKey("items.id", ondelete="CASCADE"))
    shoes_id: Mapped[int] = mapped_column(ForeignKey("items.id", ondelete="CASCADE"))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    top: Mapped[Item] = relationship(foreign_keys=[top_id], lazy="joined")
    bottom: Mapped[Item] = relationship(foreign_keys=[bottom_id], lazy="joined")
    shoes: Mapped[Item] = relationship(foreign_keys=[shoes_id], lazy="joined")
