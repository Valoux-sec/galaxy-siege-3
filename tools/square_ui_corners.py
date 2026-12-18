#!/usr/bin/env python3
"""Remplace les coins arrondis ou chanfreinés des boutons et panneaux par des coins vifs.

Les écrans boutique, atelier, records, trophées, winroom, carte et détails
réutilisent les boutons et panneaux du SWF d'origine. Leur art HD garde des
coins arrondis (panneaux, cartes verrouillées) ou coupés en biseau (boutons).
Ce script reconstruit chaque coin par joint en onglet (« miter ») entre les
profils des deux bords droits : la silhouette et les bordures intérieures
deviennent carrées sans changer les couleurs, les reflets, les bordures ni les
icônes.

Pour les textures à contour noir (panneau de description, panneau de stock),
le joint est masqué par un remplissage des pixels de bordure extérieure
(noir/gris) depuis les bords, érodé de 2 px : les barres du panneau de stock
deviennent des rectangles à coins vifs, et le panneau de description garde ses
arcs jaunes, sa fenêtre de portrait et son hublot circulaire intacts.

Le bouton flèche/lecture d'origine est un disque : il est redessiné en carré
jaune à coins vifs, avec le même style (bordure sombre, liseré clair, dégradé
jaune brillant, triangle crème).

Usage :
    py -3 tools/square_ui_corners.py
"""

from __future__ import annotations

import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
HD_SPRITES = ROOT / "assets" / "sprites" / "hd"
HD_BUTTONS = ROOT / "assets" / "sprites" / "hd_buttons"
SPRITES_MANIFEST = HD_SPRITES / "manifest-sprites.json"
BUTTONS_MANIFEST = HD_BUTTONS / "manifest.json"

# (boîte (x0, y0, x1, y1) inclusive, coin) pour chaque image HD.
# Les boîtes couvrent uniquement la zone du coin à rendre carrée.
SPRITE_CORNERS: dict[str, dict[str, list[tuple[tuple[int, int, int, int], str]]]] = {
    "DefineSprite_127_Pic_panel": {
        "1.png": [
            ((0, 0, 60, 60), "tl"), ((435, 0, 495, 60), "tr"),
            ((0, 419, 60, 479), "bl"), ((435, 419, 495, 479), "br"),
        ],
    },
    "DefineSprite_792_UI_trashFrame": {
        "1.png": [
            ((0, 0, 70, 70), "tl"), ((377, 0, 447, 70), "tr"),
            ((0, 377, 70, 447), "bl"), ((377, 377, 447, 447), "br"),
        ],
    },
    # Portraits des fiches (boutique, carte, atelier) : leurs coins coupés
    # laissaient une découpe arrondie dans le cadre carré du panneau.
    "DefineSprite_783_UI_shop_portr": {
        "1.png": [
            ((0, 0, 80, 80), "tl"), ((379, 0, 459, 80), "tr"),
            ((0, 555, 80, 635), "bl"), ((379, 555, 459, 635), "br"),
        ],
    },
    "DefineSprite_770_UI_map_portr": {
        "1.png": [
            ((0, 0, 80, 80), "tl"), ((387, 0, 467, 80), "tr"),
            ((0, 555, 80, 635), "bl"), ((387, 555, 467, 635), "br"),
        ],
    },
    "DefineSprite_755_UI_eng_portr": {
        "1.png": [
            ((0, 0, 80, 80), "tl"), ((379, 0, 459, 80), "tr"),
            ((0, 555, 80, 635), "bl"), ((379, 555, 459, 635), "br"),
        ],
    },
}

# Panneaux dont le remplissage intérieur et la bordure sombre sont aussi
# arrondis : coins (boîte, x d'échantillon du remplissage, coin).
PANEL_INNER_CORNERS: dict[str, list[tuple[tuple[int, int, int, int], int, str]]] = {
    "DefineSprite_127_Pic_panel": [
        ((12, 12, 80, 80), 100, "tl"), ((415, 12, 483, 80), 395, "tr"),
        ((12, 399, 80, 467), 100, "bl"), ((415, 399, 483, 467), 395, "br"),
    ],
}

