from contextlib import asynccontextmanager

from fastapi import FastAPI

from .db import Base, SessionLocal, engine
from .routers import admin, items, looks, recommend
from .seed import add_gender_column, seed_basics


@asynccontextmanager
async def lifespan(_: FastAPI):
    # MVP: create tables on start. Switch to Alembic migrations when the schema settles.
    add_gender_column(engine)
    Base.metadata.create_all(engine)
    with SessionLocal() as db:
        seed_basics(db)
    yield


app = FastAPI(title="DRAPE API", version="0.1.0", lifespan=lifespan)
app.include_router(items.router)
app.include_router(looks.router)
app.include_router(recommend.router)
app.include_router(admin.router)


@app.get("/health", tags=["meta"])
def health() -> dict[str, str]:
    return {"status": "ok"}
