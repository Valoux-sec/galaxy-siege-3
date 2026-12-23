#!/usr/bin/env python3
"""Génère les 53 boutons HD originaux et leur manifeste (proposition 2026-12-23).

Les anciens PNG de `assets/sprites/hd_buttons/` sont des agrandissements
Lanczos des boutons Flash de Galaxy Siege 3. Ce script les remplace par une
gamme originale : panneaux sombres à coins vifs, bordure d'accent, liseré
supérieur et icônes vectorielles géométriques, dans la charte du HUD du projet
(`docs/TECHNICAL.md` : coins à 90°, aucun arrondi).

Il conserve l'arborescence, les noms de dossiers, le nombre de frames et les
dimensions de sortie des 53 PNG : `HangarAssets.hd_button_texture()` et
`SceneView` continuent de charger les mêmes chemins, avec la même taille
logique (`Data/textures.json`).

Deux modes explicites, jamais d'écriture par défaut :

    # Prévisualisation hors assets/
    py -3 tools/build_original_buttons.py --out build/buttons-hd-plan/apres_assets

    # Remplacement réel, après validation (écrit dans assets/sprites/hd_buttons/)
    py -3 tools/build_original_buttons.py --apply

Avant toute écriture, le manifeste source et `Data/textures.json` sont
contrôlés (53 enregistrements, 34 textures, unicité, dossiers, frames, tailles,
sorties). Les 53 PNG sont générés et vérifiés dans un dossier temporaire, puis
recopiés dans la cible via des fichiers `.tmp` remplacés un par un (manifeste
en dernier) ; `--apply` ne touche pas aux fichiers `.import`. Une erreur de
validation ou de génération laisse la cible inchangée.

Le manifeste produit garde les clés existantes (`generator`, `count`,
`textures`, `records`) et ajoute `origin: "original"`. Chaque enregistrement
garde `textureId`, `name`, `dir`, `frame`, `sourceSize`, `output`,
`outputSize`, `scale` et un `sha256` recalculé ; `source` désigne désormais le
générateur (`tools/build_original_buttons.py`), plus le PNG décompilé.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import shutil
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ASSETS_DIR = ROOT / "assets" / "sprites" / "hd_buttons"
SOURCE_MANIFEST = ASSETS_DIR / "manifest.json"
TEXTURES_JSON = ROOT / "Data" / "textures.json"
GENERATOR = "tools/build_original_buttons.py"
SUPERSAMPLE = 4
EXPECTED_RECORDS = 53
EXPECTED_TEXTURES = 34
REQUIRED_RECORD_KEYS = (
    "textureId", "name", "dir", "frame", "source", "sourceSize", "output",
    "outputSize", "scale", "sha256",
)

# --- Palette -----------------------------------------------------------------

OUTLINE = (4, 9, 16, 255)
INK = (244, 248, 255, 255)

ACCENTS = {
    "teal": ((66, 208, 194), (128, 240, 227)),
    "gold": ((246, 195, 90), (255, 224, 146)),
    "red": ((240, 100, 90), (255, 152, 136)),
    "green": ((95, 227, 161), (154, 247, 202)),
    "blue": ((90, 174, 245), (146, 211, 255)),
    "amber": ((240, 168, 60), (255, 209, 118)),
    "steel": ((150, 170, 192), (203, 220, 236)),
}

FILL_IDLE_TOP = (15, 27, 43, 246)
FILL_IDLE_BOTTOM = (8, 15, 26, 246)
FILL_HOVER_TOP = (22, 40, 62, 248)
FILL_HOVER_BOTTOM = (12, 24, 40, 248)

CRYSTAL_PALETTES = {
    "blue": {
        "dark": (27, 95, 168), "base": (46, 155, 232),
        "light": (143, 226, 255), "highlight": (214, 246, 255),
        "outline": (6, 24, 46, 255),
    },
    "red": {
        "dark": (142, 31, 43), "base": (228, 69, 76),
        "light": (255, 139, 125), "highlight": (255, 209, 196),
        "outline": (42, 7, 11, 255),
    },
    "yellow": {
        "dark": (154, 90, 18), "base": (240, 169, 44),
        "light": (255, 224, 138), "highlight": (255, 244, 200),
        "outline": (43, 24, 3, 255),
    },
}


def blend(a: tuple[int, ...], b: tuple[int, ...], t: float) -> tuple[int, int, int]:
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def with_alpha(rgb: tuple[int, int, int], alpha: int = 255) -> tuple[int, int, int, int]:
    return (rgb[0], rgb[1], rgb[2], alpha)


class Pen:
    """Tracé d'icône normalisé : x, y dans [-1, 1], rayon r en pixels."""

    def __init__(self, draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float,
                 fg: tuple[int, int, int, int], cut: tuple[int, int, int, int]):
        self.d = draw
        self.cx = cx
        self.cy = cy
        self.r = r
        self.fg = fg
        self.cut = cut

    def pt(self, x: float, y: float) -> tuple[float, float]:
        return (self.cx + x * self.r, self.cy + y * self.r)

    def poly(self, points: list[tuple[float, float]], fill=None) -> None:
        self.d.polygon([self.pt(x, y) for x, y in points], fill=self.fg if fill is None else fill)

    def line(self, points: list[tuple[float, float]], width: float, fill=None) -> None:
        w = max(1, int(round(width * self.r)))
        self.d.line([self.pt(x, y) for x, y in points],
                    fill=self.fg if fill is None else fill, width=w, joint="curve")

    def rect(self, x0: float, y0: float, x1: float, y1: float, fill=None) -> None:
        a = self.pt(x0, y0)
        b = self.pt(x1, y1)
        self.d.rectangle([a[0], a[1], b[0], b[1]], fill=self.fg if fill is None else fill)

    def ellipse(self, x0: float, y0: float, x1: float, y1: float, fill=None) -> None:
        a = self.pt(x0, y0)
        b = self.pt(x1, y1)
        self.d.ellipse([a[0], a[1], b[0], b[1]], fill=self.fg if fill is None else fill)

    def arc_right(self, cx: float, cy: float, radius: float, width: float,
                  span: float = 46.0) -> None:
        w = max(1, int(round(width * self.r)))
        x0, y0 = self.pt(cx - radius, cy - radius)
        x1, y1 = self.pt(cx + radius, cy + radius)
        self.d.arc([x0, y0, x1, y1], start=-span, end=span, fill=self.fg, width=w)