# Ombre portée basse du panneau : rectangle plein à coins vifs.
PANEL_SHADOW_FILL: dict[str, tuple[int, tuple[int, int, int, int]]] = {
    "DefineSprite_127_Pic_panel": (480, (0, 0, 0, 99)),
}

# Joint en onglet sur tout le coin (remplacement des pixels de la boîte).
# (boîte, coin, x du bord, y du bord, colonne d'échantillon, ligne d'échantillon)
MITER_CORNERS: dict[str, dict[str, list[tuple[tuple[int, int, int, int], str,
                                              int, int, int, int]]]] = {
    "DefineSprite_78_Pic_a_closed": {
        "1.png": [
            ((0, 2, 110, 112), "tl", 0, 2, 150, 150),
            ((914, 2, 1024, 112), "tr", 1024, 2, 875, 150),
            ((0, 891, 110, 1001), "bl", 0, 1001, 150, 852),
            ((914, 891, 1024, 1001), "br", 1024, 1001, 875, 852),
        ],
        "2.png": [
            ((0, 0, 110, 110), "tl", 0, 0, 150, 150),
            ((914, 0, 1024, 110), "tr", 1024, 0, 875, 150),
            ((0, 891, 110, 1001), "bl", 0, 1001, 150, 852),
            ((914, 891, 1024, 1001), "br", 1024, 1001, 875, 852),
        ],
    },
    "DefineSprite_365_GA_storagePanel": {
        "1.png": [
            ((2, 45, 55, 66), "tl", 2, 45, 200, 66),
            ((2, 66, 55, 84), "bl", 2, 84, 200, 66),
            ((1410, 45, 1465, 66), "tr", 1465, 45, 1300, 66),
            ((1410, 66, 1465, 84), "br", 1465, 84, 1300, 66),
            ((111, 1732, 165, 1752), "tl", 111, 1732, 300, 1752),
            ((111, 1752, 165, 1772), "bl", 111, 1772, 300, 1752),
            ((1390, 1732, 1441, 1752), "tr", 1441, 1732, 1390, 1752),
            ((1390, 1752, 1441, 1772), "br", 1441, 1772, 1390, 1752),
        ],
    },
    "DefineSprite_731_UI_cryst_bg": {
        "1.png": [
            ((8, 8, 40, 40), "tl", 8, 8, 100, 100),
            ((943, 8, 975, 40), "tr", 975, 8, 883, 100),
            ((8, 168, 40, 200), "bl", 8, 200, 100, 108),
            ((943, 168, 975, 200), "br", 975, 200, 883, 108),
        ],
    },
}

# Joint masqué par le contour extérieur (noir/gris) érodé : le panneau de
# description garde ses arcs jaunes, sa fenêtre et son hublot.
MASKED_MITER_CORNERS: dict[str, dict[str, list[tuple[tuple[int, int, int, int], str,
                                                     int, int, int, int]]]] = {
    "DefineSprite_752_UI_descriptinPanel": {
        "1.png": [
            ((8, 0, 100, 70), "tl", 8, 0, 150, 300),
            ((300, 0, 405, 100), "tr", 405, 0, 300, 300),
            ((8, 420, 105, 511), "bl", 8, 511, 150, 300),
            ((1640, 94, 1752, 180), "tr", 1752, 94, 1600, 300),
            ((1704, 454, 1752, 502), "br", 1752, 502, 1600, 300),
        ],
    },
}

# Boutons : coins intérieurs arrondis/chanfreinés, boîte de 80 px.
BUTTON_MITER_CORNERS: dict[str, dict[str, list[tuple[tuple[int, int, int, int], str,
                                                     int, int, int, int]]]] = {}


