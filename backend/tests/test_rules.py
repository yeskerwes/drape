from io import BytesIO

from PIL import Image

from app.ml.colors import dominant_color, nearest_color
from app.outfit.rules import Piece, color_score, score


def test_neutrals_go_together():
    s, _ = color_score("black", "beige")
    assert s >= 0.8


def test_clash_scores_zero():
    s, reason = color_score("red", "pink")
    assert s == 0.0
    assert "clash" in reason


def test_cold_weather_prefers_boots_over_loafers():
    top = Piece("sweater", "black")
    boots, _ = score(top, Piece("boots", "brown"), temperature_c=-4, occasion="everyday")
    loafers, _ = score(top, Piece("loafers", "brown"), temperature_c=-4, occasion="everyday")
    assert boots > loafers


def test_nearest_color():
    assert nearest_color((20, 22, 28))[0] == "black"
    assert nearest_color((245, 245, 240))[0] == "white"


def test_dominant_color_of_navy_photo():
    img = Image.new("RGB", (200, 200), (240, 240, 240))
    img.paste((34, 52, 79), (40, 40, 160, 160))
    buf = BytesIO()
    img.save(buf, format="PNG")
    assert dominant_color(buf.getvalue())[0] == "navy"