# --- Icônes -------------------------------------------------------------------

def draw_arrow(pen: Pen) -> None:
    pen.poly([(-0.48, -0.62), (0.64, 0.0), (-0.48, 0.62)])


def draw_play(pen: Pen) -> None:
    pen.poly([(-0.46, -0.66), (0.68, 0.0), (-0.46, 0.66)])


def draw_close(pen: Pen) -> None:
    pen.line([(-0.58, -0.58), (0.58, 0.58)], 0.30)
    pen.line([(-0.58, 0.58), (0.58, -0.58)], 0.30)


def draw_check(pen: Pen) -> None:
    pen.line([(-0.64, 0.04), (-0.20, 0.48), (0.68, -0.50)], 0.32)


def draw_back(pen: Pen) -> None:
    pen.poly([(-0.72, 0.0), (-0.08, -0.56), (-0.08, -0.22),
              (0.68, -0.22), (0.68, 0.22), (-0.08, 0.22), (-0.08, 0.56)])


def draw_speaker(pen: Pen, waves: int, muted: bool = False) -> None:
    pen.poly([(-0.70, -0.18), (-0.42, -0.18), (-0.08, -0.50),
              (-0.08, 0.50), (-0.42, 0.18), (-0.70, 0.18)])
    for index in range(waves):
        pen.arc_right(0.04, 0.0, 0.24 + index * 0.19, 0.105)
    if muted:
        pen.line([(-0.66, 0.62), (0.64, -0.68)], 0.18)


def draw_music(pen: Pen, waves: int, muted: bool = False) -> None:
    # Croche simple à gauche, ondes à droite.
    pen.ellipse(-0.74, 0.28, -0.22, 0.68)
    pen.rect(-0.34, -0.62, -0.20, 0.48)
    pen.poly([(-0.34, -0.62), (0.06, -0.44), (0.02, -0.23), (-0.34, -0.41)])
    for index in range(waves):
        pen.arc_right(0.10, -0.04, 0.24 + index * 0.20, 0.095)
    if muted:
        pen.line([(-0.66, 0.64), (0.66, -0.66)], 0.17)


def draw_home(pen: Pen) -> None:
    pen.poly([(-0.74, -0.02), (0.0, -0.68), (0.74, -0.02),
              (0.55, -0.02), (0.55, 0.64), (-0.55, 0.64), (-0.55, -0.02)])
    pen.rect(-0.16, 0.20, 0.16, 0.64, fill=pen.cut)


def draw_trash(pen: Pen) -> None:
    pen.rect(-0.60, -0.50, 0.60, -0.32)
    pen.rect(-0.20, -0.68, 0.20, -0.50)
    pen.poly([(-0.44, -0.24), (0.44, -0.24), (0.34, 0.66), (-0.34, 0.66)])
    pen.rect(-0.19, -0.08, -0.07, 0.46, fill=pen.cut)
    pen.rect(0.07, -0.08, 0.19, 0.46, fill=pen.cut)


def draw_gear(pen: Pen) -> None:
    points = []
    for index in range(16):
        angle = math.radians(index * 22.5 - 90.0)
        radius = 0.68 if index % 2 == 0 else 0.47
        points.append((math.cos(angle) * radius, math.sin(angle) * radius))
    pen.poly(points)
    pen.ellipse(-0.24, -0.24, 0.24, 0.24, fill=pen.cut)


def draw_trophy(pen: Pen) -> None:
    pen.poly([(-0.52, -0.62), (0.52, -0.62), (0.43, -0.18), (0.26, 0.08),
              (0.10, 0.18), (-0.10, 0.18), (-0.26, 0.08), (-0.43, -0.18)])
    pen.line([(-0.52, -0.48), (-0.72, -0.44), (-0.72, -0.18), (-0.48, -0.02)], 0.11)
    pen.line([(0.52, -0.48), (0.72, -0.44), (0.72, -0.18), (0.48, -0.02)], 0.11)
    pen.rect(-0.09, 0.18, 0.09, 0.46)
    pen.rect(-0.36, 0.46, 0.36, 0.64)
    pen.poly([(0.0, -0.40), (0.10, -0.20), (0.0, 0.0), (-0.10, -0.20)], fill=pen.cut)


