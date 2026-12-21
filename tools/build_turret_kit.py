#!/usr/bin/env python3
"""Sépare les neuf tourelles 60/61/62 en calques statiques, animables et effets.

Le kit est écrit dans `assets/sprites/turrets/` :

  <famille>/tier<N>/turret_base.png         catégorie A (statique)
  <famille>/tier<N>/turret_cannon*.png      catégorie B (railgun/tesla : canon ; scatter :
                                            un calque par canon turret_cannon_barrelN.png)
  <famille>/tier<N>/turret_energy_core*.png catégorie B (noyau lumineux)
  <famille>/tier<N>/turret_beam.png         catégorie C (railgun : canal d'énergie)
  <famille>/tier<N>/turret_muzzle_glow.png  catégorie C (railgun : lueur de bouche)
  <famille>/tier<N>/turret_*_glow_barrel*.png catégorie C (scatter : lueurs des évents)
  <famille>/tier<N>/turret_energy_orb.png   catégorie C (tesla : boule d'énergie)
  <famille>/tier<N>/turret_lightning.png    catégorie C (tesla : éclairs)
  <famille>/effects/turret_muzzle_flash.png, turret_projectile.png,
                    turret_charge.png       catégorie C (effets partagés par palier)
  effects/turret_explosion.png              catégorie C (explosion commune)
  manifest.json                             calques, catégories, pivots, z, géométrie,
                                            progression (min_level, scale_from)

Progression visuelle : chaque calque porte `min_level` (niveau minimal où il
apparaît) et, pour les énergies, `scale_from` (échelle au niveau 1, interpolée
linéairement jusqu'à 1,0 au niveau 20, art source exact). Les paliers de coque
restent 1-7, 8-14 et 15-20, mais les pièces secondaires et les canons
supplémentaires n'arrivent qu'à leur niveau : jamais quatre canons avant 19.

Chaque calque garde le canevas exact du PNG source (512 px de large) : les
calques se superposent à la même origine (0, 0) et leur assemblage dans l'ordre
`z` croissant redonne exactement le PNG source, pixel pour pixel. Les pixels
d'un calque masqués par un calque supérieur sont remplis (coque sombre,
matériau voisin) pour que chaque calque reste lisible seul.

Les rendus bruts Gemini des effets (`fx_*.png`, 1024×1024 ou 1392×752, fond
vert chroma) sont archivés dans `docs/art-sources/turrets-fx/` (dossier par
défaut de `--raw-effects`) : le kit se reconstruit donc entièrement depuis un
dépôt propre. Si un rendu brut manque dans le dossier fourni, l'effet déjà
présent dans la sortie est conservé ; une sortie neuve incomplète est refusée
par le préflight avant toute écriture.

Usage :
  python tools/build_turret_kit.py
  python tools/build_turret_kit.py [--raw-effects <dossier>] [--out <dossier>]
  python tools/build_turret_kit.py --preview <dossier> --sheet <png>
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "assets" / "sprites"
DEFAULT_OUT = SRC_DIR / "turrets"
RAW_FX_DIR = ROOT / "docs" / "art-sources" / "turrets-fx"
GAME_VISIBLE_WIDTH = 60.0
GAME_MUZZLE = 46.0
DENSE_MIN_PIXELS = 8

EFFECT_CANVAS_SQUARE = (256, 256)
EFFECT_CANVAS_PROJECTILE = (320, 160)

# ---------------------------------------------------------------------------
# Effets partagés : rendus bruts Gemini, prompts archivés, normalisation
# ---------------------------------------------------------------------------
EFFECTS = {
    "rail_muzzle_flash": {
        "raw": "fx_rail_muzzle_flash.png",
        "family": "railgun", "file": "railgun/effects/turret_muzzle_flash.png",
        "kind": "muzzle_flash", "role": "muzzle_flash", "category": "C",
        "shape": "square", "dense_width": 224, "game_width": 26.0,
        "description": "Flash de tir cyan (railgun), à ancrer sur le point de bouche.",
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi railgun muzzle flash: a sharp starburst of electric cyan energy "
            "spikes radiating from a white-hot center, with six long angular spikes and four "
            "short spikes, bright cyan (#3DF2FF) glowing petals, crisp white core, thick dark "
            "navy outlines around the petals. Flat top-down shape, no side view, no perspective. "
            "Clean cel-shaded cartoon game art, crisp highlights, matching top-down space "
            "shooter module sprites. Centered and symmetric, the burst fills about 70% of the "
            "image width. Isolated on a flat uniform pure chroma green (#00FF00) background. "
            "No weapon, no turret, no ship, no floor, no cast shadow, no green reflections, "
            "no haze veil covering the background, no text, no logo, no watermark, no other "
            "objects."
        ),
    },
    "scatter_muzzle_flash": {
        "raw": "fx_scatter_muzzle_flash.png",
        "family": "scatter", "file": "scatter/effects/turret_muzzle_flash.png",
        "kind": "muzzle_flash", "role": "muzzle_flash", "category": "C",
        "shape": "square", "dense_width": 224, "game_width": 26.0,
        "description": "Flash de tir orange (scatter), à ancrer sur le point de bouche.",
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi scatter cannon muzzle flash: a jagged starburst of fiery orange and "
            "yellow flame petals radiating from a white-yellow hot center, six long angular "
            "flame spikes and four short spikes, bright orange (#FFA01E) with yellow (#FFE24A) "
            "inner glow, crisp white-yellow core, thick dark outlines around the petals. Flat "
            "top-down shape, no side view, no perspective. Clean cel-shaded cartoon game art, "
            "crisp highlights, matching top-down space shooter module sprites. Centered and "
            "symmetric, the burst fills about 70% of the image width. Isolated on a flat "
            "uniform pure chroma green (#00FF00) background. No weapon, no turret, no ship, no "
            "smoke cloud, no floor, no cast shadow, no green reflections, no haze veil covering "
            "the background, no text, no logo, no watermark, no other objects."
        ),
    },
    "tesla_muzzle_flash": {
        "raw": "fx_tesla_muzzle_flash.png",
        "family": "tesla", "file": "tesla/effects/turret_muzzle_flash.png",
        "kind": "muzzle_flash", "role": "muzzle_flash", "category": "C",
        "shape": "square", "dense_width": 224, "game_width": 28.0,
        "description": "Flash de tir violet (tesla), à ancrer sur le point de bouche.",
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi Tesla coil muzzle flash: a sharp starburst of violet and white-blue "
            "electric energy spikes radiating from a white-lavender hot center, six long jagged "
            "lightning spikes and four short spikes, bright violet (#D45CFF) glowing petals "
            "with pale blue-white rims, crisp white core, thick dark indigo outlines around "
            "the petals. Flat top-down shape, no side view, no perspective. Clean cel-shaded "
            "cartoon game art, crisp highlights, matching top-down space shooter module "
            "sprites. Centered and symmetric, the burst fills about 70% of the image width. "
            "Isolated on a flat uniform pure chroma green (#00FF00) background. No weapon, no "
            "turret, no ship, no floor, no cast shadow, no green reflections, no haze veil "
            "covering the background, no text, no logo, no watermark, no other objects."
        ),
    },
    "rail_projectile": {
        "raw": "fx_rail_projectile.png",
        "family": "railgun", "file": "railgun/effects/turret_projectile.png",
        "kind": "projectile", "role": "projectile", "category": "C",
        "shape": "projectile", "dense_width": 288, "game_width": 22.0,
        "description": "Trait perforant cyan (railgun) orienté vers la droite, pivot au centre.",
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi railgun projectile flying horizontally to the right: an elongated "
            "glowing cyan-white energy bolt shaped like a sleek spearhead, bright white-hot "
            "core, electric cyan (#3DF2FF) aura, sharp pointed white tip on the right, short "
            "forked cyan energy tail on the left, thin thick dark navy outline around the bolt "
            "shape. Flat top-down shape, no side view, no perspective, horizontal. Clean "
            "cel-shaded cartoon game art, crisp highlights, matching top-down space shooter "
            "module sprites. Centered, the bolt spans about 82% of the image width. Isolated "
            "on a flat uniform pure chroma green (#00FF00) background. No weapon, no turret, "
            "no ship, no floor, no cast shadow, no green reflections, no haze veil covering the "
            "background, no text, no logo, no watermark, no other objects."
        ),
    },
    "scatter_projectile": {
        "raw": "fx_scatter_projectile.png",
        "family": "scatter", "file": "scatter/effects/turret_projectile.png",
        "kind": "projectile", "role": "projectile", "category": "C",
        "shape": "projectile", "dense_width": 256, "game_width": 16.0,
        "description": "Plomb incandescent orange (scatter) orienté vers la droite, pivot au centre.",
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi scatter cannon projectile flying horizontally to the right: a "
            "compact superheated round pellet, white-yellow hot core, bright orange (#FFA01E) "
            "and yellow (#FFE24A) fiery rim, with a short jagged flame trail streaming to the "
            "left, thin dark outline around the pellet and trail. Flat top-down shape, no side "
            "view, no perspective, horizontal. Clean cel-shaded cartoon game art, crisp "
            "highlights, matching top-down space shooter module sprites. Centered, the "
            "projectile spans about 82% of the image width. Isolated on a flat uniform pure "
            "chroma green (#00FF00) background. No weapon, no turret, no ship, no floor, no "
            "cast shadow, no green reflections, no haze veil covering the background, no text, "
            "no logo, no watermark, no other objects."
        ),
    },
    "tesla_projectile": {
        "raw": "fx_tesla_projectile.png",
        "family": "tesla", "file": "tesla/effects/turret_projectile.png",
        "kind": "projectile", "role": "projectile", "category": "C",
        "shape": "projectile", "dense_width": 256, "game_width": 18.0,
        "description": "Boule d'éclair violette (tesla) orientée vers la droite, pivot au centre.",
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi Tesla coil projectile flying horizontally to the right: a crackling "
            "ball of violet-white ball lightning, white-lavender hot core, bright violet "
            "(#D45CFF) and pale blue-white electric shell, tiny white-cyan arcs curling around "
            "it, and a short forked violet-blue electric trail streaming to the left, thin dark "
            "indigo outline around the orb. Flat top-down shape, no side view, no perspective, "
            "horizontal. Clean cel-shaded cartoon game art, crisp highlights, matching top-down "
            "space shooter module sprites. Centered, the projectile spans about 78% of the "
            "image width. Isolated on a flat uniform pure chroma green (#00FF00) background. "
            "No weapon, no turret, no ship, no floor, no cast shadow, no green reflections, no "
            "haze veil covering the background, no text, no logo, no watermark, no other "
            "objects."
        ),
    },
    "rail_charge": {
        "raw": "fx_rail_charge.png",
        "family": "railgun", "file": "railgun/effects/turret_charge.png",
        "kind": "charge", "role": "charge", "category": "C",
        "shape": "square", "dense_width": 224, "game_width": 26.0,
        "description": "Anneaux de chargement cyan (railgun), centrés sur la bouche.",
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi energy charging effect for a turret: three concentric broken energy "
            "rings of glowing cyan (#3DF2FF) light converging toward a bright white-cyan core "
            "dot, crisp white highlights, electric sparks between the rings, thin dark navy "
            "outlines on the ring segments. Flat top-down shape, no side view, no perspective, "
            "perfectly centered and radial. Clean cel-shaded cartoon game art, crisp "
            "highlights, matching top-down space shooter module sprites. The rings fill about "
            "72% of the image width. Isolated on a flat uniform pure chroma green (#00FF00) "
            "background. No weapon, no turret, no ship, no floor, no cast shadow, no green "
            "reflections, no haze veil covering the background, no text, no logo, no "
            "watermark, no other objects."
        ),
    },
    "scatter_charge": {
        "raw": "fx_scatter_charge.png",
        "family": "scatter", "file": "scatter/effects/turret_charge.png",
        "kind": "charge", "role": "charge", "category": "C",
        "shape": "square", "dense_width": 224, "game_width": 26.0,
        "description": "Anneaux de chargement orange (scatter), centrés sur la bouche.",
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi energy charging effect for a turret: three concentric broken energy "
            "rings of glowing orange (#FFA01E) and yellow (#FFE24A) fire light converging "
            "toward a bright white-yellow core dot, crisp white-yellow highlights, small flame "
            "sparks between the rings, thin dark brown-navy outlines on the ring segments. "
            "Flat top-down shape, no side view, no perspective, perfectly centered and radial. "
            "Clean cel-shaded cartoon game art, crisp highlights, matching top-down space "
            "shooter module sprites. The rings fill about 72% of the image width. Isolated on "
            "a flat uniform pure chroma green (#00FF00) background. No weapon, no turret, no "
            "ship, no floor, no cast shadow, no green reflections, no haze veil covering the "
            "background, no text, no logo, no watermark, no other objects."
        ),
    },
    "tesla_charge": {
        "raw": "fx_tesla_charge.png",
        "family": "tesla", "file": "tesla/effects/turret_charge.png",
        "kind": "charge", "role": "charge", "category": "C",
        "shape": "square", "dense_width": 224, "game_width": 26.0,
        "description": "Anneaux de chargement violets (tesla), centrés sur la bouche.",
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi energy charging effect for a turret: three concentric broken energy "
            "rings of glowing violet (#D45CFF) light converging toward a bright white-lavender "
            "core dot, crisp pale blue-white highlights, tiny electric sparks between the "
            "rings, thin dark indigo outlines on the ring segments. Flat top-down shape, no "
            "side view, no perspective, perfectly centered and radial. Clean cel-shaded "
            "cartoon game art, crisp highlights, matching top-down space shooter module "
            "sprites. The rings fill about 72% of the image width. Isolated on a flat uniform "
            "pure chroma green (#00FF00) background. No weapon, no turret, no ship, no floor, "
            "no cast shadow, no green reflections, no haze veil covering the background, no "
            "text, no logo, no watermark, no other objects."
        ),
    },
    "explosion": {
        "raw": "fx_explosion.png",
        "family": "shared", "file": "effects/turret_explosion.png",
        "kind": "explosion", "role": "explosion", "category": "C",
        "shape": "square", "dense_width": 224, "game_width": 40.0,
        "description": "Explosion commune orange/jaune, centrée sur le point d'impact.",
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi explosion burst: a jagged fireball starburst of fiery orange "
            "(#FF8A1E) and yellow (#FFE24A) flame petals with a white-hot center, chunky dark "
            "charcoal smoke-lump silhouette chunks around the outer edge, thick dark navy "
            "outline around the whole burst, crisp cel-shaded highlights. Flat top-down shape, "
            "no side view, no perspective, centered and radial, the burst fills about 72% of "
            "the image width. Clean cel-shaded cartoon game art matching top-down space "
            "shooter module sprites. Isolated on a flat uniform pure chroma green (#00FF00) "
            "background. No weapon, no turret, no ship, no floor, no cast shadow, no green "
            "reflections, no haze veil covering the background, no text, no logo, no "
            "watermark, no other objects."
        ),
    },
}

# ---------------------------------------------------------------------------
# Configuration des neuf tourelles
# ---------------------------------------------------------------------------
TURRETS = {
    "railgun_tier1": {
        "family": "railgun", "tier": 1, "type": 60, "cut_x": 203, "glow_split_x": 470,
        "kind": "railgun", "auto_lenses": ["energy_core"], "lens_roi": [],
        "notes": "Socle octogonal bleu acier, grand noyau cyan, double rail, canal d'énergie.",
    },
    "railgun_tier2": {
        "family": "railgun", "tier": 2, "type": 60, "cut_x": 233, "glow_split_x": 470,
        "kind": "railgun", "auto_lenses": ["energy_core", "energy_core_rear"], "lens_roi": [],
        "core_min_levels": {"energy_core_rear": 11},
        "notes": "Socle agrandi, noyau cyan principal et noyau arrière (niveau 11+), rail allongé.",
    },
    "railgun_tier3": {
        "family": "railgun", "tier": 3, "type": 60, "cut_x": 233, "glow_split_x": 470,
        "kind": "railgun", "auto_roi_x1": 200,
        "auto_lenses": ["energy_core", "energy_core_left"],
        "lens_roi": [{"name": "energy_core_front", "roi": (203, 99, 232, 143)}],
        "core_min_levels": {"energy_core_left": 19},
        "notes": "Socle lourd à liseré or, noyau principal et optique avant dès le palier 3, regard gauche (19+).",
    },
    "scatter_tier1": {
        "family": "scatter", "tier": 1, "type": 61, "cut_x": 257,
        "kind": "scatter",
        "furnace": {"roi": (95, 40, 205, 150), "close_radius": 6},
        "glow_rois": [
            ("muzzle_glow_barrel1", (482, 50, 508, 84)),
            ("muzzle_glow_barrel2", (482, 112, 508, 146)),
        ],
        "notes": "Socle fonte et plaques orange, foyer sous grille, deux canons courts.",
    },
    "scatter_tier2": {
        "family": "scatter", "tier": 2, "type": 61, "cut_x": 272,
        "kind": "scatter",
        "barrel_min_levels": {2: 11},
        "furnace": {"roi": (100, 40, 210, 155), "close_radius": 9},
        "glow_rois": [
            ("vent_glow_barrel1", (272, 52, 308, 72)),
            ("vent_glow_barrel2", (272, 82, 308, 100)),
            ("vent_glow_barrel3", (272, 112, 308, 132)),
        ],
        "notes": "Socle fonte, foyer sous grille en étoile, canons extérieurs puis canon central à évents ardents (niveau 11+).",
    },
    "scatter_tier3": {
        "family": "scatter", "tier": 3, "type": 61, "cut_x": 275,
        "kind": "scatter",
        "barrel_min_levels": {4: 19},
        "furnace": {"roi": (95, 55, 215, 180), "close_radius": 6},
        "glow_rois": [
            ("muzzle_glow_barrel1", (438, 72, 476, 92)),
            ("muzzle_glow_barrel2", (438, 106, 476, 126)),
            ("muzzle_glow_barrel3", (438, 141, 476, 160)),
            ("muzzle_glow_barrel4", (438, 170, 476, 190)),
        ],
        "notes": "Socle lourd à liseré or, foyer sous grille, trois canons à bagues dorées puis quatrième canon (niveau 19+).",
    },
    "tesla_tier1": {
        "family": "tesla", "tier": 1, "type": 62, "cut_x": 198, "kind": "tesla",
        "notes": "Socle indigo, noyau violet, bobine cuivre, fourche à branches et orbe.",
    },
    "tesla_tier2": {
        "family": "tesla", "tier": 2, "type": 62, "cut_x": 199, "kind": "tesla",
        "notes": "Socle indigo agrandi, condensateurs arrière, bobines cuivre, orbe.",
    },
    "tesla_tier3": {
        "family": "tesla", "tier": 3, "type": 62, "cut_x": 199, "kind": "tesla",
        "notes": "Socle lourd à liseré or, cinq bobines, fourche dorée, grand orbe.",
    },
}

SOCKET_RAILGUN = np.array([9, 15, 32], dtype=np.uint8)
SOCKET_TESLA = np.array([11, 9, 28], dtype=np.uint8)
CAVITY_RAILGUN = np.array([8, 13, 28], dtype=np.uint8)
CAVITY_SCATTER = np.array([26, 19, 12], dtype=np.uint8)
# Progression visuelle : les pièces secondaires n'apparaissent qu'à leur
# niveau (`min_level`) et les énergies grandissent linéairement du niveau 1
# (`scale_from`) au niveau 20 (échelle 1,0 = art source exact).
MAX_LEVEL = 20
RAILGUN_CORE_SCALE_FROM = 0.90
RAILGUN_BEAM_SCALE_FROM = 0.94
SCATTER_CORE_SCALE_FROM = 0.86
SCATTER_GLOW_SCALE_FROM = 0.92
TESLA_CORE_SCALE_FROM = 0.90
TESLA_ORB_SCALE_FROM = 0.82
TESLA_LIGHTNING_SCALE_FROM = 0.88


# ---------------------------------------------------------------------------
# Utilitaires
# ---------------------------------------------------------------------------
def load_rgba(path: Path) -> np.ndarray:
    return np.asarray(Image.open(path).convert("RGBA"), dtype=np.uint8).copy()


def channels(arr: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    return (arr[..., 0].astype(np.int32), arr[..., 1].astype(np.int32),
            arr[..., 2].astype(np.int32), arr[..., 3].astype(np.int32))


def copy_masked(dst: np.ndarray, src: np.ndarray, mask: np.ndarray) -> None:
    dst[mask] = src[mask]


def ellipse_mask(shape: tuple[int, int], cx: float, cy: float, rx: float, ry: float,
                 margin: float = 0.0) -> np.ndarray:
    h, w = shape
    y, x = np.ogrid[:h, :w]
    return ((x - cx) / max(0.5, rx + margin)) ** 2 + ((y - cy) / max(0.5, ry + margin)) ** 2 <= 1.0


def disk_struct(radius: int) -> np.ndarray:
    y, x = np.ogrid[-radius:radius + 1, -radius:radius + 1]
    return x * x + y * y <= radius * radius


def largest_component(mask: np.ndarray) -> np.ndarray:
    labels, count = ndimage.label(mask)
    if count <= 1:
        return mask
    areas = ndimage.sum(np.ones_like(labels), labels, range(1, count + 1))
    return labels == int(np.argmax(areas)) + 1


def bbox_of(mask: np.ndarray) -> tuple[int, int, int, int] | None:
    ys, xs = np.where(mask)
    if len(xs) == 0:
        return None
    return int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())


def socket_fill(arr: np.ndarray, mask: np.ndarray, color: np.ndarray) -> None:
    """Dégradé radial sombre dans une découpe de noyau (pixels opaques uniquement)."""
    box = bbox_of(mask)
    if box is None:
        return
    x0, y0, x1, y1 = box
    cx, cy = (x0 + x1) / 2.0, (y0 + y1) / 2.0
    rx, ry = max(1.0, (x1 - x0) / 2.0), max(1.0, (y1 - y0) / 2.0)
    h, w = mask.shape
    yy, xx = np.mgrid[:h, :w]
    radius = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)
    gradient = np.clip(1.0 - 0.55 * radius, 0.0, 1.0)[..., None]
    fill = np.clip(color.astype(np.float32) * (0.55 + 0.75 * gradient), 0, 255).astype(np.uint8)
    arr[mask, :3] = fill[mask]
    arr[mask, 3] = 255


def nearest_fill(arr: np.ndarray, known: np.ndarray, target: np.ndarray,
                 smooth_iters: int = 5) -> None:
    """Remplit `target` avec le voisin connu le plus proche, puis lisse."""
    target = target & ~known
    if not target.any() or not known.any():
        return
    indices = ndimage.distance_transform_edt(~known, return_distances=False,
                                             return_indices=True)
    filled_rgb = arr[indices[0], indices[1], :3].astype(np.float32)
    arr[target, :3] = filled_rgb[target].astype(np.uint8)
    arr[target, 3] = 255
    if smooth_iters <= 0:
        return
    work = arr[..., :3].astype(np.float32)
    for _ in range(smooth_iters):
        padded = np.pad(work, ((1, 1), (1, 1), (0, 0)), mode="edge")
        average = (padded[:-2, 1:-1] + padded[2:, 1:-1] + padded[1:-1, :-2]
                   + padded[1:-1, 2:]) / 4.0
        work[target] = work[target] * 0.45 + average[target] * 0.55
    arr[target, :3] = np.clip(work[target] + 0.5, 0, 255).astype(np.uint8)


def dense_rect(arr: np.ndarray, min_pixels: int = DENSE_MIN_PIXELS) -> tuple[int, int, int, int]:
    opaque = arr[..., 3] > 12
    xs = np.where(opaque.sum(axis=0) >= min_pixels)[0]
    ys = np.where(opaque.sum(axis=1) >= min_pixels)[0]
    if len(xs) == 0 or len(ys) == 0:
        return 0, 0, arr.shape[1], arr.shape[0]
    return int(xs[0]), int(ys[0]), int(xs[-1] - xs[0] + 1), int(ys[-1] - ys[0] + 1)


def alpha_bbox(arr: np.ndarray, threshold: int = 12) -> tuple[int, int, int, int] | None:
    ys, xs = np.where(arr[..., 3] >= threshold)
    if len(xs) == 0:
        return None
    x0, y0 = int(xs.min()), int(ys.min())
    return x0, y0, int(xs.max() - x0 + 1), int(ys.max() - y0 + 1)


def composite(layers: list[tuple[int, np.ndarray]], shape: tuple[int, int, int]) -> np.ndarray:
    """Compose les calques du plus bas `z` au plus haut (alpha normal)."""
    result = np.zeros(shape, dtype=np.float32)
    for _z, layer in sorted(layers, key=lambda item: item[0]):
        src = layer.astype(np.float32) / 255.0
        sa = src[..., 3:4]
        da = result[..., 3:4]
        out_a = sa + da * (1.0 - sa)
        safe = np.maximum(out_a, 1e-6)
        rgb = (src[..., :3] * sa + result[..., :3] * da * (1.0 - sa)) / safe
        result = np.concatenate([rgb, out_a], axis=-1)
    return np.clip(result * 255.0 + 0.5, 0, 255).astype(np.uint8)


# ---------------------------------------------------------------------------
# Découpe des tourelles
# ---------------------------------------------------------------------------
def cyan_sat(arr: np.ndarray) -> np.ndarray:
    """Cyan lumineux des noyaux, canaux et lueurs (railgun)."""
    r, g, b, a = channels(arr)
    return (g - r >= 65) & (b - r >= 65) & (g >= 115) & (a > 20)


def cyan_glow(arr: np.ndarray) -> np.ndarray:
    """Cyan saturé + cœur pâle/blanc adjacent (canal, pointes, lueurs)."""
    r, g, b, a = channels(arr)
    sat = cyan_sat(arr)
    pale = (g >= 200) & (b >= 200) & (g - r >= 18) & (a > 20)
    return sat | (pale & ndimage.binary_dilation(sat, structure=np.ones((3, 3), bool), iterations=2))


def magenta_sat(arr: np.ndarray) -> np.ndarray:
    r, g, b, a = channels(arr)
    return (r - g >= 50) & (b - g >= 50) & (b >= 140) & (a > 20)


def scatter_fire(arr: np.ndarray) -> np.ndarray:
    """Feu, braise ou lueur orange d'un foyer ou d'un évent."""
    r, g, b, a = channels(arr)
    bright = (r >= 235) & (g >= 150) & (b <= 130)
    warm = (r - b >= 45) & (r >= 130) & (g - b >= 18)
    return (bright | warm) & (a > 20)


def detect_lenses(arr: np.ndarray, sat: np.ndarray, cut_x: int, names: list[str],
                  x1_limit: int | None = None) -> list[dict]:
    mask = sat.copy()
    mask[:, cut_x:] = False
    if x1_limit is not None:
        mask[:, x1_limit:] = False
    labels, count = ndimage.label(mask)
    found = []
    for index in range(1, count + 1):
        comp = labels == index
        area = int(comp.sum())
        if area < 150:
            continue
        x0, y0, x1, y1 = bbox_of(comp)
        w, h = x1 - x0 + 1, y1 - y0 + 1
        if w * h == 0 or area / float(w * h) < 0.5:
            continue
        found.append({"area": area, "bbox": (x0, y0, x1, y1)})
    found.sort(key=lambda item: -item["area"])
    if len(found) < len(names):
        raise SystemExit(f"lentilles : {len(found)} composantes pour {names}")
    lenses = []
    for name, item in zip(names, found):
        x0, y0, x1, y1 = item["bbox"]
        lenses.append({
            "name": name, "cx": (x0 + x1) / 2.0, "cy": (y0 + y1) / 2.0,
            "rx": (x1 - x0 + 1) / 2.0, "ry": (y1 - y0 + 1) / 2.0, "bbox": item["bbox"],
        })
    return lenses


def build_railgun(name: str, src: np.ndarray, cfg: dict, out_dir: Path) -> dict:
    h, w = src.shape[:2]
    cut_x = int(cfg["cut_x"])
    alpha = src[..., 3]
    xs = np.arange(w)[None, :]
    sat = cyan_sat(src)

    lenses = detect_lenses(src, sat, cut_x, cfg["auto_lenses"], cfg.get("auto_roi_x1"))
    for spec in cfg.get("lens_roi", []):
        x0, y0, x1, y1 = spec["roi"]
        sub = sat.copy()
        sub[:y0] = False
        sub[y1 + 1:] = False
        sub[:, :x0] = False
        sub[:, x1 + 1:] = False
        box = bbox_of(sub)
        if box is None:
            raise SystemExit(f"{name}: lentille {spec['name']} introuvable")
        bx0, by0, bx1, by1 = box
        lenses.append({
            "name": spec["name"], "cx": (bx0 + bx1) / 2.0, "cy": (by0 + by1) / 2.0,
            "rx": (bx1 - bx0 + 1) / 2.0, "ry": (by1 - by0 + 1) / 2.0, "bbox": box,
            "glass_only": True,
        })

    base = src.copy()
    base[:, cut_x:] = 0
    rg, gg, bg, ag = channels(src)
    glass = (((gg >= 150) & (bg >= 150) & (gg - rg >= 25) & (bg - rg >= 25))
             | (np.minimum(np.minimum(rg, gg), bg) >= 200))
    core_layers = []
    for lens in lenses:
        mask = ellipse_mask((h, w), lens["cx"], lens["cy"], lens["rx"], lens["ry"], margin=2.0)
        if lens.get("glass_only"):
            mask &= glass
        mask[:, cut_x:] = False
        core = np.zeros_like(src)
        copy_masked(core, src, mask)
        core_layers.append((lens["name"], core, lens))
        # Socle : coque sombre sous la lentille opaque ; bords semi-transparents laissés vides.
        base[mask & (alpha < 255)] = 0
        socket_mask = mask & (alpha == 255)
        base[socket_mask, :3] = 0
        socket_fill(base, socket_mask, SOCKET_RAILGUN)

    cannon = np.zeros_like(src)
    right = np.zeros((h, w), dtype=bool)
    right[:, cut_x:] = True
    cannon[right] = src[right]

    glow = cyan_glow(src) & right
    labels, count = ndimage.label(glow)
    for index in range(1, count + 1):
        comp = labels == index
        if int(comp.sum()) < 50:
            glow[comp] = False
    split_x = int(cfg["glow_split_x"])
    beam_mask = glow & (xs < split_x)
    muzzle_mask = glow & (xs >= split_x)

    beam = np.zeros_like(src)
    copy_masked(beam, src, beam_mask)
    muzzle = np.zeros_like(src)
    copy_masked(muzzle, src, muzzle_mask)

    removed = beam_mask | muzzle_mask
    cannon[removed] = 0
    cavity = removed & (alpha == 255)
    cannon[cavity, :3] = CAVITY_RAILGUN
    cannon[cavity, 3] = 255

    ring = core_layers[0][2]
    ring_cx, ring_cy = ring["cx"], ring["cy"]
    beam_box = alpha_bbox(beam, 20)
    if beam_box is not None:
        bx, by, bw, bh = beam_box
        axis_y = by + bh / 2.0
    else:
        bx = by = bw = bh = 0
        axis_y = ring_cy
    dense_x, dense_y, dense_w, dense_h = dense_rect(src)
    scale = GAME_VISIBLE_WIDTH / float(dense_w)

    layers = [{
        "file": f"{cfg['family']}/tier{cfg['tier']}/turret_cannon.png",
        "role": "cannon", "category": "B", "z": 5,
        "pivot": [round(ring_cx, 2), round(axis_y, 2)],
        "description": "Double rail, colliers et bloc de bouche : orientation et recul le long de -X.",
        "animation": "rotation autour du pivot canon (axe Y = axe du canon), recul sur -X.",
        "array": cannon,
    }, {
        "file": f"{cfg['family']}/tier{cfg['tier']}/turret_base.png",
        "role": "base", "category": "A", "z": 10,
        "pivot": [round(ring_cx, 2), round(ring_cy, 2)],
        "description": "Socle blindé, couronne, plaques et éléments fixes.",
        "animation": "aucune : calque statique du module.",
        "array": base,
    }]
    if beam_box is not None:
        layers.append({
            "file": f"{cfg['family']}/tier{cfg['tier']}/turret_beam.png",
            "role": "beam", "category": "C", "z": 15,
            "pivot": [round(bx + bw / 2.0, 2), round(by + bh / 2.0, 2)],
            "description": "Canal d'énergie cyan entre les rails : chargement, tir, pulsation.",
            "animation": "lueur du canon : intensité, échelle Y ou défilement le long de +X.",
            "scale_from": RAILGUN_BEAM_SCALE_FROM,
            "array": beam,
        })
    muzzle_box = alpha_bbox(muzzle, 20)
    if muzzle_box is not None:
        mx, my, mw, mh = muzzle_box
        layers.append({
            "file": f"{cfg['family']}/tier{cfg['tier']}/turret_muzzle_glow.png",
            "role": "muzzle_glow", "category": "C", "z": 16,
            "pivot": [round(mx + mw / 2.0, 2), round(my + mh / 2.0, 2)],
            "description": "Lueurs cyan des pointes de rail et de la bouche : charge et flash.",
            "animation": "scintillement ou flash court à chaque tir.",
            "array": muzzle,
        })
    core_min_levels = cfg.get("core_min_levels", {})
    for core_name, core, lens in core_layers:
        layers.append({
            "file": f"{cfg['family']}/tier{cfg['tier']}/turret_{core_name}.png",
            "role": core_name, "category": "B", "z": 20,
            "pivot": [round(lens["cx"], 2), round(lens["cy"], 2)],
            "min_level": int(core_min_levels.get(core_name, 1)),
            "scale_from": RAILGUN_CORE_SCALE_FROM,
            "description": "Noyau énergétique cyan logé dans la couronne : pulsation et chargement.",
            "animation": "pulsation (échelle, intensité) autour de son centre.",
            "array": core,
        })

    return finish_turret(name, src, cfg, layers, out_dir, {
        "ring_pivot": [round(ring_cx, 2), round(ring_cy, 2)],
        "barrel_axis_y": round(axis_y, 2),
        "muzzle_point": [round(float(dense_x + dense_w), 2), round(axis_y, 2)],
        "dense_rect": [dense_x, dense_y, dense_w, dense_h],
        "scale": round(scale, 6),
    })


def build_scatter(name: str, src: np.ndarray, cfg: dict, out_dir: Path) -> dict:
    h, w = src.shape[:2]
    cut_x = int(cfg["cut_x"])
    alpha = src[..., 3]
    right = np.zeros((h, w), dtype=bool)
    right[:, cut_x:] = True

    # --- Foyer : disque de feu sous la grille statique ----------------------
    roi = cfg["furnace"]["roi"]
    fire = scatter_fire(src)
    sub = fire.copy()
    sub[:roi[1]] = False
    sub[roi[3]:] = False
    sub[:, :roi[0]] = False
    sub[:, roi[2]:] = False
    closed = ndimage.binary_closing(sub, structure=disk_struct(int(cfg["furnace"]["close_radius"])))
    window = largest_component(ndimage.binary_fill_holes(closed))
    wx0, wy0, wx1, wy1 = bbox_of(window)
    win_cx, win_cy = (wx0 + wx1) / 2.0, (wy0 + wy1) / 2.0

    r, g, b, a = channels(src)
    warm = ((r - b >= 22) & (r >= 30)) | ((g - b >= 22) & (g >= 30))
    fire_win = window & warm & (alpha > 20)
    opaque_grid = window & ~fire_win & (alpha == 255)

    base = src.copy()
    base[:, cut_x:] = 0
    base[window & ~opaque_grid] = 0

    core = np.zeros_like(src)
    known = fire_win | (window & (alpha > 0) & (alpha < 255))
    copy_masked(core, src, known)
    nearest_fill(core, known, window & opaque_grid, smooth_iters=12)

    # --- Canon : tout ce qui est à droite de la coupe -----------------------
    cannon = np.zeros_like(src)
    cannon[right] = src[right]

    glow_layers = []
    glow_union = np.zeros((h, w), dtype=bool)
    barrel_min_levels = cfg.get("barrel_min_levels", {})
    for glow_index, (glow_name, groi) in enumerate(cfg["glow_rois"]):
        gx0, gy0, gx1, gy1 = groi
        roi_mask = np.zeros((h, w), dtype=bool)
        roi_mask[gy0:gy1 + 1, gx0:gx1 + 1] = True
        gm = scatter_fire(src) & roi_mask & right & ~window
        if not gm.any():
            raise SystemExit(f"{name}: lueur {glow_name} vide")
        glow = np.zeros_like(src)
        copy_masked(glow, src, gm)
        gx, gy, gw, gh = alpha_bbox(glow, 20)
        barrel_number = glow_index + 1
        glow_layers.append({
            "file": f"{cfg['family']}/tier{cfg['tier']}/turret_{glow_name}.png",
            "role": glow_name, "category": "C", "z": 15,
            "pivot": [round(gx + gw / 2.0, 2), round(gy + gh / 2.0, 2)],
            "min_level": int(barrel_min_levels.get(barrel_number, 1)),
            "scale_from": SCATTER_GLOW_SCALE_FROM,
            "barrel": barrel_number,
            "description": "Lueur ardente d'un canon : évent ou bouche, apparaît et pulse au tir.",
            "animation": "flash et pulsation désynchronisables par canon.",
            "array": glow,
        })
        glow_union |= gm

    cannon[glow_union] = 0
    cavity = glow_union & (alpha == 255)
    cannon[cavity, :3] = CAVITY_SCATTER
    cannon[cavity, 3] = 255

    centers_y = [layer["pivot"][1] for layer in glow_layers]
    axis_y = float(np.mean(centers_y)) if centers_y else win_cy
    dense_x, dense_y, dense_w, dense_h = dense_rect(src)
    scale = GAME_VISIBLE_WIDTH / float(dense_w)
    # Un calque par canon : chaque ligne du bloc canon (colliers, tubes et
    # bouches) va au canon dont le centre de lueur est le plus proche. Les
    # canons masqués avant leur niveau laissent un espace propre, sans trou
    # dans les autres : 2 canons au tier1, 2 puis 3 au tier2, 3 puis 4 au
    # tier3, jamais 4 avant le niveau 19.
    barrel_count = len(centers_y)
    if barrel_count < 2:
        raise SystemExit(f"{name}: {barrel_count} canon détecté")
    center_array = np.asarray(centers_y, dtype=np.float32)
    rows_y = np.arange(h, dtype=np.float32)
    nearest = np.argmin(np.abs(rows_y[:, None] - center_array[None, :]), axis=1)
    barrel_layers = []
    for index, center_y in enumerate(centers_y):
        selected = nearest == index
        if not ((cannon[..., 3] > 0) & selected[:, None]).any():
            raise SystemExit(f"{name}: canon {index + 1} vide")
        barrel = np.zeros_like(src)
        barrel[selected] = cannon[selected]
        number = index + 1
        barrel_layers.append({
            "file": f"{cfg['family']}/tier{cfg['tier']}/turret_cannon_barrel{number}.png",
            "role": f"cannon_barrel{number}", "category": "B", "z": 4 + index,
            "pivot": [round(win_cx, 2), round(center_y, 2)],
            "min_level": int(barrel_min_levels.get(number, 1)),
            "barrel": number,
            "description": (f"Canon {number} sur {barrel_count} (colliers et bouche compris) : "
                            "orientation et recul le long de -X."),
            "animation": "rotation autour du pivot canon, recul sur -X.",
            "array": barrel,
        })

    layers = [{
        "file": f"{cfg['family']}/tier{cfg['tier']}/turret_energy_core.png",
        "role": "energy_core", "category": "B", "z": 0,
        "pivot": [round(win_cx, 2), round(win_cy, 2)],
        "scale_from": SCATTER_CORE_SCALE_FROM,
        "description": "Feu du foyer vu à travers la grille fixe : pulsation et vacillement.",
        "animation": "pulsation et vacillement ; se dessine SOUS le socle (z 0 < 10).",
        "array": core,
    }]
    layers.extend(barrel_layers)
    layers.append({
        "file": f"{cfg['family']}/tier{cfg['tier']}/turret_base.png",
        "role": "base", "category": "A", "z": 10,
        "pivot": [round(win_cx, 2), round(win_cy, 2)],
        "description": "Socle blindé fonte, plaques orange, couronne et grille fixe du foyer.",
        "animation": "aucune : calque statique du module.",
        "array": base,
    })
    layers.extend(glow_layers)

    return finish_turret(name, src, cfg, layers, out_dir, {
        "ring_pivot": [round(win_cx, 2), round(win_cy, 2)],
        "barrel_axis_y": round(axis_y, 2),
        "muzzle_point": [round(float(dense_x + dense_w), 2), round(axis_y, 2)],
        "dense_rect": [dense_x, dense_y, dense_w, dense_h],
        "scale": round(scale, 6),
    })


def build_tesla(name: str, src: np.ndarray, cfg: dict, out_dir: Path) -> dict:
    h, w = src.shape[:2]
    cut_x = int(cfg["cut_x"])
    alpha = src[..., 3]
    right = np.zeros((h, w), dtype=bool)
    right[:, cut_x:] = True
    mag = magenta_sat(src)

    # --- Noyau du socle -----------------------------------------------------
    lens = detect_lenses(src, mag, cut_x, ["energy_core"])[0]
    lens_ellipse = ellipse_mask((h, w), lens["cx"], lens["cy"], lens["rx"], lens["ry"],
                                margin=2.0)
    lens_ellipse[:, cut_x:] = False
    core = np.zeros_like(src)
    copy_masked(core, src, lens_ellipse)
    base = src.copy()
    base[:, cut_x:] = 0
    base[lens_ellipse & (alpha < 255)] = 0
    socket_mask = lens_ellipse & (alpha == 255)
    base[socket_mask, :3] = 0
    socket_fill(base, socket_mask, SOCKET_TESLA)

    # --- Orbe : plus grande composante magenta à droite de la coupe ---------
    orb_bin = largest_component(mag & right)
    ox0, oy0, ox1, oy1 = bbox_of(orb_bin)
    orb_cx, orb_cy = (ox0 + ox1) / 2.0, (oy0 + oy1) / 2.0
    r, g, b, a = channels(src)
    # Halo cyan/bleu des éclairs (sert aussi à séparer l'orbe de son halo).
    cyan = (((g - r >= 30) & (b - r >= 35) & (g >= 120) & (a > 15))
            | ((b - g >= 35) & (b >= 150) & (b - r >= 60) & (a > 15)))
    dark_violet = (b >= 90) & (b - g >= 55) & (g <= 90) & (r <= 110) & (a > 20)
    orb_area = ellipse_mask((h, w), orb_cx, orb_cy, (ox1 - ox0 + 1) / 2.0,
                            (oy1 - oy0 + 1) / 2.0, margin=6.0) & right
    orb_mask = (mag | dark_violet) & orb_area
    orb_mask = ndimage.binary_fill_holes(
        ndimage.binary_closing(orb_mask, structure=disk_struct(6)))
    # Liserés violet/lavande du bord de l'orbe (reflets, contour anti-aliasé)
    violet_edge = (orb_area & (alpha > 0) & ~cyan & (
        ((b - g >= 45) & (r - g >= 25) & (b >= 150))
        | ((b - g >= 40) & (r - g >= 15) & (b >= 70) & (g <= 80))))
    orb_mask = (orb_mask | violet_edge) & orb_area & right & (alpha > 0)
    orb = np.zeros_like(src)
    copy_masked(orb, src, orb_mask)

    # --- Éclairs et halo : cyan, blanc et bleu lumineux hors orbe -----------
    # Coeurs blancs des éclairs : pixels clairs proches d'un halo cyan/bleu
    # (les reflets blancs de l'acier de la fourche restent dans le canon).
    white_near_cyan = ((np.minimum(np.minimum(r, g), b) >= 195)
                       & ndimage.binary_dilation(cyan, structure=disk_struct(3)))
    lightning_mask = (cyan | white_near_cyan) & right & ~orb_mask
    lightning = np.zeros_like(src)
    copy_masked(lightning, src, lightning_mask)

    # --- Canon : tout ce qui est à droite, sans orbe ni éclairs -------------
    cannon = np.zeros_like(src)
    cannon[right] = src[right]
    removed = orb_mask | lightning_mask
    cannon[removed] = 0
    known = (cannon[..., 3] == 255) & ~removed
    kr, kg, kb = [cannon[..., i].astype(np.int16) for i in range(3)]
    kv = np.maximum(np.maximum(kr, kg), kb)
    ks = kv - np.minimum(np.minimum(kr, kg), kb)
    # Acier neutre de la fourche (hors reflets blancs, halo cyan et cuivre) :
    # seules les cicatrices proches de cet acier sont rebouchées, le reste de
    # l'emplacement de l'orbe reste vide (la fourche est creuse).
    gun = known & (ks <= 48) & (kv >= 70) & (kv <= 208)
    distance = ndimage.distance_transform_edt(~gun)
    fill_target = removed & right & (alpha == 255) & (distance <= 5.0)
    nearest_fill(cannon, known, fill_target, smooth_iters=4)

    tip_candidates = np.where((cannon[..., 3] > 12).any(axis=0))[0]
    tip_x = float(tip_candidates.max() + 1) if len(tip_candidates) else float(w)
    dense_x, dense_y, dense_w, dense_h = dense_rect(src)
    scale = GAME_VISIBLE_WIDTH / float(dense_w)

    layers = [{
        "file": f"{cfg['family']}/tier{cfg['tier']}/turret_cannon.png",
        "role": "cannon", "category": "B", "z": 5,
        "pivot": [round(lens["cx"], 2), round(orb_cy, 2)],
        "description": "Bobines de cuivre et fourche d'émission : orientation et recul.",
        "animation": "rotation autour du pivot canon, recul sur -X.",
        "array": cannon,
    }, {
        "file": f"{cfg['family']}/tier{cfg['tier']}/turret_base.png",
        "role": "base", "category": "A", "z": 10,
        "pivot": [round(lens["cx"], 2), round(lens["cy"], 2)],
        "description": "Socle indigo blindé, couronne, condensateurs arrière et support de bobine.",
        "animation": "aucune : calque statique du module.",
        "array": base,
    }, {
        "file": f"{cfg['family']}/tier{cfg['tier']}/turret_energy_core.png",
        "role": "energy_core", "category": "B", "z": 20,
        "pivot": [round(lens["cx"], 2), round(lens["cy"], 2)],
        "scale_from": TESLA_CORE_SCALE_FROM,
        "description": "Noyau énergétique violet du socle : pulsation et chargement.",
        "animation": "pulsation (échelle, intensité) autour de son centre.",
        "array": core,
    }, {
        "file": f"{cfg['family']}/tier{cfg['tier']}/turret_energy_orb.png",
        "role": "energy_orb", "category": "C", "z": 30,
        "pivot": [round(orb_cx, 2), round(orb_cy, 2)],
        "scale_from": TESLA_ORB_SCALE_FROM,
        "description": "Boule d'énergie violette entre les branches de la fourche.",
        "animation": "flottement, pulsation et apparition/disparition autour de son centre.",
        "array": orb,
    }, {
        "file": f"{cfg['family']}/tier{cfg['tier']}/turret_lightning.png",
        "role": "lightning", "category": "C", "z": 40,
        "pivot": [round(orb_cx, 2), round(orb_cy, 2)],
        "scale_from": TESLA_LIGHTNING_SCALE_FROM,
        "description": "Arcs et halo électriques blanc-cyan autour de l'orbe et des branches.",
        "animation": "scintillement, rotation ou fondu autour du centre de l'orbe.",
        "array": lightning,
    }]

    return finish_turret(name, src, cfg, layers, out_dir, {
        "ring_pivot": [round(lens["cx"], 2), round(lens["cy"], 2)],
        "barrel_axis_y": round(orb_cy, 2),
        "muzzle_point": [round(orb_cx, 2), round(orb_cy, 2)],
        "orb_point": [round(orb_cx, 2), round(orb_cy, 2)],
        "tip_point": [round(tip_x, 2), round(orb_cy, 2)],
        "dense_rect": [dense_x, dense_y, dense_w, dense_h],
        "scale": round(scale, 6),
    })


def finish_turret(name: str, src: np.ndarray, cfg: dict, layers: list[dict],
                  out_dir: Path, geo: dict) -> dict:
    """Valide l'assemblage exact, écrit les PNG des calques, renvoie l'entrée manifeste."""
    rebuilt = composite([(layer["z"], layer["array"]) for layer in layers], src.shape)
    diff = np.abs(rebuilt.astype(np.int32) - src.astype(np.int32))
    max_diff = int(diff.max())
    if max_diff > 0:
        ys, xs = np.where(diff.max(axis=2) > 0)
        raise SystemExit(f"{name}: assemblage non exact ({len(xs)} px, max {max_diff}, "
                         f"ex. ({xs[0]}, {ys[0]}))")
    dense_x, dense_y, dense_w, dense_h = geo["dense_rect"]
    scale = geo["scale"]
    pivot_x = (dense_x + dense_w) - GAME_MUZZLE / scale
    pivot_y = dense_y + dense_h / 2.0
    manifest_layers = []
    for layer in layers:
        arr = layer.pop("array")
        path = out_dir / layer["file"]
        path.parent.mkdir(parents=True, exist_ok=True)
        Image.fromarray(arr, "RGBA").save(path, optimize=True)
        box = alpha_bbox(arr, 12) or (0, 0, 0, 0)
        manifest_layer = {
            "file": layer["file"],
            "role": layer["role"],
            "category": layer["category"],
            "z": layer["z"],
            "pivot": layer["pivot"],
            "min_level": int(layer.get("min_level", 1)),
            "bbox": [box[0], box[1], box[2], box[3]],
            "size": [int(arr.shape[1]), int(arr.shape[0])],
            "opaque_pixels": int((arr[..., 3] > 12).sum()),
            "description": layer["description"],
            "animation": layer["animation"],
        }
        if "scale_from" in layer:
            manifest_layer["scale_from"] = round(float(layer["scale_from"]), 4)
        if "barrel" in layer:
            manifest_layer["barrel"] = int(layer["barrel"])
        manifest_layers.append(manifest_layer)
    manifest_layers.sort(key=lambda item: (item["z"], item["file"]))
    # Un calque renommé (ex. ancien turret_cannon.png scatter) ne doit pas
    # rester dans le dossier du palier : le dossier ne contient que le kit.
    written = {layer["file"] for layer in manifest_layers}
    tier_dir = out_dir / cfg["family"] / f"tier{cfg['tier']}"
    for stale in sorted(tier_dir.glob("turret_*.png")):
        if stale.relative_to(out_dir).as_posix() not in written:
            stale.unlink()
    source_md5 = hashlib.md5(src.tobytes()).hexdigest()
    return {
        "turret": name,
        "family": cfg["family"],
        "tier": cfg["tier"],
        "weapon_type": cfg["type"],
        "source": f"assets/sprites/{name}.png",
        "source_md5_raw": source_md5,
        "canvas": [int(src.shape[1]), int(src.shape[0])],
        "classification": {
            "A_static": [l["file"] for l in manifest_layers if l["category"] == "A"],
            "B_animable": [l["file"] for l in manifest_layers if l["category"] == "B"],
            "C_effects": [l["file"] for l in manifest_layers if l["category"] == "C"],
        },
        "geometry": {
            **geo,
            "game_visible_width": GAME_VISIBLE_WIDTH,
            "game_pivot_x": round(pivot_x, 2),
            "game_center_y": round(pivot_y, 2),
            "game_muzzle": GAME_MUZZLE,
            "game_rear": round((dense_x - pivot_x) * scale, 2),
            "game_visible_height": round(float(dense_h) * scale, 2),
            "recipe": "calques au même canevas : dessiner chaque calque centré sur le "
                       "module, tourné de l'angle du module, à l'échelle `scale` ; la "
                       "position du centre reste (centre_canevas - game_pivot) * scale.",
        },
        "layers": manifest_layers,
        "notes": cfg["notes"],
    }


# ---------------------------------------------------------------------------
# Effets : détourage chroma, variantes de teinte, normalisation
# ---------------------------------------------------------------------------
def key_green_effect(path: Path) -> np.ndarray:
    """Détoure un fond vert chroma (dégradé toléré) et renvoie une image RGBA."""
    rgb = np.asarray(Image.open(path).convert("RGB"), dtype=np.float32)
    h, w = rgb.shape[:2]
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    border = np.concatenate([rgb[:8].reshape(-1, 3), rgb[-8:].reshape(-1, 3),
                             rgb[:, :8].reshape(-1, 3), rgb[:, -8:].reshape(-1, 3)])
    bg = np.median(border, axis=0)
    ge = g - np.maximum(r, b)
    border_ge = border[:, 1] - np.maximum(border[:, 0], border[:, 2])
    bg_g = float(np.median(border_ge))
    t_hi = 0.70 * bg_g
    t_lo = 0.03 * bg_g
    alpha = np.clip((t_hi - ge) / (t_hi - t_lo), 0.0, 1.0)
    a3 = alpha[..., None]
    safe = np.maximum(a3, 1e-4)
    fg = np.where(a3 > 0.0, (rgb - (1.0 - a3) * bg) / safe, 0.0)
    fg = np.clip(fg, 0.0, 255.0)
    spill = fg[..., 1] > np.maximum(fg[..., 0], fg[..., 2])
    fg[..., 1] = np.where(spill, np.maximum(fg[..., 0], fg[..., 2]), fg[..., 1])
    labels, count = ndimage.label(alpha > 0.12)
    if count > 1:
        areas = ndimage.sum(np.ones_like(alpha), labels, range(1, count + 1))
        keep = np.zeros(count + 1, dtype=bool)
        keep[1:] = areas >= 40
        alpha = np.where(keep[labels], alpha, 0.0)
    alpha = np.where(alpha < 0.035, 0.0, alpha)
    out = np.zeros((h, w, 4), dtype=np.uint8)
    out[..., :3] = np.clip(fg + 0.5, 0, 255).astype(np.uint8)
    out[..., 3] = np.clip(alpha * 255.0 + 0.5, 0, 255).astype(np.uint8)
    out[out[..., 3] == 0, :3] = 0
    return out


def normalise_effect(rgba: np.ndarray, shape: str, dense_width: int) -> tuple[np.ndarray, list[int], list[float]]:
    """Recadre, réduit et centre un effet dans son canevas ; renvoie (image, rect, pivot)."""
    dx, dy, dw, dh = dense_rect(rgba)
    ax, ay, aw, ah = alpha_bbox(rgba, 4) or (dx, dy, dw, dh)
    margin = 3
    x0, y0 = max(0, ax - margin), max(0, ay - margin)
    x1, y1 = min(rgba.shape[1], ax + aw + margin), min(rgba.shape[0], ay + ah + margin)
    canvas_w, canvas_h = (EFFECT_CANVAS_SQUARE if shape == "square"
                          else EFFECT_CANVAS_PROJECTILE)
    scale = dense_width / float(dw)
    max_w = canvas_w - 8
    max_h = canvas_h - 8
    if (x1 - x0) * scale > max_w:
        scale = max_w / float(x1 - x0)
    if (y1 - y0) * scale > max_h:
        scale = max_h / float(y1 - y0)
    new_w = max(1, int(round((x1 - x0) * scale)))
    new_h = max(1, int(round((y1 - y0) * scale)))
    crop = Image.fromarray(rgba[y0:y1, x0:x1], "RGBA")
    resized = crop.convert("RGBa").resize((new_w, new_h), Image.LANCZOS).convert("RGBA")
    arr = np.asarray(resized).copy()
    arr[arr[..., 3] < 10, 3] = 0
    r = arr[..., 0].astype(np.int16)
    g = arr[..., 1].astype(np.int16)
    b = arr[..., 2].astype(np.int16)
    visible = arr[..., 3] > 0
    limit = np.maximum(r, b)
    arr[..., 1] = np.where(visible & (g > limit), limit, g).astype(np.uint8)
    arr[~visible, :3] = 0
    canvas = np.zeros((canvas_h, canvas_w, 4), dtype=np.uint8)
    px = (canvas_w - new_w) // 2
    py = (canvas_h - new_h) // 2
    canvas[py:py + new_h, px:px + new_w] = arr
    fdx, fdy, fdw, fdh = dense_rect(canvas)
    pivot = [round(fdx + fdw / 2.0, 2), round(fdy + fdh / 2.0, 2)]
    return canvas, [fdx, fdy, fdw, fdh], pivot


def build_effects(raw_dir: Path | None, out_dir: Path) -> dict:
    manifest_effects = {}
    reused = []
    for key, info in EFFECTS.items():
        target = out_dir / info["file"]
        raw = raw_dir / info["raw"] if raw_dir is not None else None
        if raw is not None and raw.is_file():
            rgba = key_green_effect(raw)
            canvas, rect, pivot = normalise_effect(rgba, info["shape"], int(info["dense_width"]))
            target.parent.mkdir(parents=True, exist_ok=True)
            Image.fromarray(canvas, "RGBA").save(target, optimize=True)
            entry = effect_manifest_entry(key, info, canvas, rect, pivot)
            entry["raw"] = info["raw"]
            manifest_effects[key] = entry
        elif target.is_file():
            reused.append(info["file"])
            existing = load_rgba(target)
            fdx, fdy, fdw, fdh = dense_rect(existing)
            manifest_effects[key] = {
                **effect_manifest_entry(key, info, existing, [fdx, fdy, fdw, fdh],
                                        [round(fdx + fdw / 2.0, 2), round(fdy + fdh / 2.0, 2)]),
                "raw": info["raw"],
            }
        else:
            raise SystemExit(effects_input_error())
    return {"effects": manifest_effects, "reused": reused}


def effects_input_error() -> str:
    return ("effets : rendus bruts fx_*.png absents ; fournir --raw-effects <dossier> "
            "ou une sortie contenant déjà les effets")


def preflight_effects(raw_dir: Path | None, out_dir: Path) -> None:
    """Vérifie les entrées des effets avant d'écrire le moindre calque."""
    for info in EFFECTS.values():
        raw_ok = raw_dir is not None and (raw_dir / info["raw"]).is_file()
        if not raw_ok and not (out_dir / info["file"]).is_file():
            raise SystemExit(f"{effects_input_error()} (manquant : {info['raw']})")


