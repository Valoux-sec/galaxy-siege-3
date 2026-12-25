#!/usr/bin/env python3
"""Génère l'art HD original des réservoirs de carburant, niveaux 11 à 20.

Usage : python tools/build_fuel_kits.py

Produit assets/sprites/fuellevel11.png à fuellevel20.png (1024 x 1024 RGBA).
Le style prolonge les niveaux 6 à 10 fournis : armatures blanches/argentées,
verre bleu nuit, voyants cyan, paliers or et orange aux niveaux élevés.

Contraintes du moteur (scripts/hangar/hangar_assets.gd, fuel_tank_art) :
- l'image est rognée sur alpha > 8 puis dessinée en uniforme dans 50 x 48 px ;
- le masque de carburant ne retient que les pixels semi-transparents
  (alpha 21..249) de la zone normalisée X 0.14..0.86, Y 0.31..0.80 ;
- le métal est opaque (alpha >= 250), le fond transparent (alpha 0).
Le verre est donc dessiné semi-transparent dans cette zone, sans pixel opaque
sous-jacent, et tout le reste du réservoir est opaque sur fond transparent.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "sprites"

DESIGN = 1024
SS = 2
SIZE = DESIGN * SS

INK = (21, 27, 41, 255)
NAVY_TOP = (62, 76, 98, 255)
NAVY_BOT = (34, 44, 62, 255)
STEEL_TOP = (160, 175, 194, 255)
STEEL_BOT = (80, 95, 116, 255)
DKSTEEL_TOP = (104, 120, 143, 255)
DKSTEEL_BOT = (46, 58, 78, 255)
WHITE_TOP = (242, 248, 253, 255)
WHITE_BOT = (172, 186, 204, 255)
LIGHT_TOP = (226, 235, 244, 255)
LIGHT_BOT = (152, 168, 188, 255)
GOLD_TOP = (255, 231, 152, 255)
GOLD_BOT = (178, 120, 46, 255)
GOLD_DARK = (128, 84, 34, 255)
CYAN_HI = (219, 249, 255, 255)
CYAN_LIGHT = (118, 225, 255, 255)
CYAN_MID = (58, 184, 242, 255)
CYAN_DARK = (24, 92, 140, 255)
AMBER_HI = (255, 236, 176, 255)
AMBER = (255, 164, 68, 255)
AMBER_DARK = (150, 78, 26, 255)
ORANGE = (255, 138, 62, 255)


def px(value: float) -> int:
    return int(round(value * SS))


def box(x0: float, y0: float, x1: float, y1: float) -> tuple[int, int, int, int]:
    return px(x0), px(y0), px(x1), px(y1)


def mirror_x(x: float) -> float:
    return DESIGN - x


def mirror_point(x: float, y: float) -> tuple[float, float]:
    return DESIGN - x, y


GRADIENTS: dict[tuple, Image.Image] = {}


def gradient_image(top: tuple[int, int, int, int],
                   bottom: tuple[int, int, int, int],
                   horizontal: bool = False) -> Image.Image:
    key = (top, bottom, horizontal)
    cached = GRADIENTS.get(key)
    if cached is not None:
        return cached
    t = np.linspace(0.0, 1.0, SIZE, dtype=np.float32)
    t = t.reshape((1, SIZE, 1) if horizontal else (SIZE, 1, 1))
    c0 = np.array(top, dtype=np.float32).reshape(1, 1, 4)
    c1 = np.array(bottom, dtype=np.float32).reshape(1, 1, 4)
    arr = np.clip(c0 + (c1 - c0) * t, 0, 255).astype(np.uint8)
    arr = np.broadcast_to(arr, (SIZE, SIZE, 4)).copy()
    image = Image.fromarray(arr, "RGBA")
    GRADIENTS[key] = image
    return image


class Canvas:
    def __init__(self) -> None:
        self.img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))

    # -- composition -----------------------------------------------------
    def comp(self, mask: Image.Image, top: tuple[int, int, int, int],
             bottom: tuple[int, int, int, int] | None = None,
             horizontal: bool = False) -> None:
        if bottom is None:
            bottom = top
        grad = gradient_image(top, bottom, horizontal)
        layer = grad.copy()
        layer.putalpha(ImageChops.multiply(grad.getchannel("A"), mask))
        self.img.alpha_composite(layer)

    @staticmethod
    def _mask() -> tuple[Image.Image, ImageDraw.ImageDraw]:
        mask = Image.new("L", (SIZE, SIZE), 0)
        return mask, ImageDraw.Draw(mask)

    def rrect_mask(self, x0: float, y0: float, x1: float, y1: float,
                   r: float) -> Image.Image:
        mask, draw = self._mask()
        draw.rounded_rectangle(box(x0, y0, x1, y1), radius=px(r), fill=255)
        return mask

    def poly_mask(self, points: list[tuple[float, float]]) -> Image.Image:
        mask, draw = self._mask()
        draw.polygon([(px(x), px(y)) for x, y in points], fill=255)
        return mask

    # -- primitive drawing ----------------------------------------------
    def rrect(self, x0: float, y0: float, x1: float, y1: float, r: float,
              top: tuple[int, int, int, int],
              bottom: tuple[int, int, int, int] | None = None,
              outline: tuple[int, int, int, int] | None = INK,
              width: float = 5.0, horizontal: bool = False) -> None:
        self.comp(self.rrect_mask(x0, y0, x1, y1, r), top, bottom, horizontal)
        if outline is not None and width > 0:
            draw = ImageDraw.Draw(self.img)
            draw.rounded_rectangle(box(x0, y0, x1, y1), radius=px(r),
                                   outline=outline, width=max(1, px(width)))

    def ring_rrect(self, x0: float, y0: float, x1: float, y1: float,
                   r: float, thickness: float,
                   top: tuple[int, int, int, int],
                   bottom: tuple[int, int, int, int] | None = None,
                   outline: tuple[int, int, int, int] | None = INK,
                   width: float = 5.0) -> None:
        outer = self.rrect_mask(x0, y0, x1, y1, r)
        inner = self.rrect_mask(x0 + thickness, y0 + thickness,
                                x1 - thickness, y1 - thickness,
                                max(2.0, r - thickness))
        self.comp(ImageChops.subtract(outer, inner), top, bottom)
        if outline is not None and width > 0:
            draw = ImageDraw.Draw(self.img)
            draw.rounded_rectangle(box(x0, y0, x1, y1), radius=px(r),
                                   outline=outline, width=max(1, px(width)))
            draw.rounded_rectangle(box(x0 + thickness, y0 + thickness,
                                       x1 - thickness, y1 - thickness),
                                   radius=px(max(2.0, r - thickness)),
                                   outline=outline, width=max(1, px(width * 0.75)))

    def ring_ellipse(self, cx: float, cy: float, rx: float, ry: float,
                     thickness: float, top: tuple[int, int, int, int],
                     bottom: tuple[int, int, int, int] | None = None,
                     outline: tuple[int, int, int, int] | None = INK,
                     width: float = 5.0) -> None:
        m_outer, d_outer = self._mask()
        d_outer.ellipse(box(cx - rx, cy - ry, cx + rx, cy + ry), fill=255)
        m_inner, d_inner = self._mask()
        d_inner.ellipse(box(cx - rx + thickness, cy - ry + thickness,
                            cx + rx - thickness, cy + ry - thickness), fill=255)
        self.comp(ImageChops.subtract(m_outer, m_inner), top, bottom)
        if outline is not None and width > 0:
            draw = ImageDraw.Draw(self.img)
            draw.ellipse(box(cx - rx, cy - ry, cx + rx, cy + ry),
                         outline=outline, width=max(1, px(width)))
            draw.ellipse(box(cx - rx + thickness, cy - ry + thickness,
                             cx + rx - thickness, cy + ry - thickness),
                         outline=outline, width=max(1, px(width * 0.7)))

    def poly(self, points: list[tuple[float, float]],
             top: tuple[int, int, int, int],
             bottom: tuple[int, int, int, int] | None = None,
             outline: tuple[int, int, int, int] | None = INK,
             width: float = 5.0) -> None:
        self.comp(self.poly_mask(points), top, bottom)
        if outline is not None and width > 0:
            pts = [(px(x), px(y)) for x, y in points]
            pts.append(pts[0])
            ImageDraw.Draw(self.img).line(pts, fill=outline,
                                          width=max(1, px(width)), joint="curve")

    def ellipse(self, cx: float, cy: float, rx: float, ry: float,
                top: tuple[int, int, int, int],
                bottom: tuple[int, int, int, int] | None = None,
                outline: tuple[int, int, int, int] | None = INK,
                width: float = 5.0) -> None:
        mask, draw = self._mask()
        draw.ellipse(box(cx - rx, cy - ry, cx + rx, cy + ry), fill=255)
        self.comp(mask, top, bottom)
        if outline is not None and width > 0:
            ImageDraw.Draw(self.img).ellipse(
                box(cx - rx, cy - ry, cx + rx, cy + ry),
                outline=outline, width=max(1, px(width)))

    def line(self, points: list[tuple[float, float]],
             color: tuple[int, int, int, int], width: float = 4.0,
             closed: bool = False) -> None:
        pts = [(px(x), px(y)) for x, y in points]
        if closed:
            pts.append(pts[0])
        ImageDraw.Draw(self.img).line(pts, fill=color,
                                      width=max(1, px(width)), joint="curve")

    # -- reusable ornaments ---------------------------------------------
    def bevel(self, x0: float, y0: float, x1: float, y1: float, r: float,
              light: tuple[int, int, int, int] = (250, 253, 255, 255),
              dark: tuple[int, int, int, int] = (114, 130, 152, 255)) -> None:
        inset = 8.0
        self.line([(x0 + r + 4, y0 + inset), (x1 - r - 4, y0 + inset)],
                  light, 3.0)
        self.line([(x0 + inset, y0 + r + 4), (x0 + inset, y1 - r - 4)],
                  light, 2.2)
        self.line([(x0 + r + 4, y1 - inset), (x1 - r - 4, y1 - inset)],
                  dark, 3.0)
        self.line([(x1 - inset, y0 + r + 4), (x1 - inset, y1 - r - 4)],
                  dark, 2.2)

    def bolt(self, cx: float, cy: float, r: float = 6.0,
             light: tuple[int, int, int, int] = (224, 234, 246, 255),
             dark: tuple[int, int, int, int] = (76, 90, 112, 255)) -> None:
        self.ellipse(cx, cy, r + 2.0, r + 2.0, (30, 38, 54, 255), None,
                     outline=INK, width=3.0)
        self.ellipse(cx, cy, r, r, light, dark, outline=None)
        self.ellipse(cx - r * 0.28, cy - r * 0.3, r * 0.32, r * 0.32,
                     (255, 255, 255, 210), None, outline=None)

    def glow_bar(self, x0: float, y0: float, x1: float, y1: float,
                 r: float = 6.0, hue: str = "cyan", frame: bool = False,
                 housing: bool = True) -> None:
        if frame:
            self.rrect(x0 - 6, y0 - 6, x1 + 6, y1 + 6, r + 5,
                       GOLD_TOP, GOLD_BOT, outline=INK, width=4.0)
        if housing:
            self.rrect(x0 - 3, y0 - 3, x1 + 3, y1 + 3, r + 3,
                       (70, 82, 102, 255), (34, 42, 60, 255),
                       outline=INK, width=4.0)
        if hue == "amber":
            bright_hi, bright, dark = AMBER_HI, AMBER, AMBER_DARK
        elif hue == "white":
            bright_hi, bright, dark = (255, 255, 255, 255), CYAN_HI, CYAN_MID
        else:
            bright_hi, bright, dark = CYAN_HI, CYAN_LIGHT, CYAN_DARK
        self.rrect(x0, y0, x1, y1, r, bright, dark, outline=None)
        cy = (y0 + y1) * 0.5
        half = max(1.5, (y1 - y0) * 0.22)
        self.rrect(x0 + 5, cy - half, x1 - 5, cy + half, max(1.0, r * 0.4),
                   bright_hi, CYAN_HI if hue != "amber" else AMBER_HI,
                   outline=None)

    def glass_panel(self, x0: float, y0: float, x1: float, y1: float) -> None:
        """Verre semi-transparent : toutes les couches gardent alpha < 250."""
        m = self.rrect_mask(x0, y0, x1, y1, 12.0)
        self.comp(m, (104, 146, 180, 112), (30, 52, 82, 130))
        # large reflet vertical à gauche
        m = self.rrect_mask(x0 + 14, y0 + 4, x0 + 46, y1 - 4, 12.0)
        self.comp(m, (214, 240, 255, 54), (158, 208, 244, 36))
        # filet lumineux
        m = self.rrect_mask(x0 + 55, y0 + 8, x0 + 65, y1 - 8, 4.0)
        self.comp(m, (235, 250, 255, 50), (206, 238, 255, 28))
        # reflet discret à droite
        m = self.rrect_mask(x1 - 36, y0 + 12, x1 - 25, y1 - 12, 4.0)
        self.comp(m, (182, 222, 250, 34), (140, 190, 230, 18))
        # voile en haut
        m = self.rrect_mask(x0 + 78, y0 + 26, x1 - 44, y0 + 88, 18.0)
        self.comp(m, (230, 248, 255, 22), (200, 235, 255, 8))
        # graduations opaques (très petites : elles ne gênent pas le masque)
        for k in range(1, 8):
            y = y0 + 34 + k * 44
            if y < y1 - 24:
                length = 26 if k % 2 else 16
                self.line([(x0 + 12, y), (x0 + 12 + length, y)],
                          (168, 200, 224, 255), 4.0)

    def icon(self, name: str, cx: float, cy: float,
             color: tuple[int, int, int, int],
             hi: tuple[int, int, int, int]) -> None:
        def P(x: float, y: float) -> tuple[float, float]:
            return cx + x, cy + y

        w = 7.5
        if name == "hex":
            import math
            pts = [P(30 * math.cos(math.radians(60 * i - 30)),
                     30 * math.sin(math.radians(60 * i - 30))) for i in range(6)]
            self.line(pts, color, w, closed=True)
            self.ellipse(cx, cy, 8, 8, hi, None, outline=None)
        elif name == "diamond":
            outer = [P(0, -32), P(27, 0), P(0, 32), P(-27, 0)]
            inner = [P(0, -17), P(14, 0), P(0, 17), P(-14, 0)]
            self.line(outer, color, w, closed=True)
            self.line(inner, hi, 5.0, closed=True)
        elif name == "chevron":
            for k in range(3):
                yy = -22 + k * 17
                self.line([P(-26, yy), P(0, yy + 17), P(26, yy)],
                          hi if k == 1 else color, w)
        elif name == "ring":
            self.ring_ellipse(cx, cy, 31, 31, 7, color, None,
                              outline=None, width=0)
            self.ring_ellipse(cx, cy, 17, 17, 6, hi, None, outline=None, width=0)
        elif name == "triangle":
            self.line([P(0, -31), P(31, 25), P(-31, 25)], color, w, closed=True)
            self.line([P(0, -12), P(0, 8)], hi, 7.0)
            self.ellipse(cx, cy + 17, 5, 5, hi, None, outline=None)
        elif name == "star":
            import math
            pts = []
            for i in range(10):
                ang = math.radians(-90 + i * 36)
                rad = 32 if i % 2 == 0 else 14
                pts.append(P(rad * math.cos(ang), rad * math.sin(ang)))
            self.line(pts, color, w, closed=True)
            self.ellipse(cx, cy, 5.5, 5.5, hi, None, outline=None)
        elif name == "wings":
            for s in (-1, 1):
                self.line([P(6 * s, 0), P(32 * s, -22)], color, w)
                self.line([P(6 * s, 0), P(32 * s, 2)], color, w)
                self.line([P(6 * s, 0), P(28 * s, 24)], hi, w - 1.0)
            self.ellipse(cx, cy, 8, 8, hi, None, outline=None)
        elif name == "shield":
            pts = [P(-28, -28), P(0, -34), P(28, -28), P(26, 6),
                   P(0, 32), P(-26, 6)]
            self.line(pts, color, w, closed=True)
            self.line([P(0, -18), P(0, 16)], hi, 6.0)
            self.line([P(-12, -4), P(12, -4)], hi, 6.0)
        elif name == "atom":
            import math
            for ang in (0, 60, 120):
                rad = math.radians(ang)
                pts = []
                for i in range(41):
                    t = 2 * math.pi * i / 40
                    x = 32 * math.cos(t)
                    y = 12 * math.sin(t)
                    pts.append(P(x * math.cos(rad) - y * math.sin(rad),
                                 x * math.sin(rad) + y * math.cos(rad)))
                self.line(pts, color, 5.5, closed=True)
            self.ellipse(cx, cy, 7.5, 7.5, hi, None, outline=None)
        elif name == "crown":
            pts = [P(-32, 22), P(-36, -18), P(-14, 2), P(0, -30),
                   P(14, 2), P(36, -18), P(32, 22)]
            self.line(pts, color, w, closed=True)
            self.line([P(-32, 12), P(32, 12)], hi, 5.5)
            self.ellipse(cx, cy - 18, 5, 5, hi, None, outline=None)

    def icon_colors(self, gold: int) -> tuple[tuple[int, int, int, int],
                                              tuple[int, int, int, int]]:
        if gold >= 2:
            return GOLD_TOP, AMBER_HI
        return CYAN_LIGHT, CYAN_HI


# ---------------------------------------------------------------------------
# Niveaux 11 à 20 : paliers progressifs, chaque niveau ajoute des éléments.
# ---------------------------------------------------------------------------
LEVEL_SPECS: dict[int, dict] = {
    11: dict(pipes=1, shoulders=1, caps=[266, 758], inner_caps=[], fins=[],
             gold=0, aux=0, bands=0, skids=2, thrusters=0, dome=0, halo=False,
             hazard=False, heat=False, emblem="hex", plates=0),
    12: dict(pipes=2, shoulders=1, caps=[256, 768], inner_caps=[], fins=[512],
             gold=1, aux=0, bands=0, skids=2, thrusters=1, dome=0, halo=False,
             hazard=False, heat=False, emblem="diamond", plates=0),
    13: dict(pipes=2, shoulders=2, caps=[246, 778], inner_caps=[],
             fins=[350, 674], gold=1, aux=0, bands=0, skids=4, thrusters=0,
             dome=0, halo=False, hazard=True, heat=False, emblem="chevron",
             plates=1),
    14: dict(pipes=2, shoulders=2, caps=[236, 788], inner_caps=[],
             fins=[350, 674], gold=1, aux=1, bands=0, skids=2, thrusters=1,
             dome=0, halo=False, hazard=True, heat=False, emblem="ring",
             plates=1),
    15: dict(pipes=3, shoulders=2, caps=[220, 804], inner_caps=[],
             fins=[336, 688], gold=2, aux=1, bands=0, skids=4, thrusters=1,
             dome=1, halo=False, hazard=False, heat=False, emblem="triangle",
             plates=1),
    16: dict(pipes=3, shoulders=3, caps=[212, 812], inner_caps=[312, 712],
             fins=[300, 380, 644, 724], gold=2, aux=1, bands=0, skids=4,
             thrusters=1, dome=1, halo=False, hazard=False, heat=False,
             emblem="star", plates=2),
    17: dict(pipes=3, shoulders=3, caps=[206, 818], inner_caps=[306, 718],
             fins=[286, 738], gold=2, aux=2, bands=1, skids=4, thrusters=1,
             dome=1, halo=False, hazard=True, heat=True, emblem="wings",
             plates=2),
    18: dict(pipes=3, shoulders=3, caps=[200, 824], inner_caps=[300, 724],
             fins=[286, 370, 654, 738], gold=3, aux=2, bands=1, skids=4,
             thrusters=1, dome=1, halo=False, hazard=False, heat=True,
             emblem="shield", plates=2),
    19: dict(pipes=4, shoulders=3, caps=[196, 828], inner_caps=[296, 728],
             fins=[280, 368, 656, 744], gold=3, aux=2, bands=2, skids=4,
             thrusters=1, dome=2, halo=False, hazard=True, heat=True,
             emblem="atom", plates=2),
    20: dict(pipes=4, shoulders=3, caps=[192, 832], inner_caps=[292, 732],
             fins=[270, 350, 674, 754], gold=3, aux=2, bands=2, skids=4,
             thrusters=2, dome=2, halo=True, hazard=True, heat=True,
             emblem="crown", plates=2),
}


def draw_halo(art: Canvas) -> None:
    art.ring_ellipse(512, 196, 342, 152, 24, GOLD_TOP, GOLD_BOT,
                     outline=INK, width=5.0)
    art.ring_ellipse(512, 196, 306, 132, 10, GOLD_TOP, GOLD_BOT,
                     outline=INK, width=3.5)
    # éclat supérieur
    art.ellipse(360, 74, 22, 7, (255, 255, 255, 150), None, outline=None)
    art.ellipse(512, 56, 36, 9, (255, 250, 220, 170), None, outline=None)


def draw_pipes(art: Canvas, count: int) -> None:
    centers = [158, 136, 114, 92][:count]
    for cx in centers:
        for side in (cx, mirror_x(cx)):
            art.rrect(side - 11, 232, side + 11, 860, 11,
                      STEEL_TOP, STEEL_BOT, outline=INK, width=4.0)
            art.line([(side - 4, 246), (side - 4, 848)],
                     (214, 228, 242, 255), 4.0)
            art.line([(side + 5, 246), (side + 5, 848)],
                     (60, 74, 96, 255), 3.0)
            for cy in (470, 592, 714):
                art.rrect(side - 17, cy - 9, side + 17, cy + 9, 5,
                          DKSTEEL_TOP, DKSTEEL_BOT, outline=INK, width=4.0)
                art.bolt(side, cy, 4.5, (200, 214, 230, 255),
                         (70, 84, 104, 255))
    # coudes vers le couronne / la base
    for cx in centers:
        for side in (cx, mirror_x(cx)):
            art.ellipse(side, 242, 17, 17, STEEL_TOP, STEEL_BOT,
                        outline=INK, width=4.0)
            art.ellipse(side, 850, 17, 17, STEEL_TOP, STEEL_BOT,
                        outline=INK, width=4.0)


def draw_fins(art: Canvas, xs: list[float], level: int) -> None:
    if not xs:
        return
    top = 74 - min(3, max(0, level - 11) // 3) * 6
    if level >= 19:
        top -= 6
    for cx in xs:
        art.poly([(cx - 14, top), (cx + 14, top), (cx + 24, 130),
                  (cx - 24, 130)], STEEL_TOP, STEEL_BOT, outline=INK, width=5.0)
        art.glow_bar(cx - 9, top + 8, cx + 9, top + 17, 3, hue="cyan",
                     housing=False)
        art.line([(cx - 4, top + 24), (cx - 10, 118)], (220, 232, 244, 255),
                 3.0)
        art.rrect(cx - 30, 112, cx + 30, 132, 6, DKSTEEL_TOP, DKSTEEL_BOT,
                  outline=INK, width=4.0)


def draw_shoulders(art: Canvas, tier: int, gold: int) -> None:
    if tier <= 0:
        return

    def both(points: list[tuple[float, float]]) -> list[list[tuple[float, float]]]:
        return [points, [mirror_point(x, y) for x, y in points]]

    if tier == 1:
        for pts in both([(182, 242), (122, 194), (102, 228), (130, 278),
                         (176, 292), (182, 268)]):
            art.poly(pts, LIGHT_TOP, LIGHT_BOT, outline=INK, width=5.0)
        art.line([(140, 224), (166, 262)], (112, 128, 150, 255), 3.5)
        art.line([(mirror_x(140), 224), (mirror_x(166), 262)],
                 (112, 128, 150, 255), 3.5)
        art.bolt(166, 274, 5.0)
        art.bolt(mirror_x(166), 274, 5.0)
    elif tier == 2:
        for pts in both([(196, 214), (124, 144), (100, 188), (126, 246),
                         (176, 286), (196, 262)]):
            art.poly(pts, WHITE_TOP, WHITE_BOT, outline=INK, width=5.0)
        for pts in both([(176, 208), (132, 160), (116, 188), (140, 232),
                         (176, 262)]):
            art.poly(pts, STEEL_TOP, STEEL_BOT, outline=INK, width=4.0)
        art.ellipse(138, 192, 9, 9, CYAN_HI, CYAN_MID, outline=INK, width=3.5)
        art.ellipse(mirror_x(138), 192, 9, 9, CYAN_HI, CYAN_MID,
                    outline=INK, width=3.5)
        art.line([(128, 160), (188, 200)], GOLD_TOP if gold >= 2
                 else (220, 234, 248, 255), 3.5)
        art.line([(mirror_x(128), 160), (mirror_x(188), 200)],
                 GOLD_TOP if gold >= 2 else (220, 234, 248, 255), 3.5)
    else:
        for pts in both([(200, 198), (118, 100), (84, 126), (108, 186),
                         (150, 232), (192, 246)]):
            art.poly(pts, WHITE_TOP, WHITE_BOT, outline=INK, width=5.0)
        for pts in both([(178, 262), (118, 238), (94, 272), (130, 312),
                         (176, 320), (186, 294)]):
            art.poly(pts, STEEL_TOP, STEEL_BOT, outline=INK, width=5.0)
        for pts in both([(186, 190), (124, 116), (104, 134), (124, 178),
                         (164, 218)]):
            art.poly(pts, LIGHT_TOP, LIGHT_BOT, outline=INK, width=3.5)
        art.line([(118, 110), (188, 168)], GOLD_TOP if gold >= 1
                 else (224, 236, 248, 255), 4.5)
        art.line([(mirror_x(118), 110), (mirror_x(188), 168)],
                 GOLD_TOP if gold >= 1 else (224, 236, 248, 255), 4.5)
        art.glow_bar(168, 216, 184, 226, 3, hue="cyan", housing=False)
        mx0, mx1 = sorted((mirror_x(168), mirror_x(184)))
        art.glow_bar(mx0, 216, mx1, 226, 3, hue="cyan", housing=False)
        art.ellipse(140, 268, 8, 8, CYAN_HI, CYAN_MID, outline=INK, width=3.5)
        art.ellipse(mirror_x(140), 268, 8, 8, CYAN_HI, CYAN_MID,
                    outline=INK, width=3.5)


def draw_caps(art: Canvas, caps: list[float], inner: list[float],
              heat: bool) -> None:
    for cx in caps:
        art.rrect(cx - 34, 74, cx + 34, 170, 16, STEEL_TOP, STEEL_BOT,
                  outline=INK, width=5.0)
        art.ellipse(cx, 86, 24, 9, (230, 240, 250, 255), (170, 186, 204, 255),
                    outline=INK, width=4.0)
        for k in range(-2, 3):
            art.line([(cx + k * 9, 100), (cx + k * 9, 128)],
                     (76, 90, 112, 255), 3.0)
        art.line([(cx - 21, 132), (cx - 21, 156)], (224, 236, 248, 255), 4.0)
        art.rrect(cx - 40, 150, cx + 40, 172, 10, DKSTEEL_TOP, DKSTEEL_BOT,
                  outline=INK, width=4.0)
        art.bolt(cx - 26, 161, 4.0)
        art.bolt(cx + 26, 161, 4.0)
    for cx in inner:
        art.rrect(cx - 24, 72, cx + 24, 132, 12, STEEL_TOP, STEEL_BOT,
                  outline=INK, width=4.5)
        art.ellipse(cx, 82, 16, 6, (230, 240, 250, 255), (170, 186, 204, 255),
                    outline=INK, width=3.5)
        art.line([(cx - 12, 94), (cx - 12, 118)], (220, 234, 246, 255), 3.5)
        art.line([(cx, 94), (cx, 120)], (76, 90, 112, 255), 3.0)
        art.line([(cx + 12, 94), (cx + 12, 118)], (76, 90, 112, 255), 3.0)


def draw_aux(art: Canvas, tier: int) -> None:
    if tier <= 0:
        return
    for sx in (1, -1):
        if tier == 1:
            boxes = [(132, 420, 184, 724)]
        else:
            boxes = [(124, 396, 184, 744)]
        for (x0, y0, x1, y1) in boxes:
            if sx < 0:
                x0, x1 = mirror_x(x1), mirror_x(x0)
            art.rrect(x0, y0, x1, y1, 22, WHITE_TOP, WHITE_BOT,
                      outline=INK, width=5.0)
            art.rrect(x0 - 2, y0 - 2, x1 + 2, y0 + 42, 14, DKSTEEL_TOP,
                      DKSTEEL_BOT, outline=INK, width=4.0)
            art.rrect(x0 - 2, y1 - 42, x1 + 2, y1 + 2, 14, DKSTEEL_TOP,
                      DKSTEEL_BOT, outline=INK, width=4.0)
            art.rrect(x0 + 11, y0 + 62, x1 - 11, y1 - 62, 14, NAVY_TOP,
                      NAVY_BOT, outline=INK, width=4.0)
            art.glow_bar(x0 + 19, y0 + 88, x1 - 19, y0 + 150, 5, hue="cyan",
                         housing=False)
            if tier >= 2:
                art.rrect(x0 - 2, (y0 + y1) * 0.5 - 11, x1 + 2,
                          (y0 + y1) * 0.5 + 11, 5, GOLD_TOP, GOLD_BOT,
                          outline=INK, width=4.0)
                art.glow_bar(x0 + 19, y1 - 170, x1 - 19, y1 - 108, 5,
                             hue="amber", housing=False)
            else:
                art.glow_bar(x0 + 19, y1 - 150, x1 - 19, y1 - 88, 5,
                             hue="cyan", housing=False)
            art.bolt(x0 + 16, y0 + 22, 4.0)
            art.bolt(x1 - 16, y0 + 22, 4.0)
            art.bolt(x0 + 16, y1 - 20, 4.0)
            art.bolt(x1 - 16, y1 - 20, 4.0)


def draw_rails(art: Canvas, plates: int, gold: int) -> None:
    for side in (0, 1):
        x0, x1 = (168, 242) if side == 0 else (mirror_x(242), mirror_x(168))
        art.rrect(x0, 300, x1, 812, 16, WHITE_TOP, WHITE_BOT,
                  outline=INK, width=5.0)
        art.bevel(x0, 300, x1, 812, 16)
        cx0, cx1 = (x0 + 15, x1 - 15)
        art.rrect(cx0, 354, cx1, 758, 9, DKSTEEL_TOP, DKSTEEL_BOT,
                  outline=INK, width=4.0)
        art.rrect(cx0 + 5, 380, cx1 - 5, 520, 6, NAVY_TOP, NAVY_BOT,
                  outline=None)
        for cy in (548, 610, 672, 730):
            art.line([(cx0 + 6, cy), (cx1 - 6, cy)], (30, 40, 58, 255), 5.0)
        for cy in (386, 560, 742):
            art.bolt((x0 + x1) * 0.5, cy, 6.5,
                     (238, 200, 120, 255) if gold >= 2 else (224, 234, 246, 255),
                     (100, 120, 144, 255) if gold < 2 else (140, 92, 36, 255))
        if plates >= 1:
            pts = [(178, 368), (124, 340), (110, 388), (142, 428), (178, 438)]
            if side == 1:
                pts = [mirror_point(x, y) for x, y in pts]
            art.poly(pts, WHITE_TOP, WHITE_BOT, outline=INK, width=5.0)
            ln = ([(140, 356), (124, 384), (146, 414)] if side == 0
                  else [(mirror_x(140), 356), (mirror_x(124), 384),
                        (mirror_x(146), 414)])
            art.line(ln, (118, 134, 156, 255), 3.5)
            bx = 140 if side == 0 else mirror_x(140)
            art.bolt(bx, 402, 5.0)
        if plates >= 2:
            pts = [(178, 632), (126, 606), (112, 656), (144, 700), (178, 712)]
            if side == 1:
                pts = [mirror_point(x, y) for x, y in pts]
            art.poly(pts, LIGHT_TOP, LIGHT_BOT, outline=INK, width=5.0)
            gx = 150 if side == 0 else mirror_x(150)
            art.ellipse(gx, 650, 8, 8, CYAN_HI, CYAN_MID, outline=INK,
                        width=3.5)


def draw_glass_and_frames(art: Canvas, spec: dict) -> None:
    gold = spec["gold"]
    glass_boxes = [(262, 354, 462, 762), (562, 354, 762, 762)]
    frames = [(246, 336, 478, 780), (546, 336, 778, 780)]
    if gold >= 2:
        for fx0, fy0, fx1, fy1 in frames:
            art.ring_rrect(fx0 - 6, fy0 - 6, fx1 + 6, fy1 + 6, 34, 7,
                           GOLD_TOP, GOLD_BOT, outline=INK, width=4.0)
    # verre d'abord : aucune forme opaque dessous
    for x0, y0, x1, y1 in glass_boxes:
        art.glass_panel(x0, y0, x1, y1)
    # cadre métallique (anneau)
    for fx0, fy0, fx1, fy1 in frames:
        if gold >= 3:
            art.ring_rrect(fx0, fy0, fx1, fy1, 30, 20, GOLD_TOP, GOLD_BOT,
                           outline=INK, width=5.0)
        else:
            art.ring_rrect(fx0, fy0, fx1, fy1, 30, 20, STEEL_TOP, STEEL_BOT,
                           outline=INK, width=5.0)
        # petits ergots latéraux
        for bx, by in ((fx0 + 10, fy0 + 22), (fx1 - 10, fy0 + 22),
                       (fx0 + 10, fy1 - 22), (fx1 - 10, fy1 - 22)):
            art.bolt(bx, by, 5.0)
    # bandes de renfort horizontales sur le verre
    band_ys = [524, 648][:spec["bands"]]
    for by in band_ys:
        for fx0, fx1 in ((256, 468), (556, 768)):
            art.rrect(fx0, by - 10, fx1, by + 10, 7, DKSTEEL_TOP,
                      DKSTEEL_BOT, outline=INK, width=4.0)
            art.line([(fx0 + 10, by - 5), (fx1 - 10, by - 5)],
                     (190, 204, 220, 255), 3.0)
            art.bolt(fx0 + 24, by, 5.0)
            art.bolt(fx1 - 24, by, 5.0)
            art.rrect((fx0 + fx1) * 0.5 - 26, by - 6,
                      (fx0 + fx1) * 0.5 + 26, by + 6, 4, STEEL_TOP,
                      STEEL_BOT, outline=INK, width=3.0)
    # linteaux haut et bas
    bars = [(236, 326, 488, 358), (536, 326, 788, 358),
            (236, 758, 488, 790), (536, 758, 788, 790)]
    for bx0, by0, bx1, by1 in bars:
        if gold >= 3:
            art.rrect(bx0, by0, bx1, by1, 11, GOLD_TOP, GOLD_BOT,
                      outline=INK, width=5.0)
        else:
            art.rrect(bx0, by0, bx1, by1, 11, LIGHT_TOP, STEEL_TOP,
                      outline=INK, width=5.0)
        art.bevel(bx0, by0, bx1, by1, 11)
        cx = (bx0 + bx1) * 0.5
        upper = by1 <= 360
        gy0, gy1 = (by0 + 8, by0 + 20) if upper else (by1 - 20, by1 - 8)
        art.glow_bar(cx - 46, gy0, cx + 46, gy1, 4,
                     hue="amber" if gold >= 3 else "cyan", housing=True)
        for bx in (bx0 + 22, bx1 - 22):
            art.bolt(bx, (by0 + by1) * 0.5, 5.0,
                     (255, 232, 160, 255) if gold >= 3 else (224, 234, 246, 255),
                     (120, 82, 34, 255) if gold >= 3 else (76, 90, 112, 255))


def draw_spine(art: Canvas, gold: int) -> None:
    art.rrect(478, 336, 546, 782, 12, DKSTEEL_TOP, DKSTEEL_BOT,
              outline=INK, width=5.0)
    art.rrect(490, 360, 534, 758, 8, NAVY_TOP, NAVY_BOT,
              outline=INK, width=4.0)
    cxm = 512
    if gold >= 2:
        art.rrect(496, 542, 528, 574, 8, GOLD_TOP, GOLD_BOT,
                  outline=INK, width=4.0)
        art.ellipse(cxm, 558, 6, 6, CYAN_HI, None, outline=None)
        art.glow_bar(503, 390, 521, 526, 8, hue="cyan", housing=False)
        art.glow_bar(503, 590, 521, 728, 8, hue="amber" if gold >= 3 else "cyan",
                     housing=False)
    else:
        art.glow_bar(503, 392, 521, 728, 8, hue="cyan", housing=False)
    for by in (384, 470, 628, 738):
        art.bolt(486, by, 4.5)
        art.bolt(538, by, 4.5)
    if gold >= 1:
        for y0, y1 in ((336, 352), (766, 782)):
            art.rrect(476, y0, 548, y1, 7, GOLD_TOP, GOLD_BOT,
                      outline=INK, width=4.0)


def draw_crown(art: Canvas, spec: dict, level: int) -> None:
    gold = spec["gold"]
    # bloc principal
    art.rrect(158, 150, 866, 344, 28, WHITE_TOP, WHITE_BOT,
              outline=INK, width=6.0)
    art.bevel(158, 150, 866, 344, 28)
    # tapis de chaleur (haut de couronne)
    if spec["heat"]:
        for x0, x1 in ((182, 272), (752, 842)):
            art.rrect(x0, 160, x1, 194, 7, STEEL_TOP, STEEL_BOT,
                      outline=INK, width=4.0)
            for k in range(5):
                sx = x0 + 13 + k * 17
                art.line([(sx, 168), (sx, 186)], (30, 40, 58, 255), 5.0)
    # chapeaux internes (posés sur la marche haute)
    draw_caps(art, [], spec["inner_caps"], spec["heat"])
    # marche haute
    art.rrect(292, 112, 732, 172, 22, WHITE_TOP, WHITE_BOT,
              outline=INK, width=6.0)
    art.bevel(292, 112, 732, 172, 22)
    # dôme central
    if spec["dome"] >= 1:
        big = spec["dome"] >= 2
        rx, ry = (86, 42) if big else (78, 36)
        art.rrect(418, 102, 606, 138, 15,
                  GOLD_TOP if big else DKSTEEL_TOP,
                  GOLD_BOT if big else DKSTEEL_BOT, outline=INK, width=5.0)
        art.ellipse(512, 110, rx, ry,
                    GOLD_TOP if big else STEEL_TOP,
                    GOLD_BOT if big else STEEL_BOT, outline=INK, width=5.0)
        art.ellipse(512, 110, rx - 15, ry - 13, (232, 252, 255, 255),
                    CYAN_MID, outline=CYAN_DARK, width=4.0)
        art.ellipse(492, 96, rx * 0.32, ry * 0.2, (255, 255, 255, 235), None,
                    outline=None)
        if big:
            for gx in (428, 596):
                art.ellipse(gx, 118, 9, 9, AMBER_HI, AMBER, outline=INK,
                            width=3.5)
    # ligne de séparation / panneaux
    for sx in (310, 714):
        art.line([(sx, 172), (sx, 326)], (128, 144, 166, 255), 3.5)
    # ouïes latérales de la couronne
    for x0, x1 in ((180, 254), (770, 844)):
        art.rrect(x0, 190, x1, 238, 8, DKSTEEL_TOP, DKSTEEL_BOT,
                  outline=INK, width=4.0)
        for k in range(3):
            sy = 199 + k * 11
            art.line([(x0 + 10, sy), (x1 - 10, sy)], (30, 40, 58, 255), 5.0)
            art.line([(x0 + 12, sy + 3), (x1 - 12, sy + 3)],
                     (120, 138, 162, 255), 2.0)
        art.bolt(x0 + 9, 199, 3.5)
        art.bolt(x1 - 9, 199, 3.5)
    # cadrans
    for gcx in (318, 706):
        if gold >= 1:
            art.ellipse(gcx, 228, 30, 30, GOLD_TOP, GOLD_BOT,
                        outline=INK, width=5.0)
        else:
            art.ellipse(gcx, 228, 30, 30, STEEL_TOP, STEEL_BOT,
                        outline=INK, width=5.0)
        art.ellipse(gcx, 228, 20, 20, NAVY_TOP, NAVY_BOT, outline=INK,
                    width=4.0)
        art.line([(gcx, 228), (gcx + 11, 217)], CYAN_LIGHT, 5.0)
        art.line([(gcx, 228), (gcx - 8, 240)],
                 GOLD_TOP if gold >= 2 else CYAN_MID, 4.0)
        art.ellipse(gcx, 228, 4.5, 4.5, (250, 253, 255, 255), None,
                    outline=None)
    # panneau emblème central
    art.rrect(456, 186, 568, 304, 16, NAVY_TOP, NAVY_BOT,
              outline=INK, width=5.0)
    border_color = GOLD_TOP if gold >= 2 else CYAN_MID
    draw = ImageDraw.Draw(art.img)
    draw.rounded_rectangle(box(465, 195, 559, 295), radius=px(11),
                           outline=border_color, width=max(1, px(3.0)))
    art.glow_bar(496, 172, 528, 188, 5, hue="amber" if gold >= 3 else "cyan",
                 housing=True)
    lo, hi = art.icon_colors(gold)
    art.icon(spec["emblem"], 512, 245, lo, hi)
    for bx, by in ((468, 208), (556, 208), (468, 282), (556, 282)):
        art.bolt(bx, by, 4.0)
    # barres lumineuses gauche / droite
    art.glow_bar(204, 268, 420, 286, 8, hue="cyan", frame=gold >= 2)
    art.glow_bar(604, 268, 820, 286, 8, hue="cyan", frame=gold >= 2)
    # petits voyants sous les barres
    for k in range(3):
        for bx in (222 + k * 26, 802 - k * 26):
            art.rrect(bx - 5, 296, bx + 5, 304, 2.5,
                      AMBER_HI if gold >= 3 and k == 1 else CYAN_LIGHT,
                      CYAN_DARK if not (gold >= 3 and k == 1) else AMBER_DARK,
                      outline=None)
    # lèvre inférieure
    art.rrect(140, 300, 884, 348, 14,
              GOLD_TOP if gold >= 3 else LIGHT_TOP,
              GOLD_BOT if gold >= 3 else LIGHT_BOT, outline=INK, width=5.0)
    art.bevel(140, 300, 884, 348, 14)
    # plaques de danger sur la lèvre
    if spec["hazard"]:
        for x0 in (162, 772):
            art.rrect(x0, 306, x0 + 90, 338, 7, NAVY_TOP, NAVY_BOT,
                      outline=INK, width=4.0)
            for k in range(3):
                sx = x0 + 13 + k * 24
                art.poly([(sx, 333), (sx + 13, 333), (sx + 23, 311),
                          (sx + 10, 311)], ORANGE, (214, 92, 40, 255),
                         outline=None)
    # finitions or
    if gold >= 1:
        for x0, x1 in ((154, 198), (826, 870)):
            art.rrect(x0, 152, x1, 174, 7, GOLD_TOP, GOLD_BOT,
                      outline=INK, width=4.0)
    if gold >= 2:
        art.rrect(214, 150, 810, 161, 5, GOLD_TOP, GOLD_BOT,
                  outline=INK, width=3.5)
        for bx in (240, 432, 592, 784):
            art.bolt(bx, 334, 5.5, (255, 240, 190, 255), (120, 82, 34, 255))
    if gold >= 3:
        art.rrect(300, 320, 724, 332, 5, GOLD_TOP, GOLD_BOT,
                  outline=INK, width=3.5)


def draw_base(art: Canvas, spec: dict) -> None:
    gold = spec["gold"]
    skids = spec["skids"]
    thrusters = spec["thrusters"]
    # patins / pieds (derrière le bloc de base)
    feet = []
    if skids == 2:
        feet = [(176, 914, 288, 962), (736, 914, 848, 962)]
    else:
        feet = [(162, 914, 274, 964), (750, 914, 862, 964),
                (296, 922, 356, 958), (668, 922, 728, 958)]
    for x0, y0, x1, y1 in feet:
        art.rrect(x0, y0, x1, y1, 14, WHITE_TOP, WHITE_BOT,
                  outline=INK, width=5.0)
        art.bevel(x0, y0, x1, y1, 14)
        art.rrect(x0 + 10, y1 - 14, x1 - 10, y1, 6,
                  GOLD_TOP if gold >= 3 else (54, 66, 86, 255),
                  GOLD_BOT if gold >= 3 else (28, 36, 52, 255),
                  outline=INK, width=3.5)
        cx = (x0 + x1) * 0.5
        art.glow_bar(cx - 24, y0 + 12, cx + 24, y0 + 23, 4,
                     hue="amber" if gold >= 3 else "cyan", housing=True)
    # tuyères (derrière le bloc de base)
    nozzles = [(350, 926, 462, 926, 474, 964, 338, 964),
               (562, 926, 674, 926, 686, 964, 550, 964)]
    for i, (tx0, ty0, tx1, ty1, bx1, by1, bx0, by0) in enumerate(nozzles):
        art.poly([(tx0, ty0), (tx1, ty1), (bx1, by1), (bx0, by0)],
                 DKSTEEL_TOP, DKSTEEL_BOT, outline=INK, width=5.0)
        art.poly([(tx0 + 12, ty0 + 10), (tx1 - 12, ty1 + 10),
                  (bx1 - 18, by1 - 8), (bx0 + 18, by0 - 8)],
                 AMBER_HI if (thrusters >= 2 and i == 0) else CYAN_HI,
                 AMBER if (thrusters >= 2 and i == 0) else CYAN_MID,
                 outline=INK, width=3.5)
        art.line([(tx0 + 26, ty0 + 14), (tx1 - 28, ty1 + 14)],
                 (255, 255, 255, 235), 4.0)
    if thrusters >= 2:
        # petits évents latéraux supplémentaires sous la base
        for x0, x1 in ((286, 330), (694, 738)):
            art.poly([(x0 + 8, 934), (x1 - 8, 934), (x1, 958), (x0, 958)],
                     DKSTEEL_TOP, DKSTEEL_BOT, outline=INK, width=4.0)
            art.glow_bar(x0 + 14, 940, x1 - 14, 952, 3, hue="amber",
                         housing=False)
    # bloc de base
    art.rrect(158, 782, 866, 932, 24, WHITE_TOP, WHITE_BOT,
              outline=INK, width=6.0)
    art.bevel(158, 782, 866, 932, 24)
    # lèvre supérieure
    art.rrect(140, 778, 884, 812, 12,
              GOLD_TOP if gold >= 3 else LIGHT_TOP,
              GOLD_BOT if gold >= 3 else LIGHT_BOT, outline=INK, width=5.0)
    art.bevel(140, 778, 884, 812, 12)
    # panneaux de danger sur la lèvre
    if spec["hazard"]:
        for x0 in (158, 776):
            art.rrect(x0, 786, x0 + 88, 806, 5, NAVY_TOP, NAVY_BOT,
                      outline=INK, width=3.5)
            for k in range(3):
                sx = x0 + 12 + k * 24
                art.poly([(sx, 803), (sx + 12, 803), (sx + 20, 789),
                          (sx + 8, 789)], ORANGE, (214, 92, 40, 255),
                         outline=None)
    # barres lumineuses de base
    art.glow_bar(204, 862, 378, 880, 8, hue="cyan", frame=gold >= 2)
    art.glow_bar(646, 862, 820, 880, 8, hue="cyan", frame=gold >= 2)
    # grille centrale
    art.rrect(456, 822, 568, 852, 10, NAVY_TOP, NAVY_BOT,
              outline=INK, width=4.0)
    for k in range(4):
        sx = 470 + k * 22
        art.rrect(sx, 830, sx + 9, 844, 3, STEEL_TOP, STEEL_BOT,
                  outline=None)
    # patins centraux et boulons
    art.rrect(468, 924, 556, 956, 9, STEEL_TOP, STEEL_BOT,
              outline=INK, width=4.5)
    art.glow_bar(492, 936, 532, 946, 3, hue="amber" if gold >= 3 else "cyan",
                 housing=False)
    for bx, by in ((182, 830), (842, 830), (450, 896), (574, 896)):
        art.bolt(bx, by, 6.0)
    for sx in (310, 714):
        art.line([(sx, 818), (sx, 890)], (128, 144, 166, 255), 3.5)
    # finitions or
    if gold >= 1:
        for bx in (196, 828):
            art.bolt(bx, 900, 6.0, (255, 240, 190, 255), (120, 82, 34, 255))
    if gold >= 2:
        art.rrect(320, 896, 704, 906, 4, GOLD_TOP, GOLD_BOT,
                  outline=INK, width=3.5)
    if gold >= 3:
        for x0, x1 in ((144, 186), (838, 880)):
            art.rrect(x0, 816, x1, 902, 10, GOLD_TOP, GOLD_BOT,
                      outline=INK, width=4.5)
            art.bolt((x0 + x1) * 0.5, 840, 5.0, (255, 244, 204, 255),
                     (120, 82, 34, 255))
            art.bolt((x0 + x1) * 0.5, 878, 5.0, (255, 244, 204, 255),
                     (120, 82, 34, 255))


def render_level(level: int) -> Canvas:
    spec = LEVEL_SPECS[level]
    art = Canvas()
    if spec["halo"]:
        draw_halo(art)
    draw_pipes(art, spec["pipes"])
    draw_fins(art, spec["fins"], level)
    draw_shoulders(art, spec["shoulders"], spec["gold"])
    draw_caps(art, spec["caps"], [], spec["heat"])
    draw_aux(art, spec["aux"])
    draw_rails(art, spec["plates"], spec["gold"])
    draw_glass_and_frames(art, spec)
    draw_spine(art, spec["gold"])
    draw_crown(art, spec, level)
    draw_base(art, spec)
    return art


def render_final(level: int) -> Image.Image:
    art = render_level(level)
    return art.img.resize((DESIGN, DESIGN), Image.Resampling.LANCZOS
                          if hasattr(Image, "Resampling") else Image.LANCZOS)


def simulate_engine(image: Image.Image) -> dict:
    """Reproduit fuel_tank_art : rognage alpha > 8 puis masque de verre."""
    arr = np.asarray(image.convert("RGBA"))
    alpha = arr[:, :, 3].astype(np.int32)
    ys, xs = np.where(alpha > 8)
    if len(xs) == 0:
        return {"ok": False, "reason": "image vide"}
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    crop = arr[y0:y1, x0:x1]
    height, width = crop.shape[:2]
    yy, xx = np.mgrid[0:height, 0:width]
    nx = (xx + 0.5) / width
    ny = (yy + 0.5) / height
    window = (nx > 0.14) & (nx < 0.86) & (ny > 0.31) & (ny < 0.80)
    ca = crop[:, :, 3].astype(np.int32)
    glass = window & (ca > 20) & (ca < 250)
    count = int(glass.sum())
    top = bottom = 0
    if count > 0:
        rows = np.where(glass.any(axis=1))[0]
        top, bottom = int(rows.min()), int(rows.max()) + 1
    semi_total = int(((ca > 20) & (ca < 250)).sum())
    scale = min(50.0 / width, 48.0 / height)
    return {
        "ok": count > 25000 and top > 0 and bottom > top,
        "bbox": (x0, y0, x1, y1),
        "crop": (width, height),
        "aspect": width / height,
        "glass": count,
        "semi_total": semi_total,
        "top": top,
        "bottom": bottom,
        "drawn": (round(width * scale, 2), round(height * scale, 2)),
    }


def validate(image: Image.Image) -> dict:
    arr = np.asarray(image.convert("RGBA"))
    alpha = arr[:, :, 3].astype(np.int32)
    ys, xs = np.where(alpha > 8)
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    crop = arr[y0:y1, x0:x1]
    height, width = crop.shape[:2]
    # zone de verre visible : rectangle normalisé du masque
    yy, xx = np.mgrid[0:height, 0:width]
    nx = (xx + 0.5) / width
    ny = (yy + 0.5) / height
    window = (nx > 0.14) & (nx < 0.86) & (ny > 0.31) & (ny < 0.80)
    ca = crop[:, :, 3].astype(np.int32)
    glass = window & (ca > 20) & (ca < 250)
    outside_semi = int((~window & (ca > 20) & (ca < 250)).sum())
    rows = np.where(glass.any(axis=1))[0]
    cols = np.where(glass.any(axis=0))[0]
    return {
        "bbox": (x0, y0, x1, y1),
        "crop": (width, height),
        "aspect": round(width / height, 3),
        "glass": int(glass.sum()),
        "top": int(rows.min()) if len(rows) else -1,
        "bottom": int(rows.max()) + 1 if len(rows) else -1,
        "left": int(cols.min()) if len(cols) else -1,
        "right": int(cols.max()) + 1 if len(cols) else -1,
        "outside_semi": outside_semi,
        "drawn": (round(min(50.0 / width, 48.0 / height) * width, 2),
                  round(min(50.0 / width, 48.0 / height) * height, 2)),
    }


def build() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for level in range(11, 21):
        image = render_final(level)
        path = OUT_DIR / f"fuellevel{level}.png"
        image.save(path, optimize=True)
        stats = validate(image)
        sim = simulate_engine(image)
        print(f"fuellevel{level}: {path.stat().st_size // 1024} Ko "
              f"bbox={stats['bbox']} crop={stats['crop']} "
              f"aspect={stats['aspect']} verre={stats['glass']} px "
              f"haut/bas={stats['top']}/{stats['bottom']} "
              f"hors-fenetre={stats['outside_semi']} "
              f"sim_ok={sim['ok']} dessine={stats['drawn']}")
        if not sim["ok"]:
            raise SystemExit(f"fuellevel{level}: masque de verre invalide "
                             f"{sim}")


if __name__ == "__main__":
    build()