def draw_podium(pen: Pen) -> None:
    pen.rect(-0.68, 0.12, -0.24, 0.62)
    pen.rect(-0.22, -0.42, 0.22, 0.62)
    pen.rect(0.24, 0.28, 0.68, 0.62)
    pen.rect(-0.02, -0.28, 0.02, 0.06, fill=pen.cut)
    pen.rect(-0.55, 0.26, -0.37, 0.30, fill=pen.cut)
    pen.rect(0.37, 0.40, 0.55, 0.44, fill=pen.cut)


def draw_menu(pen: Pen) -> None:
    pen.rect(-0.62, -0.46, 0.62, -0.28)
    pen.rect(-0.62, -0.09, 0.62, 0.09)
    pen.rect(-0.62, 0.28, 0.62, 0.46)


def draw_binoculars(pen: Pen) -> None:
    pen.rect(-0.64, -0.22, -0.20, 0.58)
    pen.rect(0.20, -0.22, 0.64, 0.58)
    pen.rect(-0.20, 0.02, 0.20, 0.20)
    pen.rect(-0.52, -0.48, -0.28, -0.22)
    pen.rect(0.28, -0.48, 0.52, -0.22)
    pen.rect(-0.52, 0.02, -0.32, 0.36, fill=pen.cut)
    pen.rect(0.32, 0.02, 0.52, 0.36, fill=pen.cut)


def draw_map(pen: Pen) -> None:
    pen.poly([(-0.70, -0.36), (-0.25, -0.56), (0.25, -0.36), (0.70, -0.56),
              (0.70, 0.46), (0.25, 0.64), (-0.25, 0.44), (-0.70, 0.64)])
    pen.line([(-0.25, -0.56), (-0.25, 0.44)], 0.055, fill=pen.cut)
    pen.line([(0.25, -0.36), (0.25, 0.64)], 0.055, fill=pen.cut)
    pen.poly([(0.0, -0.26), (0.17, -0.02), (0.0, 0.22), (-0.17, -0.02)], fill=pen.cut)


def draw_cart(pen: Pen) -> None:
    pen.line([(-0.74, -0.62), (-0.52, -0.62), (-0.42, -0.36)], 0.12)
    pen.poly([(-0.58, -0.40), (0.64, -0.40), (0.46, 0.18), (-0.40, 0.18)])
    pen.rect(-0.20, -0.22, -0.10, 0.02, fill=pen.cut)
    pen.rect(0.02, -0.22, 0.12, 0.02, fill=pen.cut)
    pen.rect(0.24, -0.22, 0.34, 0.02, fill=pen.cut)
    pen.rect(-0.32, 0.42, -0.04, 0.64)
    pen.rect(0.28, 0.42, 0.56, 0.64)


def draw_factory(pen: Pen) -> None:
    pen.rect(0.40, -0.64, 0.56, -0.16)
    pen.rect(-0.58, -0.52, -0.42, -0.16)
    pen.poly([(-0.68, 0.00), (-0.36, -0.26), (-0.36, 0.00), (-0.04, -0.26),
              (-0.04, 0.00), (0.28, -0.26), (0.28, 0.00), (0.62, -0.26),
              (0.68, -0.26), (0.68, 0.62), (-0.68, 0.62)])
    pen.rect(-0.50, 0.24, -0.28, 0.46, fill=pen.cut)
    pen.rect(-0.14, 0.24, 0.06, 0.46, fill=pen.cut)
    pen.rect(0.24, 0.24, 0.46, 0.46, fill=pen.cut)


def draw_chip(pen: Pen) -> None:
    for offset in (-0.24, 0.0, 0.24):
        pen.rect(offset - 0.055, -0.64, offset + 0.055, -0.36)
        pen.rect(offset - 0.055, 0.36, offset + 0.055, 0.64)
        pen.rect(-0.64, offset - 0.055, -0.36, offset + 0.055)
        pen.rect(0.36, offset - 0.055, 0.64, offset + 0.055)
    pen.rect(-0.38, -0.38, 0.38, 0.38)
    pen.rect(-0.16, -0.16, 0.16, 0.16, fill=pen.cut)


def draw_burst(pen: Pen) -> None:
    points = []
    for index in range(24):
        angle = math.radians(index * 15.0 - 90.0)
        radius = 0.72 if index % 2 == 0 else 0.36
        points.append((math.cos(angle) * radius, math.sin(angle) * radius))
    pen.poly(points)
    pen.poly([(0.0, -0.22), (0.22, 0.0), (0.0, 0.22), (-0.22, 0.0)], fill=pen.cut)


def draw_heal(pen: Pen) -> None:
    pen.rect(-0.62, -0.20, 0.62, 0.20)
    pen.rect(-0.20, -0.62, 0.20, 0.62)


def draw_call(pen: Pen) -> None:
    pen.rect(-0.44, -0.26, 0.20, 0.62)
    pen.rect(0.02, -0.64, 0.14, -0.26)
    pen.rect(-0.30, -0.10, 0.04, 0.16, fill=pen.cut)
    pen.rect(-0.30, 0.28, -0.14, 0.46, fill=pen.cut)
    pen.rect(-0.06, 0.28, 0.10, 0.46, fill=pen.cut)
    for index in range(2):
        pen.arc_right(0.10, -0.36, 0.30 + index * 0.22, 0.095)