def _button_boxes(x0: int, y0: int, x1: int, y1: int, size: int,
                  sample_x: int, sample_y: int) -> list[tuple[tuple[int, int, int, int],
                                                              str, int, int, int, int]]:
    return [
        ((x0, y0, x0 + size, y0 + size), "tl", x0, y0, sample_x, sample_y),
        ((x1 - size, y0, x1, y0 + size), "tr", x1, y0, sample_x, sample_y),
        ((x0, y1 - size, x0 + size, y1), "bl", x0, y1, sample_x, sample_y),
        ((x1 - size, y1 - size, x1, y1), "br", x1, y1, sample_x, sample_y),
    ]


for _name in ("DefineSprite_95_Pic_close_btn", "DefineSprite_39_Btn_back",
              "DefineSprite_66_Btn_view", "DefineSprite_124_Pic_ok_btn"):
    _boxes = _button_boxes(36, 36, 516, 436, 80, 160, 160)
    BUTTON_MITER_CORNERS[_name] = {"1.png": list(_boxes), "2.png": list(_boxes)}
_boxes = _button_boxes(0, 0, 1013, 245, 80, 120, 120)
BUTTON_MITER_CORNERS["DefineSprite_92_Pic_button"] = {
    "1.png": list(_boxes), "2.png": list(_boxes),
}

ARROW_BUTTON = "DefineSprite_89_Pic_arrow_btn"


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def square_corner(arr: np.ndarray, box: tuple[int, int, int, int],
                  corner: str, threshold: int = 250) -> None:
    """Complète un coin transparent par joint en onglet depuis les deux bords."""
    height, width, _ = arr.shape
    x0, y0, x1, y1 = box
    x0, y0 = max(0, x0), max(0, y0)
    x1, y1 = min(width - 1, x1), min(height - 1, y1)
    alpha = arr[:, :, 3]
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if alpha[y, x] >= threshold:
                continue
            top = bottom = left = right = None
            if corner in ("tl", "tr"):
                for yy in range(y0, height):
                    if alpha[yy, x] >= threshold:
                        top = arr[yy, x].copy()
                        break
            if corner in ("bl", "br"):
                for yy in range(y1, -1, -1):
                    if alpha[yy, x] >= threshold:
                        bottom = arr[yy, x].copy()
                        break
            if corner in ("tl", "bl"):
                for xx in range(x0, width):
                    if alpha[y, xx] >= threshold:
                        left = arr[y, xx].copy()
                        break
            if corner in ("tr", "br"):
                for xx in range(x1, -1, -1):
                    if alpha[y, xx] >= threshold:
                        right = arr[y, xx].copy()
                        break
            if corner == "tl":
                if top is not None and left is not None:
                    arr[y, x] = top if (y - y0) <= (x - x0) else left
                elif top is not None:
                    arr[y, x] = top
                elif left is not None:
                    arr[y, x] = left
            elif corner == "tr":
                if top is not None and right is not None:
                    arr[y, x] = top if (y - y0) <= (x1 - x) else right
                elif top is not None:
                    arr[y, x] = top
                elif right is not None:
                    arr[y, x] = right
            elif corner == "bl":
                if bottom is not None and left is not None:
                    arr[y, x] = bottom if (y1 - y) <= (x - x0) else left
                elif bottom is not None:
                    arr[y, x] = bottom
                elif left is not None:
                    arr[y, x] = left
            elif corner == "br":
                if bottom is not None and right is not None:
                    arr[y, x] = bottom if (y1 - y) <= (x1 - x) else right
                elif bottom is not None:
                    arr[y, x] = bottom
                elif right is not None:
                    arr[y, x] = right


def miter_corner(arr: np.ndarray, box: tuple[int, int, int, int], corner: str,
                 edge_x: int, edge_y: int, sample_x: int, sample_y: int,
                 mask: np.ndarray | None = None) -> None:
    """Reconstruit un coin par joint en onglet des profils des deux bords droits."""
    height, width, _ = arr.shape
    x0, y0, x1, y1 = box
    x0, y0 = max(0, x0), max(0, y0)
    x1, y1 = min(width - 1, x1), min(height - 1, y1)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if mask is not None and not mask[y, x]:
                continue
            vertical = arr[y, sample_x].copy()
            horizontal = arr[sample_y, x].copy()
            if corner in ("tl", "bl"):
                dx = x - edge_x
            else:
                dx = edge_x - x
            if corner in ("tl", "tr"):
                dy = y - edge_y
            else:
                dy = edge_y - y
            prefer_vertical = dy <= dx
            chosen = vertical if prefer_vertical else horizontal
            if chosen[3] == 0:
                chosen = horizontal if prefer_vertical else vertical
            if chosen[3] == 0:
                continue
            arr[y, x] = chosen