def effect_manifest_entry(key: str, info: dict, canvas: np.ndarray,
                          rect: list[int], pivot: list[float]) -> dict:
    fdx, fdy, fdw, fdh = rect
    game_width = float(info["game_width"])
    return {
        "key": key,
        "file": info["file"],
        "family": info["family"],
        "kind": info["kind"],
        "role": info["role"],
        "category": info["category"],
        "z": "above turret layers",
        "canvas": [int(canvas.shape[1]), int(canvas.shape[0])],
        "dense_rect": [int(v) for v in rect],
        "pivot": pivot,
        "anchor": "muzzle" if info["kind"] in ("muzzle_flash", "charge") else "center",
        "game_width": game_width,
        "scale": round(game_width / float(fdw), 6),
        "description": info["description"],
        "prompt": info["prompt"],
    }


# ---------------------------------------------------------------------------
# Planches de contrôle (hors dépôt : dossier passé par --preview)
# ---------------------------------------------------------------------------
def save_preview(directory: Path, turret: dict, arrays: dict[str, np.ndarray]) -> None:
    directory.mkdir(parents=True, exist_ok=True)
    name = turret["turret"]
    layers = turret["layers"]
    # Assemblée sur fond sombre + comparaison source.
    w, h = turret["canvas"]
    assembled = composite([(l["z"], arrays[l["file"]]) for l in layers], (h, w, 4))
    src = load_rgba(ROOT / turret["source"])

    def on_bg(arr: np.ndarray, bg=(36, 38, 46)) -> Image.Image:
        im = Image.new("RGBA", (arr.shape[1], arr.shape[0]), (*bg, 255))
        im.alpha_composite(Image.fromarray(arr, "RGBA"))
        return im.convert("RGB")

    cols = 3
    cell_w, cell_h = w + 20, h + 44
    rows = (len(layers) + 2 + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell_w, rows * cell_h), (22, 23, 28))
    draw = ImageDraw.Draw(sheet)
    tiles = [("SOURCE", on_bg(src)), ("ASSEMBLAGE", on_bg(assembled))]
    for layer in layers:
        tiles.append((f"{layer['z']:>2} {layer['role']} [{layer['category']}]",
                      on_bg(arrays[layer["file"]])))
    for index, (label, image) in enumerate(tiles):
        col = index % cols
        row = index // cols
        x = col * cell_w + 10
        y = row * cell_h + 30
        sheet.paste(image, (x, min(y, row * cell_h + cell_h - h)))
        draw.text((x, row * cell_h + 8), label, fill=(255, 235, 120))
    sheet.save(directory / f"{name}_sheet.png")
    # Assemblage sans effets (statique + animable seuls) pour juger les calques nus.
    core_layers = [(l["z"], arrays[l["file"]]) for l in layers if l["category"] != "C"]
    bare = composite(core_layers, (h, w, 4))
    on_bg(bare).save(directory / f"{name}_bare.png")