def draw_info(pen: Pen) -> None:
    pen.rect(-0.16, -0.66, 0.16, -0.36)
    pen.rect(-0.14, -0.20, 0.14, 0.62)
    pen.rect(-0.34, -0.20, 0.34, -0.04)
    pen.rect(-0.34, 0.46, 0.34, 0.62)


def draw_rocket(pen: Pen) -> None:
    pen.poly([(0.0, -0.70), (0.28, -0.28), (0.28, 0.28), (0.48, 0.54),
              (0.16, 0.42), (0.16, 0.56), (-0.16, 0.56), (-0.16, 0.42),
              (-0.48, 0.54), (-0.28, 0.28), (-0.28, -0.28)])
    pen.ellipse(-0.13, -0.28, 0.13, -0.02, fill=pen.cut)


ICON_DRAWERS = {
    "arrow_right": draw_arrow,
    "arrow_left": draw_back,
    "play": draw_play,
    "close": draw_close,
    "check": draw_check,
    "home": draw_home,
    "trash": draw_trash,
    "gear": draw_gear,
    "trophy": draw_trophy,
    "podium": draw_podium,
    "menu": draw_menu,
    "binoculars": draw_binoculars,
    "map": draw_map,
    "cart": draw_cart,
    "factory": draw_factory,
    "chip": draw_chip,
    "burst": draw_burst,
    "heal": draw_heal,
    "call": draw_call,
    "info": draw_info,
    "rocket": draw_rocket,
}


