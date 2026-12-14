# DRAPE

iOS app that builds an outfit from one photo. You take a photo of a top, the app finds its type and color, then suggests bottoms and shoes based on color, weather and occasion. Looks can be saved to the wardrobe.

## Team

| Name | Role | Folder |
|---|---|---|
| Samrat Kakimgali | Team Lead | |
| Sabina Amanzhol | Designer | design canvas |
| Bakdaulet Yeskermes | iOS Developer | `ios/` |
| Bulat Sagyndykov | Backend Developer | `backend/` |
| Aizere Ubaidulla | ML Engineer | `ml/` |

## Structure

- `ios/`: SwiftUI app (iOS 17)
- `backend/`: FastAPI server with items, looks, outfit rules and weather
- `ml/`: training of the clothing classifier

## Backend

With Docker:

```bash
docker compose up --build
```

Without Docker:

```bash
cd backend
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --reload --host 0.0.0.0
```

To use SQLite instead of Postgres, put this in `backend/.env`:

```
DATABASE_URL=sqlite:///data/drape.db
UPLOAD_DIR=data/uploads
MIN_CONFIDENCE=0.60
```

- API docs: http://localhost:8000/docs
- Admin page (items and looks): http://localhost:8000/
- Tests: `cd backend && pytest`

## iOS app

```bash
brew install xcodegen
cd ios && xcodegen && open Drape.xcodeproj
```

The simulator connects to `http://localhost:8000`. On a real iPhone set `API_HOST` in `ios/project.yml` to your Mac's local hostname. The phone and the Mac must be on the same Wi-Fi.

## API

| Method | Path | Description |
|---|---|---|
| POST | `/items` | Upload a photo, get category and color. Returns 422 if the model is below `MIN_CONFIDENCE` |
| GET | `/items?slot=top&gender=men` | Wardrobe items |
| PATCH | `/items/{id}` | Change category or color |
| GET | `/recommend?top_id=…&gender=women` | Bottoms and shoes for a top |
| GET | `/today?lat=…&lon=…` | Weather and look of the day |
| GET | `/today/looks?lat=…&lon=…&gender=men` | Weather and saved looks sorted by how well they fit it |
| GET/POST | `/looks` | Saved looks |
| PUT | `/looks/{id}` | Update a look |