def erode_mask(mask: np.ndarray, radius: int) -> np.ndarray:
    """Érode un masque booléen (voisinage 4) pour retirer les fuites fines."""
    result = mask.copy()
    for _ in range(radius):
        padded = np.pad(result, 1, constant_values=False)
        result = (padded[1:-1, 1:-1] & padded[:-2, 1:-1] & padded[2:, 1:-1]
                  & padded[1:-1, :-2] & padded[1:-1, 2:])
    return result


def flood_fill(region: np.ndarray) -> np.ndarray:
    """Marque les pixels de `region` reliés au bord de l'image."""
    height, width = region.shape
    mask = np.zeros((height, width), dtype=bool)
    stack: list[tuple[int, int]] = []
    for x in range(width):
        for y in (0, height - 1):
            if region[y, x] and not mask[y, x]:
                mask[y, x] = True
                stack.append((y, x))
    for y in range(height):
        for x in (0, width - 1):
            if region[y, x] and not mask[y, x]:
                mask[y, x] = True
                stack.append((y, x))
    while stack:
        cy, cx = stack.pop()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < height and 0 <= nx < width and not mask[ny, nx] \
                    and region[ny, nx]:
                mask[ny, nx] = True
                stack.append((ny, nx))
    return mask


def border_mask(arr: np.ndarray) -> np.ndarray:
    """Marque le coin extérieur : transparence extérieure et contour noir/gris.

    La transparence extérieure est reliée au bord de l'image (la fenêtre de
    portrait, enfermée dans le cadre, n'en fait pas partie). Le contour
    noir/gris est érodé de 2 px pour retirer les fuites fines vers le cadre
    intérieur ; les pixels jaunes/orange/bleus et le fond sombre du panneau ne
    sont pas inclus, le remplissage s'arrête donc sur les arcs décoratifs.
    """
    r = arr[:, :, 0].astype(np.int16)
    g = arr[:, :, 1].astype(np.int16)
    b = arr[:, :, 2].astype(np.int16)
    alpha = arr[:, :, 3]
    exterior = flood_fill(alpha < 20)
    gray = (np.abs(r - g) <= 12) & (np.abs(g - b) <= 12) & (np.abs(r - b) <= 12)
    border = (alpha >= 20) & gray & ((r <= 12) | (r >= 60))
    return exterior | erode_mask(flood_fill(border), 2)


def square_inner_panel(arr: np.ndarray,
                       corners: list[tuple[tuple[int, int, int, int], int, str]]) -> None:
    """Rend carrés le remplissage et la bordure sombre d'un panneau."""
    border = (17, 30, 25, 255)
    for (x0, y0, x1, y1), sample_x, corner in corners:
        for y in range(y0, y1 + 1):
            arr[y, x0:x1 + 1] = arr[y, sample_x]
        if corner == "tl":
            arr[y0:y0 + 8, x0:x1 + 1] = border
            arr[y0:y1 + 1, x0:x0 + 8] = border
        elif corner == "tr":
            arr[y0:y0 + 8, x0:x1 + 1] = border
            arr[y0:y1 + 1, x1 - 7:x1 + 1] = border
        elif corner == "bl":
            arr[y1 - 7:y1 + 1, x0:x1 + 1] = border
            arr[y0:y1 + 1, x0:x0 + 8] = border
        elif corner == "br":
            arr[y1 - 7:y1 + 1, x0:x1 + 1] = border
            arr[y0:y1 + 1, x1 - 7:x1 + 1] = border


