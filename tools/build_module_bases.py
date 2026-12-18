#!/usr/bin/env python3
"""Génère les châssis HD des modules (niveaux 1 à 10) et la coque alien.

Sorties (`assets/sprites/`) :
- `base.png` : châssis du niveau 1, 1040 x 1000 (rapport exact 52:50) ;
- `baseniveau2.png` à `baseniveau10.png` : châssis des niveaux 2 à 10,
  1040 x 1000 chacun ;
- `basealien.png` : coque alien, 1024 x 1024 (taille exigée par les tests).

Style commun : plaques carrées à coins vifs (90°, aucun arrondi ni cercle),
bordure sombre épaisse, deux ou trois tons par élément, liserés et voyants
colorés lisibles une fois réduits à 52 x 50. Les niveaux 1 à 5 gardent le
bleu nuit et l'orange ; les niveaux 6 à 9 passent à l'acier et au cyan sans
jamais devenir blancs (l'ancien palier blanc écrasait les modules) ; le
niveau 10 est sombre avec armure or et cœur cyan. `basealien` redessine la
coque alien en carapace carrée à crocs osseux et yeux rouges.

Le générateur est déterministe : relancer le script reproduit les mêmes PNG.
Usage : `python tools/build_module_bases.py [--preview DOSSIER]`.
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets" / "sprites"

W, H = 52, 50          # empreinte logique d'un châssis (cellule 52 x 50)
S = 20                 # pixels par unité logique -> 1040 x 1000
ALIEN_SIZE = 1024      # basealien.png : taille finale imposée

EDGE = (7, 12, 20, 255)
RECESS = (6, 14, 26, 255)
RECESS_INNER = (12, 25, 42, 255)

ORANGE = (240, 138, 42)
ORANGE_HI = (255, 196, 108)
ORANGE_LO = (158, 78, 18)
CYAN = (44, 199, 230)
CYAN_HI = (158, 240, 252)
CYAN_LO = (16, 108, 134)
GOLD = (204, 152, 46)
GOLD_HI = (255, 228, 152)
GOLD_LO = (132, 88, 20)
GOLD_SOFT = (194, 158, 86)
STEEL_BOLT = (200, 218, 236)
STEEL_BOLT_HI = (238, 246, 254)


def rgba(color, alpha=255):
    return (color[0], color[1], color[2], alpha)


# ---------------------------------------------------------------------------
# Primitives de dessin (coordonnées logiques, pixels plein cadre)
# ---------------------------------------------------------------------------

def px(value):
    return int(round(value * S))


def rect(draw, x0, y0, x1, y1, color):
    """Remplit [x0, x1) x [y0, y1) en unités logiques."""
    a, b, c, d = px(x0), px(y0), px(x1) - 1, px(y1) - 1
    if c >= a and d >= b:
        draw.rectangle([a, b, c, d], fill=color)


def outline(draw, x0, y0, x1, y1, color, width=0.4):
    """Cadre épais autour de [x0, x1) x [y0, y1)."""
    rect(draw, x0, y0, x1, y0 + width, color)
    rect(draw, x0, y1 - width, x1, y1, color)
    rect(draw, x0, y0, x0 + width, y1, color)
    rect(draw, x1 - width, y0, x1, y1, color)


def bevel(draw, x0, y0, x1, y1, hi, lo, t=0.55):
    """Arête claire en haut à gauche, arête sombre en bas à droite."""
    rect(draw, x0, y0, x1, y0 + t, rgba(hi))
    rect(draw, x0, y0, x0 + t, y1, rgba(hi))
    rect(draw, x0, y1 - t, x1, y1, rgba(lo))
    rect(draw, x1 - t, y0, x1, y1, rgba(lo))


def linear_gradient(img, top=1.07, bottom=0.93):
    """Éclaire légèrement le haut et assombrit le bas (volume métallique)."""
    arr = np.asarray(img.convert("RGBA")).astype(np.float32)
    height = arr.shape[0]
    ramp = np.linspace(top, bottom, height, dtype=np.float32)[:, None, None]
    arr[..., :3] = np.clip(arr[..., :3] * ramp, 0, 255)
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def add_glow(img, shapes, radius, alpha):
    """Halo doux additif autour de rectangles colorés (liserés, voyants)."""
    if not shapes:
        return img
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for (x0, y0, x1, y1, color) in shapes:
        rect(gd, x0, y0, x1, y1, rgba(color, min(255, int(alpha * 1.3))))
    glow = glow.filter(ImageFilter.GaussianBlur(radius * S))
    base = np.asarray(img.convert("RGBA")).astype(np.float32)
    halo = np.asarray(glow).astype(np.float32)
    a = (halo[..., 3:4] / 255.0) * (alpha / 255.0)
    base[..., :3] = np.clip(base[..., :3] + halo[..., :3] * a * 1.4, 0, 255)
    base[..., 3] = np.maximum(base[..., 3], np.asarray(img)[..., 3])
    return Image.fromarray(base.astype(np.uint8), "RGBA")


def lamp(draw, x0, y0, x1, y1, color, hi, lo):
    """Voyant carré/rectangulaire : bord sombre, cœur vif, reflet en haut."""
    outline(draw, x0 - 0.4, y0 - 0.4, x1 + 0.4, y1 + 0.4, EDGE, 0.4)
    rect(draw, x0, y0, x1, y1, rgba(lo))
    rect(draw, x0, y0, x1 - 0.45, y1 - 0.45, rgba(color))
    rect(draw, x0 + 0.35, y0 + 0.35, x1 - 0.8, y0 + (y1 - y0) * 0.42, rgba(hi))


# ---------------------------------------------------------------------------
# Châssis des niveaux 1 à 10
# ---------------------------------------------------------------------------

def palette(level):
    """Couleurs du palier : bleu nuit + orange (1-5), acier + cyan (6-9), or (10)."""
    if level == 1:
        return dict(
            body=(30, 50, 76), body_hi=(46, 72, 102), body_lo=(19, 34, 54),
            frame=(38, 60, 88), frame_hi=(62, 90, 120), frame_lo=(22, 38, 60),
            rail=(42, 66, 96), rail_hi=(66, 96, 128), rail_lo=(23, 40, 62),
            corner=(46, 72, 102), corner_hi=(76, 106, 138), corner_lo=(26, 44, 68),
            face=(37, 60, 88), bolt=(118, 148, 176), bolt_hi=(168, 196, 220),
            accent=None, glow=0, glow_r=1.2, trim=0.0, rail_kind="vents")
    if level == 2:
        return dict(
            body=(31, 52, 79), body_hi=(48, 75, 106), body_lo=(19, 35, 56),
            frame=(42, 66, 96), frame_hi=(68, 98, 130), frame_lo=(25, 43, 66),
            rail=(47, 73, 104), rail_hi=(74, 104, 138), rail_lo=(26, 45, 68),
            corner=(54, 84, 116), corner_hi=(88, 120, 152), corner_lo=(30, 51, 78),
            face=(43, 70, 100), bolt=(138, 168, 194), bolt_hi=(188, 214, 234),
            accent=ORANGE, glow=95, glow_r=1.2, trim=0.0, rail_kind="lamp")
    if level == 3:
        return dict(
            body=(32, 54, 82), body_hi=(50, 78, 110), body_lo=(20, 37, 59),
            frame=(47, 74, 106), frame_hi=(76, 108, 142), frame_lo=(28, 48, 74),
            rail=(55, 84, 118), rail_hi=(86, 118, 152), rail_lo=(30, 52, 78),
            corner=(64, 96, 130), corner_hi=(104, 138, 170), corner_lo=(36, 60, 90),
            face=(51, 80, 112), bolt=(154, 184, 208), bolt_hi=(204, 226, 244),
            accent=ORANGE, glow=115, glow_r=1.3, trim=0.0, rail_kind="lamp2")
    if level == 4:
        return dict(
            body=(33, 56, 85), body_hi=(52, 81, 114), body_lo=(21, 38, 61),
            frame=(52, 82, 116), frame_hi=(84, 116, 150), frame_lo=(32, 53, 80),
            rail=(62, 94, 128), rail_hi=(96, 128, 162), rail_lo=(34, 57, 86),
            corner=(74, 108, 142), corner_hi=(118, 152, 186), corner_lo=(43, 70, 102),
            face=(58, 89, 122), bolt=(170, 198, 220), bolt_hi=(218, 236, 248),
            accent=ORANGE, glow=130, glow_r=1.35, trim=0.0, rail_kind="lamp3")
    if level == 5:
        return dict(
            body=(34, 57, 87), body_hi=(54, 83, 117), body_lo=(22, 39, 63),
            frame=(57, 89, 124), frame_hi=(92, 124, 158), frame_lo=(35, 58, 87),
            rail=(70, 102, 138), rail_hi=(106, 138, 172), rail_lo=(38, 62, 93),
            corner=(84, 119, 154), corner_hi=(130, 164, 196), corner_lo=(50, 79, 112),
            face=(66, 98, 132), bolt=(192, 214, 234), bolt_hi=(234, 244, 252),
            accent=ORANGE, glow=140, glow_r=1.4, trim=1.0, rail_kind="lamp3")
    if level == 6:
        return dict(
            body=(30, 52, 78), body_hi=(48, 76, 106), body_lo=(19, 35, 56),
            frame=(66, 96, 124), frame_hi=(104, 138, 168), frame_lo=(38, 60, 84),
            rail=(78, 108, 138), rail_hi=(116, 148, 178), rail_lo=(42, 66, 92),
            corner=(100, 132, 160), corner_hi=(156, 188, 212), corner_lo=(56, 84, 110),
            face=(80, 111, 139), bolt=(200, 218, 236), bolt_hi=(238, 246, 254),
            accent=CYAN, glow=115, glow_r=1.3, trim=0.9, rail_kind="lamp2")
    if level == 7:
        return dict(
            body=(31, 53, 79), body_hi=(49, 77, 108), body_lo=(20, 36, 58),
            frame=(76, 107, 138), frame_hi=(116, 150, 182), frame_lo=(45, 69, 94),
            rail=(90, 121, 151), rail_hi=(130, 162, 192), rail_lo=(49, 74, 101),
            corner=(114, 146, 176), corner_hi=(174, 204, 228), corner_lo=(66, 95, 122),
            face=(93, 125, 155), bolt=(200, 218, 236), bolt_hi=(238, 246, 254),
            accent=CYAN, glow=130, glow_r=1.35, trim=1.1, rail_kind="lamp3")
    if level == 8:
        return dict(
            body=(32, 54, 81), body_hi=(50, 79, 110), body_lo=(20, 37, 59),
            frame=(86, 118, 150), frame_hi=(128, 162, 194), frame_lo=(51, 77, 103),
            rail=(100, 132, 163), rail_hi=(142, 174, 204), rail_lo=(55, 82, 109),
            corner=(128, 160, 188), corner_hi=(194, 222, 242), corner_lo=(76, 106, 134),
            face=(104, 136, 166), bolt=(208, 226, 242), bolt_hi=(244, 250, 255),
            accent=CYAN, glow=140, glow_r=1.4, trim=1.2, rail_kind="tripips")
    if level == 9:
        return dict(
            body=(33, 55, 83), body_hi=(52, 81, 113), body_lo=(21, 38, 61),
            frame=(96, 129, 162), frame_hi=(140, 174, 206), frame_lo=(58, 85, 112),
            rail=(110, 143, 174), rail_hi=(154, 186, 216), rail_lo=(62, 90, 117),
            corner=(142, 174, 202), corner_hi=(214, 234, 250), corner_lo=(86, 117, 145),
            face=(116, 148, 178), bolt=(214, 230, 246), bolt_hi=(248, 252, 255),
            accent=CYAN, glow=155, glow_r=1.45, trim=1.3, rail_kind="tripips")
    # Niveau 10 : sombre premium, armure or, cœur cyan.
    return dict(
        body=(17, 30, 50), body_hi=(32, 52, 78), body_lo=(9, 18, 32),
        frame=(58, 88, 118), frame_hi=(102, 136, 168), frame_lo=(30, 50, 73),
        rail=(52, 78, 106), rail_hi=(90, 120, 150), rail_lo=(28, 46, 68),
        corner=GOLD, corner_hi=GOLD_HI, corner_lo=GOLD_LO,
        face=(166, 120, 36), bolt=GOLD_HI, bolt_hi=(255, 246, 214),
        accent=CYAN, glow=160, glow_r=1.45, trim=1.3, rail_kind="lamp3")


def draw_chassis(level):
    pal = palette(level)
    accent = pal["accent"]
    hi = tuple(min(255, c + 78) for c in accent) if accent else None
    lo = tuple(max(0, int(c * 0.42)) for c in accent) if accent else None
    img = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    glow_shapes = []

    # 1. Plaque pleine, coins vifs : bordure sombre puis corps biseauté.
    rect(d, 0, 0, W, H, EDGE)
    rect(d, 0.8, 0.8, W - 0.8, H - 0.8, rgba(pal["body"]))
    rect(d, 1.15, 1.15, W - 1.15, H - 1.15, rgba(pal["body"]))
    rect(d, 1.15, 1.15, W - 1.15, 2.0, rgba(pal["body_hi"]))
    rect(d, 1.15, 1.15, 2.0, H - 1.15, rgba(pal["body_hi"]))
    rect(d, 1.15, H - 2.0, W - 1.15, H - 1.15, rgba(pal["body_lo"]))
    rect(d, W - 2.0, 1.15, W - 1.15, H - 1.15, rgba(pal["body_lo"]))

    # 2. Cadre carré autour de la fenêtre centrale (recess).
    outline(d, 6.0, 5.0, 46.0, 45.0, EDGE, 0.5)
    rect(d, 6.5, 5.5, 45.5, 44.5, rgba(pal["frame"]))
    rect(d, 6.5, 5.5, 45.5, 6.25, rgba(pal["frame_hi"]))
    rect(d, 6.5, 5.5, 7.25, 44.5, rgba(pal["frame_hi"]))
    rect(d, 6.5, 43.75, 45.5, 44.5, rgba(pal["frame_lo"]))
    rect(d, 44.75, 5.5, 45.5, 44.5, rgba(pal["frame_lo"]))
    # Gorge sombre puis fenêtre centrale carrée.
    outline(d, 8.9, 7.9, 43.1, 42.1, EDGE, 0.45)
    rect(d, 9.4, 8.4, 42.6, 41.6, rgba(pal["frame_lo"]))
    rect(d, 9.9, 8.9, 42.1, 41.1, RECESS)
    rect(d, 9.9, 8.9, 42.1, 9.55, (3, 8, 15, 255))
    rect(d, 9.9, 8.9, 10.55, 41.1, (3, 8, 15, 255))
    rect(d, 13.2, 12.2, 38.8, 37.8, RECESS_INNER)
    outline(d, 13.2, 12.2, 38.8, 37.8, (8, 17, 30, 255), 0.4)

    # 3. Rails latéraux carrés (évents ou voyants selon le palier).
    for side in (0, 1):
        x0, x1 = (3.3, 6.1) if side == 0 else (W - 6.1, W - 3.3)
        outline(d, x0 - 0.4, 14.2, x1 + 0.4, 35.8, EDGE, 0.4)
        rect(d, x0, 14.6, x1, 35.4, rgba(pal["rail"]))
        rect(d, x0, 14.6, x1, 15.25, rgba(pal["rail_hi"]))
        rect(d, x0, 14.6, x0 + 0.6, 35.4, rgba(pal["rail_hi"]))
        rect(d, x0, 34.75, x1, 35.4, rgba(pal["rail_lo"]))
        rect(d, x1 - 0.6, 14.6, x1, 35.4, rgba(pal["rail_lo"]))
        cx = (x0 + x1) * 0.5
        kind = pal["rail_kind"]
        if kind == "vents":
            for y in (17.2, 22.4, 27.6, 32.8):
                _vent(d, x0, y, x1, y + 2.4)
        elif kind in ("lamp", "lamp2", "lamp3"):
            top, bottom, width = {
                "lamp": (21.8, 28.2, 1.0),
                "lamp2": (19.6, 30.4, 1.1),
                "lamp3": (17.8, 32.2, 1.3),
            }[kind]
            if kind == "lamp3" and level >= 8:
                for top_p, bottom_p in ((17.9, 20.6), (23.4, 26.6), (29.4, 32.1)):
                    lamp(d, cx - width / 2, top_p, cx + width / 2, bottom_p,
                         accent, hi, lo)
                    glow_shapes.append((cx - width / 2, top_p,
                                        cx + width / 2, bottom_p, accent))
            else:
                _vent(d, x0, 16.0, x1, 17.6)
                _vent(d, x0, 32.4, x1, 34.0)
                lamp(d, cx - width / 2, top, cx + width / 2, bottom, accent, hi, lo)
                glow_shapes.append((cx - width / 2, top, cx + width / 2, bottom,
                                    accent))
        elif kind == "tripips":
            for top, bottom in ((16.1, 19.3), (23.35, 26.65), (30.7, 33.9)):
                lamp(d, cx - 0.65, top, cx + 0.65, bottom, accent, hi, lo)
                glow_shapes.append((cx - 0.65, top, cx + 0.65, bottom, accent))

    # 4. Plaques haut et bas (centre), carrées.
    _mid_plate(d, level, pal, accent, hi, lo, glow_shapes)

    # 5. Blocs de coin carrés, boulons carrés, liserés en L extérieurs.
    trim = pal["trim"]
    for left_side, top_side in ((True, True), (False, True), (True, False),
                                (False, False)):
        cx0 = 2.25 if left_side else W - 11.25
        cy0 = 2.25 if top_side else H - 11.25
        _corner_block(d, level, pal, cx0, cy0, left_side, top_side, accent,
                      hi, lo, trim, glow_shapes)

    # 6. Liseré or fin sur la bordure, niveau 10 seulement.
    if level == 10:
        outline(d, 1.55, 1.55, W - 1.55, H - 1.55, rgba(GOLD_LO), 0.45)
        outline(d, 1.55, 1.55, W - 1.55, H - 1.55, rgba(GOLD_SOFT), 0.18)

    img = add_glow(img, glow_shapes, pal["glow_r"], pal["glow"])
    img = linear_gradient(img)
    return img


def _vent(draw, x0, y0, x1, y1):
    outline(draw, x0 + 0.35, y0, x1 - 0.35, y1, EDGE, 0.35)
    rect(draw, x0 + 0.65, y0 + 0.3, x1 - 0.65, y1 - 0.25, (5, 11, 20, 255))


def _mid_plate(d, level, pal, accent, hi, lo, glow_shapes):
    for top in (True, False):
        y0, y1 = (2.35, 5.75) if top else (H - 5.75, H - 2.35)
        x0, x1 = 19.4, W - 19.4
        outline(d, x0 - 0.4, y0 - 0.4, x1 + 0.4, y1 + 0.4, EDGE, 0.4)
        rect(d, x0, y0, x1, y1, rgba(pal["rail"]))
        rect(d, x0, y0, x1, y0 + 0.6, rgba(pal["rail_hi"]))
        rect(d, x0, y0, x0 + 0.6, y1, rgba(pal["rail_hi"]))
        rect(d, x0, y1 - 0.6, x1, y1, rgba(pal["rail_lo"]))
        rect(d, x1 - 0.6, y0, x1, y1, rgba(pal["rail_lo"]))
        cx = W * 0.5
        cy = (y0 + y1) * 0.5
        if accent is None:
            outline(d, cx - 2.6, cy - 0.8, cx + 2.6, cy + 0.8, EDGE, 0.25)
            rect(d, cx - 2.3, cy - 0.5, cx + 2.3, cy + 0.5, (70, 98, 128, 255))
            continue
        half = 3.9 if level >= 7 else 3.2
        glint = 0.65 if level >= 8 else 0.55
        if level >= 8:
            # Deux plots carrés de part et d'autre de la barre.
            for sx in (cx - half - 2.4, cx + half + 0.6):
                outline(d, sx - 0.35, cy - 1.1, sx + 1.8, cy + 1.1, EDGE, 0.3)
                rect(d, sx, cy - 0.75, sx + 1.45, cy + 0.75, rgba(pal["frame_hi"]))
        outline(d, cx - half - 0.35, cy - glint - 0.35, cx + half + 0.35,
                cy + glint + 0.35, EDGE, 0.35)
        rect(d, cx - half, cy - glint, cx + half, cy + glint, rgba(accent))
        rect(d, cx - half + 0.3, cy - glint + 0.2, cx + half - 0.3,
             cy - glint * 0.25, rgba(hi))
        rect(d, cx - half, cy + glint - 0.25, cx + half, cy + glint, rgba(lo))
        if level == 10:
            # Barre or qui encadre le cœur cyan du niveau 10.
            outline(d, cx - half - 1.0, cy - 1.75, cx + half + 1.0, cy + 1.75,
                    EDGE, 0.35)
            rect(d, cx - half - 0.65, cy - 1.4, cx + half + 0.65, cy + 1.4,
                 rgba(GOLD))
            rect(d, cx - half - 0.65, cy - 1.4, cx + half + 0.65, cy - 0.95,
                 rgba(GOLD_HI))
            rect(d, cx - half - 0.65, cy + 0.95, cx + half + 0.65, cy + 1.4,
                 rgba(GOLD_LO))
            outline(d, cx - half - 0.1, cy - 0.95, cx + half + 0.1, cy + 0.95,
                    EDGE, 0.3)
            rect(d, cx - half + 0.2, cy - 0.65, cx + half - 0.2, cy + 0.65,
                 rgba(accent))
            rect(d, cx - half + 0.5, cy - 0.5, cx + half - 0.5, cy - 0.2,
                 rgba(CYAN_HI))
        glow_shapes.append((cx - half, cy - glint, cx + half, cy + glint, accent))


def _corner_block(d, level, pal, x0, y0, left_side, top_side, accent, hi, lo,
                  trim, glow_shapes):
    """Bloc de coin carré : boulon carré, voyant et liseré en L extérieurs."""
    size = 9.0
    x1, y1 = x0 + size, y0 + size
    outline(d, x0 - 0.4, y0 - 0.4, x1 + 0.4, y1 + 0.4, EDGE, 0.5)
    rect(d, x0, y0, x1, y1, rgba(pal["corner"]))
    bevel(d, x0, y0, x1, y1, pal["corner_hi"], pal["corner_lo"], 0.7)
    # Face intérieure carrée, plus mate.
    outline(d, x0 + 1.5, y0 + 1.5, x1 - 1.5, y1 - 1.5, rgba(pal["corner_lo"]), 0.5)
    rect(d, x0 + 2.0, y0 + 2.0, x1 - 2.0, y1 - 2.0, rgba(pal["face"]))
    rect(d, x0 + 2.0, y0 + 2.0, x1 - 2.0, y0 + 2.45, rgba(pal["corner_hi"]))
    # Boulon carré central.
    bx0, by0 = x0 + 3.35, y0 + 3.35
    bx1, by1 = x1 - 3.35, y1 - 3.35
    outline(d, bx0 - 0.35, by0 - 0.35, bx1 + 0.35, by1 + 0.35, EDGE, 0.35)
    rect(d, bx0, by0, bx1, by1, rgba(pal["bolt"]))
    rect(d, bx0, by0, bx1, by0 + 0.55, rgba(pal["bolt_hi"]))
    rect(d, bx0, by0, bx0 + 0.55, by1, rgba(pal["bolt_hi"]))
    bolt_lo = rgba(tuple(int(c * 0.62) for c in pal["bolt"]))
    rect(d, bx0, by1 - 0.55, bx1, by1, bolt_lo)
    rect(d, bx1 - 0.55, by0, bx1, by1, bolt_lo)
    ix0, iy0 = (bx0 + bx1) * 0.5 - 0.6, (by0 + by1) * 0.5 - 0.6
    if level == 10:
        # Cœur cyan du boulon doré.
        rect(d, ix0 + 0.15, iy0 + 0.15, ix0 + 1.05, iy0 + 1.05, rgba(CYAN))
        rect(d, ix0 + 0.3, iy0 + 0.3, ix0 + 0.7, iy0 + 0.7, rgba(CYAN_HI))
        glow_shapes.append((ix0 + 0.15, iy0 + 0.15, ix0 + 1.05, iy0 + 1.05, CYAN))
    else:
        rect(d, ix0, iy0, ix0 + 1.2, iy0 + 1.2, rgba(pal["corner_lo"]))
    # Voyant carré du palier, sur le coin intérieur du bloc (vers le centre).
    if accent is not None:
        side = 2.15 if level >= 8 else 1.9
        lx = (x1 - side - 0.25) if left_side else (x0 + 0.25)
        ly = (y1 - side - 0.25) if top_side else (y0 + 0.25)
        lamp(d, lx, ly, lx + side, ly + side, accent, hi, lo)
        glow_shapes.append((lx, ly, lx + side, ly + side, accent))
    # Liseré en L sur les deux bords extérieurs du bloc (niveaux 5 et plus).
    if trim > 0.0 and accent is not None:
        if level == 10:
            color, bright, dark = GOLD, GOLD_HI, GOLD_LO
        else:
            color, bright, dark = accent, hi, lo
        ox0, ox1 = x0 + 0.7, x1 - 0.7
        oy0, oy1 = y0 + 0.7, y1 - 0.7
        line = 0.3
        outline(d, ox0 - 0.3, oy0 - 0.3, ox1 + 0.3, oy1 + 0.3, EDGE, line)
        hy0, hy1 = (oy0, oy0 + trim) if top_side else (oy1 - trim, oy1)
        vx0, vx1 = (ox0, ox0 + trim) if left_side else (ox1 - trim, ox1)
        rect(d, ox0, hy0, ox1, hy1, rgba(color))
        rect(d, vx0, oy0, vx1, oy1, rgba(color))
        # Reflet clair sur l'arête extérieure, ombre sur l'arête intérieure.
        if top_side:
            rect(d, ox0, hy0, ox1, hy0 + trim * 0.4, rgba(bright))
            rect(d, ox0, hy1 - 0.28, ox1, hy1, rgba(dark))
        else:
            rect(d, ox0, hy1 - trim * 0.4, ox1, hy1, rgba(bright))
            rect(d, ox0, hy0, ox1, hy0 + 0.28, rgba(dark))
        if left_side:
            rect(d, vx0, oy0, vx0 + trim * 0.4, oy1, rgba(bright))
            rect(d, vx1 - 0.28, oy0, vx1, oy1, rgba(dark))
        else:
            rect(d, vx1 - trim * 0.4, oy0, vx1, oy1, rgba(bright))
            rect(d, vx0, oy0, vx0 + 0.28, oy1, rgba(dark))
        glow_shapes.append((ox0, hy0, ox1, hy1, color))
        glow_shapes.append((vx0, oy0, vx1, oy1, color))
        if level >= 9:
            # Filet clair le long du liseré (acier clair au 9, or clair au 10).
            fx0 = ox0 + trim + 0.3 if left_side else ox0 + 0.3
            fx1 = ox1 - 0.3 if left_side else ox1 - trim - 0.3
            fy0 = oy0 + trim + 0.3 if top_side else oy0 + 0.3
            fy1 = oy1 - 0.3 if top_side else oy1 - trim - 0.3
            if fx1 > fx0:
                rect(d, fx0, (fy0 if top_side else fy1 - line),
                     fx1, (fy0 + line if top_side else fy1), rgba(bright))
            if fy1 > fy0:
                rect(d, (fx0 if left_side else fx1 - line), fy0,
                     (fx0 + line if left_side else fx1), fy1, rgba(bright))


# ---------------------------------------------------------------------------
# Coque alien (1024 x 1024)
# ---------------------------------------------------------------------------

def draw_alien():
    sw = 52
    size = sw * S
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    glow_shapes = []

    carapace = (62, 30, 52)
    carapace_hi = (112, 58, 84)
    carapace_lo = (30, 13, 27)
    plate = (84, 42, 68)
    plate_hi = (140, 78, 104)
    plate_lo = (40, 18, 34)
    bone = (216, 204, 180)
    bone_hi = (244, 236, 214)
    bone_lo = (142, 128, 102)
    crimson = (230, 58, 74)
    crimson_hi = (255, 152, 132)
    crimson_lo = (128, 20, 34)
    # Tons opaques des filets clairs, fondus dans la couleur du support.
    bone_soft = (176, 156, 140)
    crimson_band = (92, 16, 29)
    crimson_deep = (112, 18, 31)

    # 1. Plaque pleine carrée.
    rect(d, 0, 0, sw, sw, (8, 5, 13, 255))
    rect(d, 0.8, 0.8, sw - 0.8, sw - 0.8, rgba(carapace))
    rect(d, 1.2, 1.2, sw - 1.2, sw - 1.2, rgba(carapace))
    rect(d, 1.2, 1.2, sw - 1.2, 2.1, rgba(carapace_hi))
    rect(d, 1.2, 1.2, 2.1, sw - 1.2, rgba(carapace_hi))
    rect(d, 1.2, sw - 2.1, sw - 1.2, sw - 1.2, rgba(carapace_lo))
    rect(d, sw - 2.1, 1.2, sw - 1.2, sw - 1.2, rgba(carapace_lo))

    # 2. Cadre-carapace segmenté autour de la gueule.
    outline(d, 7.6, 7.6, 44.4, 44.4, (8, 5, 13, 255), 0.6)
    rect(d, 8.1, 8.1, 43.9, 43.9, rgba(plate))
    bevel(d, 8.1, 8.1, 43.9, 43.9, plate_hi, plate_lo, 0.75)
    # Écussons carrés sur les quatre côtés du cadre.
    for cx0, cy0 in ((16.2, 8.6), (29.8, 8.6), (16.2, 40.0), (29.8, 40.0)):
        outline(d, cx0 - 0.4, cy0 - 0.4, cx0 + 6.0, cy0 + 3.4, (8, 5, 13, 255), 0.4)
        rect(d, cx0, cy0, cx0 + 5.6, cy0 + 3.0, rgba(plate_hi if cy0 < 20 else plate))
        rect(d, cx0, cy0, cx0 + 5.6, cy0 + 0.7, rgba(bone_soft))
        rect(d, cx0 + 1.4, cy0 + 1.1, cx0 + 2.2, cy0 + 2.1, rgba(carapace_lo))
        rect(d, cx0 + 3.4, cy0 + 1.1, cx0 + 4.2, cy0 + 2.1, rgba(carapace_lo))
    for cy0 in (16.4, 30.0):
        for cx0 in (8.6, 40.0):
            outline(d, cx0 - 0.4, cy0 - 0.4, cx0 + 3.4, cy0 + 5.6, (8, 5, 13, 255), 0.4)
            rect(d, cx0, cy0, cx0 + 3.0, cy0 + 5.2, rgba(plate if cx0 < 20 else plate_hi))
            rect(d, cx0, cy0, cx0 + 0.7, cy0 + 5.2, rgba(bone_soft))
            rect(d, cx0 + 1.1, cy0 + 1.4, cx0 + 2.1, cy0 + 2.2, rgba(carapace_lo))
            rect(d, cx0 + 1.1, cy0 + 3.4, cx0 + 2.1, cy0 + 4.2, rgba(carapace_lo))

    # 3. Gueule centrale sombre à bordure incandescente carrée.
    outline(d, 11.4, 11.4, 40.6, 40.6, (8, 5, 13, 255), 0.5)
    rect(d, 11.9, 11.9, 40.1, 40.1, (22, 8, 18, 255))
    rect(d, 12.6, 12.6, 39.4, 39.4, (12, 6, 15, 255))
    outline(d, 12.6, 12.6, 39.4, 39.4, rgba(crimson_deep), 0.55)
    rect(d, 12.6, 12.6, 39.4, 13.15, rgba(crimson_band))
    rect(d, 12.6, 12.6, 13.15, 39.4, rgba(crimson_band))
    outline(d, 16.4, 16.4, 35.6, 35.6, (7, 4, 10, 255), 0.45)
    rect(d, 16.9, 16.9, 35.1, 35.1, (9, 5, 12, 255))
    # Membranes croustillantes : plots carrés rouges aux coins de la gueule.
    for mx, my in ((14.4, 14.4), (35.0, 14.4), (14.4, 35.0), (35.0, 35.0)):
        rect(d, mx, my, mx + 2.6, my + 2.6, rgba(crimson_lo))
        rect(d, mx + 0.4, my + 0.4, mx + 2.2, my + 2.2, rgba(crimson))
        rect(d, mx + 0.7, my + 0.7, mx + 1.4, my + 1.4, rgba(crimson_hi))
        glow_shapes.append((mx + 0.4, my + 0.4, mx + 2.2, my + 2.2, crimson))

    # 4. Blocs-crocs osseux carrés sur les quatre coins.
    for sx in (0, 1):
        for sy in (0, 1):
            x0 = 1.9 if sx == 0 else sw - 1.9 - 11.2
            y0 = 1.9 if sy == 0 else sw - 1.9 - 11.2
            x1, y1 = x0 + 11.2, y0 + 11.2
            outline(d, x0 - 0.45, y0 - 0.45, x1 + 0.45, y1 + 0.45, (8, 5, 13, 255), 0.55)
            rect(d, x0, y0, x1, y1, rgba(bone))
            bevel(d, x0, y0, x1, y1, bone_hi, bone_lo, 0.8)
            outline(d, x0 + 1.9, y0 + 1.9, x1 - 1.9, y1 - 1.9, rgba(bone_lo), 0.55)
            rect(d, x0 + 2.4, y0 + 2.4, x1 - 2.4, y1 - 2.4, rgba(carapace_lo))
            rect(d, x0 + 2.9, y0 + 2.9, x1 - 2.9, y1 - 2.9, rgba(carapace))
            rect(d, x0 + 2.9, y0 + 2.9, x1 - 2.9, y0 + 3.4, rgba(plate_hi))
            # Pointe dorsale de coin : petit carré osseux sur l'angle extérieur.
            cxx = x0 + 0.25 if sx == 0 else x1 - 2.25
            cyy = y0 + 0.25 if sy == 0 else y1 - 2.25
            rect(d, cxx, cyy, cxx + 2.0, cyy + 2.0, rgba(bone_hi))
            rect(d, cxx + 0.55, cyy + 0.55, cxx + 1.45, cyy + 1.45, rgba(crimson_lo))

    # 5. Crocs carrés le long des bords (deux par côté).
    for off in (19.4, 28.6):
        for top in (True, False):
            y0, y1 = (4.4, 8.6) if top else (sw - 8.6, sw - 4.4)
            outline(d, off - 0.4, y0 - 0.4, off + 4.0, y1 + 0.4, (8, 5, 13, 255), 0.4)
            rect(d, off, y0, off + 3.6, y1, rgba(bone))
            rect(d, off, y0, off + 3.6, y0 + 0.7, rgba(bone_hi if top else bone_lo))
            ty0 = (y1 - 1.8) if top else (y0 + 0.35)
            rect(d, off + 0.9, ty0, off + 2.7, ty0 + 1.45, rgba(crimson_lo))
        for left in (True, False):
            x0, x1 = (4.4, 8.6) if left else (sw - 8.6, sw - 4.4)
            outline(d, x0 - 0.4, off - 0.4, x1 + 0.4, off + 4.0, (8, 5, 13, 255), 0.4)
            rect(d, x0, off, x1, off + 3.6, rgba(bone))
            rect(d, x0, off, x0 + 0.7, off + 3.6, rgba(bone_hi if left else bone_lo))
            tx0 = (x1 - 1.8) if left else (x0 + 0.35)
            rect(d, tx0, off + 0.9, tx0 + 1.45, off + 2.7, rgba(crimson_lo))

    # 6. Yeux rouges carrés : deux en haut, deux en bas.
    for ex in (21.2, 27.4):
        for top in (True, False):
            ey = 11.0 if top else sw - 15.2
            outline(d, ex - 0.6, ey - 0.6, ex + 3.4 + 0.6, ey + 4.2 + 0.6,
                    (8, 5, 13, 255), 0.6)
            rect(d, ex, ey, ex + 3.4, ey + 4.2, rgba(crimson_lo))
            rect(d, ex + 0.45, ey + 0.45, ex + 2.95, ey + 3.75, rgba(crimson))
            rect(d, ex + 0.85, ey + 0.85, ex + 2.55, ey + 2.4, rgba(crimson_hi))
            rect(d, ex + 1.25, ey + 1.25, ex + 2.15, ey + 3.4, (255, 236, 222, 255))
            glow_shapes.append((ex + 0.45, ey + 0.45, ex + 2.95, ey + 3.75, crimson))

    # 7. Épines dorsales latérales (plots rouges) entre les crocs.
    for cy in (23.6, 27.1):
        for left in (True, False):
            mx = 8.9 if left else sw - 11.1
            outline(d, mx - 0.35, cy - 0.35, mx + 2.2 + 0.35, cy + 1.6 + 0.35,
                    (8, 5, 13, 255), 0.35)
            rect(d, mx, cy, mx + 2.2, cy + 1.6, rgba(crimson))
            rect(d, mx + 0.3, cy + 0.3, mx + 1.2, cy + 0.8, rgba(crimson_hi))
            glow_shapes.append((mx, cy, mx + 2.2, cy + 1.6, crimson))

    img = add_glow(img, glow_shapes, 1.2, 120)
    img = linear_gradient(img, 1.06, 0.92)
    return img.resize((ALIEN_SIZE, ALIEN_SIZE), Image.LANCZOS)


# ---------------------------------------------------------------------------
# Mesures et sortie
# ---------------------------------------------------------------------------

def metrics(img, footprint=(W, H)):
    """Luminance moyenne (0-255) et part des pixels colorés après réduction."""
    small = img.convert("RGBA").resize(footprint, Image.LANCZOS)
    arr = np.asarray(small).astype(np.float32)
    alpha = arr[..., 3]
    opaque = alpha > 128
    luma = 0.2126 * arr[..., 0] + 0.7152 * arr[..., 1] + 0.0722 * arr[..., 2]
    ring = opaque.copy()
    h, w = opaque.shape
    fx, fy = w / 52.0, h / 50.0
    ring[int(12 * fy):int(38 * fy), int(13 * fx):int(39 * fx)] = False
    spread = arr[..., :3].max(axis=-1) - arr[..., :3].min(axis=-1)
    return {
        "meanLuma": round(float(luma[opaque].mean()), 1),
        "ringLuma": round(float(luma[ring].mean()), 1),
        "accentShare": round(float(((spread > 70) & opaque).mean()) * 100.0, 1),
        "cornersOpaque": bool(all(alpha[y, x] > 250 for y, x in
                                  ((0, 0), (0, w - 1), (h - 1, 0), (h - 1, w - 1)))),
        "fullyOpaque": bool((alpha >= 255).all()),
    }


def build_all(preview_dir=None):
    SPRITES.mkdir(parents=True, exist_ok=True)
    report = {}
    images = {}
    for level in range(1, 11):
        img = draw_chassis(level)
        name = "base" if level == 1 else f"baseniveau{level}"
        img.save(SPRITES / f"{name}.png", optimize=True)
        report[name] = {"size": list(img.size), **metrics(img)}
        if not report[name]["fullyOpaque"]:
            raise SystemExit(f"{name} : pixels non opaques dans la plaque")
        images[name] = img
    alien = draw_alien()
    alien.save(SPRITES / "basealien.png", optimize=True)
    report["basealien"] = {"size": list(alien.size), **metrics(alien, (53, 53))}
    if not report["basealien"]["fullyOpaque"]:
        raise SystemExit("basealien : pixels non opaques dans la plaque")
    images["basealien"] = alien
    if preview_dir:
        make_previews(Path(preview_dir), images)
    return report


def make_previews(out_dir: Path, images: dict):
    """Planches de contrôle : vignettes, tailles 156 x 150 et 52 x 50 réelles."""
    out_dir.mkdir(parents=True, exist_ok=True)
    names = list(images.keys())
    cols = 4
    cell = 320
    rows = math.ceil(len(names) / cols)
    sheet = Image.new("RGB", (cols * cell, rows * cell), (16, 22, 34))
    for i, name in enumerate(names):
        thumb = images[name].convert("RGBA").resize((cell - 24, cell - 24), Image.LANCZOS)
        sheet.paste(thumb, ((i % cols) * cell + 12, (i // cols) * cell + 12), thumb)
    sheet.save(out_dir / "sheet_full.png")
    # Tailles réelles d'affichage : 156 x 150 (ou 159 x 159) puis 52 x 50 (x3 nearest).
    foot = Image.new("RGB", (len(names) * 168 + 8, 350), (16, 22, 34))
    for i, name in enumerate(names):
        src = images[name].convert("RGBA")
        target = (159, 159) if name == "basealien" else (156, 150)
        small = src.resize(target, Image.LANCZOS)
        foot.paste(small, (i * 168 + 8, 8), small)
        game = Image.new("RGB", (52, 50), (20, 34, 58))
        g = small.resize((52, 50), Image.LANCZOS)
        game.paste(g, (0, 0), g)
        foot.paste(game.resize((156, 150), Image.NEAREST), (i * 168 + 8, 176))
    foot.save(out_dir / "sheet_display.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--preview", default="", help="Dossier des planches de contrôle")
    args = parser.parse_args()
    report = build_all(args.preview or None)
    print(json.dumps(report, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
