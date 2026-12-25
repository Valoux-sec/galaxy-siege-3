#!/usr/bin/env python3
"""Tourelles RIFFLE HD originales pour les niveaux 6 à 20.

Le Riffle fourni (riffle1..5.png) est un boîtier cramoisi à panneau magenta et
double canon acier. Ce kit prolonge exactement ce langage graphique :

- niveaux 6 à 10 (Mk II)  : énergie cyan, longerons et bobines de refroidissement ;
- niveaux 11 à 15 (Mk III) : blindages or/ambre, viseur dorsal, canons allongés ;
- niveaux 16 à 20 (Mk IV) : énergie violette, blindage lourd et bouches à feu
  incandescentes.

Chaque niveau est unique (géométrie, longueur des canons, blindages, bobines,
jauges) tout en restant une silhouette unique tournée vers la droite.

Gabarit commun aux tourelles HD (calculé par HangarAssets._hd_turret_metrics) :
largeur visible 60 px, bouche à 46 px, arrière à -14 px, hauteur visible
26,7 px (bbox 1024 x 456, ratio 0,445). Le moteur ramène la largeur de la bbox
à 60 px et déduit le pivot : aucun pivot explicite n'est nécessaire.

Usage :
    python tools/build_riffle_kit.py
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(Path(__file__).resolve().parent))

from build_original_sprites import OUTLINE, TurretCanvas, _fit_bbox  # noqa: E402

SPRITES = ROOT / "assets" / "sprites"
SIZE = (1024, 1024)
BBOX = (0, 284, 1023, 739)  # 1024 x 456 -> ratio 0,445, hauteur visible 26,7 px
LEVELS = tuple(range(6, 21))

CRIMSON = (176, 26, 46)
CRIMSON_LIGHT = (214, 58, 86)
MAGENTA = (226, 74, 138)
DARK_PANEL = (146, 22, 40)
DARK_REAR = (86, 14, 28)
CONNECTOR = (104, 18, 34)
STEEL = (138, 143, 152)
STEEL_LIGHT = (201, 206, 214)
STEEL_DARK = (92, 97, 107)
MUZZLE = (58, 62, 70)
VENT = (40, 43, 50)
FIN = (70, 12, 24)

# Palettes de palier : (accent, accent sombre, métal de reflet, cœur lumineux).
TIERS = (
    {
        "name": "Mk II cyan",
        "start": 6,
        "accent": (72, 198, 255),
        "accent_dark": (24, 84, 150),
        "trim": (170, 194, 210),
        "core": (196, 244, 255),
    },
    {
        "name": "Mk III or",
        "start": 11,
        "accent": (255, 186, 72),
        "accent_dark": (168, 100, 22),
        "trim": (244, 206, 126),
        "core": (255, 236, 178),
    },
    {
        "name": "Mk IV violet",
        "start": 16,
        "accent": (190, 124, 255),
        "accent_dark": (96, 44, 170),
        "trim": (255, 236, 204),
        "core": (255, 244, 228),
    },
)


def _rgba(color: tuple[int, int, int], alpha: int = 255) -> tuple[int, int, int, int]:
    return (color[0], color[1], color[2], alpha)


def _mix(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return (
        int(round(a[0] + (b[0] - a[0]) * t)),
        int(round(a[1] + (b[1] - a[1]) * t)),
        int(round(a[2] + (b[2] - a[2]) * t)),
    )


def _shade(color: tuple[int, int, int], factor: float, alpha: int = 255) -> tuple[int, int, int, int]:
    return (
        int(max(0, min(255, round(color[0] * factor)))),
        int(max(0, min(255, round(color[1] * factor)))),
        int(max(0, min(255, round(color[2] * factor)))),
        alpha,
    )


def _tier_for(level: int) -> tuple[int, dict]:
    chosen = (0, TIERS[0])
    for index, tier in enumerate(TIERS):
        if level >= int(tier["start"]):
            chosen = (index, tier)
    return chosen


def draw_riffle_kit(size: tuple[int, int], bbox: tuple[int, int, int, int],
                    level: int) -> Image.Image:
    """Dessine un Riffle de niveau 6 à 20 dans le langage graphique fourni."""
    tier_index, tier = _tier_for(level)
    step = level - int(tier["start"])  # 0..4 dans le palier
    accent = _mix(tier["accent"], (255, 255, 255), 0.05 * step + 0.04 * tier_index)
    accent_dark = tier["accent_dark"]
    trim = tier["trim"]
    core = tier["core"]
    arc = _rgba(accent)
    arc_dark = _rgba(accent_dark)
    arc_core = _rgba(core)

    canvas = TurretCanvas(size)
    x0, y0, x1, y1 = bbox
    bw = float(x1 - x0 + 1)
    bh = float(y1 - y0 + 1)
    cy = y0 + bh * 0.5
    ow = bh * 0.016

    # Paramètres progressifs : le boîtier se raccourcit (canons plus longs), les
    # canons s'épaississent et s'écartent, les détails augmentent.
    housing = 0.492 - 0.005 * step - 0.004 * tier_index
    hb = bh * 0.43
    barrel_half = bh * (0.086 + 0.003 * step + 0.003 * tier_index)
    gap = bh * (0.200 + 0.006 * step + 0.003 * tier_index)
    hx1 = x0 + bw * housing

    # --- Ailettes arrière (posent la hauteur de la bbox) ---------------------
    for sign in (-1.0, 1.0):
        tip_left = 0.250 - 0.008 * step
        tip_right = 0.370 + 0.006 * step
        canvas.poly(
            [
                (x0 + bw * 0.095, cy + sign * hb * 0.92),
                (x0 + bw * 0.305, cy + sign * hb * 0.92),
                (x0 + bw * tip_right, cy + sign * bh * 0.500),
                (x0 + bw * tip_left, cy + sign * bh * 0.500),
            ],
            _rgba(FIN), OUTLINE, ow,
        )
        # Liseré énergétique sur la tranche de l'ailette.
        inset = bh * 0.022
        canvas.poly(
            [
                (x0 + bw * (tip_left + 0.012), cy + sign * (bh * 0.500 - inset)),
                (x0 + bw * (tip_right - 0.014), cy + sign * (bh * 0.500 - inset)),
                (x0 + bw * (tip_right - 0.024), cy + sign * (bh * 0.500 - inset * 2.1)),
                (x0 + bw * (tip_left + 0.022), cy + sign * (bh * 0.500 - inset * 2.1)),
            ],
            arc if tier_index >= 1 else _rgba(_mix(accent, (20, 40, 60), 0.25)),
        )
        # Canard avant (niveaux 11+) : deuxième pointe vers l'avant.
        if tier_index >= 1:
            canard_tip = 0.462 - 0.004 * tier_index
            canvas.poly(
                [
                    (x0 + bw * 0.345, cy + sign * hb * 0.88),
                    (x0 + bw * 0.420, cy + sign * hb * 0.88),
                    (x0 + bw * canard_tip, cy + sign * bh * 0.497),
                    (x0 + bw * (canard_tip - 0.060), cy + sign * bh * 0.497),
                ],
                _rgba(STEEL_DARK), OUTLINE, ow * 0.85,
            )
            canvas.poly(
                [
                    (x0 + bw * (canard_tip - 0.050), cy + sign * (bh * 0.497 - inset)),
                    (x0 + bw * (canard_tip - 0.012), cy + sign * (bh * 0.497 - inset)),
                    (x0 + bw * (canard_tip - 0.024), cy + sign * (bh * 0.497 - inset * 2.1)),
                    (x0 + bw * (canard_tip - 0.046), cy + sign * (bh * 0.497 - inset * 2.1)),
                ],
                arc if tier_index >= 2 else _rgba(trim),
            )

    # --- Caisson arrière ------------------------------------------------------
    cap_half = bh * (0.71 + 0.02 * tier_index)
    canvas.rrect((x0, cy - cap_half, x0 + bw * 0.095, cy + cap_half),
                 bh * 0.04, _rgba(DARK_REAR), OUTLINE, ow)
    if tier_index >= 1:
        # Liseré énergétique et témoins sur la tranche visible du caisson.
        canvas.rrect((x0 + bw * 0.007, cy - cap_half * 0.56, x0 + bw * 0.015, cy + cap_half * 0.56),
                     bh * 0.010, arc, _rgba(accent_dark), ow * 0.25)
        for sign in (-1.0, 1.0):
            canvas.ellipse((x0 + bw * 0.010 - bh * 0.014, cy + sign * cap_half * 0.80 - bh * 0.014,
                            x0 + bw * 0.010 + bh * 0.014, cy + sign * cap_half * 0.80 + bh * 0.014),
                           arc_core, OUTLINE, ow * 0.25)
    canvas.rrect((x0 + bw * 0.019, cy - cap_half * 0.84, x0 + bw * 0.027, cy + cap_half * 0.84),
                 bh * 0.012, (124, 24, 44, 255))

    # --- Boîtier principal ----------------------------------------------------
    canvas.rrect((x0 + bw * 0.030, cy - hb, hx1, cy + hb), bh * 0.075,
                 _rgba(CRIMSON), OUTLINE, ow)
    canvas.rrect((x0 + bw * 0.075, cy - hb * 0.82, hx1 - bw * 0.035, cy + hb * 0.82),
                 bh * 0.05, _rgba(CRIMSON_LIGHT), _shade(CRIMSON, 0.55), ow * 0.6)

    # Plaques de blindage supérieure et inférieure (paliers 2 et 3).
    if tier_index >= 1:
        plate_w = 0.020 + 0.004 * tier_index
        for sign in (-1.0, 1.0):
            canvas.rrect(
                (x0 + bw * 0.095, cy + sign * hb * 0.760 - bh * plate_w * 0.5,
                 hx1 - bw * 0.060, cy + sign * hb * 0.760 + bh * plate_w * 0.5),
                bh * 0.016, _rgba(accent_dark), _shade(CRIMSON, 0.5), ow * 0.45,
            )
            canvas.rrect(
                (x0 + bw * 0.110, cy + sign * hb * 0.760 - bh * 0.006,
                 hx1 - bw * 0.090, cy + sign * hb * 0.760 + bh * 0.006),
                bh * 0.006, _rgba(trim),
            )

    # --- Panneau magenta (signature du Riffle) --------------------------------
    panel_left = x0 + bw * (0.212 - 0.004 * tier_index)
    panel_right = hx1 - bw * 0.055
    panel_top = cy - hb * 0.74
    panel_bottom = cy + hb * 0.10
    canvas.rrect((panel_left, panel_top, panel_right, panel_bottom), bh * 0.04,
                 _rgba(MAGENTA), _shade(CRIMSON, 0.6), ow * 0.6)

    # Fenêtre énergétique dans le panneau magenta.
    window = (
        panel_left + bw * 0.028,
        cy - hb * (0.665 + 0.008 * tier_index),
        panel_right - bw * 0.026,
        cy - hb * (0.425 - 0.008 * tier_index),
    )
    canvas.glow_rrect((window[0] + bw * 0.012, window[1] + bh * 0.030,
                       window[2] - bw * 0.012, window[3] - bh * 0.030),
                      bh * 0.03, _rgba(accent, 150), blur=9.0)
    canvas.rrect(window, bh * 0.032, arc_dark, _shade(CRIMSON, 0.45), ow * 0.5)
    inner = (window[0] + bw * 0.018, window[1] + bh * 0.022,
             window[2] - bw * 0.018, window[3] - bh * 0.022)
    canvas.rrect(inner, bh * 0.024, arc, _rgba(accent_dark), ow * 0.35)
    canvas.rrect((inner[0] + bw * 0.012, inner[1] + bh * 0.018,
                  inner[2] - bw * 0.012, inner[1] + bh * 0.030),
                 bh * 0.01, arc_core)
    if tier_index >= 2:
        # Double cœur : barre de charge parallèle sous la première.
        canvas.rrect((inner[0] + bw * 0.050, inner[3] - bh * 0.030,
                      inner[2] - bw * 0.050, inner[3] - bh * 0.018),
                     bh * 0.008, arc_core)

    # Jauges de niveau (2 + palier + pas) sous la fenêtre.
    bars = 2 + tier_index + step
    bar_x = panel_left + bw * 0.030
    bar_y0 = cy - hb * 0.295
    bar_y1 = cy - hb * 0.150
    bar_step = bw * 0.0215
    for index in range(bars):
        bx = bar_x + index * bar_step
        canvas.rrect((bx, bar_y0, bx + bw * 0.012, bar_y1), bh * 0.008,
                     arc_core if index == bars - 1 else arc, arc_dark, ow * 0.25)

    # --- Panneau inférieur sombre --------------------------------------------
    lower_top = cy + hb * 0.16
    lower_bottom = cy + hb * 0.74
    canvas.rrect((panel_left, lower_top, panel_right, lower_bottom), bh * 0.04,
                 _rgba(DARK_PANEL), _shade(CRIMSON, 0.6), ow * 0.6)
    # Grille de refroidissement du panneau bas : une barre de plus par palier.
    slots = 1 + tier_index
    for index in range(slots):
        sy = lower_top + bh * 0.055 + index * (bh * (0.50 - 0.075 * slots) / max(1, slots))
        canvas.rrect((panel_left + bw * 0.028, sy, panel_right - bw * 0.028, sy + bh * 0.030),
                     bh * 0.012, _shade(CRIMSON, 0.42))

    # --- Grille d'aération gauche ---------------------------------------------
    vent_count = 3 + tier_index
    for slot in range(vent_count):
        sx = x0 + bw * (0.108 + slot * 0.0182)
        canvas.rrect((sx, cy - hb * 0.42, sx + bw * 0.0105, cy + hb * 0.42),
                     bh * 0.02, _rgba((52, 8, 16)))

    # --- Boulons ---------------------------------------------------------------
    bolts = ((0.065, -0.34), (0.065, 0.34), (housing - 0.045, -0.34), (housing - 0.045, 0.34))
    for bx, by in bolts:
        canvas.ellipse((x0 + bw * bx - bh * 0.028, cy + bh * by - bh * 0.028,
                        x0 + bw * bx + bh * 0.028, cy + bh * by + bh * 0.028),
                       _rgba(STEEL_LIGHT), OUTLINE, ow * 0.4)
    if tier_index >= 2:
        for sign in (-1.0, 1.0):
            canvas.ellipse((x0 + bw * 0.186 - bh * 0.020, cy - hb * 0.90 + sign * bh * 0.012 - bh * 0.020,
                            x0 + bw * 0.186 + bh * 0.020, cy - hb * 0.90 + sign * bh * 0.012 + bh * 0.020),
                           arc, OUTLINE, ow * 0.3)

    # Viseur / cellule d'énergie dorsal (paliers 2 et 3).
    if tier_index >= 2:
        scope_box = (x0 + bw * 0.330, cy - hb * 1.070, x0 + bw * 0.420, cy - hb * 0.720)
        canvas.rrect(scope_box, bh * 0.025, _rgba(trim), OUTLINE, ow * 0.75)
        canvas.rrect((scope_box[0] + bw * 0.014, scope_box[1] + bh * 0.026,
                      scope_box[2] - bw * 0.014, scope_box[3] - bh * 0.026),
                     bh * 0.014, _rgba(accent_dark), OUTLINE, ow * 0.35)
        canvas.rrect((scope_box[0] + bw * 0.026, scope_box[1] + bh * 0.046,
                      scope_box[2] - bw * 0.026, scope_box[3] - bh * 0.046),
                     bh * 0.008, arc_core)

    # --- Col de jonction -------------------------------------------------------
    canvas.rect((hx1 - bw * 0.006, cy - bh * 0.27, x0 + bw * 0.60, cy + bh * 0.27),
                _rgba(CONNECTOR), OUTLINE, ow)
    if tier_index >= 1:
        canvas.rect((hx1 - bw * 0.004, cy - bh * 0.27, x0 + bw * 0.598, cy - bh * 0.225),
                    arc)
        canvas.rect((hx1 - bw * 0.004, cy + bh * 0.225, x0 + bw * 0.598, cy + bh * 0.27),
                    arc_dark)

    # Nœuds d'énergie aux racines des canons.
    for sign in (-1.0, 1.0):
        ny = cy + sign * gap
        radius = bh * (0.052 + 0.003 * tier_index)
        canvas.glow_ellipse((x0 + bw * 0.575 - radius, ny - radius,
                             x0 + bw * 0.575 + radius, ny + radius),
                            _rgba(accent, 130), blur=9.0)
        canvas.ellipse((x0 + bw * 0.575 - radius, ny - radius,
                        x0 + bw * 0.575 + radius, ny + radius),
                       arc, OUTLINE, ow * 0.5)
        canvas.ellipse((x0 + bw * 0.575 - radius * 0.45, ny - radius * 0.45,
                        x0 + bw * 0.575 + radius * 0.45, ny + radius * 0.45),
                       arc_core)

    # --- Double canon ----------------------------------------------------------
    n_coils = 1 + tier_index + (1 if step >= 3 else 0)
    coil_left = x0 + bw * 0.722
    coil_right = x0 + bw * 0.842
    coil_w = bw * (0.015 + 0.0015 * tier_index)
    if n_coils > 1:
        coil_positions = [coil_left + (coil_right - coil_left) * i / (n_coils - 1)
                          for i in range(n_coils)]
    else:
        coil_positions = [(coil_left + coil_right) * 0.5]

    for sign in (-1.0, 1.0):
        yc = cy + sign * gap
        # Corps du canon.
        canvas.rrect((x0 + bw * 0.550, yc - barrel_half, x1, yc + barrel_half),
                     barrel_half * 0.42, _rgba(STEEL), OUTLINE, ow)
        # Reflet supérieur et ombre inférieure.
        canvas.rrect((x0 + bw * 0.565, yc - barrel_half * 0.72, x1 - bw * 0.030,
                      yc - barrel_half * 0.18),
                     barrel_half * 0.28, _rgba(STEEL_LIGHT))
        canvas.rrect((x0 + bw * 0.565, yc + barrel_half * 0.22, x1 - bw * 0.030,
                      yc + barrel_half * 0.68),
                     barrel_half * 0.20, _rgba(STEEL_DARK))
        # Évents de culasse.
        vent_slots = 3 + (1 if tier_index >= 1 else 0)
        for vent in range(vent_slots):
            vx = x0 + bw * (0.592 + vent * 0.0150)
            canvas.rect((vx, yc - barrel_half * 0.55, vx + bw * 0.0072,
                         yc + barrel_half * 0.55), _rgba(VENT))
        # Manchon arrière du canon.
        canvas.rrect((x0 + bw * 0.638, yc - barrel_half * 1.18, x0 + bw * 0.704,
                      yc + barrel_half * 1.18),
                     barrel_half * 0.30, _rgba(STEEL_DARK), OUTLINE, ow * 0.8)
        canvas.rrect((x0 + bw * 0.652, yc - barrel_half * 0.22, x0 + bw * 0.690,
                      yc + barrel_half * 0.22),
                     barrel_half * 0.12, arc_dark if tier_index >= 1 else _rgba(STEEL_LIGHT))
        if tier_index >= 1:
            canvas.rrect((x0 + bw * 0.658, yc - barrel_half * 0.07, x0 + bw * 0.684,
                          yc + barrel_half * 0.07),
                         barrel_half * 0.05, arc_core)
        # Bobines énergétiques sur le tube.
        for coil_x in coil_positions:
            canvas.glow_rrect((coil_x - coil_w * 0.5, yc - barrel_half * 0.82,
                               coil_x + coil_w * 0.5, yc + barrel_half * 0.82),
                              barrel_half * 0.18, _rgba(accent, 130), blur=9.0)
            canvas.rrect((coil_x - coil_w * 0.5, yc - barrel_half * 0.92,
                          coil_x + coil_w * 0.5, yc + barrel_half * 0.92),
                         barrel_half * 0.18, arc, arc_dark, ow * 0.45)
            canvas.rrect((coil_x - coil_w * 0.18, yc - barrel_half * 0.62,
                          coil_x + coil_w * 0.18, yc + barrel_half * 0.62),
                         barrel_half * 0.08, arc_core)
        # Collier de bouche.
        canvas.rrect((x1 - bw * 0.118, yc - barrel_half * 1.12, x1 - bw * 0.056,
                      yc + barrel_half * 1.12),
                     barrel_half * 0.35, _rgba(STEEL_DARK), OUTLINE, ow * 0.7)
        canvas.rrect((x1 - bw * 0.094, yc - barrel_half * 0.20, x1 - bw * 0.080,
                      yc + barrel_half * 0.20),
                     barrel_half * 0.10, arc if tier_index >= 1 else _rgba(STEEL_LIGHT))
        # Bouche : bloc sombre et âme incandescente.
        canvas.rrect((x1 - bw * 0.032, yc - barrel_half * 0.94, x1,
                      yc + barrel_half * 0.94),
                     barrel_half * 0.25, _rgba(MUZZLE), OUTLINE, ow * 0.8)
        canvas.glow_rrect((x1 - bw * 0.024, yc - barrel_half * 0.34, x1 - bw * 0.004,
                           yc + barrel_half * 0.34),
                          barrel_half * 0.10, _rgba(accent, 150), blur=9.0)
        canvas.rrect((x1 - bw * 0.022, yc - barrel_half * 0.38, x1 - bw * 0.005,
                      yc + barrel_half * 0.38),
                     barrel_half * 0.12, arc)
        canvas.rrect((x1 - bw * 0.016, yc - barrel_half * 0.18, x1 - bw * 0.007,
                      yc + barrel_half * 0.18),
                     barrel_half * 0.06, arc_core)

    return canvas.finish()


def build() -> None:
    for level in LEVELS:
        image = _fit_bbox(draw_riffle_kit(SIZE, BBOX, level), SIZE, BBOX)
        path = SPRITES / f"riffle{level}.png"
        image.save(path, optimize=True)
        print(f"tourelle {path.name} {image.size}")


if __name__ == "__main__":
    build()
