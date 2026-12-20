#!/usr/bin/env python3
"""Détoure et normalise les neuf tourelles 60/61/62 générées par Gemini.

Les rendus bruts (1248 × 832, vue de dessus, fond vert chroma #00FF00) ont
été générés le 20 décembre 2026 avec le modèle d'image Gemini via l'outil de
génération d'images, en aspect 3:2, avec les prompts archivés ci-dessous.
Ce script reproductible applique le détourage alpha, la désaturation du vert,
le nettoyage des composantes isolées, la réduction LANCZOS et la hauteur
visible cible, puis écrit les neuf PNG dans `assets/sprites/`.

Usage :
  python tools/postprocess_extension_turrets.py --raw <dossier_des_rendus>

Les fichiers bruts attendus dans `<dossier_des_rendus>` sont listés par
`raw` dans `TURRETS` (`td_*.png`). Sortie par défaut : `assets/sprites/`.
"""
from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
OUT_WIDTH = 512
OUT_DENSE_WIDTH = 500

# Hauteur visible visée en jeu (px pour 60 px de large). Le facteur vertical
# reste dans ±11 % pour garder les cercles ronds.
TURRETS = {
    "railgun_tier1": {
        "raw": "td_railgun_tier1.png",
        "target_height": 25.0,
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi railgun turret pointing to the right, isolated on a flat uniform pure "
            "chroma green (#00FF00) background. Flat top-down shape, no side view, no perspective, "
            "no visible side walls, no horizon. Chunky, tall silhouette: the turret height is about "
            "48% of its width. Left half: compact layered angular steel-blue armored turret base "
            "seen from above, with a circular turret ring, a big round glowing cyan energy core "
            "lens, rivets, panel seams and a short rear block. Right half: long twin electromagnetic "
            "rail barrel seen from above, with a glowing cyan energy channel between the rails, "
            "small diamond energy nodes, reinforcing steel clamps along the barrel and a blocky "
            "muzzle with cyan vents. Clean cel-shaded cartoon game art, thick dark navy outlines, "
            "crisp highlights, metallic gradients, matching top-down space shooter module sprites. "
            "Wide horizontal composition: the turret spans about 80% of the image width. No floor, "
            "no cast shadow, no green reflections, no glow outside the silhouette, no text, no logo, "
            "no watermark, no other objects. Tier 1: light compact model."
        ),
    },
    "railgun_tier2": {
        "raw": "td_railgun_tier2.png",
        "target_height": 27.0,
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi railgun turret pointing to the right, isolated on a flat uniform pure "
            "chroma green (#00FF00) background. Flat top-down shape, no side view, no perspective, "
            "no visible side walls, no horizon. Chunky, tall silhouette: the turret height is about "
            "48% of its width. Left half: larger layered angular steel-blue armored turret base "
            "seen from above, with a circular turret ring, a big round glowing cyan energy core "
            "lens, a second smaller cyan lens at the rear, rivets, panel seams and a rear sensor fin. "
            "Right half: long twin electromagnetic rail barrel seen from above, with a glowing cyan "
            "energy channel between the rails, small diamond energy nodes, three reinforcing steel "
            "clamps along the barrel and a thicker blocky muzzle with cyan vents. Clean cel-shaded "
            "cartoon game art, thick dark navy outlines, crisp highlights, metallic gradients, "
            "matching top-down space shooter module sprites. Wide horizontal composition: the "
            "turret spans about 82% of the image width. No floor, no cast shadow, no green "
            "reflections, no glow outside the silhouette, no text, no logo, no watermark, no other "
            "objects. Tier 2: medium upgraded model."
        ),
    },
    "railgun_tier3": {
        "raw": "td_railgun_tier3.png",
        "target_height": 29.0,
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi railgun turret pointing to the right, isolated on a flat uniform pure "
            "chroma green (#00FF00) background. Flat top-down shape, no side view, no perspective, "
            "no visible side walls, no horizon. Massive, tall silhouette: the turret height is about "
            "54% of its width. Left half: broad massive layered angular steel-blue armored turret "
            "base seen from above, with gold trim, a circular turret ring, a big round glowing cyan "
            "energy core lens in a gold bezel, a second glowing cyan core lens at the rear, rivets, "
            "panel seams and a rear sensor fin. Right half: long heavy twin electromagnetic rail "
            "barrel seen from above, with a glowing cyan energy channel between the rails, diamond "
            "energy nodes, gold-trimmed reinforcement clamps along the barrel and a heavy "
            "gold-accented blocky muzzle with cyan vents. Clean cel-shaded cartoon game art, thick "
            "dark navy outlines, crisp highlights, metallic gradients, matching top-down space "
            "shooter module sprites. Wide horizontal composition: the turret spans about 84% of the "
            "image width. No floor, no cast shadow, no green reflections, no glow outside the "
            "silhouette, no text, no logo, no watermark, no other objects. Tier 3: heavy top-tier "
            "model."
        ),
    },
    "scatter_tier1": {
        "raw": "td_scatter_tier1.png",
        "target_height": 23.5,
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi scatter cannon turret pointing to the right, isolated on a flat uniform "
            "pure chroma green (#00FF00) background. Flat top-down shape, no side view, no "
            "perspective, no visible side walls, no horizon. Very long and low silhouette: the "
            "turret is much longer than tall, its height is about 38% of its width; long barrels "
            "extend far to the right and take more than half of the turret length. Left half: "
            "compact layered angular dark gunmetal-iron armored turret base seen from above, with "
            "orange armor plates, a circular turret ring around a round glowing orange furnace core "
            "behind a protective metal grate seen from above, yellow-and-black hazard stripes, "
            "rivets, a rear ammo drum holding two brass shells. Right half: two long gunmetal "
            "shotgun barrels stacked side by side seen from above, slim tubes with flared muzzles, "
            "cooling bands and glowing orange heat vents inside the bores. Clean cel-shaded cartoon "
            "game art, thick dark outlines, crisp highlights, metallic gradients, matching top-down "
            "space shooter module sprites. Wide horizontal composition: the turret spans about 84% "
            "of the image width and fits low in the frame. No floor, no cast shadow, no green "
            "reflections, no glow outside the silhouette, no text, no logo, no watermark, no other "
            "objects. Tier 1: light compact model."
        ),
    },
    "scatter_tier2": {
        "raw": "td_scatter_tier2.png",
        "target_height": 25.5,
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi scatter cannon turret pointing to the right, isolated on a flat uniform "
            "pure chroma green (#00FF00) background. Flat top-down shape, no side view, no "
            "perspective, no visible side walls, no horizon. Very long and low silhouette: the "
            "turret is much longer than tall, its height is about 40% of its width; long barrels "
            "extend far to the right and take more than half of the turret length. Left half: "
            "layered angular dark gunmetal-iron armored turret base seen from above, with orange "
            "armor plates, a circular turret ring around a round glowing orange furnace core behind "
            "a protective metal grate seen from above, yellow-and-black hazard stripes, rivets. "
            "Right half: three long gunmetal shotgun barrels stacked side by side seen from above, "
            "slim tubes with flared muzzles, cooling bands and glowing orange heat vents inside the "
            "bores. Clean cel-shaded cartoon game art, thick dark outlines, crisp highlights, "
            "metallic gradients, matching top-down space shooter module sprites. Wide horizontal "
            "composition: the turret spans about 84% of the image width and fits low in the frame. "
            "No floor, no cast shadow, no green reflections, no glow outside the silhouette, no "
            "text, no logo, no watermark, no other objects. Tier 2: medium upgraded model."
        ),
    },
    "scatter_tier3": {
        "raw": "td_scatter_tier3_v2.png",
        "target_height": 31.0,
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi scatter cannon turret pointing to the right, isolated on a flat uniform "
            "pure chroma green (#00FF00) background. Flat top-down shape, no side view, no "
            "perspective, no visible side walls, no horizon. The turret fills most of the frame: "
            "about 86% of the image width and about 58% of the image height, a long heavy "
            "silhouette. Left half: massive layered angular dark gunmetal-iron armored turret base "
            "seen from above, with bold orange armor plates and gold trim, a circular turret ring "
            "around a large round glowing orange furnace core behind a protective metal grate seen "
            "from above, yellow-and-black hazard stripes, rivets, and a large rear ammo drum "
            "holding four brass shells. Right half: four long gunmetal shotgun barrels stacked side "
            "by side seen from above, clearly separated parallel tubes with flared muzzles, gold "
            "cooling bands and glowing orange heat vents inside the bores. Clean cel-shaded cartoon "
            "game art, thick dark outlines, crisp highlights, metallic gradients, matching top-down "
            "space shooter module sprites. No floor, no cast shadow, no green reflections, no glow "
            "outside the silhouette, no text, no logo, no watermark, no other objects. Tier 3: "
            "heavy top-tier model with four barrels."
        ),
    },
    "tesla_tier1": {
        "raw": "td_tesla_tier1_v3.png",
        "target_height": 24.5,
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi Tesla coil turret pointing to the right, isolated on a flat uniform pure "
            "chroma green (#00FF00) background. Flat top-down shape, no side view, no perspective, "
            "no visible side walls, no horizon. The turret fills about 80% of the image width and "
            "about 52% of the image height: a low, compact silhouette. Left half: layered angular "
            "indigo-violet armored turret base seen from above, with a circular turret ring around "
            "a big round glowing violet energy core lens, rivets, panel seams and a copper capacitor "
            "cylinder at the rear. Middle: thick round copper coil stack seen from above. Right "
            "half: a twin-prong steel tuning fork with copper tips extending to the right around a "
            "glowing violet orb, with bright white-blue electric arcs between the prongs and the "
            "orb. Clean cel-shaded cartoon game art, thick dark outlines, crisp highlights, metallic "
            "gradients, matching top-down space shooter module sprites. No floor, no cast shadow, no "
            "green reflections, no glow outside the silhouette, no text, no logo, no watermark, no "
            "other objects. Tier 1: light compact model."
        ),
    },
    "tesla_tier2": {
        "raw": "td_tesla_tier2.png",
        "target_height": 27.0,
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi Tesla coil turret pointing to the right, isolated on a flat uniform pure "
            "chroma green (#00FF00) background. Flat top-down shape, no side view, no perspective, "
            "no visible side walls, no horizon. Long and low silhouette: the turret is longer than "
            "tall, its height is about 46% of its width. Left half: larger layered angular "
            "indigo-violet armored turret base seen from above, with a circular turret ring around "
            "a big round glowing violet energy core lens, rivets, panel seams and two copper "
            "capacitor cylinders at the rear. Middle: four round copper coil stacks seen from above "
            "arranged along the horizontal axis. Right half: a wider twin-prong steel tuning fork "
            "with copper tips extending to the right around a large glowing violet orb, with bright "
            "white-blue electric arcs between the prongs and the orb. Clean cel-shaded cartoon game "
            "art, thick dark outlines, crisp highlights, metallic gradients, matching top-down "
            "space shooter module sprites. Wide horizontal composition: the turret spans about 84% "
            "of the image width and fits low in the frame. No floor, no cast shadow, no green "
            "reflections, no glow outside the silhouette, no text, no logo, no watermark, no other "
            "objects. Tier 2: medium upgraded model."
        ),
    },
    "tesla_tier3": {
        "raw": "td_tesla_tier3_v2.png",
        "target_height": 30.5,
        "prompt": (
            "2D game sprite seen from directly above, orthographic top-down bird's-eye view, "
            "of one sci-fi Tesla coil turret pointing to the right, isolated on a flat uniform pure "
            "chroma green (#00FF00) background. Flat top-down shape, no side view, no perspective, "
            "no visible side walls, no horizon. The turret fills most of the frame: about 82% of "
            "the image width and about 62% of the image height, a thick chunky silhouette. Left "
            "half: massive layered angular indigo-violet armored turret base seen from above, with "
            "gold trim, a circular turret ring around a big round glowing violet energy core lens "
            "in a gold bezel, rivets, panel seams, a rear sensor fin and two copper capacitor "
            "cylinders at the rear. Middle: five thick round copper and brass coil stacks seen from "
            "above arranged along the horizontal axis. Right half: a wide thick twin-prong steel "
            "tuning fork with gold tips extending to the right around a large glowing violet orb, "
            "with bright white-blue electric arcs between the prongs and the orb. Clean cel-shaded "
            "cartoon game art, thick dark outlines, crisp highlights, metallic gradients, matching "
            "top-down space shooter module sprites. No floor, no cast shadow, no green reflections, "
            "no glow outside the silhouette, no text, no logo, no watermark, no other objects. "
            "Tier 3: heavy top-tier model."
        ),
    },
}


