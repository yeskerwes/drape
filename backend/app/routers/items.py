import uuid
from pathlib import Path

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from sqlalchemy import delete, or_, select
from sqlalchemy.orm import Session

from ..config import settings
from ..db import get_db
from ..ml.colors import PALETTE
from ..ml.recognizer import CATEGORIES, Recognizer
from ..models import Item, Look
from ..schemas import ItemOut, ItemUpdate, RecognitionOut

router = APIRouter(prefix="/items", tags=["items"])
recognizer = Recognizer(settings.model_path)

MAX_BYTES = 8 * 1024 * 1024


@router.post("", response_model=RecognitionOut, status_code=201)
async def upload_item(
    photo: UploadFile = File(...),
    hint: str | None = Form(None),
    db: Session = Depends(get_db),
) -> RecognitionOut:
    """Photo in -> category + color out, saved to the wardrobe."""
    if photo.content_type not in {"image/jpeg", "image/png", "image/heic", "image/webp"}:
        raise HTTPException(415, "Send a JPEG, PNG, HEIC or WebP photo")
    data = await photo.read()
    if len(data) > MAX_BYTES:
        raise HTTPException(413, "Photo is larger than 8 MB")

    result = recognizer.recognize(data, hint=hint)

    upload_dir = Path(settings.upload_dir)
    upload_dir.mkdir(parents=True, exist_ok=True)
    ext = {"image/png": ".png", "image/webp": ".webp", "image/heic": ".heic"}.get(photo.content_type or "", ".jpg")
    path = upload_dir / f"{uuid.uuid4().hex}{ext}"
    path.write_bytes(data)

    item = Item(
        slot=result.slot,
        category=result.category,
        color_name=result.color_name,
        color_hex=result.color_hex,
        source="photo",
        image_path=str(path),
    )
    db.add(item)
    db.commit()
    db.refresh(item)
    return RecognitionOut(item=ItemOut.model_validate(item), confidence=result.confidence)


@router.get("", response_model=list[ItemOut])
def list_items(slot: str | None = None, db: Session = Depends(get_db)) -> list[Item]:
    query = select(Item).order_by(Item.source.desc(), Item.created_at.desc())
    if slot:
        query = query.where(Item.slot == slot)
    return list(db.scalars(query))


@router.patch("/{item_id}", response_model=ItemOut)
def fix_item(item_id: int, body: ItemUpdate, db: Session = Depends(get_db)) -> Item:
    item = db.get(Item, item_id)
    if item is None:
        raise HTTPException(404, "Item not found")
    if body.category:
        if body.category not in CATEGORIES:
            raise HTTPException(422, f"Unknown category: {body.category}")
        item.category = body.category
        item.slot = CATEGORIES[body.category]
    if body.color_name:
        if body.color_name not in PALETTE:
            raise HTTPException(422, f"Unknown color: {body.color_name}")
        item.color_name = body.color_name
        item.color_hex = PALETTE[body.color_name]
    db.commit()
    db.refresh(item)
    return item


@router.delete("/{item_id}", status_code=204)
def delete_item(item_id: int, db: Session = Depends(get_db)) -> None:
    item = db.get(Item, item_id)
    if item is None:
        raise HTTPException(404, "Item not found")
    if item.source == "basic":
        raise HTTPException(400, "Basic items cannot be deleted")
    # Looks with this item go too. Done here because SQLite ignores ON DELETE CASCADE
    # unless foreign keys are switched on for the connection.
    db.execute(delete(Look).where(or_(Look.top_id == item_id, Look.bottom_id == item_id, Look.shoes_id == item_id)))
    db.delete(item)
    db.commit()