def progression_rules(turrets_manifest: dict) -> dict:
    """Résumé lisible de la progression : déblocages et croissance par famille/palier."""
    unlocks: dict = {}
    growth: dict = {}
    for entry in turrets_manifest.values():
        family = entry["family"]
        tier = f"tier{entry['tier']}"
        for layer in entry["layers"]:
            min_level = int(layer.get("min_level", 1))
            if min_level > 1:
                unlocks.setdefault(family, {}).setdefault(tier, {})[layer["role"]] = min_level
            scale_from = float(layer.get("scale_from", 1.0))
            if scale_from < 1.0:
                growth.setdefault(family, {}).setdefault(tier, {})[layer["role"]] = scale_from
    return {
        "max_level": MAX_LEVEL,
        "tier_min_levels": [1, 8, 15],
        "tier_rule": "palier de coque : niveaux 1-7 → tier1, 8-14 → tier2, 15-20 → tier3",
        "min_level_rule": "un calque n'est dessiné qu'à partir de son champ min_level (défaut 1) ; "
                          "les pièces masquées laissent voir le socle",
        "scale_from_rule": "échelle du calque = scale_from + (1 - scale_from) × (niveau - 1) / 19 ; "
                           "1,0 au niveau 20 = art source exact",
        "unlocks": unlocks,
        "growth": growth,
    }