def key_green(path: Path) -> np.ndarray:
    """Détoure un fond vert chroma et renvoie une image RGBA."""
    rgb = np.asarray(Image.open(path).convert("RGB"), dtype=np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    green = g - np.maximum(r, b)
    sample = np.concatenate([rgb[:6].reshape(-1, 3), rgb[-6:].reshape(-1, 3),
                             rgb[:, :6].reshape(-1, 3), rgb[:, -6:].reshape(-1, 3)])
    bg = np.median(sample, axis=0)
    bg_g = float(bg[1] - max(bg[0], bg[2]))
    t_hi = 0.72 * bg_g
    t_lo = 0.03 * bg_g
    alpha = np.clip((t_hi - green) / (t_hi - t_lo), 0.0, 1.0)
    # Dé-mélange du fond vert sur les pixels de bord, puis désaturation du vert.
    a = alpha[..., None]
    safe = np.maximum(a, 1e-4)
    fg = np.where(a > 0.0, (rgb - (1.0 - a) * bg) / safe, 0.0)
    fg = np.clip(fg, 0.0, 255.0)
    spill = fg[..., 1] > np.maximum(fg[..., 0], fg[..., 2])
    fg[..., 1] = np.where(spill, np.maximum(fg[..., 0], fg[..., 2]), fg[..., 1])
    # Retire les composantes isolées (bruit de fond).
    labels, count = ndimage.label(alpha > 0.12)
    if count > 1:
        areas = ndimage.sum(np.ones_like(alpha), labels, range(1, count + 1))
        keep = np.zeros(count + 1, dtype=bool)
        keep[1:] = areas >= 40
        alpha = np.where(keep[labels], alpha, 0.0)
    alpha = np.where(alpha < 0.03, 0.0, alpha)
    out = np.zeros((*alpha.shape, 4), dtype=np.uint8)
    out[..., :3] = np.clip(fg + 0.5, 0, 255).astype(np.uint8)
    out[..., 3] = np.clip(alpha * 255.0 + 0.5, 0, 255).astype(np.uint8)
    out[out[..., 3] == 0, :3] = 0
    return out


def dense_rect(rgba: np.ndarray, min_pixels: int = 8) -> tuple[int, int, int, int]:
    """Même boîte utile que `HangarAssets._dense_used_rect` (alpha > 12)."""
    opaque = rgba[..., 3] > 12
    cols = opaque.sum(axis=0)
    rows = opaque.sum(axis=1)
    xs = np.where(cols >= min_pixels)[0]
    ys = np.where(rows >= min_pixels)[0]
    if len(xs) == 0 or len(ys) == 0:
        return 0, 0, rgba.shape[1], rgba.shape[0]
    return int(xs[0]), int(ys[0]), int(xs[-1] - xs[0] + 1), int(ys[-1] - ys[0] + 1)


def alpha_bbox(rgba: np.ndarray, threshold: int = 16) -> tuple[int, int, int, int]:
    ys, xs = np.where(rgba[..., 3] >= threshold)
    if len(xs) == 0:
        return 0, 0, rgba.shape[1], rgba.shape[0]
    x0, y0 = int(xs.min()), int(ys.min())
    return x0, y0, int(xs.max() - x0 + 1), int(ys.max() - y0 + 1)


def despill_final(arr: np.ndarray) -> np.ndarray:
    """Supprime tout excès de vert résiduel après la réduction LANCZOS."""
    out = arr.copy()
    visible = out[..., 3] > 0
    r = out[..., 0].astype(np.int16)
    g = out[..., 1].astype(np.int16)
    b = out[..., 2].astype(np.int16)
    limit = np.maximum(r, b)
    out[..., 1] = np.where(visible & (g > limit), limit, g).astype(np.uint8)
    out[~visible, :3] = 0
    return out


def build_one(name: str, info: dict, raw_dir: Path, out_dir: Path) -> None:
    src = raw_dir / info["raw"]
    if not src.is_file():
        raise SystemExit(f"{name}: rendu brut absent : {src}")
    rgba = key_green(src)
    dx, dy, dw, dh = dense_rect(rgba)
    natural_h = 60.0 * dh / dw
    y_corr = float(info["target_height"]) / natural_h
    if not 0.85 <= y_corr <= 1.15:
        raise SystemExit(f"{name}: correction verticale trop forte {y_corr:.3f}")
    # Boîte visible (garde les lueurs faibles) avec 3 px de marge.
    ax, ay, aw, ah = alpha_bbox(rgba, threshold=4)
    x0 = max(0, ax - 3)
    y0 = max(0, ay - 3)
    x1 = min(rgba.shape[1], ax + aw + 3)
    y1 = min(rgba.shape[0], ay + ah + 3)
    # Échelle horizontale : largeur dense ~500 px, image entière dans 512
    # avec au moins 4 px transparents de chaque côté.
    sx = min(OUT_DENSE_WIDTH / dw, (OUT_WIDTH - 8) / (x1 - x0))
    sy = sx * y_corr
    new_w = max(1, int(round((x1 - x0) * sx)))
    new_h = max(1, int(round((y1 - y0) * sy)))
    crop = Image.fromarray(rgba[y0:y1, x0:x1], "RGBA")
    resized = crop.convert("RGBa").resize((new_w, new_h), Image.LANCZOS).convert("RGBA")
    arr = np.asarray(resized).copy()
    arr[arr[..., 3] < 10, 3] = 0
    resized = Image.fromarray(despill_final(arr), "RGBA")
    paste_x = (OUT_WIDTH - new_w) // 2
    paste_y = 2
    canvas = Image.new("RGBA", (OUT_WIDTH, new_h + 4), (0, 0, 0, 0))
    canvas.alpha_composite(resized, (paste_x, paste_y))
    check = np.asarray(canvas)
    fdx, fdy, fdw, fdh = dense_rect(check)
    fh = 60.0 * fdh / fdw
    if not 22.0 <= fh <= 34.0:
        raise SystemExit(f"{name}: hauteur hors plage {fh:.2f}")
    out_path = out_dir / f"{name}.png"
    canvas.save(out_path, optimize=True)
    print(f"{out_path} : {canvas.width}x{canvas.height} dense={fdw}x{fdh} "
          f"gameH={fh:.2f}px y_corr={y_corr:.3f}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--raw", required=True, type=Path,
                        help="dossier des rendus bruts Gemini (td_*.png)")
    parser.add_argument("--out", type=Path, default=ROOT / "assets" / "sprites",
                        help="dossier de sortie (défaut : assets/sprites)")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    for name, info in TURRETS.items():
        build_one(name, info, args.raw, args.out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
