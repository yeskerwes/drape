from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..db import get_db
from ..models import Item, Look
from ..schemas import LookIn, LookOut

router = APIRouter(prefix="/looks", tags=["looks"])


def _check_slots(db: Session, body: LookIn) -> None:
    for item_id, slot in ((body.top_id, "top"), (body.bottom_id, "bottom"), (body.shoes_id, "shoes")):
        item = db.get(Item, item_id)
        if item is None or item.slot != slot:
            raise HTTPException(422, f"Item {item_id} is not a {slot}")


@router.get("", response_model=list[LookOut])
def list_looks(db: Session = Depends(get_db)) -> list[Look]:
    return list(db.scalars(select(Look).order_by(Look.created_at.desc())).unique())


@router.post("", response_model=LookOut, status_code=201)
def save_look(body: LookIn, db: Session = Depends(get_db)) -> Look:
    _check_slots(db, body)
    look = Look(**body.model_dump())
    db.add(look)
    db.commit()
    db.refresh(look)
    return look


@router.put("/{look_id}", response_model=LookOut)
def edit_look(look_id: int, body: LookIn, db: Session = Depends(get_db)) -> Look:
    """Save from the Edit screen: new items go on the mannequin."""
    look = db.get(Look, look_id)
    if look is None:
        raise HTTPException(404, "Look not found")
    _check_slots(db, body)
    for key, value in body.model_dump().items():
        setattr(look, key, value)
    db.commit()
    db.refresh(look)
    return look


@router.delete("/{look_id}", status_code=204)
def delete_look(look_id: int, db: Session = Depends(get_db)) -> None:
    look = db.get(Look, look_id)
    if look is None:
        raise HTTPException(404, "Look not found")
    db.delete(look)
    db.commit()
