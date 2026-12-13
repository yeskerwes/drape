"""Outfit engine: style, color, weather and occasion rules, with a short explanation.

For a top, every bottom gets a score 0..1; every pair of shoes is scored against the top and the
best bottom, so the three pieces work as one look. Weights: style 35%, color 40%, weather 15%,
occasion 10%. The reason shown in the app is the strongest point (or the main problem).
"""

from dataclasses import dataclass

NEUTRALS = {"black", "white", "grey", "navy", "beige"}
EARTH = {"brown", "olive", "beige"}
LIGHT = {"white", "beige", "light blue", "pink", "yellow"}
DARK = {"black", "navy", "brown", "burgundy", "olive"}

# Pairs that look good together beyond neutrals.
GOOD_PAIRS = {
    frozenset({"navy", "beige"}),
    frozenset({"navy", "white"}),
    frozenset({"light blue", "navy"}),
    frozenset({"light blue", "beige"}),
    frozenset({"light blue", "grey"}),
    frozenset({"blue", "white"}),
    frozenset({"blue", "beige"}),
    frozenset({"burgundy", "grey"}),
    frozenset({"burgundy", "navy"}),
    frozenset({"burgundy", "beige"}),
    frozenset({"olive", "white"}),
    frozenset({"olive", "beige"}),
    frozenset({"olive", "black"}),
    frozenset({"brown", "light blue"}),
    frozenset({"brown", "beige"}),
    frozenset({"brown", "white"}),
    frozenset({"pink", "grey"}),
    frozenset({"green", "beige"}),
}
CLASHES = {
    frozenset({"red", "pink"}),
    frozenset({"red", "green"}),
    frozenset({"red", "burgundy"}),
    frozenset({"yellow", "pink"}),
    frozenset({"navy", "black"}),  # two near-blacks look like a mistake
    frozenset({"brown", "black"}),
    frozenset({"brown", "grey"}),
}

# How dressy each piece is: 0 sporty, 1 casual, 2 smart. A range when it works both ways.
FORMALITY: dict[str, tuple[int, int]] = {
    "hoodie": (0, 1),
    "t-shirt": (0, 1),
    "sweater": (1, 2),
    "shirt": (1, 2),
    "jacket": (1, 2),
    "blouse": (1, 2),
    "cardigan": (1, 2),
    "joggers": (0, 0),
    "shorts": (0, 1),
    "jeans": (1, 1),
    "chinos": (1, 2),
    "trousers": (2, 2),
    "skirt": (1, 2),
    "leggings": (0, 1),
    "sneakers": (0, 1),
    "boots": (1, 2),
    "loafers": (2, 2),
    "heels": (2, 2),
    "flats": (1, 2),
}

WARM = {"sweater", "hoodie", "jacket", "cardigan", "jeans", "trousers", "joggers", "boots"}
COLD_UNFRIENDLY = {"shorts", "skirt", "loafers", "heels", "flats"}
HOT_UNFRIENDLY = {"sweater", "hoodie", "jacket", "cardigan", "boots"}

# Occasions in the app: study, work, walk, date, sport ("everyday" = no occasion picked).
OCCASION_FIT = {
    "study": {"sweater", "hoodie", "t-shirt", "shirt", "cardigan", "jeans", "chinos", "skirt", "sneakers", "boots",
              "flats"},
    "work": {"shirt", "blouse", "sweater", "cardigan", "jacket", "trousers", "chinos", "skirt", "loafers", "boots",
             "flats", "heels"},
    "walk": {"t-shirt", "hoodie", "sweater", "cardigan", "jeans", "chinos", "shorts", "sneakers", "boots", "flats"},
    "date": {"shirt", "blouse", "sweater", "jacket", "t-shirt", "jeans", "trousers", "chinos", "skirt", "loafers",
             "boots", "heels", "flats"},
    "sport": {"hoodie", "t-shirt", "shorts", "joggers", "leggings", "sneakers"},
    "everyday": set(),  # anything goes
}


@dataclass
class Piece:
    category: str
    color_name: str

    @property
    def tone(self) -> str:
        """Blue denim works like a neutral: it goes with almost anything."""
        if self.category == "jeans" and self.color_name in {"blue", "light blue"}:
            return "denim"
        return self.color_name


def color_score(a: str, b: str) -> tuple[float, str]:
    if "denim" in (a, b):
        other = b if a == "denim" else a
        return (0.95, "denim goes with everything") if other != "denim" else (0.4, "double denim is risky")
    if a == b:
        if a in NEUTRALS:
            return 0.8, f"all-{a} is clean and simple"
        return 0.2, f"{a} on {a} is too much of one color"
    pair = frozenset({a, b})
    if pair in CLASHES:
        return 0.0, f"{a} and {b} clash"
    if pair in GOOD_PAIRS:
        return 1.0, f"{a} and {b} are a classic pair"
    if a in NEUTRALS and b in NEUTRALS:
        # Light over dark (or the other way) reads better than two mid tones.
        contrast = (a in LIGHT and b in DARK) or (a in DARK and b in LIGHT)
        return (0.95, f"{a} and {b} give a clean contrast") if contrast else (0.85, f"{a} and {b} are calm neutrals")
    if a in NEUTRALS or b in NEUTRALS:
        return 0.8, "a neutral keeps the color in balance"
    if a in EARTH and b in EARTH:
        return 0.75, "earthy tones work together"
    return 0.35, "bold mix, use with care"


