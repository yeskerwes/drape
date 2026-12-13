import io
import uuid
from pathlib import Path

from PIL import Image, ImageOps

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from fastapi.responses import FileResponse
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
PHOTO_TYPES = {"image/jpeg": ".jpg", "image/png": ".png", "image/heic": ".heic", "image/webp": ".webp"}


async def read_photo(photo: UploadFile) -> bytes:
    if photo.content_type not in PHOTO_TYPES:
        raise HTTPException(415, "Send a JPEG, PNG, HEIC or WebP photo")
    data = await photo.read()
    if len(data) > MAX_BYTES:
        raise HTTPException(413, "Photo is larger than 8 MB")
    return upright(data)


def upright(data: bytes) -> bytes:
    """Phones store photos sideways plus an EXIF "rotate me" tag. Apply the turn, so the model,
    the color reader and the saved file all see the item the right way up."""
    try:
        img = Image.open(io.BytesIO(data))
        if img.getexif().get(0x0112, 1) == 1:
            return data
        out = io.BytesIO()
        ImageOps.exif_transpose(img).convert("RGB").save(out, "JPEG", quality=90)
        return out.getvalue()
    except Exception:  # a format Pillow cannot read (e.g. HEIC): keep it as is
        return data


def save_photo(data: bytes, content_type: str | None) -> Path:
    upload_dir = Path(settings.upload_dir)
    upload_dir.mkdir(parents=True, exist_ok=True)
    path = upload_dir / f"{uuid.uuid4().hex}{PHOTO_TYPES.get(content_type or '', '.jpg')}"
    path.write_bytes(data)
    return path


def remove_photo(item: Item) -> None:
    """Deletes the item's photo file, if it has one."""
    if item.image_path:
        Path(item.image_path).unlink(missing_ok=True)
        item.image_path = None


@router.post("", response_model=RecognitionOut, status_code=201)
async def upload_item(
    photo: UploadFile = File(...),
    hint: str | None = Form(None),
    db: Session = Depends(get_db),
) -> RecognitionOut:
    """Photo in -> category + color out, saved to the wardrobe."""
    data = await read_photo(photo)
    result = recognizer.recognize(data, hint=hint)
    if result.unsure(settings.min_confidence):
        # Nothing is saved: the app shows the message and asks for another photo.
        raise HTTPException(
            status_code=422,
            detail={
                "code": "not_recognized",
                "message": "We couldn't recognize clothing in this photo. "
                "Try a sweater, hoodie, shirt or T-shirt, laid flat on a plain background.",
                "confidence": result.confidence,
                "min_confidence": settings.min_confidence,
            },
        )
    path = save_photo(data, photo.content_type)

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
def list_items(slot: str | None = None, gender: str | None = None, db: Session = Depends(get_db)) -> list[Item]:
    """All items, or one slot. With gender (men or women): that profile's items plus unisex ones."""
    query = select(Item).order_by(Item.source.desc(), Item.created_at.desc())
    if slot:
        query = query.where(Item.slot == slot)
    if gender:
        query = query.where(Item.gender.in_([gender, "unisex"]))
    return list(db.scalars(query))


@router.get("/{item_id}/photo")
def item_photo(item_id: int, db: Session = Depends(get_db)) -> FileResponse:
    """The original photo. The app cuts the background out itself."""
    item = db.get(Item, item_id)
    if item is None or not item.image_path or not Path(item.image_path).is_file():
        raise HTTPException(404, "No photo")
    return FileResponse(item.image_path)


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
    if body.gender:
        item.gender = body.gender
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
    remove_photo(item)
    db.delete(item)
    db.commit()
