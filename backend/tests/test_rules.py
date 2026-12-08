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


def test_style_keeps_smart_and_sporty_apart():
    shirt = Piece("shirt", "white")
    trousers, _ = score(shirt, Piece("trousers", "navy"), None, "everyday")
    joggers, reason = score(shirt, Piece("joggers", "navy"), None, "everyday")
    assert trousers > joggers
    assert "style" in reason


def test_shoes_follow_the_trousers():
    top = Piece("t-shirt", "white")
    jeans = Piece("jeans", "blue")
    sneakers, _ = score(top, Piece("sneakers", "white"), None, "everyday", bottom=jeans)
    loafers, _ = score(top, Piece("loafers", "black"), None, "everyday", bottom=jeans)
    assert sneakers > loafers


def test_blue_jeans_count_as_neutral():
    s, reason = color_score(Piece("jeans", "blue").tone, "red")
    assert s >= 0.9
    assert "denim" in reason


def test_all_black_is_fine():
    s, _ = color_score("black", "black")
    assert s >= 0.8


def test_explain_names_color_style_and_occasion():
    from app.outfit.rules import explain
    points = explain(Piece("sweater", "grey"), Piece("jeans", "blue"), Piece("sneakers", "white"), "study")
    kinds = [k for k, _, _ in points]
    assert "color" in kinds and "style" in kinds and "occasion" in kinds
    assert all(good for _, _, good in points)


def test_explain_flags_a_clash():
    from app.outfit.rules import explain
    points = explain(Piece("t-shirt", "black"), Piece("trousers", "navy"), Piece("loafers", "black"), "date")
    assert any(k == "color" and not good for k, _, good in points)
