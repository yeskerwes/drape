# DRAPE

*Your wardrobe, draped for today.*

Snap one item → the app recognizes its category and color → a 2D mannequin wears it →
pick bottoms and shoes (ranked by color rules, weather and occasion) → save the look to your wardrobe.

## Structure

| Folder | What | Owner |
|---|---|---|
| `ios/` | SwiftUI app (iOS 17) | Bakdaulet |
| `backend/` | FastAPI + PostgreSQL: items, looks, outfit engine, weather | Bulat |
| `ml/` | Clothing classifier training | Aizere |
| design | Figma / DRAPE MVP screens canvas | Sabina |

## Run the backend

```bash
docker compose up --build
```

API docs: http://localhost:8000/docs

Without Docker:

```bash
cd backend
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env   # point DATABASE_URL at your Postgres
uvicorn app.main:app --reload --host 0.0.0.0   # 0.0.0.0 so a real iPhone can reach it
```

Simplest local run, no Postgres: put this in `backend/.env` and the server keeps a SQLite database
and the photos in `backend/data/` (not in git):

```
DATABASE_URL=sqlite:///data/drape.db
UPLOAD_DIR=data/uploads
```

Then open http://localhost:8000/ to see what the server stores and to add basic items with photos.

Tests: `cd backend && pytest`

## Run the iOS app

```bash
brew install xcodegen
cd ios && xcodegen && open Drape.xcodeproj
```

The simulator reaches the backend at `http://localhost:8000`.

On a real iPhone the app calls the Mac by its network name instead: `API_HOST` in `ios/project.yml`
(your Mac's name is in System Settings → General → Sharing → Local hostname). The phone and the Mac
must be on the same Wi-Fi, the backend must listen on `0.0.0.0` (Docker already does), and the phone
asks once for Local Network access: allow it.

## API

| Method | Path | What |
|---|---|---|
| POST | `/items` | Upload a photo → category + color, saved to wardrobe |
| GET | `/items?slot=top` | Wardrobe items (own + basic starter set) |
| PATCH | `/items/{id}` | Fix category or color in one tap |
| GET | `/recommend?top_id=…` | Bottoms and shoes for a top, with reasons |
| GET | `/today?lat=…&lon=…` | Weather + look of the day |
| GET/POST | `/looks` | Saved looks |
| PUT | `/looks/{id}` | Save from the Edit screen |

## MVP status

- [x] API skeleton, color rules, weather, starter set
- [x] iOS screens: onboarding, Today, camera/gallery, recognized item, builder, wardrobe, look + edit
- [ ] Trained classifier (recognition is stubbed: category comes from the app's hint)
- [ ] Background removal for item photos (Vision `VNGenerateForegroundInstanceMaskRequest`)
- [ ] Mannequin PNG layers from Blender (currently drawn with shapes)
- [ ] CoreLocation (city is fixed for now)