def draw_panel(width: int, height: int, accent: str, icon: str, *,
               hover: bool = False, frame_index: int = 0, icon_kind: str = "icon") -> Image.Image:
    W, H = width * SUPERSAMPLE, height * SUPERSAMPLE
    image = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    short = min(W, H)
    margin = max(2, round(short * 0.042))
    box = [margin, margin, W - 1 - margin, H - 1 - margin]
    shadow = max(2, round(short * 0.008))
    draw.rectangle([box[0] + shadow, box[1] + shadow, box[2] + shadow, box[3] + shadow],
                   fill=(0, 0, 0, 100))
    border_dark = max(2, round(short * 0.006))
    border_accent = max(3, round(short * 0.016))
    draw.rectangle(box, fill=OUTLINE)
    accent_dark, accent_light = ACCENTS[accent]
    inner1 = [box[0] + border_dark, box[1] + border_dark,
              box[2] - border_dark, box[3] - border_dark]
    draw.rectangle(inner1, fill=with_alpha(accent_dark))
    inner2 = [inner1[0] + border_accent, inner1[1] + border_accent,
              inner1[2] - border_accent, inner1[3] - border_accent]
    top_fill = FILL_HOVER_TOP if hover else FILL_IDLE_TOP
    bottom_fill = FILL_HOVER_BOTTOM if hover else FILL_IDLE_BOTTOM
    draw.rectangle(inner2, fill=bottom_fill)
    mid_y = (inner2[1] + inner2[3]) // 2
    draw.rectangle([inner2[0], inner2[1], inner2[2], mid_y], fill=top_fill)
    # Liseré supérieur et filet intérieur clair : signature des boutons du HUD.
    edge = max(2, round(short * 0.0035))
    edge_rgb = blend(bottom_fill, accent_light, 0.55)
    draw.rectangle([inner2[0] + edge, inner2[1] + edge,
                    inner2[2] - edge, inner2[3] - edge],
                   outline=with_alpha(edge_rgb, 190), width=max(1, edge // 2))
    bar_h = max(2, round(short * 0.010))
    bar_pad = border_accent + max(2, round(short * 0.011))
    bar_top = inner2[1] + bar_pad
    draw.rectangle([inner2[0] + bar_pad, bar_top,
                    inner2[2] - bar_pad, bar_top + bar_h],
                   fill=with_alpha(accent_light))
    if icon_kind == "bar":
        # Barre large (255 x 63) : deux ergots d'accent aux extrémités.
        notch = max(3, round(short * 0.035))
        cy = (inner2[1] + inner2[3]) // 2
        draw.rectangle([inner2[0] + bar_pad, cy - notch, inner2[0] + bar_pad + notch, cy + notch],
                       fill=with_alpha(accent_light))
        draw.rectangle([inner2[2] - bar_pad - notch, cy - notch,
                        inner2[2] - bar_pad, cy + notch],
                       fill=with_alpha(accent_light))
        return image

    cx, cy = (inner2[0] + inner2[2]) / 2.0, (inner2[1] + inner2[3]) / 2.0
    radius = short * 0.35
    cut_rgb = blend(bottom_fill, (0, 0, 0), 0.12)
    cut = with_alpha(cut_rgb, bottom_fill[3])
    ink = accent_light if accent in ("gold", "amber") else INK

    def paint(offset: tuple[int, int], color: tuple[int, int, int, int]) -> None:
        pen = Pen(draw, cx + offset[0], cy + offset[1], radius, color, cut)
        if icon in ICON_DRAWERS:
            ICON_DRAWERS[icon](pen)
        elif icon == "speaker":
            draw_speaker(pen, frame_index, muted=(frame_index == 0))
        elif icon == "music":
            draw_music(pen, frame_index, muted=(frame_index == 0))
        else:
            raise ValueError(f"icône inconnue : {icon}")

    shadow_off = max(2, round(short * 0.006))
    paint((shadow_off, shadow_off), (0, 0, 0, 150))
    paint((0, 0), with_alpha(ink) if len(ink) == 3 else ink)
    return image


def _crystal_shard(draw, pt, tip, left, right, palette, outline_w,
                   light_side="left", ridge=0.48):
    """Éclat triangulaire faceté : deux facettes, arête claire, contour."""
    tip_px, left_px, right_px = pt(*tip), pt(*left), pt(*right)
    mid_px = (left_px[0] + (right_px[0] - left_px[0]) * ridge,
              left_px[1] + (right_px[1] - left_px[1]) * ridge)
    light = palette["light"] if light_side == "left" else palette["base"]
    dark = palette["base"] if light_side == "left" else palette["dark"]
    draw.polygon([tip_px, left_px, mid_px], fill=with_alpha(light))
    draw.polygon([tip_px, mid_px, right_px], fill=with_alpha(dark))
    draw.line([tip_px, mid_px], fill=with_alpha(palette["highlight"]),
              width=max(2, outline_w // 2))
    draw.line([tip_px, left_px, right_px, tip_px], fill=palette["outline"],
              width=outline_w, joint="curve")


def draw_crystals(width: int, height: int, color: str) -> Image.Image:
    W, H = width * SUPERSAMPLE, height * SUPERSAMPLE
    image = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    palette = CRYSTAL_PALETTES[color]
    R = min(W, H) * 0.46
    cx, cy = W / 2.0, H / 2.0
    outline_w = max(2, round(min(W, H) * 0.020))

    def pt(x, y):
        return (cx + x * R, cy + y * R)

    if color == "blue":
        # Trois grandes pointes en éventail : arrière-plan puis centre.
        shards = [
            ((-0.44, -0.46), (-0.80, 0.62), (-0.14, 0.62), "left", 0.46),
            ((0.48, -0.36), (0.14, 0.62), (0.82, 0.62), "right", 0.54),
            ((0.00, -0.92), (-0.42, 0.68), (0.38, 0.68), "left", 0.46),
        ]
    elif color == "red":
        # Cinq pointes rayonnantes : amas en étoile, du fond vers l'avant.
        shards = []
        angles = (-90.0, -30.0, 30.0, 150.0, 210.0)
        for index, angle in enumerate(angles):
            a = math.radians(angle)
            ta = a + math.pi / 2.0
            tip = (math.cos(a) * 0.84, math.sin(a) * 0.84 + 0.04)
            base_cx, base_cy = math.cos(a) * -0.10, math.sin(a) * -0.10 + 0.12
            left = (base_cx + math.cos(ta) * 0.28, base_cy + math.sin(ta) * 0.28)
            right = (base_cx - math.cos(ta) * 0.28, base_cy - math.sin(ta) * 0.28)
            shards.append((tip, left, right,
                           "left" if index % 2 == 0 else "right", 0.5))
        shards = shards[1:] + shards[:1]
    else:  # yellow : trois pointes trapues
        shards = [
            ((-0.46, -0.70), (-0.84, 0.62), (-0.14, 0.62), "left", 0.46),
            ((0.50, -0.58), (0.16, 0.62), (0.86, 0.62), "right", 0.54),
            ((0.02, -0.86), (-0.40, 0.66), (0.40, 0.66), "left", 0.48),
        ]
    for tip, left, right, light_side, ridge in shards:
        _crystal_shard(draw, pt, tip, left, right, palette, outline_w, light_side, ridge)
    return image


def _star_points(cx: float, cy: float, outer: float, inner_ratio: float = 0.44):
    points = []
    for index in range(10):
        angle = math.radians(index * 36.0 - 90.0)
        radius = outer if index % 2 == 0 else outer * inner_ratio
        points.append((cx + math.cos(angle) * radius, cy + math.sin(angle) * radius))
    return points


def draw_stars(width: int, height: int, count: int) -> Image.Image:
    W, H = width * SUPERSAMPLE, height * SUPERSAMPLE
    image = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    short = min(W, H)
    outline_w = max(2, round(short * 0.038))
    outer = short * (0.43 if count == 1 else 0.44)
    centers = [(W * 0.5, H * 0.5)] if count == 1 else [(W * 0.28, H * 0.5), (W * 0.72, H * 0.5)]
    for cx, cy in centers:
        dark_star = _star_points(cx + outline_w * 0.25, cy + outline_w * 0.25, outer + outline_w * 0.7)
        gold_star = _star_points(cx, cy, outer)
        inner_star = _star_points(cx, cy, outer * 0.56)
        core_star = _star_points(cx - outer * 0.08, cy - outer * 0.10, outer * 0.25)
        draw.polygon(dark_star, fill=(42, 24, 4, 255))
        draw.polygon(gold_star, fill=(255, 201, 82, 255))
        draw.line(gold_star + [gold_star[0]], fill=(255, 232, 160, 255), width=max(1, outline_w // 2))
        draw.polygon(inner_star, fill=(255, 221, 122, 255))
        draw.polygon(core_star, fill=(255, 246, 210, 255))
    return image


def draw_plus(width: int, height: int) -> Image.Image:
    W, H = width * SUPERSAMPLE, height * SUPERSAMPLE
    image = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    short = min(W, H)
    outline_w = max(2, round(short * 0.040))
    arm = short * 0.165
    span = short * 0.385
    cx, cy = W / 2.0, H / 2.0

    def cross(half_arm: float, half_span: float) -> list[tuple[float, float]]:
        return [(cx - half_arm, cy - half_span), (cx + half_arm, cy - half_span),
                (cx + half_arm, cy - half_arm), (cx + half_span, cy - half_arm),
                (cx + half_span, cy + half_arm), (cx + half_arm, cy + half_arm),
                (cx + half_arm, cy + half_span), (cx - half_arm, cy + half_span),
                (cx - half_arm, cy + half_arm), (cx - half_span, cy + half_arm),
                (cx - half_span, cy - half_arm), (cx - half_arm, cy - half_arm)]

    draw.polygon(cross(arm + outline_w, span + outline_w), fill=OUTLINE)
    draw.polygon(cross(arm, span), fill=(95, 227, 161, 255))
    return image


# --- Spécification unique des 34 textures ------------------------------------
# kind : "panel" (défaut) ; "crystal" (couleur), "stars" (nombre), "plus".
# accent : nom fixe ou dict {frame: nom} (frames à partir de 1).
# hover_frame : frame dessinée en état survol ; volume : frames 7/9 = 0..3 ondes.

TEXTURE_SPECS: dict[int, dict] = {
    2: {"icon": "arrow_right", "accent": "gold"},
    3: {"icon": "bar", "icon_kind": "bar", "accent": {1: "green", 2: "amber"}},
    4: {"icon": "close", "accent": {1: "red", 2: "gold"}},
    7: {"icon": "speaker", "accent": "teal", "volume": True},
    9: {"icon": "music", "accent": "teal", "volume": True},
    11: {"icon": "trash", "accent": {1: "red", 2: "gold"}},
    17: {"icon": "play", "accent": {1: "blue", 2: "amber"}},
    18: {"icon": "trophy", "accent": "gold"},
    22: {"icon": "play", "accent": "gold"},
    24: {"icon": "podium", "accent": "gold"},
    71: {"icon": "menu", "accent": "teal"},
    100: {"icon": "arrow_left", "accent": {1: "red", 2: "gold"}},
    101: {"icon": "rocket", "accent": "gold", "hover_frame": 2},
    102: {"icon": "map", "accent": "teal", "hover_frame": 2},
    103: {"icon": "gear", "accent": "teal", "hover_frame": 2},
    104: {"icon": "cart", "accent": "teal", "hover_frame": 2},
    105: {"icon": "binoculars", "accent": {1: "blue", 2: "amber"}},
    143: {"icon": "factory", "accent": {1: "teal", 2: "amber"}},
    144: {"icon": "check", "accent": {1: "green", 2: "amber"}},
    145: {"kind": "crystal", "color": "blue"},
    146: {"kind": "crystal", "color": "red"},
    147: {"kind": "crystal", "color": "yellow"},
    154: {"icon": "chip", "accent": "steel", "hover_frame": 2},
    155: {"icon": "burst", "accent": {1: "red", 2: "gold"}, "hover_frame": 2},
    158: {"icon": "heal", "accent": {1: "green", 2: "amber"}, "hover_frame": 2},
    160: {"icon": "call", "accent": {1: "blue", 2: "amber"}, "hover_frame": 2},
    161: {"kind": "stars", "count": 2},
    162: {"kind": "stars", "count": 1},
    171: {"icon": "play", "accent": "gold"},
    172: {"icon": "gear", "accent": "teal"},
    173: {"icon": "info", "accent": {1: "blue", 2: "amber"}},
    174: {"icon": "play", "accent": "gold"},
    175: {"icon": "home", "accent": "teal"},
    203: {"kind": "plus"},
}


def accent_for(spec: dict, frame: int) -> str:
    accent = spec["accent"]
    if isinstance(accent, dict):
        return accent.get(frame, accent[1])
    return accent


def render_record(record: dict) -> Image.Image:
    texture_id = int(record["textureId"])
    frame = int(record["frame"])
    width, height = (int(value) for value in record["outputSize"])
    W, H = width * SUPERSAMPLE, height * SUPERSAMPLE
    spec = TEXTURE_SPECS.get(texture_id)
    if spec is None:
        raise ValueError(f"texture sans spécification : {texture_id}")
    kind = spec.get("kind", "panel")
    if kind == "crystal":
        image = draw_crystals(width, height, spec["color"])
    elif kind == "stars":
        image = draw_stars(width, height, int(spec["count"]))
    elif kind == "plus":
        image = draw_plus(width, height)
    elif kind == "panel":
        image = draw_panel(
            width, height, accent_for(spec, frame), spec["icon"],
            hover=(spec.get("hover_frame") == frame),
            frame_index=(frame - 1 if spec.get("volume") else 0),
            icon_kind=spec.get("icon_kind", "icon"))
    else:
        raise ValueError(f"type de rendu inconnu : {kind}")
    if image.size != (W, H):
        raise RuntimeError(f"taille interne inattendue : {record['output']}")
    return image.resize((width, height), Image.Resampling.LANCZOS)


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


# --- Validation et écriture --------------------------------------------------

def is_button_art(texture_dir: str) -> bool:
    """Même règle de nom que `HangarAssets.is_button_art()` (GDScript)."""
    lower = texture_dir.lower()
    return (lower.startswith("btn_") or "_btn" in lower or lower.endswith("btn")
            or "ui_resume" in lower or "pic_button" in lower or "ui_cryg" in lower
            or "ui_cryr" in lower or "ui_cryy" in lower or "ui_m_settings" in lower
            or "ui_mm_info" in lower or "pic_add" in lower)


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def validate_sources(manifest: object, textures: dict) -> list[str]:
    """Contrôle le manifeste source contre Data/textures.json, sans écriture."""
    errors: list[str] = []
    if not isinstance(manifest, dict):
        return ["manifeste source : objet JSON attendu"]
    records = manifest.get("records")
    if not isinstance(records, list):
        return ["manifeste source : liste `records` absente"]
    if manifest.get("count") != EXPECTED_RECORDS or len(records) != EXPECTED_RECORDS:
        errors.append(
            f"manifeste source : {len(records)} enregistrements, count={manifest.get('count')!r}"
            f" (attendu {EXPECTED_RECORDS})")
    if manifest.get("textures") != EXPECTED_TEXTURES:
        errors.append(
            f"manifeste source : textures={manifest.get('textures')!r} (attendu {EXPECTED_TEXTURES})")
    expected_ids = sorted(
        int(texture_id) for texture_id, entry in textures.items()
        if is_button_art(str((entry.get("sprite") or {}).get("dir", ""))))
    if len(expected_ids) != EXPECTED_TEXTURES:
        errors.append(
            f"Data/textures.json : {len(expected_ids)} textures de boutons (attendu {EXPECTED_TEXTURES})")
    seen_ids: set[int] = set()
    frames_by_id: dict[int, list[int]] = {}
    seen_keys: set[tuple[int, int]] = set()
    seen_outputs: set[str] = set()
    for index, record in enumerate(records):
        location = f"records[{index}]"
        if not isinstance(record, dict):
            errors.append(f"{location} : objet attendu")
            continue
        missing = [key for key in REQUIRED_RECORD_KEYS if key not in record]
        if missing:
            errors.append(f"{location} : clés manquantes {', '.join(missing)}")
            continue
        try:
            texture_id = int(record["textureId"])
            frame = int(record["frame"])
            scale = int(record["scale"])
            source_size = [int(v) for v in record["sourceSize"]]
            output_size = [int(v) for v in record["outputSize"]]
            directory = str(record["dir"])
            output = str(record["output"])
            digest = str(record["sha256"])
        except (TypeError, ValueError) as exc:
            errors.append(f"{location} : valeur invalide ({exc})")
            continue
        key = (texture_id, frame)
        if key in seen_keys:
            errors.append(f"{location} : doublon texture {texture_id} frame {frame}")
        seen_keys.add(key)
        seen_ids.add(texture_id)
        frames_by_id.setdefault(texture_id, []).append(frame)
        if output in seen_outputs:
            errors.append(f"{location} : sortie en double {output}")
        seen_outputs.add(output)
        if len(digest) != 64 or any(c not in "0123456789abcdef" for c in digest.lower()):
            errors.append(f"{location} : sha256 invalide")
        if scale < 1 or len(source_size) != 2 or len(output_size) != 2:
            errors.append(f"{location} : échelle ou tailles invalides")
            continue
        entry = textures.get(str(texture_id))
        if not isinstance(entry, dict):
            errors.append(f"{location} : texture {texture_id} absente de Data/textures.json")
            continue
        sprite = entry.get("sprite") or {}
        expected_dir = str(sprite.get("dir", ""))
        expected_frames = int(sprite.get("frames", 0) or 0)
        expected_size = [int(v) for v in sprite.get("size", [])]
        if directory != expected_dir:
            errors.append(f"{location} : dossier {directory!r} != {expected_dir!r}")
        if not 1 <= frame <= expected_frames:
            errors.append(f"{location} : frame {frame} hors 1..{expected_frames}")
        if source_size != expected_size:
            errors.append(f"{location} : sourceSize {source_size} != {expected_size}")
        if output_size != [expected_size[0] * scale, expected_size[1] * scale]:
            errors.append(f"{location} : outputSize {output_size} incohérent avec scale {scale}")
        expected_output = f"assets/sprites/hd_buttons/{expected_dir}/{frame}.png"
        if output != expected_output:
            errors.append(f"{location} : output {output!r} != {expected_output!r}")
        name = str(record.get("name", ""))
        if not name:
            errors.append(f"{location} : nom vide")
    if seen_ids != set(expected_ids):
        missing_ids = sorted(set(expected_ids) - seen_ids)
        extra_ids = sorted(seen_ids - set(expected_ids))
        errors.append(f"manifeste source : textures manquantes {missing_ids}, en trop {extra_ids}")
    for texture_id in expected_ids:
        sprite = (textures[str(texture_id)].get("sprite") or {})
        expected = list(range(1, int(sprite.get("frames", 0) or 0) + 1))
        if sorted(frames_by_id.get(texture_id, [])) != expected:
            errors.append(
                f"manifeste source : texture {texture_id} frames "
                f"{sorted(frames_by_id.get(texture_id, []))} != {expected}")
    return errors


def commit_outputs(source_records: list[dict], out: Path) -> tuple[dict, int]:
    """Génère et vérifie dans un dossier temporaire, puis copie vers la cible."""
    with tempfile.TemporaryDirectory(prefix="gs3-boutons-") as temp_dir:
        stage = Path(temp_dir)
        built: list[dict] = []
        total_bytes = 0
        for record in source_records:
            texture_id = int(record["textureId"])
            frame = int(record["frame"])
            directory = str(record["dir"])
            staged = stage / directory / f"{frame}.png"
            staged.parent.mkdir(parents=True, exist_ok=True)
            image = render_record(record)
            expected = tuple(int(value) for value in record["outputSize"])
            if image.size != expected:
                raise RuntimeError(
                    f"dimension inattendue pour {record['output']} : {image.size} != {expected}")
            image.save(staged, format="PNG", optimize=True)
            new_record = dict(record)
            new_record["source"] = GENERATOR
            new_record["sha256"] = sha256(staged)
            built.append(new_record)
            total_bytes += staged.stat().st_size
            print(f"{texture_id:3} {record['name']:24} f{frame} {image.width}x{image.height} "
                  f"{staged.stat().st_size} o")
        payload = {
            "generator": GENERATOR,
            "origin": "original",
            "count": len(built),
            "textures": len({int(record["textureId"]) for record in built}),
            "records": built,
        }
        # Auto-contrôle du résultat avant de toucher la cible.
        if payload["count"] != EXPECTED_RECORDS or payload["textures"] != EXPECTED_TEXTURES:
            raise RuntimeError("auto-contrôle : nombre d'enregistrements ou de textures incorrect")
        staged_pngs = sorted(stage.rglob("*.png"))
        if len(staged_pngs) != EXPECTED_RECORDS:
            raise RuntimeError(f"auto-contrôle : {len(staged_pngs)} PNG générés")
        for record in built:
            staged = stage / str(record["dir"]) / f"{record['frame']}.png"
            if sha256(staged) != record["sha256"]:
                raise RuntimeError(f"auto-contrôle : empreinte incohérente pour {staged.name}")
            with Image.open(staged) as image:
                if list(image.size) != [int(v) for v in record["outputSize"]]:
                    raise RuntimeError(f"auto-contrôle : dimensions incohérentes pour {record['output']}")
        manifest_text = json.dumps(payload, indent=1, ensure_ascii=False) + "\n"
        (stage / "manifest.json").write_text(manifest_text, encoding="utf-8")

        # Tout est prêt : copies temporaires dans la cible puis remplacements.
        out.mkdir(parents=True, exist_ok=True)
        pending: list[tuple[Path, Path]] = []
        try:
            for record in built:
                relative = Path(str(record["dir"])) / f"{record['frame']}.png"
                destination = out / relative
                destination.parent.mkdir(parents=True, exist_ok=True)
                temporary = destination.with_name(destination.name + ".tmp")
                shutil.copyfile(stage / relative, temporary)
                pending.append((temporary, destination))
            temporary_manifest = out / "manifest.json.tmp"
            shutil.copyfile(stage / "manifest.json", temporary_manifest)
            pending.append((temporary_manifest, out / "manifest.json"))
            for temporary, destination in pending:
                os.replace(temporary, destination)
        except Exception:
            for temporary, _ in pending:
                if temporary.exists():
                    temporary.unlink()
            raise
    return payload, total_bytes


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    target = parser.add_mutually_exclusive_group(required=True)
    target.add_argument("--out", type=Path,
                        help="dossier de prévisualisation (ne modifie pas assets/)")
    target.add_argument("--apply", action="store_true",
                        help="écrit dans assets/sprites/hd_buttons/ après validation")
    parser.add_argument("--manifest-source", type=Path, default=SOURCE_MANIFEST,
                        help="manifeste de référence (textureId, dossiers, tailles)")
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    out = ASSETS_DIR if args.apply else (
        args.out if args.out.is_absolute() else ROOT / args.out)
    source_manifest = args.manifest_source if args.manifest_source.is_absolute() \
        else ROOT / args.manifest_source
    try:
        manifest = load_json(source_manifest)
        textures = load_json(TEXTURES_JSON).get("textures")
        if not isinstance(textures, dict):
            raise ValueError("Data/textures.json : objet `textures` absent")
        errors = validate_sources(manifest, textures)
        if errors:
            print("ERREUR : manifeste source invalide ; aucune écriture.", file=sys.stderr)
            for error in errors[:20]:
                print(f"  - {error}", file=sys.stderr)
            if len(errors) > 20:
                print(f"  ... {len(errors) - 20} autre(s) erreur(s)", file=sys.stderr)
            return 1
        source_records = manifest["records"]
        payload, total_bytes = commit_outputs(source_records, out)
    except (OSError, ValueError, KeyError, RuntimeError) as exc:
        print(f"ERREUR : {exc} ; aucune écriture.", file=sys.stderr)
        return 1
    mode = "assets remplacés" if args.apply else "prévisualisation"
    print(f"{len(payload['records'])} PNG originaux, {payload['textures']} textures, "
          f"{total_bytes} octets ({mode}) : {out / 'manifest.json'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
