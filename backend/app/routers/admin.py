"""A page that shows what the server stores (the wardrobe and the saved looks) and lets the team
fill in the basic starter set: add a basic item with its photo, or give an existing one a photo.

Open http://localhost:8000/ in a browser. It is a dev tool, not part of the app's API.
The server keeps the original photo; the app downloads it and cuts the background out itself.
"""

from html import escape

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from fastapi.responses import HTMLResponse, RedirectResponse
from sqlalchemy import delete, or_, select
from sqlalchemy.orm import Session

from ..db import get_db
from ..ml.colors import PALETTE, dominant_color
from ..ml.recognizer import CATEGORIES
from ..models import Item, Look
from ..seed import BASIC_ITEMS, CATEGORY_GENDER
from .items import read_photo, remove_photo, save_photo

router = APIRouter(include_in_schema=False)

SLOTS = [("top", "Tops"), ("bottom", "Bottoms"), ("shoes", "Shoes")]
SEEDED = {(slot, category, color, gender) for slot, category, color, gender in BASIC_ITEMS}
GENDERS = ["unisex", "men", "women"]


def _back() -> RedirectResponse:
    return RedirectResponse("/", status_code=303)


def _get(db: Session, item_id: int) -> Item:
    item = db.get(Item, item_id)
    if item is None:
        raise HTTPException(404, "Item not found")
    return item


@router.post("/admin/items")
async def add_basic(
    photo: UploadFile = File(...),
    category: str = Form(...),
    color: str = Form("auto"),
    gender: str = Form("auto"),
    db: Session = Depends(get_db),
) -> RedirectResponse:
    """A new basic item from a photo. The color is read from the photo unless one is picked."""
    if category not in CATEGORIES:
        raise HTTPException(422, f"Unknown category: {category}")
    data = await read_photo(photo)
    color_name, color_hex = (color, PALETTE[color]) if color in PALETTE else dominant_color(data)
    gender = gender if gender in GENDERS else CATEGORY_GENDER.get(category, "unisex")
    db.add(Item(slot=CATEGORIES[category], category=category, color_name=color_name, color_hex=color_hex,
                source="basic", gender=gender, image_path=str(save_photo(data, photo.content_type))))
    db.commit()
    return _back()


@router.post("/admin/items/{item_id}/photo")
async def set_photo(item_id: int, photo: UploadFile = File(...), db: Session = Depends(get_db)) -> RedirectResponse:
    item = _get(db, item_id)
    data = await read_photo(photo)
    remove_photo(item)
    item.image_path = str(save_photo(data, photo.content_type))
    db.commit()
    return _back()


@router.post("/admin/items/{item_id}/remove-photo")
def drop_photo(item_id: int, db: Session = Depends(get_db)) -> RedirectResponse:
    item = _get(db, item_id)
    remove_photo(item)
    db.commit()
    return _back()


@router.post("/admin/items/{item_id}/delete")
def delete_item(item_id: int, db: Session = Depends(get_db)) -> RedirectResponse:
    """Deletes the item, its photo and the looks built on it."""
    item = _get(db, item_id)
    db.execute(delete(Look).where(or_(Look.top_id == item_id, Look.bottom_id == item_id, Look.shoes_id == item_id)))
    remove_photo(item)
    db.delete(item)
    db.commit()
    return _back()


def _thumb(item: Item) -> str:
    if item.image_path:
        return f'<img src="/items/{item.id}/photo" alt="">'
    return f'<div class="swatch" style="background:{escape(item.color_hex)}"></div>'


def _item_card(item: Item) -> str:
    badge = "photo" if item.source == "photo" else "basic"
    return f"""
    <div class="card">
      {_thumb(item)}
      <div class="meta">
        <div class="name">{escape(item.color_name)} {escape(item.category)}</div>
        <div class="sub"><span class="dot" style="background:{escape(item.color_hex)}"></span>
          {escape(item.color_hex)} · <span class="badge {badge}">{badge}</span>
          <span class="badge">{escape(item.gender)}</span> · #{item.id}</div>
        <div class="actions">{_actions(item)}</div>
      </div>
    </div>"""


