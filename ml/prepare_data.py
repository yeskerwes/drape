"""Builds ml/data/{train,val}/<category>/ for the 4 top types the app asks about, from two sources:

1. Fashion Product Images (small), studio product photos
   (Hugging Face: ashraq/fashion-product-images-small, parquet files in ml/data/raw/).
   Tshirts -> t-shirt, Shirts -> shirt, Sweaters -> sweater,
   Sweatshirts -> hoodie if the name says "hood", else sweater (a crew-neck sweatshirt looks like a sweater).
2. Clothing Dataset by Alexey Grigorev (GitHub alexeygrigorev/clothing-dataset, CC0): everyday photos of
   clothes on a floor, bed or hanger, like ours. In ml/data/raw/grigorev/ (pick.txt + images/).
   Hoodie -> hoodie, Shirt -> shirt, T-Shirt -> t-shirt. Its "Longsleeve" photos mix sweaters with
   long-sleeve tees, so sweaters (and a few hoodies) were picked by hand: ml/labels/grigorev_longsleeve.tsv.

Also ml/data/own/<category>/ from our own top photos stored by the backend (final check only).

Run from the repo root:
    backend/.venv/bin/python ml/prepare_data.py
"""

import io
import random
import shutil
import sqlite3
from collections import Counter
from pathlib import Path

import pyarrow.parquet as pq
from PIL import Image

RAW = Path("ml/data/raw")
OUT = Path("ml/data")
CLASSES = {"Tshirts": "t-shirt", "Shirts": "shirt", "Sweaters": "sweater", "Sweatshirts": "hoodie"}
GRIGOREV = Path("ml/data/raw/grigorev")
LONGSLEEVE_LABELS = Path("ml/labels/grigorev_longsleeve.tsv")
GRIGOREV_CLASSES = {"Hoodie": "hoodie", "Shirt": "shirt", "T-Shirt": "t-shirt"}
# Product t-shirts and shirts outnumber sweaters 25:1; cap them so the model does not just learn "t-shirt".
CAP = 1200
VAL_SHARE = 0.15
SEED = 7

BACKEND_DB = Path("backend/data/drape.db")
BACKEND_ROOT = Path("backend")


def to_rgb(data: bytes) -> Image.Image:
    img = Image.open(io.BytesIO(data))
    if img.mode in ("RGBA", "LA", "P"):
        img = img.convert("RGBA")
        bg = Image.new("RGB", img.size, "white")
        bg.paste(img, mask=img.split()[-1])
        return bg
    return img.convert("RGB")


def product_photos() -> dict[str, list[tuple[str, bytes]]]:
    by_class: dict[str, list[tuple[str, bytes]]] = {c: [] for c in CLASSES.values()}
    for f in sorted(RAW.glob("*.parquet")):
        t = pq.read_table(f, columns=["id", "articleType", "productDisplayName", "image"])
        for pid, kind, name, image in zip(t.column("id").to_pylist(), t.column("articleType").to_pylist(),
                                          t.column("productDisplayName").to_pylist(), t.column("image").to_pylist()):
            if kind not in CLASSES or not image or not image.get("bytes"):
                continue
            cat = CLASSES[kind]
            if kind == "Sweatshirts" and "hood" not in (name or "").lower():
                cat = "sweater"
            by_class[cat].append((f"p{pid}", image["bytes"]))
    return by_class


def everyday_photos() -> dict[str, list[tuple[str, bytes]]]:
    by_class: dict[str, list[tuple[str, bytes]]] = {c: [] for c in CLASSES.values()}
    pick = GRIGOREV / "pick.txt"
    if not pick.exists():
        print("grigorev: not downloaded, skipped")
        return by_class
    for line in pick.read_text().splitlines():
        label, image_id = line.split("\t")
        f = GRIGOREV / "images" / f"{image_id}.jpg"
        if label in GRIGOREV_CLASSES and f.exists():
            by_class[GRIGOREV_CLASSES[label]].append((f"g{image_id[:8]}", f.read_bytes()))
    for line in LONGSLEEVE_LABELS.read_text().splitlines():
        if not line or line.startswith("#"):
            continue
        cat, image_id = line.split("\t")
        f = GRIGOREV / "longsleeve" / f"{image_id}.jpg"
        if f.exists():
            by_class[cat].append((f"l{image_id[:8]}", f.read_bytes()))
    return by_class


def dataset() -> None:
    rng = random.Random(SEED)
    counts: Counter = Counter()
    for split in ("train", "val"):
        shutil.rmtree(OUT / split, ignore_errors=True)
    # Each source is split on its own, so validation has everyday photos too.
    for source, by_class, cap in (("product", product_photos(), CAP), ("everyday", everyday_photos(), None)):
        for cat, rows in by_class.items():
            rng.shuffle(rows)
            rows = rows[:cap] if cap else rows
            n_val = round(len(rows) * VAL_SHARE)
            for i, (key, data) in enumerate(rows):
                split = "val" if i < n_val else "train"
                d = OUT / split / cat
                d.mkdir(parents=True, exist_ok=True)
                to_rgb(data).save(d / f"{key}.jpg", quality=92)
                counts[(split, cat)] += 1
                counts[(source, split, cat)] += 1
    for split in ("train", "val"):
        print(split, {c: counts[(split, c)] for c in CLASSES.values()},
              "of them everyday:", {c: counts[("everyday", split, c)] for c in CLASSES.values()})


def own_photos() -> None:
    """Our own tops from the backend (the photos the app or the team uploaded): a small, real check."""
    out = OUT / "own"
    shutil.rmtree(out, ignore_errors=True)
    if not BACKEND_DB.exists():
        print("own: no backend database, skipped")
        return
    rows = sqlite3.connect(BACKEND_DB).execute(
        "select id, category, image_path from items where image_path is not null and image_path != ''"
    ).fetchall()
    n = Counter()
    for item_id, cat, path in rows:
        src = BACKEND_ROOT / path
        if cat not in CLASSES.values() or not src.exists():
            continue
        (out / cat).mkdir(parents=True, exist_ok=True)
        to_rgb(src.read_bytes()).save(out / cat / f"item{item_id}.jpg", quality=92)
        n[cat] += 1
    print("own", dict(n))


if __name__ == "__main__":
    dataset()
    own_photos()
