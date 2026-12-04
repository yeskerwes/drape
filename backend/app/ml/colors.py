"""Dominant color of a clothing photo, mapped to a small named palette."""

from io import BytesIO

from PIL import Image

# Named palette the outfit rules understand.
PALETTE: dict[str, str] = {
    "black": "#1F2329",
    "white": "#F3F3F0",
    "grey": "#8C949E",
    "navy": "#22344F",
    "blue": "#4A78B8",
    "light blue": "#BFD6EE",
    "beige": "#C9AE84",
    "brown": "#6A4832",
    "olive": "#6E7650",
    "green": "#3E7B4F",
    "red": "#B3343A",
    "burgundy": "#7A1F2B",
    "pink": "#E3A6B4",
    "yellow": "#E2C044",
}


def _hex_to_rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def nearest_color(rgb: tuple[int, int, int]) -> tuple[str, str]:
    """Closest palette color (simple weighted RGB distance)."""

    def dist(name: str) -> float:
        r, g, b = _hex_to_rgb(PALETTE[name])
        return 2 * (rgb[0] - r) ** 2 + 4 * (rgb[1] - g) ** 2 + 3 * (rgb[2] - b) ** 2

    name = min(PALETTE, key=dist)
    return name, PALETTE[name]


def dominant_color(image_bytes: bytes) -> tuple[str, str]:
    """Look at the center of the photo (where the item is) and pick its main color."""
    img = Image.open(BytesIO(image_bytes)).convert("RGB")
    w, h = img.size
    crop = img.crop((int(w * 0.25), int(h * 0.25), int(w * 0.75), int(h * 0.75)))
    small = crop.resize((64, 64))
    quantized = small.quantize(colors=4)
    palette = quantized.getpalette() or []
    counts = sorted(quantized.getcolors() or [], reverse=True)
    if not counts:
        return nearest_color((128, 128, 128))
    index = counts[0][1]
    rgb = tuple(palette[index * 3 : index * 3 + 3])
    return nearest_color(rgb)  # type: ignore[arg-type]