# ---------------------------------------------------------------------------
# Principal
# ---------------------------------------------------------------------------
def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--raw-effects", type=Path, default=RAW_FX_DIR,
                        help="dossier des rendus bruts Gemini des effets (fx_*.png ; "
                             "défaut : docs/art-sources/turrets-fx)")
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT,
                        help="dossier de sortie (défaut : assets/sprites/turrets)")
    parser.add_argument("--preview", type=Path, default=None,
                        help="écrit des planches de contrôle par tourelle")
    parser.add_argument("--sheet", type=Path, default=None,
                        help="écrit une planche contact globale (docs/renders/...)")
    args = parser.parse_args()
    out_dir: Path = args.out
    preflight_effects(args.raw_effects, out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    builders = {"railgun": build_railgun, "scatter": build_scatter, "tesla": build_tesla}
    turrets_manifest = {}
    preview_arrays: dict[str, dict[str, np.ndarray]] = {}
    for name, cfg in TURRETS.items():
        src = load_rgba(SRC_DIR / f"{name}.png")
        entry = builders[cfg["kind"]](name, src, cfg, out_dir)
        turrets_manifest[name] = entry
        if args.preview is not None:
            preview_arrays[name] = {
                layer["file"]: load_rgba(out_dir / layer["file"]) for layer in entry["layers"]
            }
            save_preview(args.preview, entry, preview_arrays[name])
        print(f"{name}: {len(entry['layers'])} calques, "
              f"A={len(entry['classification']['A_static'])} "
              f"B={len(entry['classification']['B_animable'])} "
              f"C={len(entry['classification']['C_effects'])}")

    fx = build_effects(args.raw_effects, out_dir)
    manifest = {
        "kit": "tourelles 60/61/62 — calques séparés (statique / animable / effets), progression progressive",
        "version": 2,
        "conventions": {
            "canvas": "chaque calque d'une tourelle partage le canevas exact du PNG source "
                      "(512 px de large) : superposition à (0, 0), ordre z croissant.",
            "categories": {
                "A": "statique : aucun mouvement propre",
                "B": "animable : orientation, recul, pulsation",
                "C": "effet visuel : apparition, disparition, scintillement",
            },
            "assemblage": "composition alpha normale des calques par z croissant = PNG "
                          "source exact, pixel pour pixel.",
            "couleur": "alpha droit, aucun fond, aucune ombre au sol, aucun vert chroma.",
            "progression": "palier de coque 1/8/15 ; chaque calque a un min_level (apparition) ; "
                           "les énergies ont un scale_from interpolé jusqu'à 1,0 au niveau 20 ; "
                           "au niveau 20, tous les calques visibles à l'échelle 1,0 = PNG source exact.",
        },
        "counts": {
            "turrets": len(turrets_manifest),
            "turret_layers": sum(len(t["layers"]) for t in turrets_manifest.values()),
            "static_layers": sum(len(t["classification"]["A_static"]) for t in turrets_manifest.values()),
            "animable_layers": sum(len(t["classification"]["B_animable"]) for t in turrets_manifest.values()),
            "effect_layers": sum(len(t["classification"]["C_effects"]) for t in turrets_manifest.values()),
            "shared_effects": len(fx["effects"]),
            "gated_layers": sum(1 for t in turrets_manifest.values() for l in t["layers"]
                                if int(l.get("min_level", 1)) > 1),
            "growing_layers": sum(1 for t in turrets_manifest.values() for l in t["layers"]
                                  if float(l.get("scale_from", 1.0)) < 1.0),
        },
        "progression": progression_rules(turrets_manifest),
        "turrets": turrets_manifest,
        "effects": fx["effects"],
    }
    manifest_path = out_dir / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
                             encoding="utf-8")
    print(f"manifeste : {manifest_path} "
          f"({manifest['counts']['turret_layers']} calques de tourelle, "
          f"{manifest['counts']['shared_effects']} effets)")

    if args.sheet is not None:
        write_contact_sheet(out_dir, manifest, args.sheet)
        print(f"planche : {args.sheet}")
    return 0


