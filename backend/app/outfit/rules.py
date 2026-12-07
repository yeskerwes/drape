"""Outfit engine: color rules + weather + occasion, with a short explanation."""

from dataclasses import dataclass

NEUTRALS = {"black", "white", "grey", "navy", "beige"}
EARTH = {"brown", "olive", "beige"}

# Pairs that look good together beyond neutrals.
GOOD_PAIRS = {
    frozenset({"navy", "beige"}),
    frozenset({"light blue", "navy"}),
    frozenset({"light blue", "beige"}),
    frozenset({"blue", "white"}),
    frozenset({"burgundy", "grey"}),
    frozenset({"burgundy", "navy"}),
    frozenset({"olive", "white"}),
    frozenset({"brown", "light blue"}),
    frozenset({"pink", "grey"}),
}
CLASHES = {
    frozenset({"red", "pink"}),
    frozenset({"red", "green"}),
    frozenset({"red", "burgundy"}),
    frozenset({"yellow", "pink"}),
}

WARM = {"sweater", "hoodie", "jacket", "jeans", "trousers", "joggers", "boots"}
COLD_UNFRIENDLY = {"shorts", "skirt", "loafers"}
HOT_UNFRIENDLY = {"sweater", "hoodie", "jacket", "boots"}

OCCASION_FIT = {
    "work": {"shirt", "trousers", "chinos", "loafers", "sweater", "boots"},
    "study": {"sweater", "hoodie", "t-shirt", "jeans", "chinos", "sneakers", "boots"},
    "evening": {"shirt", "jacket", "trousers", "jeans", "loafers", "boots"},
    "sport": {"hoodie", "t-shirt", "shorts", "joggers", "sneakers"},
    "everyday": set(),  # anything goes
}


@dataclass
class Piece:
    category: str
    color_name: str


def color_score(a: str, b: str) -> tuple[float, str]:
    if a == b:
        if a in NEUTRALS:
            return 0.6, f"all-{a} looks sharp but a bit flat"
        return 0.2, f"{a} on {a} is too much of one color"
    pair = frozenset({a, b})
    if pair in CLASHES:
        return 0.0, f"{a} and {b} clash"
    if pair in GOOD_PAIRS:
        return 1.0, f"{a} and {b} are a classic pair"
    if a in NEUTRALS and b in NEUTRALS:
        return 0.9, f"{a} and {b} are calm neutrals"
    if a in NEUTRALS or b in NEUTRALS:
        return 0.8, "a neutral keeps the color in balance"
    if a in EARTH and b in EARTH:
        return 0.75, "earthy tones work together"
    return 0.4, "bold mix, use with care"


def weather_score(category: str, temperature_c: float | None) -> tuple[float, str | None]:
    if temperature_c is None:
        return 1.0, None
    if temperature_c < 8:
        if category in COLD_UNFRIENDLY:
            return 0.2, f"too cold for {category}"
        if category in WARM:
            return 1.0, f"warm enough for {temperature_c:.0f}°"
    if temperature_c > 24 and category in HOT_UNFRIENDLY:
        return 0.3, f"too hot for {category}"
    return 0.8, None


def occasion_score(category: str, occasion: str) -> float:
    fit = OCCASION_FIT.get(occasion, set())
    return 1.0 if not fit or category in fit else 0.6


def score(anchor: Piece, candidate: Piece, temperature_c: float | None, occasion: str) -> tuple[float, str]:
    """Score a candidate (bottom or shoes) against the anchor top. Returns score 0..1 and a reason."""
    c, c_reason = color_score(anchor.color_name, candidate.color_name)
    w, w_reason = weather_score(candidate.category, temperature_c)
    o = occasion_score(candidate.category, occasion)
    total = 0.6 * c + 0.25 * w + 0.15 * o
    reason = c_reason.capitalize()
    if w_reason:
        reason += f"; {w_reason}"
    return round(total, 3), reason + "."