def _actions(item: Item) -> str:
    out = ""
    if item.source == "basic":
        label = "Replace photo" if item.image_path else "Add photo"
        out += f"""<form method="post" action="/admin/items/{item.id}/photo" enctype="multipart/form-data">
          <label class="btn">{label}<input type="file" name="photo" accept="image/*" hidden
            onchange="this.form.submit()"></label></form>"""
    # A seeded basic would come back on the next start, so it only loses its photo.
    if item.source == "basic" and (item.slot, item.category, item.color_name, item.gender) in SEEDED:
        if item.image_path:
            out += f"""<form method="post" action="/admin/items/{item.id}/remove-photo">
              <button class="btn ghost">Remove photo</button></form>"""
    else:
        out += f"""<form method="post" action="/admin/items/{item.id}/delete"
          onsubmit="return confirm('Delete this item and the looks that use it?')">
          <button class="btn ghost">Delete</button></form>"""
    return out


def _add_form() -> str:
    cats = "".join(
        f'<optgroup label="{title}">'
        + "".join(f'<option value="{c}">{c}</option>' for c, s in CATEGORIES.items() if s == slot)
        + "</optgroup>"
        for slot, title in SLOTS
    )
    colors = '<option value="auto">color from photo</option>' + "".join(
        f'<option value="{escape(c)}">{escape(c)}</option>' for c in PALETTE
    )
    return f"""
    <form class="add" method="post" action="/admin/items" enctype="multipart/form-data">
      <b>Add a basic item</b>
      <input type="file" name="photo" accept="image/*" required>
      <select name="category">{cats}</select>
      <select name="color">{colors}</select>
      <select name="gender"><option value="auto">who for: by category</option>
        {"".join(f'<option value="{g}">{g}</option>' for g in GENDERS)}</select>
      <button class="btn solid">Add</button>
      <span class="hint">Shoot it on a plain, light background: the app cuts the background out.</span>
    </form>"""


def _look_card(look: Look) -> str:
    parts = "".join(
        f'<div class="piece">{_thumb(i)}<span>{escape(i.color_name)} {escape(i.category)}</span></div>'
        for i in (look.top, look.bottom, look.shoes)
        if i is not None
    )
    return f"""
    <div class="look">
      <div class="look-head"><b>{escape(look.name)}</b><span class="badge">{escape(look.occasion)}</span></div>
      <div class="pieces">{parts}</div>
      <div class="sub">#{look.id} · {look.created_at:%d %b %Y, %H:%M}</div>
    </div>"""


@router.get("/", response_class=HTMLResponse)
def overview(db: Session = Depends(get_db)) -> str:
    items = db.scalars(select(Item).order_by(Item.source.desc(), Item.created_at.desc())).all()
    looks = db.scalars(select(Look).order_by(Look.created_at.desc())).unique().all()

    sections = ""
    for slot, title in SLOTS:
        group = [i for i in items if i.slot == slot]
        cards = "".join(_item_card(i) for i in group) or '<p class="empty">Nothing yet</p>'
        sections += f'<h3>{title} <span class="count">{len(group)}</span></h3><div class="grid">{cards}</div>'

    look_cards = "".join(_look_card(l) for l in looks) or '<p class="empty">No saved looks yet</p>'
    photos = sum(1 for i in items if i.source == "photo")
    basics = sum(1 for i in items if i.source == "basic")
    basics_with_photo = sum(1 for i in items if i.source == "basic" and i.image_path)

    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>DRAPE · server</title>
