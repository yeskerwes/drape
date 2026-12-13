"""Photos the model is unsure about are rejected before anything is saved."""

import asyncio
import io

import pytest
from fastapi import HTTPException
from PIL import Image
from starlette.datastructures import Headers, UploadFile

from app.ml.recognizer import Recognition
from app.routers import items


def recognition(confidence: float, checked: bool = True) -> Recognition:
    return Recognition("t-shirt", "top", confidence, "Navy", "#1F2A44", checked=checked)


def test_unsure_only_when_the_model_looked_and_scored_low():
    assert recognition(0.55).unsure(0.70)
    assert not recognition(0.82).unsure(0.70)
    # Bottoms and shoes come from the hint (the model does not know them): never rejected.
    assert not recognition(0.0, checked=False).unsure(0.70)


def _photo() -> UploadFile:
    buf = io.BytesIO()
    Image.new("RGB", (64, 64), "white").save(buf, "JPEG")
    buf.seek(0)
    return UploadFile(buf, filename="x.jpg", headers=Headers({"content-type": "image/jpeg"}))


class _NoDB:
    def add(self, _):  # pragma: no cover - must not be reached
        raise AssertionError("an unrecognized photo must not be saved")


def test_upload_rejects_a_low_score_with_422(monkeypatch, tmp_path):
    monkeypatch.setattr(items.recognizer, "recognize", lambda data, hint=None: recognition(0.41))
    monkeypatch.setattr(items.settings, "upload_dir", str(tmp_path))
    monkeypatch.setattr(items.settings, "min_confidence", 0.70)

    with pytest.raises(HTTPException) as err:
        asyncio.run(items.upload_item(photo=_photo(), hint="sweater", db=_NoDB()))

    assert err.value.status_code == 422
    assert err.value.detail["code"] == "not_recognized"
    assert list(tmp_path.iterdir()) == []  # the photo was not kept
