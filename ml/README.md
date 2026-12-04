# ML: clothing recognition

- **Category**: fine-tuned EfficientNet-B0 (`train.py`). Classes match `backend/app/ml/recognizer.py`.
- **Color**: no model needed: dominant color of the item's center, mapped to a named palette (`backend/app/ml/colors.py`).

Data: DeepFashion / Fashionpedia crops + 50–100 of our own closet photos in `ml/data/{train,val}/<category>/`.
Target: 85%+ category accuracy on our own photos (validation set = our photos only).