<style>
  :root {{ color-scheme: dark; }}
  body {{ margin:0; background:#000; color:#f3f3f0; font:15px/1.4 -apple-system, system-ui, sans-serif; }}
  main {{ max-width:1100px; margin:0 auto; padding:32px 20px 60px; }}
  h1 {{ font-size:34px; letter-spacing:-.02em; margin:0 0 4px; }}
  h2 {{ font-size:22px; margin:40px 0 4px; }}
  h3 {{ font-size:15px; color:#9a9a9a; font-weight:600; margin:22px 0 10px; text-transform:uppercase; letter-spacing:.06em; }}
  .lead, .sub, .empty {{ color:#8a8a8a; }}
  .lead a {{ color:#f3f3f0; }}
  .stats {{ display:flex; gap:10px; margin:20px 0 0; flex-wrap:wrap; }}
  .stat {{ background:#141414; border-radius:14px; padding:12px 16px; min-width:110px; }}
  .stat b {{ display:block; font-size:24px; }}
  .count {{ color:#555; margin-left:4px; }}
  .grid {{ display:grid; grid-template-columns:repeat(auto-fill, minmax(160px, 1fr)); gap:12px; }}
  .card, .look {{ background:#141414; border-radius:16px; overflow:hidden; }}
  .card img, .card .swatch {{ width:100%; aspect-ratio:1; object-fit:cover; display:block; }}
  .meta {{ padding:10px 12px 12px; }}
  .name {{ font-weight:600; text-transform:capitalize; }}
  .sub {{ font-size:12px; margin-top:2px; }}
  .dot {{ display:inline-block; width:9px; height:9px; border-radius:50%; vertical-align:-1px; border:1px solid #333; }}
  .badge {{ font-size:11px; background:#262626; color:#bbb; border-radius:20px; padding:2px 8px; }}
  .badge.photo {{ background:#f3f3f0; color:#000; }}
  .looks {{ display:grid; grid-template-columns:repeat(auto-fill, minmax(320px, 1fr)); gap:12px; margin-top:14px; }}
  .look {{ padding:14px; }}
  .look-head {{ display:flex; justify-content:space-between; align-items:center; margin-bottom:10px; }}
  .pieces {{ display:grid; grid-template-columns:repeat(3, 1fr); gap:8px; margin-bottom:8px; }}
  .piece {{ font-size:12px; color:#bbb; text-transform:capitalize; }}
  .actions {{ display:flex; gap:6px; margin-top:8px; flex-wrap:wrap; }}
  .btn {{ font:inherit; font-size:12px; background:#262626; color:#f3f3f0; border:0; border-radius:20px; padding:5px 10px; cursor:pointer; }}
  .btn.ghost {{ background:none; color:#8a8a8a; padding-left:4px; }}
  .btn.solid {{ background:#f3f3f0; color:#000; font-weight:600; padding:8px 18px; font-size:14px; }}
  .add {{ display:flex; gap:10px; align-items:center; flex-wrap:wrap; background:#141414; border-radius:16px; padding:14px 16px; margin-top:14px; }}
  .add select, .add input {{ font:inherit; color:#f3f3f0; background:#262626; border:0; border-radius:10px; padding:7px 10px; }}
  .hint {{ font-size:12px; color:#8a8a8a; flex-basis:100%; }}
  .piece img, .piece .swatch {{ width:100%; aspect-ratio:1; object-fit:cover; border-radius:10px; display:block; margin-bottom:4px; }}
</style></head>
<body><main>
  <h1>drape</h1>
  <p class="lead">What the server stores right now. Refresh to update. API: <a href="/docs">/docs</a></p>
  <div class="stats">
    <div class="stat"><b>{len(items)}</b>items</div>
    <div class="stat"><b>{photos}</b>from photos</div>
    <div class="stat"><b>{basics_with_photo}/{basics}</b>basics with a photo</div>
    <div class="stat"><b>{len(looks)}</b>looks</div>
  </div>
  <h2>Wardrobe</h2>
  {_add_form()}
  {sections}
  <h2>Looks</h2>
  <div class="looks">{look_cards}</div>
</main></body></html>"""