def style_score(a: str, b: str) -> tuple[float, str | None]:
    """1.0 if the two pieces can share a dress level; less the further apart they are."""
    lo_a, hi_a = FORMALITY.get(a, (0, 2))
    lo_b, hi_b = FORMALITY.get(b, (0, 2))
    gap = max(lo_a - hi_b, lo_b - hi_a, 0)
    if gap == 0:
        return 1.0, None
    if gap == 1:
        return 0.5, f"{a} with {b} mixes styles"
    return 0.1, f"{a} with {b} don't match in style"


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
    return 1.0 if not fit or category in fit else 0.5


def score(
    anchor: Piece,
    candidate: Piece,
    temperature_c: float | None,
    occasion: str,
    bottom: Piece | None = None,
) -> tuple[float, str]:
    """Score a candidate (bottom or shoes) against the top. For shoes pass the chosen `bottom` too:
    shoes are matched to the whole look. Returns score 0..1 and a one-sentence reason."""
    others = [anchor] + ([bottom] if bottom else [])
    colors = [color_score(o.tone, candidate.tone) for o in others]
    styles = [style_score(o.category, candidate.category) for o in others]
    worst = min(colors, key=lambda x: x[0])
    if worst[0] < 0.3:
        c, c_reason = worst  # a clash anywhere spoils the look
    else:
        c = sum(x[0] for x in colors) / len(colors)
        # Explain shoes by the trousers next to them, unless those are denim (fine with any shoe):
        # then by the top.
        c_reason = colors[-1][1] if bottom and bottom.tone != "denim" else colors[0][1]
    s, s_reason = min(styles, key=lambda x: x[0])
    w, w_reason = weather_score(candidate.category, temperature_c)
    o = occasion_score(candidate.category, occasion)
    total = 0.40 * c + 0.35 * s + 0.15 * w + 0.10 * o

    if s_reason and s < c:
        reason = s_reason
    else:
        reason = c_reason
    if w_reason and w < 0.5:
        reason = w_reason
    elif w_reason:
        reason += f"; {w_reason}"
    return round(total, 3), reason[0].upper() + reason[1:] + "."


LEVELS = {0: "sporty", 1: "casual", 2: "smart"}
PLURAL = {"jeans", "trousers", "chinos", "joggers", "shorts", "leggings", "sneakers", "boots", "loafers", "heels",
          "flats"}


def explain(top: Piece, bottom: Piece, shoes: Piece, occasion: str) -> list[tuple[str, str, bool]]:
    """Why a saved look works, as short points: (kind, sentence, good). kind is color, style or occasion;
    good is False when the point is a weak spot of the look.
    Built from the same rules that pick the pieces, so it never says more than they know."""
    points: list[tuple[str, str, bool]] = []

    def sentence(text: str) -> str:
        return text[0].upper() + text[1:] + "."

    # Color: the top with the bottom, then the shoes with the trousers (or the top, next to denim).
    c, reason = color_score(top.tone, bottom.tone)
    points.append(("color", sentence(reason), c >= 0.5))
    shoe_partner = top if bottom.tone == "denim" else bottom
    c2, reason2 = color_score(shoe_partner.tone, shoes.tone)
    if reason2 != reason:
        points.append(("color", sentence(f"{shoes.category} in {shoes.color_name}: {reason2}"), c2 >= 0.5))

    # Style: do all three share a dress level?
    ranges = [FORMALITY.get(p.category, (0, 2)) for p in (top, bottom, shoes)]
    lo, hi = max(r[0] for r in ranges), min(r[1] for r in ranges)
    if lo <= hi:
        level = 1 if lo <= 1 <= hi else lo
        points.append(("style", f"All three pieces are {LEVELS[level]}, so the look hangs together.", True))
    else:
        pairs = [(top, bottom), (top, shoes), (bottom, shoes)]
        worst = min(pairs, key=lambda p: style_score(p[0].category, p[1].category)[0])
        _, why = style_score(worst[0].category, worst[1].category)
        points.append(("style", sentence(why or "a mix of styles"), False))

    # Occasion: does every piece suit the day it was saved for?
    fit = OCCASION_FIT.get(occasion, set())
    if fit:
        off = [p.category for p in (top, bottom, shoes) if p.category not in fit]
        if not off:
            points.append(("occasion", f"Every piece suits a {occasion} day.", True))
        else:
            plural = len(off) > 1 or off[0] in PLURAL
            points.append(("occasion", sentence(f"{' and '.join(off)} {'are' if plural else 'is'} less usual for {occasion}"), False))
    return points