def square_image(path: Path,
                 boxes: list[tuple[tuple[int, int, int, int], str]] | None = None,
                 inner: list[tuple[tuple[int, int, int, int], int, str]] | None = None,
                 miter: list[tuple[tuple[int, int, int, int], str, int, int, int, int]] | None = None,
                 masked_miter: list[tuple[tuple[int, int, int, int], str, int, int, int, int]] | None = None,
                 shadow_fill: tuple[int, tuple[int, int, int, int]] | None = None) -> None:
    image = Image.open(path).convert("RGBA")
    arr = np.asarray(image).copy()
    for box, corner in boxes or []:
        square_corner(arr, box, corner)
    if inner:
        square_inner_panel(arr, inner)
    for box, corner, edge_x, edge_y, sample_x, sample_y in miter or []:
        miter_corner(arr, box, corner, edge_x, edge_y, sample_x, sample_y)
    if masked_miter:
        mask = border_mask(arr)
        for box, corner, edge_x, edge_y, sample_x, sample_y in masked_miter:
            miter_corner(arr, box, corner, edge_x, edge_y, sample_x, sample_y,
                         mask=mask)
    if shadow_fill:
        y0, color = shadow_fill
        arr[y0:, :, :] = color
    Image.fromarray(arr, "RGBA").save(path, format="PNG", optimize=True)