def write_contact_sheet(out_dir: Path, manifest: dict, target: Path) -> None:
    """Planche contact : chaque tourelle assemblée, puis ses calques séparés."""
    scale = 0.5  # 512 -> 256 px par vignette
    cell_w, cell_h = 300, 192
    families = ["railgun", "scatter", "tesla"]
    order = [name for family in families for name in manifest["turrets"]
             if manifest["turrets"][name]["family"] == family]
    rows = len(order)
    max_layers = max(len(manifest["turrets"][n]["layers"]) for n in order)
    cols = 1 + max_layers
    header_h = 92
    sheet = Image.new("RGB", (cols * cell_w + 20, rows * cell_h + header_h), (24, 26, 34))
    draw = ImageDraw.Draw(sheet)
    draw.text((16, 10), "Kit tourelles 60/61/62 — assemblage (colonne 1) puis calques par z croissant",
              fill=(255, 236, 140))
    draw.text((16, 32), "Chaque vignette est un PNG indépendant, fond transparent, même canevas 512 px.",
              fill=(190, 200, 220))
    draw.text((16, 52), "Progression : coque aux paliers 1/8/15 ; « niv. ≥ N » = pièce débloquée au niveau N ; "
              "« ×s→1 » = énergie qui grandit jusqu'à 1,0 au niveau 20.",
              fill=(150, 235, 190))
    for r, name in enumerate(order):
        turret = manifest["turrets"][name]
        y0 = header_h - 12 + r * cell_h
        draw.text((16, y0), f"{name}", fill=(120, 230, 255))
        layers = turret["layers"]
        arrays = {l["file"]: load_rgba(out_dir / l["file"]) for l in layers}
        h, w = turret["canvas"][1], turret["canvas"][0]

        def tile(arr: np.ndarray, bg=(38, 40, 50)) -> Image.Image:
            im = Image.new("RGBA", (w, h), (*bg, 255))
            im.alpha_composite(Image.fromarray(arr, "RGBA"))
            return im.convert("RGB").resize((int(w * scale), int(h * scale)), Image.LANCZOS)

        assembled = composite([(l["z"], arrays[l["file"]]) for l in layers], (h, w, 4))
        sheet.paste(tile(assembled, (30, 32, 42)), (14, y0 + 22))
        draw.text((18, y0 + 142), "assemblé (= source)", fill=(160, 255, 170))
        for c, layer in enumerate(layers):
            x0 = 14 + (c + 1) * cell_w
            sheet.paste(tile(arrays[layer["file"]]), (x0, y0 + 22))
            draw.text((x0 + 4, y0 + 142),
                      f"z{layer['z']} {layer['role']} [{layer['category']}]",
                      fill=(255, 235, 120))
            markers = []
            if int(layer.get("min_level", 1)) > 1:
                markers.append(f"niv. ≥ {int(layer['min_level'])}")
            if float(layer.get("scale_from", 1.0)) < 1.0:
                markers.append(f"×{float(layer['scale_from']):g}→1")
            if markers:
                draw.text((x0 + 4, y0 + 158), "  ".join(markers), fill=(150, 235, 190))
    target.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(target, optimize=True)


if __name__ == "__main__":
    raise SystemExit(main())
