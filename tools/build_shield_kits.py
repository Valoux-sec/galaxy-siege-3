#!/usr/bin/env python3
"""Génère les boucliers HD originaux des niveaux 11 à 20.

Usage : python tools/build_shield_kits.py

Produit, dans assets/sprites/ :
- shield11.png à shield20.png (SHIELD, type 20) ;
- protoshield11.png à protoshield20.png (PROTOSHIELD, type 40).

Images 1024 x 1024 RGBA, dessin vectoriel supersample 2x, fond transparent.
Le canevas entier est dessiné à 50 px par le jeu : le disque occupe donc
presque tout le canevas, sans marge, comme les niveaux 1 à 10 fournis.
"""

from __future__ import annotations

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "sprites"
SIZE = 1024
SS = 2
W = SIZE * SS
CX = CY = W / 2.0
HALF = W / 2.0
TAU = math.tau


def C(hexstr: str, mul: float = 1.0):
    hexstr = hexstr.lstrip("#")
    vals = [int(hexstr[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return np.clip(np.array(vals, np.float32) * mul, 0.0, 1.0)


def smoothstep(e0: float, e1: float, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def blur(m: np.ndarray, radius: float) -> np.ndarray:
    img = Image.fromarray(np.clip(m * 255.0, 0, 255).astype(np.uint8))
    return np.asarray(img.filter(ImageFilter.GaussianBlur(radius)), np.float32) / 255.0


def smooth_noise(rng: np.random.RandomState, cells: int = 7,
                 octaves: int = 3, aspect: float = 1.0) -> np.ndarray:
    total = np.zeros((W, W), np.float32)
    amp = 1.0
    norm = 0.0
    c = cells
    for _ in range(octaves):
        grid = rng.rand(c, max(2, int(round(c * aspect)))).astype(np.float32)
        img = Image.fromarray(grid).resize((W, W), Image.BICUBIC)
        total += np.asarray(img, np.float32) * amp
        norm += amp
        amp *= 0.5
        c *= 2
    return np.clip(total / norm, 0.0, 1.0)


def gradient_stops(t: np.ndarray, stops) -> np.ndarray:
    out = np.empty(t.shape + (3,), np.float32)
    out[...] = stops[0][1]
    for i in range(len(stops) - 1):
        p0, c0 = stops[i]
        p1, c1 = stops[i + 1]
        f = np.clip((t - p0) / max(1e-6, p1 - p0), 0.0, 1.0)
        f = (f * f * (3.0 - 2.0 * f))[..., None]
        a0 = np.asarray(c0, np.float32)
        a1 = np.asarray(c1, np.float32)
        blend = a0 * (1.0 - f) + a1 * f
        out = np.where((t >= p0)[..., None], blend, out)
    return out.astype(np.float32)


def mask_line(points, width: float) -> np.ndarray:
    img = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(img)
    pts = [(float(x), float(y)) for x, y in points]
    w = max(1, int(round(width)))
    d.line(pts, fill=255, width=w, joint="curve")
    r = w / 2.0
    for x, y in (pts[0], pts[-1]):
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    return np.asarray(img, np.float32) / 255.0


def mask_polys(poly_list) -> np.ndarray:
    img = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(img)
    for pts in poly_list:
        d.polygon([(float(x), float(y)) for x, y in pts], fill=255)
    return np.asarray(img, np.float32) / 255.0


def mask_circle(cx: float, cy: float, r: float) -> np.ndarray:
    x0, y0 = int(math.floor(cx - r)) - 1, int(math.floor(cy - r)) - 1
    x1, y1 = int(math.ceil(cx + r)) + 1, int(math.ceil(cy + r)) + 1
    x0, y0 = max(0, x0), max(0, y0)
    x1, y1 = min(W, x1), min(W, y1)
    if x1 <= x0 or y1 <= y0:
        return np.zeros((W, W), np.float32)
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    dd = np.sqrt((xx + 0.5 - cx) ** 2 + (yy + 0.5 - cy) ** 2)
    m = np.zeros((W, W), np.float32)
    m[y0:y1, x0:x1] = np.clip(r - dd + 0.5, 0.0, 1.0)
    return m


def regular_poly(cx: float, cy: float, r: float, sides: int, phase: float):
    return [(cx + r * math.cos(phase + TAU * k / sides),
             cy + r * math.sin(phase + TAU * k / sides)) for k in range(sides)]


def ellipse_local(u: float, v: float, ru: float, rv: float, steps: int = 20):
    return [(u + ru * math.cos(TAU * k / steps), v + rv * math.sin(TAU * k / steps))
            for k in range(steps)]


class Canvas:
    def __init__(self, outer: float, seed: int):
        self.outer = outer
        self.seed = seed
        self.p = np.zeros((W, W, 4), np.float32)
        self.glow = np.zeros((W, W, 3), np.float32)
        yy, xx = np.mgrid[0:W, 0:W].astype(np.float32)
        self.px = xx + 0.5
        self.py = yy + 0.5
        self.u = (self.px - CX) / (outer * HALF)
        self.v = (self.py - CY) / (outer * HALF)
        self.rn = np.sqrt(self.u * self.u + self.v * self.v)
        self.theta = np.arctan2(self.v, self.u)
        self.light = np.clip(0.54 - 0.44 * (self.u * 0.55 + self.v * 0.83),
                             0.0, 1.0).astype(np.float32)
        self.Rpx = outer * HALF

    def mask_bbox(self, m: np.ndarray):
        rows = np.flatnonzero(m.max(axis=1) > 1e-4)
        if rows.size == 0:
            return None
        cols = np.flatnonzero(m.max(axis=0) > 1e-4)
        return int(rows[0]), int(rows[-1]) + 1, int(cols[0]), int(cols[-1]) + 1

    def composite(self, mask, rgb, alpha: float = 1.0, box=None):
        m = mask if isinstance(mask, np.ndarray) else np.asarray(mask, np.float32)
        if m.dtype != np.float32:
            m = m.astype(np.float32, copy=False)
        if m.max() > 1.5:
            m = m / 255.0
        if alpha != 1.0:
            m = m * alpha
        if m.ndim == 3:
            y0, y1 = 0, W
            x0, x1 = 0, W
        else:
            if box is None:
                box = self.mask_bbox(m)
            if box is None:
                return
            y0, y1, x0, x1 = box
        col = np.asarray(rgb, np.float32)
        if col.ndim == 1:
            col_s = col.reshape(1, 1, 3)
        elif col.shape[0] == W and col.shape[1] == W:
            col_s = col[y0:y1, x0:x1]
        else:
            col_s = col
        sub = self.p[y0:y1, x0:x1]
        if m.ndim == 2:
            ms = m[y0:y1, x0:x1]
            ms3 = ms[..., None]
            sub[..., :3] *= (1.0 - ms3)
            sub[..., :3] += col_s * ms3
            sub[..., 3] *= (1.0 - ms)
            sub[..., 3] += ms
        else:
            sub[...] = m * col + sub * (1.0 - m[..., 3:4])

    def emission(self, mask: np.ndarray, rgb, strength: float = 1.0, box=None):
        col = np.asarray(rgb, np.float32)
        if col.ndim == 1:
            col = col.reshape(1, 1, 3)
        m = mask if isinstance(mask, np.ndarray) else np.asarray(mask, np.float32)
        if m.ndim == 3:
            self.glow += m * col * strength
            return
        if box is None:
            box = self.mask_bbox(m)
        if box is None:
            return
        y0, y1, x0, x1 = box
        self.glow[y0:y1, x0:x1] += m[y0:y1, x0:x1, None] * col * strength

    def soft_glow(self, cx: float, cy: float, radius: float, rgb, strength: float):
        rad = max(1.0, radius)
        x0 = max(0, int(cx - rad))
        x1 = min(W, int(cx + rad) + 1)
        y0 = max(0, int(cy - rad))
        y1 = min(W, int(cy + rad) + 1)
        if x1 <= x0 or y1 <= y0:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        dd = np.sqrt((xx + 0.5 - cx) ** 2 + (yy + 0.5 - cy) ** 2)
        g = np.clip(1.0 - dd / rad, 0.0, 1.0) ** 2
        col = np.asarray(rgb, np.float32)
        self.glow[y0:y1, x0:x1] += g[..., None] * col.reshape(1, 1, 3) * strength

    def polar_px(self, r: float, a: float):
        return (CX + r * math.cos(a) * self.Rpx, CY + r * math.sin(a) * self.Rpx)

    def local_px(self, angle: float, pts_uv):
        ca, sa = math.cos(angle), math.sin(angle)
        out = []
        for u, v in pts_uv:
            out.append((CX + (u * ca - v * sa) * self.Rpx,
                        CY + (u * sa + v * ca) * self.Rpx))
        return out

    def arc_poly(self, r0: float, r1: float, a0: float, a1: float, steps: int = 28):
        outer = [self.polar_px(r1, a0 + (a1 - a0) * i / steps) for i in range(steps + 1)]
        inner = [self.polar_px(r0, a1 + (a0 - a1) * i / steps) for i in range(steps + 1)]
        return outer + inner

    def arc_mask(self, r0: float, r1: float, a0: float, a1: float) -> np.ndarray:
        return mask_polys([self.arc_poly(r0, r1, a0, a1)])

    def ring_line(self, r: float, a0: float, a1: float, width: float,
                  steps: int = 36) -> np.ndarray:
        pts = [self.polar_px(r, a0 + (a1 - a0) * i / steps) for i in range(steps + 1)]
        return mask_line(pts, width * self.Rpx)

    def spoke_line(self, angle: float, u0: float, u1: float, width: float) -> np.ndarray:
        p0 = self.local_px(angle, [(u0, 0.0)])[0]
        p1 = self.local_px(angle, [(u1, 0.0)])[0]
        return mask_line([p0, p1], width * self.Rpx)

    def annulus(self, r0: float, r1: float, aa: float = 0.0018) -> np.ndarray:
        return smoothstep(r0 - aa, r0 + aa, self.rn) * \
            (1.0 - smoothstep(r1 - aa, r1 + aa, self.rn))


def metal_rgb(cv: Canvas, base: np.ndarray, lo: float = 0.34,
              hi: float = 1.42) -> np.ndarray:
    return np.clip(base[None, None, :] * (lo + (hi - lo) * cv.light[..., None]),
                   0.0, 1.0)


def composite_sub(cv: Canvas, ms: np.ndarray, col, box, alpha: float = 1.0):
    y0, y1, x0, x1 = box
    if alpha != 1.0:
        ms = ms * alpha
    sub = cv.p[y0:y1, x0:x1]
    col_arr = np.asarray(col, np.float32)
    col_v = col_arr if col_arr.ndim == 3 else col_arr.reshape(1, 1, 3)
    ms3 = ms[..., None]
    sub[..., :3] *= (1.0 - ms3)
    sub[..., :3] += col_v * ms3
    sub[..., 3] *= (1.0 - ms)
    sub[..., 3] += ms


def fill_bevel(cv: Canvas, mask: np.ndarray, base: np.ndarray,
               outline: bool = True, lo: float = 0.32, hi: float = 1.40,
               bevel: float = 0.0035, outline_col=None, alpha: float = 1.0,
               bevel_alpha: float = 1.0, light_boost: float = 0.0) -> None:
    """Remplit un masque avec un métal éclairé et un biseau clair/sombre."""
    box = cv.mask_bbox(mask)
    if box is None:
        return
    y0, y1, x0, x1 = box
    light = cv.light[y0:y1, x0:x1, None]
    col = np.clip(base[None, None, :] * (lo + (hi - lo) * light), 0.0, 1.0)
    composite_sub(cv, mask[y0:y1, x0:x1], col, box, alpha)
    if bevel > 0.0:
        mb = blur(mask, bevel * W)
        ms = mask[y0:y1, x0:x1]
        band = np.clip((ms - mb[y0:y1, x0:x1]) * 2.5, 0.0, 1.0) * ms
        edge_rgb = np.clip(
            base[None, None, :] * (0.30 + 2.85 * light)
            + (0.22 + light_boost) * light, 0.0, 1.0)
        y0e, y1e, x0e, x1e = box
        sub = cv.p[y0e:y1e, x0e:x1e]
        a_band = (band * bevel_alpha * alpha)[..., None]
        sub[..., :3] = sub[..., :3] * (1.0 - a_band) + edge_rgb * a_band
        sub[..., 3] = sub[..., 3] * (1.0 - a_band[..., 0]) + a_band[..., 0]
    if outline:
        grow = blur(mask, 0.0021 * W)
        outer = np.clip((grow - mask) * 2.6, 0.0, 1.0)
        col_o = outline_col if outline_col is not None else C("#07111c")
        composite_sub(cv, outer[y0:y1, x0:x1], col_o, box, alpha)


SHIELD_METAL = {
    "base": C("#525f73"), "light": C("#7f8da2"), "dark": C("#303a49"),
    "plate": C("#667489"), "outline": C("#07111c"), "gold": C("#d9a441"),
}
SHIELD_PAL = {
    "core": C("#f0ffff"), "bright": C("#74ecff"), "mid": C("#19b8e2"),
    "deep": C("#0a567f"), "wall": C("#c8f8ff"), "violet": C("#b08cff"),
}
PROTO_METAL = {
    "base": C("#4b594f"), "light": C("#7a8a78"), "dark": C("#2b3731"),
    "plate": C("#5d6d60"), "outline": C("#06110c"), "gold": C("#cba04c"),
}
PROTO_PAL = {
    "core": C("#f4ffd6"), "bright": C("#9bff5c"), "mid": C("#3bd33e"),
    "deep": C("#0e5c2b"), "wall": C("#d2ff96"), "gold": C("#e0b254"),
}


def draw_sparks(cv: Canvas, rng: np.random.RandomState, pal: dict,
                count: int, size: float = 0.006) -> None:
    for _ in range(count):
        a = rng.rand() * TAU
        rad = math.sqrt(rng.rand()) * 0.78 * cv.Rpx
        cx = CX + math.cos(a) * rad
        cy = CY + math.sin(a) * rad
        rr = cv.Rpx * size * (0.45 + rng.rand() * 1.15)
        m = mask_circle(cx, cy, rr)
        cv.composite(m, pal["core"], 0.9)
        cv.soft_glow(cx, cy, rr * 6.0 + 5.0, pal["bright"], 0.85)


def shield_energy(cv: Canvas, rng: np.random.RandomState, pal: dict,
                  rings, rays_k: int, ray_phase: float, swirl,
                  sparks: int = 8, extra_arcs=()) -> None:
    re = 0.845
    m = 1.0 - smoothstep(re - 0.0025, re + 0.0025, cv.rn)
    t = np.clip(cv.rn / re, 0.0, 1.0)
    col = gradient_stops(t, [
        (0.0, pal["core"]), (0.15, pal["core"] * 0.95),
        (0.30, pal["bright"]), (0.58, pal["mid"]),
        (0.86, pal["deep"]), (1.0, pal["deep"] * 0.60),
    ])
    noise = smooth_noise(rng, cells=7, octaves=3)
    col = col * (0.80 + 0.38 * noise[..., None])
    sw = np.sin(swirl[0] * cv.theta + t * swirl[1] + noise * swirl[2]
                + swirl[3])
    col += pal["bright"][None, None, :] * (
        swirl[4] * np.clip(sw, 0.0, 1.0) * (1.0 - 0.45 * t))[..., None]
    rays = np.clip(np.cos(rays_k * cv.theta + ray_phase + noise * 1.6),
                   0.0, 1.0) ** 8
    col += pal["bright"][None, None, :] * (
        0.22 * rays * smoothstep(0.10, 0.86, t))[..., None]
    for rr, ww, inten in rings:
        dd = np.abs(t - rr)
        line = np.clip(1.0 - dd / ww, 0.0, 1.0) ** 1.6
        halo = np.exp(-(dd / (ww * 3.2)) ** 2)
        col += pal["bright"][None, None, :] * (line * 0.72 * inten)[..., None]
        col += pal["core"][None, None, :] * (halo * 0.26 * inten)[..., None]
    edge = smoothstep(0.66, 1.0, t)
    col *= (1.0 - 0.52 * edge)[..., None]
    col *= (1.0 - 0.30 * smoothstep(0.92, 1.0, t))[..., None]
    cv.composite(m, np.clip(col, 0.0, 1.0))
    cv.emission(np.clip(col - 0.34, 0.0, 1.0) * m[..., None], np.ones(3, np.float32),
                0.42)
    # arcs d'énergie orbitaux (halo interne)
    for rr, a0, a1, wdt, col_key in extra_arcs:
        stroke = cv.ring_line(rr, a0, a1, wdt) * m
        core_col = pal[col_key]
        cv.composite(stroke, pal["core"], 0.85)
        cv.emission(blur(stroke, 0.010 * W) * 2.2 + stroke * 0.8, core_col, 0.55)
    draw_sparks(cv, rng, pal, sparks, size=0.0055)


def proto_energy(cv: Canvas, rng: np.random.RandomState, pal: dict,
                 cell_size: float, wall_w: float, vein_arcs: int = 3,
                 sparks: int = 6, ring_glow=()) -> None:
    re = 0.855
    m = 1.0 - smoothstep(re - 0.0025, re + 0.0025, cv.rn)
    t = np.clip(cv.rn / re, 0.0, 1.0)
    col = gradient_stops(t, [
        (0.0, pal["core"] * 0.92), (0.20, pal["bright"]),
        (0.52, pal["mid"]), (0.84, pal["deep"]), (1.0, pal["deep"] * 0.55),
    ])
    noise = smooth_noise(rng, cells=8, octaves=2)
    col = col * (0.78 + 0.36 * noise[..., None])
    col *= (1.0 - 0.50 * smoothstep(0.64, 1.0, t))[..., None]
    cv.composite(m, np.clip(col, 0.0, 1.0))
    # nid d'abeille
    ov = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    s = cell_size * cv.Rpx
    span = int(re * cv.Rpx / (1.5 * s)) + 2
    cells = []
    for q in range(-span, span + 1):
        for r_ in range(-span, span + 1):
            cx0 = 1.5 * s * q
            cy0 = math.sqrt(3.0) * s * (r_ + q * 0.5)
            dist = math.hypot(cx0, cy0)
            if dist > re * cv.Rpx + s * 0.35:
                continue
            cells.append((cx0, cy0, dist / cv.Rpx, rng.rand()))
    verts_all = []
    for cx0, cy0, rn_c, h in cells:
        tt = min(1.0, rn_c / (re * 0.94))
        base = gradient_stops(np.array([tt], np.float32), [
            (0.0, pal["bright"] * 1.02), (0.5, pal["mid"]),
            (1.0, pal["deep"] * 0.78)])[0]
        jit = 0.80 + 0.42 * h
        fill = np.clip(base * jit + pal["bright"] * 0.10, 0.0, 1.0)
        a_fill = int(178 + 48 * h)
        verts = [(CX + cx0 + s * 0.90 * math.cos(math.radians(60 * k)),
                  CY + cy0 + s * 0.90 * math.sin(math.radians(60 * k)))
                 for k in range(6)]
        d.polygon(verts, fill=(int(fill[0] * 255), int(fill[1] * 255),
                               int(fill[2] * 255), a_fill))
        verts_all.append([(CX + cx0 + s * 0.95 * math.cos(math.radians(60 * k)),
                           CY + cy0 + s * 0.95 * math.sin(math.radians(60 * k)))
                          for k in range(6)])
    walls_img = Image.new("L", (W, W), 0)
    wd = ImageDraw.Draw(walls_img)
    ww = max(2, int(round(wall_w * s)))
    for verts in verts_all:
        wd.line(verts + [verts[0]], fill=255, width=ww, joint="curve")
    ov_a = np.asarray(ov, np.float32) / 255.0
    cv.composite(ov_a[..., 3] * m, ov_a[..., :3])
    wall = np.asarray(walls_img, np.float32) / 255.0
    wall_soft = blur(wall, 0.0040 * W)
    wall_glow = np.clip(wall * 0.72 + wall_soft * 0.55, 0.0, 1.0) * m
    cv.composite(wall_glow, np.clip(pal["wall"][None, None, :] * 0.95, 0.0, 1.0), 0.92)
    cv.emission(wall_glow, pal["wall"], 0.26)
    for rr, inten in ring_glow:
        dd = np.abs(t - rr)
        halo = np.exp(-(dd / 0.045) ** 2)
        cv.composite(m * halo, pal["bright"], 0.16 * inten)
    for _ in range(vein_arcs):
        rr = 0.22 + 0.58 * rng.rand()
        a0 = rng.rand() * TAU
        span_a = 0.5 + rng.rand() * 1.1
        wdt = 0.0035 + rng.rand() * 0.004
        stroke = cv.ring_line(rr, a0, a0 + span_a, wdt) * m
        cv.composite(stroke, pal["core"], 0.72)
        cv.emission(blur(stroke, 0.005 * W) * 1.8 + stroke * 0.6,
                    pal["bright"], 0.48)
    draw_sparks(cv, rng, pal, sparks, size=0.0055)


def draw_gem(cv: Canvas, r: float, a: float, size: float, color,
             gold=None, sides: int = 6, phase: float = 0.0) -> None:
    cx, cy = cv.polar_px(r, a)
    if gold is not None:
        bez = mask_polys([regular_poly(cx, cy, size * 1.38 * cv.Rpx, sides,
                                      a + phase)])
        fill_bevel(cv, bez, gold, bevel=0.0020, lo=0.42, hi=1.55)
    m = mask_polys([regular_poly(cx, cy, size * cv.Rpx, sides, a + phase)])
    col = np.clip(color[None, None, :] * (0.68 + 0.85 * cv.light[..., None])
                  + 0.10 * cv.light[..., None], 0.0, 1.0)
    cv.composite(m, col)
    hl = mask_circle(cx - size * cv.Rpx * 0.26, cy - size * cv.Rpx * 0.28,
                     size * cv.Rpx * 0.34) * m
    cv.composite(hl, C("#ffffff"), 0.62)
    grow = blur(m, 0.0012 * W)
    cv.composite(np.clip((grow - m) * 2.2, 0.0, 1.0), C("#07111c"), 0.9)
    cv.emission(m, color, 0.16)
    cv.soft_glow(cx, cy, size * cv.Rpx * 3.2, color, 0.9)


def draw_stud(cv: Canvas, r: float, a: float, size: float, metal: dict,
              gold=None, color=None) -> None:
    cx, cy = cv.polar_px(r, a)
    base = gold if gold is not None else metal["light"]
    m = mask_circle(cx, cy, size * cv.Rpx)
    fill_bevel(cv, m, base, bevel=0.0022, lo=0.40, hi=1.58)
    inner = mask_circle(cx, cy, size * cv.Rpx * 0.44)
    if color is not None:
        col = np.clip(color[None, None, :] * (0.7 + 0.55 * cv.light[..., None]),
                      0.0, 1.0)
        cv.composite(inner, col, 0.95)
        cv.composite(mask_circle(cx - size * cv.Rpx * 0.12,
                                 cy - size * cv.Rpx * 0.13,
                                 size * cv.Rpx * 0.16), C("#ffffff"), 0.65)
        cv.emission(inner, color, 0.14)
        cv.soft_glow(cx, cy, size * cv.Rpx * 3.0, color, 0.8)
    else:
        cv.composite(inner, metal_rgb(cv, metal["dark"], 0.30, 1.15), 0.92)
        cv.composite(mask_circle(cx - size * cv.Rpx * 0.11,
                                 cy - size * cv.Rpx * 0.12,
                                 size * cv.Rpx * 0.19), C("#cfd8e6"), 0.5)


def draw_rim(cv: Canvas, cfg: dict, metal: dict, pal: dict, gold=None) -> None:
    r_in = cfg.get("r_in", 0.82)
    r_out = 0.998
    n = cfg.get("grooves", 8)
    phase = cfg.get("groove_phase", 0.0)
    band = cv.annulus(r_in, r_out)
    fill_bevel(cv, band, metal["base"], bevel=0.0060, lo=0.27, hi=1.32,
               outline_col=metal["outline"])
    inner_lip = cfg.get("inner_lip", 0.030)
    cv.composite(cv.annulus(r_in, r_in + inner_lip),
                 metal_rgb(cv, metal["dark"], 0.25, 1.05), 0.95)
    outer_lip = cfg.get("outer_lip", 0.030)
    lip0 = r_out - outer_lip
    if cfg.get("plates", True) and n >= 4:
        parity = cfg.get("plate_parity", 0)
        gap = cfg.get("plate_gap", 0.17)
        for i in range(n):
            if i % 2 != parity:
                continue
            a0 = phase + TAU * i / n + gap * TAU / n * 0.5
            a1 = phase + TAU * (i + 1) / n - gap * TAU / n * 0.5
            pm = cv.arc_mask(r_in + inner_lip + 0.012, lip0 - 0.008, a0, a1)
            fill_bevel(cv, pm, metal["plate"], lo=0.38, hi=1.30,
                       bevel=0.0022, bevel_alpha=0.85, alpha=0.94,
                       outline_col=metal["outline"])
    lip = cv.annulus(lip0, r_out)
    fill_bevel(cv, lip, metal["light"], bevel=0.0028, lo=0.36, hi=1.45,
               outline_col=metal["outline"])
    if gold is not None:
        for ga in cfg.get("gold_arcs", ()):
            r0, r1, count, width_deg, gphase = ga
            half = math.radians(width_deg) * 0.5
            gm = np.zeros((W, W), np.float32)
            for i in range(count):
                ac = gphase + TAU * i / count
                if count == 1 and width_deg >= 359.0:
                    gm = np.maximum(gm, cv.annulus(r0, r1))
                else:
                    gm = np.maximum(gm, cv.arc_mask(r0, r1, ac - half, ac + half))
            fill_bevel(cv, gm, gold, bevel=0.0024, lo=0.42, hi=1.56,
                       outline_col=metal["outline"])
    gw = cfg.get("groove_w", 0.0075)
    for i in range(n):
        a = phase + TAU * i / n
        cut = cv.spoke_line(a, r_in - 0.004, 1.004, gw)
        cv.composite(cut, metal["outline"], 0.92)
        hcut = cv.spoke_line(a + gw * 1.25, r_in + inner_lip, lip0 - 0.006,
                             gw * 0.34)
        cv.composite(hcut, np.clip(metal["light"] * 1.12, 0.0, 1.0), 0.42)
    if cfg.get("channel"):
        r_ch = cfg.get("channel_r", r_in + inner_lip + 0.036)
        w_ch = cfg.get("channel_w", 0.010)
        arcs = cfg.get("channel_arcs", n)
        cphase = cfg.get("channel_phase", phase)
        gap = cfg.get("channel_gap", 0.22)
        ch = np.zeros((W, W), np.float32)
        for i in range(arcs):
            step = TAU / arcs
            a0 = cphase + step * i + step * gap * 0.5
            a1 = cphase + step * (i + 1) - step * gap * 0.5
            ch = np.maximum(ch, cv.ring_line(r_ch, a0, a1, w_ch))
        cv.composite(np.clip(blur(ch, 0.0030 * W) * 1.5 + ch * 0.8, 0.0, 1.0),
                     metal["outline"], 0.86)
        col = pal[cfg.get("channel_color", "bright")]
        cv.composite(ch, col, 0.96)
        cv.emission(blur(ch, 0.0040 * W) * 1.5 + ch * 0.65, col, 0.40)
    if cfg.get("studs"):
        scount = cfg["studs"]
        srad = cfg.get("stud_r", (r_in + inner_lip + lip0) * 0.5)
        ssize = cfg.get("stud_size", 0.015)
        sphase = cfg.get("stud_phase", phase + math.pi / max(1, n))
        scolor = pal[cfg["stud_color"]] if cfg.get("stud_color") else None
        for i in range(scount):
            a = sphase + TAU * i / scount
            draw_stud(cv, srad, a, ssize, metal,
                      gold=gold if cfg.get("stud_gold") else None, color=scolor)
    for g in cfg.get("gems", ()):
        count, r_mid, size, col_key, gphase, sides = g
        col = pal[col_key]
        for i in range(count):
            a = gphase + TAU * i / count
            draw_gem(cv, r_mid, a, size, col,
                     gold=gold if cfg.get("gem_bezel", True) else None,
                     sides=sides, phase=0.0 if sides == 4 else math.pi / 6)


def draw_inner_rings(cv: Canvas, items, metal: dict, pal: dict, gold=None) -> None:
    for it in items:
        n = it.get("count", 6)
        width = math.radians(it.get("width_deg", 50.0))
        phase = it.get("phase", 0.0)
        full = it.get("full", False)
        mask = np.zeros((W, W), np.float32)
        for i in range(n):
            step = TAU / n
            if full:
                a0, a1 = phase + step * i, phase + step * (i + 1)
            else:
                a0 = phase + step * i - width * 0.5
                a1 = a0 + width
            mask = np.maximum(mask, cv.arc_mask(it["r0"], it["r1"], a0, a1))
        base = gold if (it.get("gold") and gold is not None) else metal[it.get("metal", "base")]
        fill_bevel(cv, mask, base, bevel=it.get("bevel", 0.0028),
                   lo=it.get("lo", 0.30), hi=it.get("hi", 1.42),
                   outline_col=metal["outline"])
        if it.get("channel"):
            mid = (it["r0"] + it["r1"]) * 0.5
            cm = np.zeros((W, W), np.float32)
            for i in range(n):
                step = TAU / n
                if full:
                    a0 = phase + step * i + math.radians(2)
                    a1 = phase + step * (i + 1) - math.radians(2)
                else:
                    a0 = phase + step * i - width * 0.5 + math.radians(4)
                    a1 = phase + step * i + width * 0.5 - math.radians(4)
                if a1 > a0:
                    cm = np.maximum(cm, cv.ring_line(mid, a0, a1,
                                                     it.get("channel_w", 0.006)))
            col = pal[it.get("channel_color", "bright")]
            cv.composite(cm, col, 0.92)
            cv.emission(blur(cm, 0.0035 * W) * 1.4 + cm * 0.5, col, 0.38)


def spoke_polys(kind: str, u0: float, u1: float, w: float, p: dict):
    """Formes locales (u radial vers l'extérieur, v tangentiel), unité = R."""
    sweep = p.get("sweep", 0.0)

    def vc(u):
        t = (u - u0) / max(1e-6, u1 - u0)
        return sweep * (t ** 2)

    if kind == "blade":
        mid = p.get("mid", 0.55)
        wmid = p.get("wmid", w * 1.20)
        w1 = p.get("w1", w * 0.70)
        w0 = p.get("w0", w * 0.82)
        um = u0 + (u1 - u0) * mid
        ug = um + (u1 - um) * 0.62
        return [[(u0, -w0 + vc(u0)), (um, -wmid + vc(um)),
                 (ug, -w1 * 1.04 + vc(ug)), (u1, -w1 * 0.74 + vc(u1)),
                 (u1 + p.get("tip", 0.0), vc(u1)),
                 (u1, w1 * 0.74 + vc(u1)), (ug, w1 * 1.04 + vc(ug)),
                 (um, wmid + vc(um)), (u0, w0 + vc(u0))]]
    if kind in ("plate", "pad"):
        w0 = p.get("w0", w * 0.80)
        w1 = p.get("w1", w)
        return [[(u0, -w0 + vc(u0)), (u1, -w1 + vc(u1)),
                 (u1, w1 + vc(u1)), (u0, w0 + vc(u0))]]
    if kind == "spike":
        w0 = p.get("w0", w * 0.90)
        um = u0 + (u1 - u0) * p.get("shoulder", 0.32)
        return [[(u0, -w0 + vc(u0)), (um, -w * 0.78 + vc(um)),
                 (u1, vc(u1)), (um, w * 0.78 + vc(um)),
                 (u0, w0 + vc(u0))]]
    if kind == "petal":
        w0 = p.get("w0", w * 0.62)
        rt = max(p.get("rt", w * 1.15), w * 0.9)
        pts = [(u0, -w0 + vc(u0))]
        for k in range(15):
            aa = -math.pi / 2 + math.pi * k / 14
            u = u1 - rt + rt * math.cos(aa)
            v = rt * math.sin(aa) + vc(u)
            pts.append((u, v))
        pts.append((u0, w0 + vc(u0)))
        return [pts]
    if kind == "claw":
        mid = p.get("mid", 0.60)
        wmid = p.get("wmid", w * 1.30)
        w1 = p.get("w1", w * 0.34)
        um = u0 + (u1 - u0) * mid
        hook = p.get("hook", 0.028)
        blade = [(u0, -w * 0.80 + vc(u0)), (um, -wmid + vc(um)),
                 (u1, -w1 + vc(u1)), (u1 + hook, vc(u1) + w1 * 0.30),
                 (u1 - 0.004, vc(u1) + w1 * 1.55),
                 (u1 - 0.046, vc(u1) + w1 * 0.90),
                 (um, wmid * 0.72 + vc(um)), (u0, w * 0.80 + vc(u0))]
        ku = p.get("knuckle_u", 0.052)
        kv = p.get("knuckle_v", wmid * 1.22)
        kn = ellipse_local(um, vc(um), ku, kv, 22)
        return [blade, kn]
    if kind == "tendril":
        n = p.get("seg", 16)
        sw = p.get("sweep", 0.08)
        sw2 = p.get("sweep2", 0.0)
        wb = p.get("w0", w * 0.65)
        wv = p.get("w1", w)
        center = []
        for k in range(n + 1):
            t = k / n
            u = u0 + (u1 - u0) * t
            v = sw * math.sin(t * math.pi * 0.92) * t + sw2 * (t ** 2)
            center.append((u, v))
        left, right = [], []
        for k, (u, v) in enumerate(center):
            t = k / n
            k0, k1 = max(0, k - 1), min(n, k + 1)
            du = center[k1][0] - center[k0][0]
            dv = center[k1][1] - center[k0][1]
            ln = math.hypot(du, dv) or 1.0
            nu, nv = -dv / ln, du / ln
            ww = (wb + (wv - wb) * t) * (0.60 + 0.40 * math.sin(
                math.pi * min(1.0, t * 1.1 + 0.12)))
            left.append((u + nu * ww, v + nv * ww))
            right.append((u - nu * ww, v - nv * ww))
        node = ellipse_local(center[-1][0], center[-1][1],
                             p.get("node_u", w * 1.7), p.get("node_v", w * 1.7), 18)
        return [left + right[::-1], node]
    if kind == "yfork":
        fork_u = u0 + (u1 - u0) * p.get("fork", 0.56)
        spread = p.get("spread", w * 2.2)
        stem = [(u0, -w * 0.85), (fork_u, -w), (fork_u, w), (u0, w * 0.85)]
        al = u1 - fork_u
        arm1 = [(fork_u - 0.010, -w * 0.30),
                (fork_u + al * 0.55, -spread * 0.72 - w * 0.30),
                (u1, -spread - w * 0.20),
                (u1 - 0.004, -spread + w * 0.36),
                (fork_u + al * 0.50, -spread * 0.52 + w * 0.42),
                (fork_u, w * 0.16)]
        arm2 = [(fork_u - 0.010, w * 0.30),
                (fork_u + al * 0.55, spread * 0.72 + w * 0.30),
                (u1, spread + w * 0.20),
                (u1 - 0.004, spread - w * 0.36),
                (fork_u + al * 0.50, spread * 0.52 - w * 0.42),
                (fork_u, -w * 0.16)]
        return [stem, arm1, arm2]
    if kind == "bone":
        n = 20
        top, bot = [], []
        for k in range(n + 1):
            t = k / n
            u = u0 + (u1 - u0) * t
            ww = w * (0.50 + 0.86 * math.exp(-((t - 0.70) / 0.16) ** 2))
            ww += w * 0.16 * (1.0 - t)
            if t > 0.80:
                ww *= max(0.06, 1.0 - ((t - 0.80) / 0.20) ** 1.4)
            top.append((u, vc(u) - ww))
            bot.append((u, vc(u) + ww))
        return [top + bot[::-1]]
    raise ValueError("forme de rayon inconnue : %s" % kind)


def draw_spoke_layer(cv: Canvas, layer: dict, metal: dict, pal: dict,
                     gold=None) -> None:
    count = layer["count"]
    phase = layer.get("phase", 0.0)
    kind = layer.get("kind", "blade")
    base = gold if (layer.get("gold") and gold is not None) else metal[layer.get("metal", "base")]
    sweep = layer.get("sweep", 0.0)
    pattern = layer.get("u1_pattern")
    for i in range(count):
        ang = phase + TAU * i / count
        u0 = layer.get("u0", 0.16)
        u1 = layer["u1_pattern"][i % len(layer["u1_pattern"])] if pattern else layer["u1"]
        w = layer.get("w", 0.06)

        def vc(u):
            t = (u - u0) / max(1e-6, u1 - u0)
            return sweep * (t ** 2)

        polys = spoke_polys(kind, u0, u1, w, layer)
        m = mask_polys([cv.local_px(ang, p) for p in polys])
        if layer.get("shadow", True):
            sh = blur(m, 0.0050 * W)
            sh = np.roll(np.roll(sh, int(round(0.0038 * W)), axis=0),
                         int(round(0.0026 * W)), axis=1)
            sh = np.clip(sh * 1.25, 0.0, 1.0) * (1.0 - m)
            cv.composite(sh, C("#04121e"), 0.50)
        fill_bevel(cv, m, base, bevel=layer.get("bevel", 0.0040),
                   lo=layer.get("lo", 0.28), hi=layer.get("hi", 1.42),
                   outline=True, outline_col=metal["outline"])
        if layer.get("ridge", True):
            v_off = layer.get("ridge_v", -w * 0.34)
            r_end = layer.get("ridge_end", 0.80)
            pts = []
            for k in range(11):
                u = u0 + (u1 - u0) * r_end * k / 10
                pts.append(cv.local_px(ang, [(u, v_off + vc(u))])[0])
            rm = mask_line(pts, max(1.0, w * 0.16 * cv.Rpx)) * m
            cv.composite(rm, np.clip(base * 1.55 + 0.16, 0.0, 1.0), 0.55)
        ch = layer.get("channel")
        if ch:
            ckey = ch if isinstance(ch, str) else layer.get("channel_color", "bright")
            ccol = pal[ckey] if ckey in pal else (gold if gold is not None else pal["bright"])
            cw = layer.get("channel_w", w * 0.24)
            cs = layer.get("channel_start", 0.20)
            ce = layer.get("channel_end", 0.86)
            pts = []
            for k in range(11):
                t = cs + (ce - cs) * k / 10
                u = u0 + (u1 - u0) * t
                pts.append(cv.local_px(ang, [(u, vc(u))])[0])
            gm = mask_line(pts, max(2.0, cw * 2.3 * cv.Rpx)) * m
            cv.composite(gm, metal["outline"], 0.78)
            cm = mask_line(pts, max(1.0, cw * cv.Rpx)) * m
            cv.composite(cm, ccol, 0.96)
            cv.emission(blur(cm, 0.0035 * W) * 1.4 + cm * 0.70, ccol, 0.42)
        if layer.get("emitter"):
            ecol = pal[layer.get("emitter_color", "bright")]
            eu = u1 - layer.get("emitter_inset", 0.085)
            ev = vc(eu)
            ex, ey = cv.local_px(ang, [(eu, ev)])[0]
            er = layer.get("emitter_r", 0.018) * cv.Rpx
            cv.composite(mask_circle(ex, ey, er * 1.62), metal["outline"], 0.92)
            cv.composite(mask_circle(ex, ey, er * 1.24),
                         np.clip(metal["light"] * 1.05, 0.0, 1.0), 0.96)
            cv.composite(mask_circle(ex, ey, er * 0.86), ecol, 0.96)
            cv.composite(mask_circle(ex, ey, er * 0.50), pal["core"], 0.96)
            cv.emission(mask_circle(ex, ey, er * 0.9), ecol, 0.22)
            cv.soft_glow(ex, ey, er * 4.2, ecol, 1.0)
        if layer.get("gold_cap") and gold is not None:
            cap = [(u1 - 0.055, -w * 0.84), (u1 + 0.004, -w * 0.60),
                   (u1 + 0.024, 0.0), (u1 + 0.004, w * 0.60),
                   (u1 - 0.055, w * 0.84)]
            cap = [(u, v + vc(u1)) for u, v in cap]
            cm = mask_polys([cv.local_px(ang, cap)])
            fill_bevel(cv, cm, gold, bevel=0.0026, lo=0.42, hi=1.56,
                       outline=True, outline_col=metal["outline"])


def draw_hub(cv: Canvas, cfg: dict, metal: dict, pal: dict, gold=None) -> None:
    rh = cfg.get("hub_r", 0.25)
    shape = cfg.get("hub_shape", "round")
    hphase = cfg.get("hub_phase", math.pi / 8)
    if shape == "round":
        base_m = 1.0 - smoothstep(rh - 0.002, rh + 0.002, cv.rn)
    else:
        base_m = mask_polys([regular_poly(CX, CY, rh * cv.Rpx,
                                          cfg.get("hub_sides", 8), hphase)])
    hub_base = gold if (cfg.get("hub_gold") and gold is not None) else metal[cfg.get("hub_metal", "base")]
    fill_bevel(cv, base_m, hub_base, bevel=0.0060, lo=0.28, hi=1.42,
               outline=True, outline_col=metal["outline"])
    if cfg.get("gold_ring") and gold is not None:
        gm = cv.annulus(rh * 0.96, rh * 1.045)
        fill_bevel(cv, gm, gold, bevel=0.0026, lo=0.42, hi=1.56,
                   outline=True, outline_col=metal["outline"])
    lugs = cfg.get("lugs", 0)
    if lugs:
        lug_base = gold if (cfg.get("lug_gold") and gold is not None) else metal["light"]
        lphase = cfg.get("lug_phase", hphase)
        lw = cfg.get("lug_w", 0.16)
        for i in range(lugs):
            a = lphase + TAU * i / lugs
            lm = cv.arc_mask(rh * 0.80, rh * 1.085, a - lw, a + lw)
            fill_bevel(cv, lm, lug_base, bevel=0.0026, lo=0.35, hi=1.50,
                       outline=True, outline_col=metal["outline"])
    rl = rh * cfg.get("lens_ratio", 0.64)
    bezel = cv.annulus(rl, rl * 1.16)
    fill_bevel(cv, bezel, metal["dark"], bevel=0.0028, lo=0.28, hi=1.35,
               outline=True, outline_col=metal["outline"])
    lens_m = 1.0 - smoothstep(rl - 0.003, rl + 0.002, cv.rn)
    t = np.clip(cv.rn / rl, 0.0, 1.0)
    lcol = gradient_stops(t, [
        (0.0, pal["core"]), (0.18, pal["core"]), (0.34, pal["bright"]),
        (0.66, pal["mid"]), (0.90, pal["deep"] * 0.85),
        (1.0, pal["deep"] * 0.50)])
    ox, oy = -0.22 * rl, -0.24 * rl
    dd = np.sqrt((cv.u - ox) ** 2 + (cv.v - oy) ** 2)
    spec = np.exp(-(dd / (0.30 * rl)) ** 2)
    lcol = np.clip(lcol + spec[..., None] * 0.62, 0.0, 1.0)
    for rr in cfg.get("lens_rings", (0.72,)):
        dl = np.abs(cv.rn - rr * rl)
        ring = np.clip(1.0 - dl / (0.050 * rl), 0.0, 1.0) ** 1.5
        lcol = np.clip(lcol + ring[..., None] * pal["core"] * 0.30, 0.0, 1.0)
    cv.composite(lens_m, lcol)
    lbox = cv.mask_bbox(lens_m)
    if lbox is not None:
        y0l, y1l, x0l, x1l = lbox
        le = np.clip(lcol - 0.30, 0.0, 1.0) * lens_m[..., None] * 0.40
        cv.glow[y0l:y1l, x0l:x1l] += le[y0l:y1l, x0l:x1l]
    bars = cfg.get("hub_bars", 0)
    if bars:
        bar_base = gold if (cfg.get("bar_gold") and gold is not None) else metal["base"]
        bphase = cfg.get("bar_phase", 0.0)
        for i in range(bars):
            a = bphase + TAU * i / bars
            bm = cv.arc_mask(rl * 1.04, rh * 0.84, a - 0.055, a + 0.055)
            fill_bevel(cv, bm, bar_base, bevel=0.0022, lo=0.32, hi=1.42,
                       outline=True, outline_col=metal["outline"])
    if cfg.get("gem"):
        gkey = cfg["gem"]
        gcol = pal[gkey] if gkey in pal else (gold if gold is not None else pal["bright"])
        gr = rl * cfg.get("gem_ratio", 0.30)
        sides = cfg.get("gem_sides", 6)
        gphase = cfg.get("gem_phase", math.pi / 6)
        bez = mask_polys([regular_poly(CX, CY, gr * cv.Rpx * 1.32, sides, gphase)])
        fill_bevel(cv, bez, gold if gold is not None else metal["light"],
                   bevel=0.0020, lo=0.40, hi=1.52,
                   outline=True, outline_col=metal["outline"])
        gm = mask_polys([regular_poly(CX, CY, gr * cv.Rpx, sides, gphase)])
        cv.composite(gm, np.clip(gcol[None, None, :] * (0.70 + 0.70 * cv.light[..., None]),
                                 0.0, 1.0), 0.96)
        hl = mask_circle(CX - gr * cv.Rpx * 0.28, CY - gr * cv.Rpx * 0.30,
                         gr * cv.Rpx * 0.34) * gm
        cv.composite(hl, C("#ffffff"), 0.60)
        cv.emission(gm, gcol, 0.16)
        cv.soft_glow(CX, CY, gr * cv.Rpx * 2.8, gcol, 0.9)


def finish(cv: Canvas, path: Path, bloom: float = 0.40) -> None:
    p = cv.p.copy()
    g = cv.glow
    if bloom > 0.0:
        gb = np.empty_like(g)
        for i in range(3):
            q8 = np.clip(g[..., i] * 255.0, 0.0, 255.0).astype(np.uint8)
            img = Image.fromarray(q8).filter(ImageFilter.GaussianBlur(0.006 * W))
            gb[..., i] = np.asarray(img, np.float32) / 255.0
        gate = np.clip(p[..., 3:4] * 4.0, 0.0, 1.0)
        p[..., :3] += (gb * bloom + g * 0.22) * gate
    p[..., :3] = np.clip(p[..., :3], 0.0, 1.0)
    a = np.clip(p[..., 3], 0.0, 1.0)
    rgb = np.zeros_like(p[..., :3])
    nz = a > 1e-4
    rgb[nz] = np.clip(p[..., :3][nz] / a[nz, None], 0.0, 1.0)
    chans = []
    for i in range(4):
        ch = rgb[..., i] * a if i < 3 else a
        img = Image.fromarray(ch.astype(np.float32)).resize((SIZE, SIZE), Image.LANCZOS)
        chans.append(np.clip(np.asarray(img, np.float32), 0.0, 1.0))
    a_out = chans[3]
    rgb_out = np.zeros((SIZE, SIZE, 3), np.float32)
    nz2 = a_out > 1e-4
    for i in range(3):
        ch = np.zeros((SIZE, SIZE), np.float32)
        ch[nz2] = np.clip(chans[i][nz2] / a_out[nz2], 0.0, 1.0)
        rgb_out[..., i] = ch
    arr = np.dstack([rgb_out, a_out])
    img = Image.fromarray(np.round(arr * 255.0).astype(np.uint8), "RGBA")
    img.save(path, optimize=True)


def shield_configs() -> dict:
    cfgs = {}
    # 11 — Turbine : six lames courbes, moyeu hexagonal.
    cfgs[11] = dict(
        seed=2011, outer=0.955, use_gold=False,
        energy=dict(rings=[(0.30, 0.034, 0.75), (0.56, 0.030, 0.55),
                           (0.79, 0.026, 0.50)],
                    rays_k=6, ray_phase=0.25, swirl=(6, 17.0, 3.0, 0.4, 0.20),
                    sparks=8),
        inner_rings=[dict(r0=0.585, r1=0.628, count=6, width_deg=46,
                          phase=math.pi / 6, metal="light", channel=True,
                          channel_w=0.006)],
        rim=dict(r_in=0.82, grooves=6, groove_phase=math.pi / 6, plates=True,
                 plate_parity=0, channel=True, channel_r=0.882, channel_w=0.010,
                 channel_arcs=6, channel_gap=0.22, channel_phase=math.pi / 6,
                 studs=6, stud_r=0.932, stud_phase=math.pi / 3, stud_size=0.016,
                 outer_lip=0.032, inner_lip=0.030),
        spokes=[
            dict(count=6, phase=math.pi / 6, kind="blade", u0=0.17, u1=0.86,
                 w=0.085, mid=0.55, wmid=0.102, w1=0.070, w0=0.060,
                 sweep=0.04, metal="dark", ridge=False),
            dict(count=6, phase=math.pi / 6, kind="blade", u0=0.15, u1=0.952,
                 w=0.062, mid=0.50, wmid=0.086, w1=0.050, w0=0.044,
                 sweep=0.078, metal="base", channel="bright", channel_w=0.016,
                 channel_start=0.20, channel_end=0.84, emitter=True,
                 emitter_inset=0.092, emitter_r=0.019),
        ],
        hub=dict(hub_r=0.252, hub_shape="hex", hub_sides=6, hub_phase=math.pi / 6,
                 hub_metal="base", lugs=6, lug_phase=math.pi / 6,
                 lens_ratio=0.62, lens_rings=(0.72,), hub_bars=0),
    )
    # 12 — Éclateur : huit lames fines, double anneau intérieur.
    cfgs[12] = dict(
        seed=2012, outer=0.955, use_gold=False,
        energy=dict(rings=[(0.26, 0.030, 0.80), (0.50, 0.030, 0.60),
                           (0.74, 0.026, 0.55)],
                    rays_k=8, ray_phase=0.0, swirl=(8, 14.0, 2.6, 1.1, 0.16),
                    sparks=10),
        inner_rings=[dict(r0=0.462, r1=0.498, count=16, width_deg=14, phase=0.0,
                          metal="light"),
                     dict(r0=0.705, r1=0.742, count=8, width_deg=30, phase=0.0,
                          metal="dark", channel=True, channel_w=0.005)],
        rim=dict(r_in=0.82, grooves=8, groove_phase=0.0, plates=True,
                 plate_parity=1, channel=True, channel_r=0.874, channel_w=0.010,
                 channel_arcs=8, channel_gap=0.24, channel_phase=0.0,
                 studs=8, stud_r=0.928, stud_phase=math.pi / 8, stud_size=0.014,
                 outer_lip=0.030, inner_lip=0.028),
        spokes=[
            dict(count=8, phase=math.pi / 8, kind="spike", u0=0.50, u1=0.81,
                 w=0.040, w0=0.045, metal="dark", ridge=False),
            dict(count=8, phase=0.0, kind="blade", u0=0.15, u1=0.952,
                 w=0.042, mid=0.60, wmid=0.058, w1=0.032, w0=0.036,
                 metal="base", channel="bright", channel_w=0.011,
                 channel_start=0.22, channel_end=0.86, emitter=True,
                 emitter_inset=0.090, emitter_r=0.015),
        ],
        hub=dict(hub_r=0.236, hub_shape="round", hub_metal="plate", lugs=8,
                 lug_phase=0.0, lug_w=0.12, lens_ratio=0.60,
                 lens_rings=(0.74,), hub_bars=4, bar_phase=0.0),
    )
    # 13 — Rétiaire : huit lames à pattes en T, crochets intérieurs.
    cfgs[13] = dict(
        seed=2013, outer=0.955, use_gold=False,
        energy=dict(rings=[(0.35, 0.034, 0.70), (0.62, 0.030, 0.55)],
                    rays_k=4, ray_phase=math.pi / 4,
                    swirl=(4, 18.0, 3.4, 0.2, 0.18), sparks=9,
                    extra_arcs=[(0.66, 0.2, 1.2, 0.008, "bright")]),
        inner_rings=[dict(r0=0.545, r1=0.588, count=4, width_deg=50,
                          phase=math.pi / 4, metal="light", channel=True,
                          channel_w=0.006),
                     dict(r0=0.665, r1=0.692, count=8, width_deg=24,
                          phase=math.pi / 8, metal="dark")],
        rim=dict(r_in=0.82, grooves=8, groove_phase=math.pi / 8, plates=True,
                 plate_parity=0, channel=True, channel_r=0.880, channel_w=0.010,
                 channel_arcs=8, channel_gap=0.20, channel_phase=math.pi / 8,
                 studs=8, stud_r=0.930, stud_phase=math.pi / 4, stud_size=0.014,
                 outer_lip=0.032, inner_lip=0.030),
        spokes=[
            dict(count=8, phase=math.pi / 8, kind="blade", u0=0.16, u1=0.885,
                 w=0.052, mid=0.58, wmid=0.074, w1=0.058, w0=0.046,
                 metal="base", channel="bright", channel_w=0.013,
                 channel_start=0.22, channel_end=0.80),
            dict(count=8, phase=math.pi / 8, kind="pad", u0=0.842, u1=0.960,
                 w=0.060, w0=0.042, w1=0.060, metal="light", ridge=False,
                 emitter=True, emitter_inset=0.060, emitter_r=0.017,
                 emitter_color="bright"),
        ],
        hub=dict(hub_r=0.248, hub_shape="poly", hub_sides=8, hub_phase=math.pi / 8,
                 hub_metal="plate", lugs=4, lug_phase=math.pi / 8,
                 lens_ratio=0.62, lens_rings=(0.70, 0.42), hub_bars=0),
    )
    # 14 — Engrenage : six lames larges, six pointes, moyeu à douze dents.
    cfgs[14] = dict(
        seed=2014, outer=0.955, use_gold=False,
        energy=dict(rings=[(0.30, 0.032, 0.70), (0.56, 0.030, 0.55),
                           (0.79, 0.025, 0.50)],
                    rays_k=12, ray_phase=0.1, swirl=(5, 15.0, 3.0, 0.7, 0.16),
                    sparks=10),
        inner_rings=[dict(r0=0.640, r1=0.684, count=6, width_deg=40,
                          phase=0.0, metal="base", channel=True,
                          channel_w=0.007),
                     dict(r0=0.752, r1=0.776, count=12, width_deg=18,
                          phase=math.pi / 12, metal="dark")],
        rim=dict(r_in=0.82, grooves=12, groove_phase=0.0, plates=True,
                 plate_parity=0, plate_gap=0.20, channel=True,
                 channel_r=0.872, channel_w=0.009, channel_arcs=6,
                 channel_gap=0.10, channel_phase=0.0, studs=12, stud_r=0.930,
                 stud_phase=math.pi / 12, stud_size=0.011, outer_lip=0.030,
                 inner_lip=0.030),
        spokes=[
            dict(count=6, phase=math.pi / 6, kind="spike", u0=0.42, u1=0.90,
                 w=0.050, w0=0.045, metal="dark", ridge=True,
                 emitter=True, emitter_inset=0.085, emitter_r=0.014),
            dict(count=6, phase=0.0, kind="blade", u0=0.16, u1=0.950,
                 w=0.100, mid=0.50, wmid=0.124, w1=0.080, w0=0.068,
                 metal="base", channel="bright", channel_w=0.020,
                 channel_start=0.18, channel_end=0.84, emitter=True,
                 emitter_inset=0.105, emitter_r=0.021),
        ],
        hub=dict(hub_r=0.252, hub_shape="round", hub_metal="base", lugs=12,
                 lug_phase=0.0, lug_w=0.15, lens_ratio=0.60,
                 lens_rings=(0.72,), hub_bars=0),
    )
    # 15 — Iris : douze pétales, moyeu à triple anneau.
    cfgs[15] = dict(
        seed=2015, outer=0.955, use_gold=False,
        energy=dict(rings=[(0.25, 0.030, 0.70), (0.50, 0.028, 0.55),
                           (0.72, 0.028, 0.55), (0.84, 0.020, 0.50)],
                    rays_k=12, ray_phase=0.3, swirl=(8, 20.0, 3.0, 1.4, 0.20),
                    sparks=12,
                    extra_arcs=[(0.68, 0.25, 1.35, 0.010, "bright"),
                                (0.68, 2.60, 3.70, 0.010, "bright"),
                                (0.68, 4.95, 6.05, 0.010, "bright")]),
        inner_rings=[dict(r0=0.70, r1=0.734, count=12, width_deg=22,
                          phase=math.pi / 12, metal="dark")],
        rim=dict(r_in=0.82, grooves=12, groove_phase=math.pi / 12, plates=True,
                 plate_parity=0, channel=True, channel_r=0.882, channel_w=0.009,
                 channel_arcs=12, channel_gap=0.18,
                 channel_phase=math.pi / 12, studs=12, stud_r=0.936,
                 stud_phase=math.pi / 6, stud_size=0.011, outer_lip=0.030,
                 inner_lip=0.030),
        spokes=[
            dict(count=12, phase=0.0, kind="petal", u0=0.36, u1=0.865,
                 w=0.062, rt=0.070, w0=0.046, metal="dark", ridge=False),
            dict(count=12, phase=math.pi / 12, kind="petal", u0=0.17,
                 u1=0.930, w=0.072, rt=0.080, w0=0.046, metal="base",
                 channel="bright", channel_w=0.013, channel_start=0.26,
                 channel_end=0.80, emitter=True, emitter_inset=0.130,
                 emitter_r=0.016, ridge=True, ridge_end=0.66),
        ],
        hub=dict(hub_r=0.255, hub_shape="round", hub_metal="plate", lugs=6,
                 lug_phase=0.0, lens_ratio=0.64,
                 lens_rings=(0.80, 0.55, 0.30), hub_bars=6, bar_phase=0.0),
    )
    # 16 — Bastion doré : huit lames lourdes à pointe dorée, inlays d'or.
    cfgs[16] = dict(
        seed=2016, outer=0.955, use_gold=True,
        energy=dict(rings=[(0.30, 0.034, 0.80), (0.56, 0.030, 0.60)],
                    rays_k=8, ray_phase=math.pi / 8,
                    swirl=(6, 19.0, 3.0, 0.0, 0.20), sparks=12,
                    extra_arcs=[(0.72, 0.6, 1.7, 0.009, "bright")]),
        inner_rings=[dict(r0=0.660, r1=0.704, count=8, width_deg=38,
                          phase=0.0, gold=True, channel=True, channel_w=0.006),
                     dict(r0=0.765, r1=0.790, count=8, width_deg=22,
                          phase=math.pi / 8, metal="dark")],
        rim=dict(r_in=0.82, grooves=8, groove_phase=-math.pi / 8, plates=True,
                 plate_parity=0, outer_lip=0.034, inner_lip=0.030,
                 gold_arcs=[(0.830, 0.858, 1, 360.0, 0.0),
                            (0.896, 0.932, 8, 24.0, 0.0)],
                 channel=True, channel_r=0.874, channel_w=0.009,
                 channel_arcs=8, channel_gap=0.26, channel_phase=0.0,
                 studs=8, stud_r=0.936, stud_phase=math.pi / 8,
                 stud_size=0.016, stud_gold=True, stud_color="bright"),
        spokes=[
            dict(count=8, phase=math.pi / 8, kind="spike", u0=0.50, u1=0.86,
                 w=0.040, w0=0.045, metal="dark", ridge=True),
            dict(count=8, phase=0.0, kind="blade", u0=0.16, u1=0.925,
                 w=0.076, mid=0.52, wmid=0.096, w1=0.070, w0=0.060,
                 metal="base", channel="bright", channel_w=0.017,
                 channel_start=0.20, channel_end=0.78, emitter=True,
                 emitter_inset=0.115, emitter_r=0.019, gold_cap=True),
        ],
        hub=dict(hub_r=0.258, hub_shape="poly", hub_sides=8,
                 hub_phase=math.pi / 8, hub_metal="base", lugs=4,
                 lug_phase=math.pi / 4, lug_gold=True, lens_ratio=0.62,
                 lens_rings=(0.74, 0.42), hub_bars=4, bar_gold=True,
                 bar_phase=math.pi / 8, gem="bright", gem_ratio=0.24,
                 gem_sides=6, gem_phase=0.0),
    )
    # 17 — Foudre : dix lames alternées, canaux violets, double collier d'or.
    cfgs[17] = dict(
        seed=2017, outer=0.955, use_gold=True,
        energy=dict(rings=[(0.28, 0.030, 0.70), (0.55, 0.030, 0.60),
                           (0.78, 0.022, 0.45)],
                    rays_k=10, ray_phase=0.2,
                    swirl=(10, 21.0, 3.2, 0.6, 0.18), sparks=12,
                    extra_arcs=[(0.66, 0.35, 1.30, 0.011, "violet"),
                                (0.66, 2.45, 3.40, 0.011, "violet"),
                                (0.66, 4.55, 5.50, 0.011, "violet")]),
        inner_rings=[dict(r0=0.570, r1=0.606, count=10, width_deg=26,
                          phase=0.0, metal="light", channel=True,
                          channel_color="violet", channel_w=0.006)],
        rim=dict(r_in=0.82, grooves=10, groove_phase=-math.pi / 10, plates=True,
                 plate_parity=0, outer_lip=0.032, inner_lip=0.030,
                 gold_arcs=[(0.830, 0.858, 1, 360.0, 0.0),
                            (0.898, 0.928, 10, 20.0, 0.0)],
                 channel=True, channel_r=0.874, channel_w=0.008,
                 channel_color="violet", channel_arcs=10, channel_gap=0.26,
                 channel_phase=0.0, studs=10, stud_r=0.940,
                 stud_phase=math.pi / 10, stud_size=0.011, stud_gold=True),
        spokes=[
            dict(count=10, phase=math.pi / 10, kind="spike", u0=0.40, u1=0.86,
                 w=0.045, w0=0.040, metal="dark", ridge=True),
            dict(count=10, phase=0.0, kind="blade", u0=0.15,
                 u1_pattern=(0.952, 0.900), w=0.058, mid=0.55,
                 wmid=0.076, w1=0.048, w0=0.044, metal="base",
                 channel="violet", channel_w=0.015, channel_start=0.20,
                 channel_end=0.84, emitter=True, emitter_inset=0.095,
                 emitter_r=0.017),
        ],
        hub=dict(hub_r=0.250, hub_shape="round", hub_metal="dark", lugs=5,
                 lug_phase=math.pi / 2, lug_gold=True, gold_ring=True,
                 lens_ratio=0.62, lens_rings=(0.76, 0.50, 0.28),
                 hub_bars=5, bar_gold=True, bar_phase=math.pi / 2),
    )
    # 18 — Couronne : douze lames, quatre grands arcs d'or et joyaux.
    cfgs[18] = dict(
        seed=2018, outer=0.955, use_gold=True,
        energy=dict(rings=[(0.26, 0.030, 0.75), (0.48, 0.028, 0.60),
                           (0.68, 0.026, 0.55), (0.84, 0.020, 0.50)],
                    rays_k=12, ray_phase=0.15,
                    swirl=(8, 18.0, 3.0, 1.0, 0.20), sparks=14,
                    extra_arcs=[(0.64, 0.3, 1.4, 0.009, "bright"),
                                (0.64, 2.4, 3.5, 0.009, "bright")]),
        inner_rings=[dict(r0=0.640, r1=0.680, count=12, width_deg=24,
                          phase=0.0, metal="light", channel=True,
                          channel_w=0.005),
                     dict(r0=0.752, r1=0.778, count=12, width_deg=16,
                          phase=math.pi / 12, metal="dark")],
        rim=dict(r_in=0.82, grooves=12, groove_phase=-math.pi / 12, plates=True,
                 plate_parity=0, outer_lip=0.032, inner_lip=0.030,
                 gold_arcs=[(0.832, 0.858, 1, 360.0, 0.0),
                            (0.902, 0.950, 4, 50.0, 0.0)],
                 channel=True, channel_r=0.870, channel_w=0.008,
                 channel_arcs=12, channel_gap=0.24, channel_phase=0.0,
                 studs=0, gems=[(4, 0.927, 0.017, "bright", 0.0, 4)]),
        spokes=[
            dict(count=12, phase=math.pi / 12, kind="spike", u0=0.46,
                 u1=0.88, w=0.040, w0=0.040, metal="dark", ridge=True),
            dict(count=12, phase=0.0, kind="blade", u0=0.16, u1=0.955,
                 w=0.056, mid=0.55, wmid=0.074, w1=0.046, w0=0.042,
                 metal="base", channel="bright", channel_w=0.013,
                 channel_start=0.20, channel_end=0.86, emitter=True,
                 emitter_inset=0.090, emitter_r=0.016),
        ],
        hub=dict(hub_r=0.262, hub_shape="round", hub_metal="base", lugs=6,
                 lug_phase=0.0, lug_gold=True, gold_ring=True,
                 lens_ratio=0.64, lens_rings=(0.80, 0.58, 0.36),
                 hub_bars=0, gem="bright", gem_ratio=0.20, gem_sides=6,
                 gem_phase=0.0),
    )
    # 19 — Tempête : quatre grandes lames en croix, ailettes obliques,
    # gemme violette au moyeu.
    cfgs[19] = dict(
        seed=2019, outer=0.955, use_gold=True,
        energy=dict(rings=[(0.30, 0.032, 0.75), (0.58, 0.030, 0.60),
                           (0.79, 0.024, 0.50)],
                    rays_k=4, ray_phase=math.pi / 4,
                    swirl=(8, 22.0, 3.4, 0.3, 0.20), sparks=15,
                    extra_arcs=[(0.67, 0.35, 1.45, 0.012, "violet"),
                                (0.67, 1.92, 3.02, 0.012, "bright"),
                                (0.67, 3.50, 4.60, 0.012, "violet"),
                                (0.67, 5.07, 6.17, 0.012, "bright")]),
        inner_rings=[dict(r0=0.585, r1=0.625, count=4, width_deg=46,
                          phase=math.pi / 4, metal="dark", channel=True,
                          channel_color="violet", channel_w=0.006),
                     dict(r0=0.722, r1=0.750, count=8, width_deg=26,
                          phase=math.pi / 8, metal="light")],
        rim=dict(r_in=0.82, grooves=16, groove_phase=-math.pi / 16,
                 plates=True, plate_parity=0, plate_gap=0.22,
                 outer_lip=0.034, inner_lip=0.030,
                 gold_arcs=[(0.834, 0.860, 1, 360.0, 0.0),
                            (0.904, 0.942, 8, 24.0, 0.0)],
                 channel=True, channel_r=0.874, channel_w=0.009,
                 channel_color="violet", channel_arcs=8, channel_gap=0.26,
                 channel_phase=math.pi / 16, studs=0,
                 gems=[(4, 0.922, 0.016, "bright", 0.0, 4)]),
        spokes=[
            dict(count=8, phase=math.pi / 8, kind="spike", u0=0.34, u1=0.885,
                 w=0.052, w0=0.058, metal="dark", ridge=True),
            dict(count=4, phase=0.0, kind="blade", u0=0.14, u1=0.932,
                 w=0.115, mid=0.50, wmid=0.140, w1=0.094, w0=0.080,
                 metal="base", channel="bright", channel_w=0.022,
                 channel_start=0.16, channel_end=0.76, emitter=True,
                 emitter_inset=0.120, emitter_r=0.023, gold_cap=True),
        ],
        hub=dict(hub_r=0.250, hub_shape="poly", hub_sides=8,
                 hub_phase=math.pi / 8, hub_metal="base", lugs=4,
                 lug_phase=0.0, lug_gold=True, gold_ring=True,
                 lens_ratio=0.64, lens_rings=(0.76, 0.50, 0.28),
                 hub_bars=4, bar_gold=True, bar_phase=math.pi / 8,
                 gem="violet", gem_ratio=0.26, gem_sides=6,
                 gem_phase=0.0),
    )
    # 20 — Souverain : seize lames alternées à pointe d'or, huit joyaux,
    # triple anneau intérieur et lentille à quatre anneaux.
    cfgs[20] = dict(
        seed=2020, outer=0.955, use_gold=True,
        energy=dict(rings=[(0.24, 0.030, 0.80), (0.44, 0.028, 0.65),
                           (0.64, 0.026, 0.60), (0.82, 0.020, 0.55)],
                    rays_k=16, ray_phase=0.0,
                    swirl=(10, 24.0, 3.0, 0.8, 0.22), sparks=18,
                    extra_arcs=[(0.55, 0.20, 1.30, 0.010, "bright"),
                                (0.55, 1.77, 2.87, 0.010, "bright"),
                                (0.55, 3.34, 4.44, 0.010, "violet"),
                                (0.55, 4.91, 6.01, 0.010, "bright")]),
        inner_rings=[dict(r0=0.598, r1=0.642, count=16, width_deg=15,
                          phase=0.0, metal="light", channel=True,
                          channel_w=0.005),
                     dict(r0=0.712, r1=0.746, count=8, width_deg=30,
                          phase=0.0, gold=True),
                     dict(r0=0.790, r1=0.812, count=16, width_deg=12,
                          phase=math.pi / 16, metal="dark")],
        rim=dict(r_in=0.82, grooves=16, groove_phase=-math.pi / 16,
                 plates=True, plate_parity=0, plate_gap=0.20,
                 outer_lip=0.036, inner_lip=0.030,
                 gold_arcs=[(0.830, 0.856, 1, 360.0, 0.0),
                            (0.898, 0.930, 16, 13.0, 0.0),
                            (0.958, 0.984, 8, 30.0, math.pi / 16)],
                 channel=True, channel_r=0.868, channel_w=0.0075,
                 channel_arcs=16, channel_gap=0.25, channel_phase=0.0,
                 studs=0,
                 gems=[(8, 0.938, 0.016, "bright", math.pi / 16, 6)]),
        spokes=[
            dict(count=16, phase=math.pi / 16, kind="spike", u0=0.44,
                 u1=0.885, w=0.036, w0=0.040, metal="dark", ridge=True),
            dict(count=16, phase=0.0, kind="blade", u0=0.15,
                 u1_pattern=(0.948, 0.888), w=0.048, mid=0.55,
                 wmid=0.064, w1=0.040, w0=0.038, metal="base",
                 channel="bright", channel_w=0.012, channel_start=0.22,
                 channel_end=0.82, emitter=True, emitter_inset=0.100,
                 emitter_r=0.015, gold_cap=True),
        ],
        hub=dict(hub_r=0.268, hub_shape="round", hub_metal="base", lugs=8,
                 lug_phase=math.pi / 8, lug_gold=True, gold_ring=True,
                 lens_ratio=0.66, lens_rings=(0.84, 0.64, 0.46, 0.28),
                 hub_bars=4, bar_gold=True, bar_phase=math.pi / 4,
                 gem="bright", gem_ratio=0.22, gem_sides=8,
                 gem_phase=math.pi / 8),
    )
    return cfgs


def proto_configs() -> dict:
    cfgs = {}
    # 11 — Griffes : six serres recourbées, grands alvéoles.
    cfgs[11] = dict(
        seed=3011, outer=0.968, use_gold=False,
        energy=dict(cell_size=0.102, wall_w=0.050, vein_arcs=3, sparks=5,
                    ring_glow=[(0.80, 0.8)]),
        inner_rings=[dict(r0=0.600, r1=0.640, count=6, width_deg=40,
                          phase=math.pi / 6, metal="plate", channel=True,
                          channel_w=0.006)],
        rim=dict(r_in=0.825, grooves=6, groove_phase=math.pi / 6,
                 plates=True, plate_parity=0, channel=True,
                 channel_r=0.884, channel_w=0.010, channel_arcs=6,
                 channel_gap=0.20, channel_phase=math.pi / 6, studs=6,
                 stud_r=0.934, stud_phase=math.pi / 3, stud_size=0.016,
                 outer_lip=0.030, inner_lip=0.030),
        spokes=[
            dict(count=6, phase=math.pi / 6, kind="claw", u0=0.16, u1=0.945,
                 w=0.062, wmid=0.095, w1=0.028, sweep=0.060, hook=0.030,
                 knuckle_u=0.052, knuckle_v=0.105, metal="base",
                 channel="bright", channel_w=0.014, channel_start=0.20,
                 channel_end=0.72, emitter=True, emitter_inset=0.105,
                 emitter_r=0.018),
        ],
        hub=dict(hub_r=0.245, hub_shape="round", hub_metal="plate", lugs=6,
                 lug_phase=math.pi / 6, lens_ratio=0.62, lens_rings=(0.72,),
                 hub_bars=0),
    )
    # 12 — Racines : huit vrilles à nœuds, double anneau intérieur.
    cfgs[12] = dict(
        seed=3012, outer=0.968, use_gold=False,
        energy=dict(cell_size=0.096, wall_w=0.048, vein_arcs=4, sparks=6),
        inner_rings=[dict(r0=0.720, r1=0.752, count=8, width_deg=26,
                          phase=math.pi / 8, metal="dark"),
                     dict(r0=0.500, r1=0.528, count=16, width_deg=12,
                          phase=0.0, metal="plate")],
        rim=dict(r_in=0.825, grooves=8, groove_phase=0.0, plates=True,
                 plate_parity=1, channel=True, channel_r=0.878, channel_w=0.010,
                 channel_arcs=8, channel_gap=0.22, channel_phase=0.0,
                 studs=8, stud_r=0.932, stud_phase=math.pi / 8,
                 stud_size=0.014, outer_lip=0.028, inner_lip=0.030),
        spokes=[
            dict(count=8, phase=math.pi / 8, kind="tendril", u0=0.30,
                 u1=0.825, w=0.022, w0=0.036, w1=0.018, sweep=-0.050,
                 node_u=0.044, node_v=0.044, metal="dark", ridge=False),
            dict(count=8, phase=0.0, kind="tendril", u0=0.15, u1=0.905,
                 w=0.036, w0=0.056, w1=0.026, sweep=0.075, node_u=0.064,
                 node_v=0.064, metal="base", ridge=False),
        ],
        hub=dict(hub_r=0.240, hub_shape="round", hub_metal="plate", lugs=8,
                 lug_phase=0.0, lug_w=0.12, lens_ratio=0.60,
                 lens_rings=(0.70, 0.45), hub_bars=0),
    )
    # 13 — Fourches : six bras en Y, douze petits goujons.
    cfgs[13] = dict(
        seed=3013, outer=0.968, use_gold=False,
        energy=dict(cell_size=0.092, wall_w=0.050, vein_arcs=4, sparks=6,
                    ring_glow=[(0.78, 0.7)]),
        inner_rings=[dict(r0=0.580, r1=0.620, count=6, width_deg=42,
                          phase=math.pi / 6, metal="plate", channel=True,
                          channel_w=0.006),
                     dict(r0=0.700, r1=0.726, count=12, width_deg=18,
                          phase=math.pi / 12, metal="dark")],
        rim=dict(r_in=0.825, grooves=6, groove_phase=0.0, plates=True,
                 plate_parity=0, channel=True, channel_r=0.880, channel_w=0.010,
                 channel_arcs=12, channel_gap=0.18, channel_phase=0.0,
                 studs=12, stud_r=0.930, stud_phase=math.pi / 12,
                 stud_size=0.011, outer_lip=0.030, inner_lip=0.030),
        spokes=[
            dict(count=6, phase=math.pi / 6, kind="spike", u0=0.30,
                 u1=0.880, w=0.050, w0=0.055, metal="dark", ridge=True),
            dict(count=6, phase=0.0, kind="yfork", u0=0.16, u1=0.945,
                 w=0.052, fork=0.56, spread=0.130, metal="base",
                 ridge=False),
        ],
        hub=dict(hub_r=0.255, hub_shape="hex", hub_sides=6,
                 hub_phase=math.pi / 6, hub_metal="plate", lugs=6,
                 lug_phase=0.0, lens_ratio=0.62, lens_rings=(0.76, 0.48),
                 hub_bars=0),
    )
    # 14 — Crocs : dix pointes, dix petits goujons sur le rebord.
    cfgs[14] = dict(
        seed=3014, outer=0.968, use_gold=False,
        energy=dict(cell_size=0.088, wall_w=0.050, vein_arcs=5, sparks=7),
        inner_rings=[dict(r0=0.660, r1=0.700, count=10, width_deg=24,
                          phase=math.pi / 10, metal="plate", channel=True,
                          channel_w=0.005),
                     dict(r0=0.760, r1=0.785, count=20, width_deg=11,
                          phase=math.pi / 20, metal="dark")],
        rim=dict(r_in=0.825, grooves=10, groove_phase=0.0, plates=True,
                 plate_parity=0, plate_gap=0.18, channel=True,
                 channel_r=0.878, channel_w=0.009, channel_arcs=10,
                 channel_gap=0.22, channel_phase=0.0, studs=10,
                 stud_r=0.932, stud_phase=math.pi / 10, stud_size=0.014,
                 outer_lip=0.030, inner_lip=0.030),
        spokes=[
            dict(count=10, phase=math.pi / 10, kind="spike", u0=0.42,
                 u1=0.870, w=0.040, w0=0.042, metal="dark", ridge=True),
            dict(count=10, phase=0.0, kind="spike", u0=0.15, u1=0.952,
                 w=0.062, w0=0.075, metal="base", channel="bright",
                 channel_w=0.013, channel_start=0.20, channel_end=0.80,
                 emitter=True, emitter_inset=0.170, emitter_r=0.014),
        ],
        hub=dict(hub_r=0.250, hub_shape="round", hub_metal="base", lugs=10,
                 lug_phase=0.0, lug_w=0.12, lens_ratio=0.60,
                 lens_rings=(0.74, 0.46), hub_bars=0),
    )
    # 15 — Colosse : cinq serres massives, cinq conduits.
    cfgs[15] = dict(
        seed=3015, outer=0.968, use_gold=False,
        energy=dict(cell_size=0.084, wall_w=0.052, vein_arcs=5, sparks=8,
                    ring_glow=[(0.80, 0.8)]),
        inner_rings=[dict(r0=0.640, r1=0.682, count=5, width_deg=44,
                          phase=math.pi / 5, metal="plate", channel=True,
                          channel_w=0.007)],
        rim=dict(r_in=0.825, grooves=5, groove_phase=math.pi / 2,
                 plates=True, plate_parity=0, channel=True,
                 channel_r=0.884, channel_w=0.011, channel_arcs=5,
                 channel_gap=0.16, channel_phase=math.pi / 2, studs=5,
                 stud_r=0.936, stud_phase=math.pi / 2 + math.pi / 5,
                 stud_size=0.018, outer_lip=0.034, inner_lip=0.032),
        spokes=[
            dict(count=5, phase=math.pi / 5, kind="tendril", u0=0.22,
                 u1=0.875, w=0.030, w0=0.050, w1=0.030, sweep=0.040,
                 node_u=0.052, node_v=0.052, metal="dark", ridge=False),
            dict(count=5, phase=0.0, kind="claw", u0=0.14, u1=0.950,
                 w=0.095, wmid=0.140, w1=0.035, sweep=0.070, hook=0.035,
                 knuckle_u=0.060, knuckle_v=0.142, metal="base",
                 channel="bright", channel_w=0.020, channel_start=0.14,
                 channel_end=0.66, emitter=True, emitter_inset=0.115,
                 emitter_r=0.022),
        ],
        hub=dict(hub_r=0.262, hub_shape="hex", hub_sides=6,
                 hub_phase=math.pi / 6, hub_metal="plate", lugs=5,
                 lug_phase=0.0, lens_ratio=0.64,
                 lens_rings=(0.78, 0.52, 0.30), hub_bars=0),
    )
    # 16 — Rempart : douze côtes, inlays de bronze et gemmes vertes.
    cfgs[16] = dict(
        seed=3016, outer=0.968, use_gold=True,
        energy=dict(cell_size=0.080, wall_w=0.052, vein_arcs=5, sparks=9,
                    ring_glow=[(0.80, 0.8)]),
        inner_rings=[dict(r0=0.580, r1=0.620, count=12, width_deg=22,
                          phase=0.0, metal="plate", channel=True,
                          channel_w=0.005),
                     dict(r0=0.690, r1=0.720, count=12, width_deg=18,
                          phase=math.pi / 12, gold=True)],
        rim=dict(r_in=0.825, grooves=12, groove_phase=-math.pi / 12,
                 plates=True, plate_parity=0, outer_lip=0.032,
                 inner_lip=0.030,
                 gold_arcs=[(0.832, 0.862, 1, 360.0, 0.0),
                            (0.900, 0.930, 12, 18.0, 0.0)],
                 channel=True, channel_r=0.872, channel_w=0.008,
                 channel_arcs=12, channel_gap=0.22, channel_phase=0.0,
                 studs=0,
                 gems=[(12, 0.915, 0.013, "bright", 0.0, 6)]),
        spokes=[
            dict(count=12, phase=math.pi / 12, kind="spike", u0=0.40,
                 u1=0.860, w=0.040, w0=0.040, metal="dark", ridge=True),
            dict(count=12, phase=0.0, kind="bone", u0=0.16, u1=0.945,
                 w=0.062, sweep=0.035, metal="base", channel="bright",
                 channel_w=0.014, channel_start=0.24, channel_end=0.72,
                 emitter=True, emitter_inset=0.100, emitter_r=0.018,
                 ridge_end=0.68),
        ],
        hub=dict(hub_r=0.255, hub_shape="round", hub_metal="plate", lugs=6,
                 lug_phase=0.0, lug_gold=True, gold_ring=True,
                 lens_ratio=0.62, lens_rings=(0.76, 0.50, 0.28),
                 hub_bars=6, bar_gold=True, bar_phase=0.0),
    )
    # 17 — Ossuaire : huit lames d'os, vrilles et rivets d'or.
    cfgs[17] = dict(
        seed=3017, outer=0.968, use_gold=True,
        energy=dict(cell_size=0.078, wall_w=0.052, vein_arcs=6, sparks=10,
                    ring_glow=[(0.80, 0.9), (0.45, 0.5)]),
        inner_rings=[dict(r0=0.620, r1=0.660, count=8, width_deg=32,
                          phase=0.0, metal="plate", channel=True,
                          channel_w=0.006),
                     dict(r0=0.735, r1=0.762, count=8, width_deg=22,
                          phase=math.pi / 8, metal="dark")],
        rim=dict(r_in=0.825, grooves=8, groove_phase=-math.pi / 8,
                 plates=True, plate_parity=0, outer_lip=0.032,
                 inner_lip=0.030,
                 gold_arcs=[(0.832, 0.860, 1, 360.0, 0.0),
                            (0.900, 0.926, 8, 22.0, 0.0)],
                 channel=True, channel_r=0.873, channel_w=0.009,
                 channel_arcs=8, channel_gap=0.24, channel_phase=0.0,
                 studs=0,
                 gems=[(8, 0.913, 0.013, "bright", 0.0, 6)]),
        spokes=[
            dict(count=8, phase=math.pi / 8, kind="tendril", u0=0.30,
                 u1=0.800, w=0.025, w0=0.040, w1=0.020, sweep=0.050,
                 node_u=0.050, node_v=0.050, metal="dark", ridge=False),
            dict(count=8, phase=0.0, kind="bone", u0=0.15, u1=0.948,
                 w=0.075, sweep=0.045, metal="base", channel="bright",
                 channel_w=0.016, channel_start=0.22, channel_end=0.72,
                 emitter=True, emitter_inset=0.110, emitter_r=0.019,
                 ridge_end=0.68),
        ],
        hub=dict(hub_r=0.255, hub_shape="poly", hub_sides=8,
                 hub_phase=math.pi / 8, hub_metal="base", lugs=4,
                 lug_phase=math.pi / 8, lug_gold=True, gold_ring=True,
                 lens_ratio=0.64, lens_rings=(0.78, 0.56, 0.34),
                 hub_bars=4, bar_gold=True, bar_phase=math.pi / 8,
                 gem="bright", gem_ratio=0.22, gem_sides=6,
                 gem_phase=0.0),
    )
    # 18 — Carcan : quatorze lames, inlays d'or, lentille à quatre anneaux.
    cfgs[18] = dict(
        seed=3018, outer=0.968, use_gold=True,
        energy=dict(cell_size=0.075, wall_w=0.052, vein_arcs=6, sparks=11,
                    ring_glow=[(0.78, 0.9), (0.45, 0.6)]),
        inner_rings=[dict(r0=0.600, r1=0.640, count=14, width_deg=19,
                          phase=0.0, metal="plate", channel=True,
                          channel_w=0.005),
                     dict(r0=0.700, r1=0.730, count=14, width_deg=15,
                          phase=math.pi / 14, metal="dark")],
        rim=dict(r_in=0.825, grooves=14, groove_phase=-math.pi / 14,
                 plates=True, plate_parity=0, outer_lip=0.034,
                 inner_lip=0.030,
                 gold_arcs=[(0.834, 0.860, 1, 360.0, 0.0),
                            (0.912, 0.946, 14, 16.0, 0.0)],
                 channel=True, channel_r=0.873, channel_w=0.008,
                 channel_arcs=14, channel_gap=0.25, channel_phase=0.0,
                 studs=0),
        spokes=[
            dict(count=14, phase=math.pi / 14, kind="spike", u0=0.46,
                 u1=0.875, w=0.036, w0=0.038, metal="dark", ridge=True),
            dict(count=14, phase=0.0, kind="blade", u0=0.15, u1=0.952,
                 w=0.046, mid=0.55, wmid=0.060, w1=0.038, w0=0.040,
                 metal="base", channel="bright", channel_w=0.011,
                 channel_start=0.22, channel_end=0.86, emitter=True,
                 emitter_inset=0.085, emitter_r=0.015),
        ],
        hub=dict(hub_r=0.262, hub_shape="round", hub_metal="plate", lugs=14,
                 lug_phase=0.0, lug_w=0.11, gold_ring=True,
                 lens_ratio=0.66, lens_rings=(0.82, 0.62, 0.42, 0.24),
                 hub_bars=4, bar_gold=True, bar_phase=math.pi / 4,
                 gem="bright", gem_ratio=0.19, gem_sides=8,
                 gem_phase=math.pi / 8),
    )
    # 19 — Colosse d'or : six énormes serres, six pointes, gemmes d'or.
    cfgs[19] = dict(
        seed=3019, outer=0.968, use_gold=True,
        energy=dict(cell_size=0.073, wall_w=0.054, vein_arcs=7, sparks=12,
                    ring_glow=[(0.80, 1.0), (0.55, 0.8)]),
        inner_rings=[dict(r0=0.570, r1=0.615, count=6, width_deg=40,
                          phase=math.pi / 6, metal="plate", channel=True,
                          channel_w=0.007),
                     dict(r0=0.700, r1=0.735, count=12, width_deg=16,
                          phase=math.pi / 12, metal="dark")],
        rim=dict(r_in=0.825, grooves=6, groove_phase=-math.pi / 6,
                 plates=True, plate_parity=0, outer_lip=0.036,
                 inner_lip=0.030,
                 gold_arcs=[(0.830, 0.860, 1, 360.0, 0.0),
                            (0.902, 0.936, 6, 30.0, 0.0)],
                 channel=True, channel_r=0.876, channel_w=0.010,
                 channel_arcs=6, channel_gap=0.28, channel_phase=0.0,
                 studs=0,
                 gems=[(6, 0.918, 0.016, "bright", 0.0, 6)]),
        spokes=[
            dict(count=6, phase=math.pi / 6, kind="spike", u0=0.36,
                 u1=0.900, w=0.048, w0=0.055, metal="dark", ridge=True),
            dict(count=6, phase=0.0, kind="claw", u0=0.14, u1=0.950,
                 w=0.100, wmid=0.145, w1=0.030, sweep=0.060, hook=0.035,
                 knuckle_u=0.060, knuckle_v=0.150, metal="base",
                 channel="bright", channel_w=0.022, channel_start=0.16,
                 channel_end=0.62, emitter=True, emitter_inset=0.115,
                 emitter_r=0.022),
        ],
        hub=dict(hub_r=0.252, hub_shape="round", hub_metal="plate", lugs=6,
                 lug_phase=0.0, lug_gold=True, gold_ring=True,
                 lens_ratio=0.64, lens_rings=(0.78, 0.54, 0.32),
                 hub_bars=6, bar_gold=True, bar_phase=math.pi / 6,
                 gem="bright", gem_ratio=0.24, gem_sides=6,
                 gem_phase=0.0),
    )
    # 20 — Souverain vert : seize épines alternées à pointe d'or, triple
    # anneau intérieur, couronne d'or et huit gemmes.
    cfgs[20] = dict(
        seed=3020, outer=0.968, use_gold=True,
        energy=dict(cell_size=0.070, wall_w=0.054, vein_arcs=8, sparks=14,
                    ring_glow=[(0.80, 1.0), (0.55, 0.8), (0.32, 0.6)]),
        inner_rings=[dict(r0=0.560, r1=0.605, count=16, width_deg=15,
                          phase=0.0, metal="plate", channel=True,
                          channel_w=0.005),
                     dict(r0=0.670, r1=0.705, count=8, width_deg=30,
                          phase=math.pi / 8, gold=True),
                     dict(r0=0.750, r1=0.778, count=16, width_deg=13,
                          phase=math.pi / 16, metal="dark")],
        rim=dict(r_in=0.825, grooves=16, groove_phase=-math.pi / 16,
                 plates=True, plate_parity=0, plate_gap=0.20,
                 outer_lip=0.036, inner_lip=0.030,
                 gold_arcs=[(0.830, 0.858, 1, 360.0, 0.0),
                            (0.890, 0.922, 16, 13.0, 0.0),
                            (0.958, 0.986, 8, 32.0, math.pi / 16)],
                 channel=True, channel_r=0.868, channel_w=0.0075,
                 channel_arcs=16, channel_gap=0.25, channel_phase=0.0,
                 studs=0,
                 gems=[(8, 0.938, 0.016, "bright", math.pi / 16, 6)]),
        spokes=[
            dict(count=16, phase=math.pi / 16, kind="spike", u0=0.44,
                 u1=0.885, w=0.036, w0=0.040, metal="dark", ridge=True),
            dict(count=16, phase=0.0, kind="blade", u0=0.15,
                 u1_pattern=(0.948, 0.888), w=0.050, mid=0.50,
                 wmid=0.066, w1=0.034, w0=0.042, metal="base",
                 channel="bright", channel_w=0.013, channel_start=0.22,
                 channel_end=0.80, emitter=True, emitter_inset=0.100,
                 emitter_r=0.015, gold_cap=True),
        ],
        hub=dict(hub_r=0.272, hub_shape="round", hub_metal="base", lugs=8,
                 lug_phase=math.pi / 8, lug_gold=True, gold_ring=True,
                 lens_ratio=0.68, lens_rings=(0.84, 0.64, 0.46, 0.28),
                 hub_bars=4, bar_gold=True, bar_phase=math.pi / 4,
                 gem="bright", gem_ratio=0.22, gem_sides=8,
                 gem_phase=math.pi / 8),
    )
    return cfgs


def render_shield(level: int, cfg: dict) -> None:
    seed = int(cfg["seed"])
    rng = np.random.RandomState(seed)
    cv = Canvas(float(cfg["outer"]), seed)
    metal = SHIELD_METAL
    pal = SHIELD_PAL
    gold = metal["gold"] if cfg.get("use_gold") else None
    en = cfg["energy"]
    shield_energy(cv, rng, pal, en.get("rings", []), en.get("rays_k", 8),
                  en.get("ray_phase", 0.0),
                  en.get("swirl", (6, 16.0, 3.0, 0.0, 0.18)),
                  sparks=en.get("sparks", 8),
                  extra_arcs=en.get("extra_arcs", ()))
    draw_inner_rings(cv, cfg.get("inner_rings", ()), metal, pal, gold)
    draw_rim(cv, cfg["rim"], metal, pal, gold)
    for layer in cfg["spokes"]:
        draw_spoke_layer(cv, layer, metal, pal, gold)
    draw_hub(cv, cfg["hub"], metal, pal, gold)
    finish(cv, OUT / ("shield%d.png" % level))


def render_proto(level: int, cfg: dict) -> None:
    seed = int(cfg["seed"])
    rng = np.random.RandomState(seed)
    cv = Canvas(float(cfg["outer"]), seed)
    metal = PROTO_METAL
    pal = PROTO_PAL
    gold = metal["gold"] if cfg.get("use_gold") else None
    en = cfg["energy"]
    proto_energy(cv, rng, pal, en.get("cell_size", 0.09),
                 en.get("wall_w", 0.05), vein_arcs=en.get("vein_arcs", 3),
                 sparks=en.get("sparks", 6),
                 ring_glow=en.get("ring_glow", ()))
    draw_inner_rings(cv, cfg.get("inner_rings", ()), metal, pal, gold)
    draw_rim(cv, cfg["rim"], metal, pal, gold)
    for layer in cfg["spokes"]:
        draw_spoke_layer(cv, layer, metal, pal, gold)
    draw_hub(cv, cfg["hub"], metal, pal, gold)
    finish(cv, OUT / ("protoshield%d.png" % level))


def file_stats(path: Path):
    img = Image.open(path).convert("RGBA")
    arr = np.asarray(img)
    al = arr[..., 3]
    opaque = int((al >= 250).sum())
    semi = int(((al > 20) & (al < 250)).sum())
    return img.size, opaque / float(al.size), semi, img.split()[3].getbbox(), path.stat().st_size


def main() -> None:
    import hashlib
    OUT.mkdir(parents=True, exist_ok=True)
    total = 0
    for family, cfgs, render in (
            ("shield", shield_configs(), render_shield),
            ("protoshield", proto_configs(), render_proto)):
        digests = {}
        for level in sorted(cfgs):
            render(level, cfgs[level])
            path = OUT / ("%s%d.png" % (family, level))
            size, opaque, semi, bbox, nbytes = file_stats(path)
            dg = hashlib.sha256(path.read_bytes()).hexdigest()[:12]
            digests[dg] = digests.get(dg, 0) + 1
            print("%-14s %4dx%-4d opaque=%.3f semi=%6d bbox=%-22s %5.0f Ko %s" % (
                path.name, size[0], size[1], opaque, semi, str(bbox),
                nbytes / 1024.0, dg))
            total += 1
        if len(digests) != len(cfgs):
            raise SystemExit("signatures dupliquées : %s" % digests)
    print("OK : %d images" % total)


if __name__ == "__main__":
    main()