def make_square_arrow_button(path: Path) -> None:
    """Bouton jaune carré (lecture/flèche), même style que les autres boutons."""
    scale = 4
    width = height = 496
    canvas = Image.new("RGBA", (width * scale, height * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(canvas)

    def rect(x0: int, y0: int, x1: int, y1: int, fill: tuple[int, int, int, int]) -> None:
        draw.rectangle([x0 * scale, y0 * scale, x1 * scale, y1 * scale], fill=fill)

    # Bordure sombre à coins vifs, avec léger biseau clair en haut à gauche.
    rect(32, 32, 464, 464, (38, 32, 26, 255))
    rect(32, 32, 464, 38, (78, 68, 54, 255))
    rect(32, 32, 38, 464, (70, 60, 48, 255))
    rect(458, 38, 464, 464, (22, 18, 14, 255))
    rect(38, 458, 464, 464, (22, 18, 14, 255))
    # Liseré clair.
    rect(40, 40, 456, 456, (250, 246, 232, 255))
    rect(40, 40, 456, 46, (255, 252, 242, 255))
    rect(40, 450, 456, 456, (214, 204, 180, 255))

    # Remplissage jaune brillant : dégradé vertical, reflet diagonal, ombre chaude.
    x0, y0, x1, y1 = 49, 49, 447, 447
    w, h = x1 - x0, y1 - y0
    yy, xx = np.mgrid[0:h * scale, 0:w * scale].astype(np.float32)
    u = xx / (w * scale - 1)
    v = yy / (h * scale - 1)
    top = np.array([255, 224, 64], np.float32)
    mid = np.array([255, 206, 38], np.float32)
    bottom = np.array([242, 166, 22], np.float32)
    t = v[..., None]
    base = np.where(t < 0.5, top + (mid - top) * (t / 0.5),
                    mid + (bottom - mid) * ((t - 0.5) / 0.5))
    diag = u * 0.85 + v * 0.55
    gloss = np.clip(1.0 - np.abs(diag - 0.62) / 0.22, 0.0, 1.0) ** 1.5
    base += (np.array([255, 246, 160], np.float32) - base) * (gloss[..., None] * 0.55)
    shade = np.clip((u * 0.35 + v * 0.85 - 0.72) / 0.28, 0.0, 1.0)
    base += (np.array([214, 132, 12], np.float32) - base) * (shade[..., None] * 0.35)
    fill = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    canvas.paste(fill, (x0 * scale, y0 * scale))
    draw = ImageDraw.Draw(canvas)
    draw.rectangle([x0 * scale, y0 * scale, x1 * scale, y1 * scale],
                   outline=(255, 244, 150, 255), width=3 * scale)
    draw.line([(x0 * scale, (y1 - 2) * scale), (x1 * scale, (y1 - 2) * scale)],
              fill=(196, 120, 10, 255), width=3 * scale)
    draw.line([((x1 - 2) * scale, y0 * scale), ((x1 - 2) * scale, y1 * scale)],
              fill=(196, 120, 10, 255), width=3 * scale)

    # Triangle de lecture crème, contour sombre et ombre discrète.
    cx, cy = 258, 248
    points = [(cx - 55, cy - 100), (cx - 55, cy + 100), (cx + 92, cy)]
    draw.polygon([((x + 4) * scale, (y + 5) * scale) for x, y in points],
                 fill=(120, 72, 10, 255))
    draw.line([(x * scale, y * scale) for x, y in points + [points[0]]],
              fill=(92, 54, 10, 255), width=9 * scale, joint="curve")
    draw.polygon([(x * scale, y * scale) for x, y in points], fill=(255, 250, 232, 255))
    draw.line([((cx - 46) * scale, (cy - 82) * scale),
               ((cx - 46) * scale, (cy + 82) * scale)],
              fill=(255, 255, 248, 255), width=4 * scale)

    result = canvas.resize((width, height), Image.Resampling.LANCZOS)
    result.save(path, format="PNG", optimize=True)


def update_sprite_manifest() -> None:
    manifest = json.loads(SPRITES_MANIFEST.read_text(encoding="utf-8"))
    touched = set(SPRITE_CORNERS) | set(MITER_CORNERS) | set(MASKED_MITER_CORNERS)
    for record in manifest.get("records", {}).values():
        directory = str(record.get("dir", ""))
        if directory not in touched:
            continue
        first = record.get("frames", [{}])[0].get("file", "1.png")
        record["sha256"] = sha256(HD_SPRITES / directory / first)
    SPRITES_MANIFEST.write_text(
        json.dumps(manifest, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")


def update_button_manifest() -> None:
    manifest = json.loads(BUTTONS_MANIFEST.read_text(encoding="utf-8"))
    for record in manifest.get("records", []):
        directory = str(record.get("dir", ""))
        if directory not in BUTTON_MITER_CORNERS and directory != ARROW_BUTTON:
            continue
        output = ROOT / str(record["output"])
        record["sha256"] = sha256(output)
        with Image.open(output) as image:
            record["outputSize"] = [image.width, image.height]
    BUTTONS_MANIFEST.write_text(
        json.dumps(manifest, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")


def main() -> int:
    changed = 0
    for directory, frames in SPRITE_CORNERS.items():
        for filename, boxes in frames.items():
            path = HD_SPRITES / directory / filename
            if not path.is_file():
                raise SystemExit(f"Image absente : {path}")
            square_image(path, boxes=boxes,
                         inner=PANEL_INNER_CORNERS.get(directory),
                         shadow_fill=PANEL_SHADOW_FILL.get(directory))
            changed += 1
    for directory, frames in MITER_CORNERS.items():
        for filename, miter in frames.items():
            path = HD_SPRITES / directory / filename
            if not path.is_file():
                raise SystemExit(f"Image absente : {path}")
            square_image(path, miter=miter)
            changed += 1
    for directory, frames in MASKED_MITER_CORNERS.items():
        for filename, miter in frames.items():
            path = HD_SPRITES / directory / filename
            if not path.is_file():
                raise SystemExit(f"Image absente : {path}")
            square_image(path, masked_miter=miter)
            changed += 1
    for directory, frames in BUTTON_MITER_CORNERS.items():
        for filename, miter in frames.items():
            path = HD_BUTTONS / directory / filename
            if not path.is_file():
                raise SystemExit(f"Image absente : {path}")
            square_image(path, miter=miter)
            changed += 1
    arrow_path = HD_BUTTONS / ARROW_BUTTON / "1.png"
    if not arrow_path.is_file():
        raise SystemExit(f"Image absente : {arrow_path}")
    make_square_arrow_button(arrow_path)
    changed += 1
    update_sprite_manifest()
    update_button_manifest()
    print(f"{changed} images à coins vifs ; manifestes mis à jour.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
