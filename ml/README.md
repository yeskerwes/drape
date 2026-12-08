# ML: clothing recognition

- **Category**: EfficientNet-B0 (ImageNet weights), fine-tuned to tell the 4 top types apart:
  sweater, hoodie, shirt, t-shirt (`train.py`). Classes match `backend/app/ml/recognizer.py`.
- **Color**: no model needed: dominant color of the item's center, mapped to a named palette (`backend/app/ml/colors.py`).

## Data

Two sources, 4 classes (see `prepare_data.py`):

1. [Fashion Product Images (small)](https://huggingface.co/datasets/ashraq/fashion-product-images-small):
   studio product photos, 2 parquet files (~271 MB) in `ml/data/raw/`.
   Tshirts → t-shirt, Shirts → shirt, Sweaters → sweater, Sweatshirts → hoodie if the name says "hood", else sweater.
   T-shirts and shirts capped at 1200.
2. [Clothing Dataset](https://github.com/alexeygrigorev/clothing-dataset) by Alexey Grigorev (CC0): everyday photos of
   clothes on a floor, bed or hanger, like ours (~41 MB in `ml/data/raw/grigorev/`).
   Hoodie (100), Shirt (378), T-Shirt (300 of 1011). Its "Longsleeve" photos mix sweaters and long-sleeve tees,
   so 261 sweaters and 9 hoodies were picked by hand: `ml/labels/grigorev_longsleeve.tsv`.

Each source is split 85/15 on its own, so validation has everyday photos too.
`ml/data/own/` gets our own top photos from the backend database: the final check.

## Results (run 4, 10 epochs on an M4, ~3 min)

| set | photos | accuracy |
|---|---|---|
| validation | 601 | 95.3% (balanced 94.7%) |
| our own photos | 7 + 1 test photo | 8 of 8 |

Per class on validation: hoodie 94.7% (19 photos), shirt 97.5%, sweater 91.7%, t-shirt 95.1%.
Our own set is tiny: it shows the model works on our kind of photos, not a precise number.

What moved the result on our photos (4 of 7 → 7 of 7): everyday photos instead of studio-only,
"hoodie" meaning a hood (not any sweatshirt), and hand-picked everyday sweaters.

## Run (from the repo root)

```
backend/.venv/bin/pip install -r ml/requirements.txt
backend/.venv/bin/python ml/prepare_data.py
backend/.venv/bin/python ml/train.py --epochs 8
```

Writes `ml/checkpoints/drape_classifier.pt` (TorchScript), `classes.txt` and `metrics.json`
(accuracy per class, confusion matrix, results on our own photos).
The server picks the model up from `ml/checkpoints/` on start (or from `MODEL_PATH`).
Without it, the category comes from the app's hint.
