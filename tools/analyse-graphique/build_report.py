# -*- coding: utf-8 -*-
"""Construit le rapport graphique docs/analyse-graphique/index.html
à partir des sorties des 5 sous-agents (docs/analyse-graphique/agents/*.json).

Usage : python tools/analyse-graphique/build_report.py (Pillow requis).
"""
import json, math, os, html, io, base64
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
AG = os.path.join(ROOT, "docs", "analyse-graphique", "agents")
OUT = os.path.join(ROOT, "docs", "analyse-graphique", "index.html")

def load(name):
    with open(os.path.join(AG, name), encoding="utf-8") as f:
        return json.load(f)

C = load("cartes.json")
M = load("modules.json")
K = load("code.json")
E = load("ecrans.json")
R = load("ressources.json")

NBSP = "\u202f"

def esc(s):
    return html.escape(str(s), quote=True)

def fn(x, dec=0):
    if x is None:
        return "—"
    s = f"{x:,.{dec}f}"
    return s.replace(",", NBSP).replace(".", ",")

def mo(b):
    return fn(b / 1e6, 1)

def pct(x, dec=1):
    return fn(x, dec) + "%"

YB = {-2: "#ff9f5a", -1: "#ffcb6b", 0: "#5bd7ff", 1: "#7ee2a8", 2: "#ff7ac6"}
YBLAB = {-2: "−2", -1: "−1", 0: "0", 1: "+1", 2: "+2"}
FAMC = {
    "Cabines": "#b18cff", "Armes": "#ffcb6b", "Défenses": "#5bd7ff",
    "Carburant": "#7ee2a8", "Utilitaire": "#ff7ac6",
    "Modules spéciaux (bouton)": "#ff9f5a",
}
FAMIDC = {
    "cabines": "#b18cff", "armes": "#ffcb6b", "defenses": "#5bd7ff",
    "carburant": "#7ee2a8", "utilitaire": "#ff7ac6", "speciaux": "#ff9f5a",
}
DIRC = {
    "game": "#ff7ac6", "menu": "#5bd7ff", "hangar": "#ffcb6b",
    "progression": "#7ee2a8", "ship": "#b18cff", "shop": "#ff9f5a",
    "farm": "#5b8cff", "viewer": "#3fc9bb", "autoload": "#e879f9",
    "generators": "#f6a56f", "craft": "#f472b6", "ui": "#38bdf8",
    "settings": "#a3e635", "ux": "#c084fc", "audit": "#fb7185",
    "audio": "#facc15", "scripts": "#94a3b8", "render": "#64748b",
}

def svg_open(w, h, label, cls=""):
    return (f'<svg class="{cls}" viewBox="0 0 {w} {h}" role="img" '
            f'aria-label="{esc(label)}" xmlns="http://www.w3.org/2000/svg" '
            'font-family="Segoe UI, system-ui, -apple-system, Arial, sans-serif">')

def txt(x, y, s, size=10, fill="#8ea3c0", anchor="start", weight="400", extra=""):
    return (f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" fill="{fill}" '
            f'text-anchor="{anchor}" font-weight="{weight}" {extra}>{esc(s)}</text>')

# ---------------------------------------------------------------- 1. CARTES

def svg_map_strip():
    L = C["mapLayout"]
    nodes, links, decos = L["nodes"], L["links"], L["decorations"]
    W, H = 1280, 176
    xmin, xmax, ymin, ymax = 340, 27720, -115, 605
    l, r, t, b = 16, 1264, 32, 154
    X = lambda x: l + (x - xmin) / (xmax - xmin) * (r - l)
    Y = lambda y: t + (y - ymin) / (ymax - ymin) * (b - t)
    p = [svg_open(W, H, "Carte complète des 128 niveaux : 246 nœuds et 245 liens sur 26 880 pixels")]
    p.append(f'<rect x="0" y="0" width="{W}" height="{H}" rx="12" fill="#091120"/>')
    for i in range(4):
        x1 = l + (i * 32 / 128) * (r - l)
        x2 = l + ((i + 1) * 32 / 128) * (r - l)
        if i % 2 == 0:
            p.append(f'<rect x="{x1:.1f}" y="24" width="{x2-x1:.1f}" height="136" fill="#ffffff" opacity=".022"/>')
        p.append(txt((x1 + x2) / 2, 15, f"Niv. {i*32+1}–{(i+1)*32}", 10.5, "#9db3cf", "middle", "600"))
    for row in range(-2, 3):
        yy = Y(240 + row * 120)
        p.append(f'<line x1="{l}" y1="{yy:.1f}" x2="{r}" y2="{yy:.1f}" stroke="#1a2b45" stroke-dasharray="2 5"/>')
    for a, b2 in links:
        na, nb = nodes[a], nodes[b2]
        p.append(f'<line x1="{X(na[0]):.1f}" y1="{Y(na[1]):.1f}" x2="{X(nb[0]):.1f}" y2="{Y(nb[1]):.1f}" '
                 'stroke="#69b7ff" stroke-opacity=".22" stroke-width=".7"/>')
    for d in decos:
        p.append(f'<circle cx="{X(d[0]):.1f}" cy="{Y(d[1]):.1f}" r=".75" fill="#52678a" opacity=".55"/>')
    for n in nodes:
        x, y, lev, yl, mid, sc = n
        if mid:
            extra = ' stroke="#ffffff" stroke-width=".7"' if lev == 0 else ""
            p.append(f'<circle cx="{X(x):.1f}" cy="{Y(y):.1f}" r="2.15" fill="{YB[int(yl)]}"{extra}>'
                     f'<title>Niveau {lev+1} · rangée {int(yl)}</title></circle>')
        else:
            p.append(f'<circle cx="{X(x):.1f}" cy="{Y(y):.1f}" r="1" fill="#7d94b5" opacity=".7"/>')
    for col in (32, 64, 96):
        xx = X(410 + col * 210)
        p.append(f'<line x1="{xx:.1f}" y1="24" x2="{xx:.1f}" y2="160" stroke="#39506f" stroke-dasharray="3 5"/>')
    p.append('</svg>')
    return "".join(p)

def svg_map_zoom():
    L = C["mapLayout"]
    nodes, links, decos = L["nodes"], L["links"], L["decorations"]
    keep = {i for i, n in enumerate(nodes) if int(n[2]) <= 12}
    W, H = 760, 372
    xmin, xmax, ymin, ymax = 360, 3080, -125, 625
    l, r, t, b = 20, 740, 28, 326
    X = lambda x: l + (x - xmin) / (xmax - xmin) * (r - l)
    Y = lambda y: t + (y - ymin) / (ymax - ymin) * (b - t)
    p = [svg_open(W, H, "Zoom sur les 13 premières colonnes de la carte : planètes, leurres, décorations, liens et fenêtre 9 par 5")]
    p.append(f'<rect x="0" y="0" width="{W}" height="{H}" rx="12" fill="#091120"/>')
    for row in range(-2, 3):
        yy = Y(240 + row * 120)
        p.append(f'<line x1="{l}" y1="{yy:.1f}" x2="{r}" y2="{yy:.1f}" stroke="#1a2b45" stroke-dasharray="3 5"/>')
    # fenêtre type 9 x 5 (9 colonnes = 1890 px, 5 rangées = 600 px)
    wx1, wx2 = X(410), X(410 + 9 * 210)
    wy1, wy2 = Y(-60), Y(540)
    p.append(f'<rect x="{wx1:.1f}" y="{wy1:.1f}" width="{wx2-wx1:.1f}" height="{wy2-wy1:.1f}" rx="10" '
             'fill="#5bd7ff" fill-opacity=".04" stroke="#5bd7ff" stroke-opacity=".75" stroke-dasharray="6 5"/>')
    p.append(txt(wx1 + 9, wy1 + 16, "fenêtre type 9 × 5 ≈ 1 890 × 600 px", 10, "#8fe4ff", "start", "600"))
    for a, b2 in links:
        if a in keep and b2 in keep:
            na, nb = nodes[a], nodes[b2]
            p.append(f'<line x1="{X(na[0]):.1f}" y1="{Y(na[1]):.1f}" x2="{X(nb[0]):.1f}" y2="{Y(nb[1]):.1f}" '
                     'stroke="#73b9f2" stroke-opacity=".33" stroke-width="1.2"/>')
    for d in decos:
        if d[0] <= xmax and d[1] >= ymin:
            p.append(f'<circle cx="{X(d[0]):.1f}" cy="{Y(d[1]):.1f}" r="1.5" fill="#4b6182" opacity=".75"/>')
    for i in keep:
        x, y, lev, yl, mid, sc = nodes[i]
        cx, cy = X(x), Y(y)
        if mid:
            rr = 4.2 + 4.8 * sc
            ring = ' stroke="#ffffff" stroke-width="2"' if lev == 0 else ' stroke="#06101e" stroke-width="1.1"'
            p.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{rr:.1f}" fill="{YB[int(yl)]}"{ring}>'
                     f'<title>Niveau {lev+1} · rangée {int(yl)} · échelle {sc:.2f}</title></circle>')
            p.append(txt(cx, cy - rr - 4, str(lev + 1), 9.5, "#e8f1fb", "middle", "600"))
        else:
            rr = 4 + 3 * sc
            p.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{rr:.1f}" fill="#0b1527" stroke="#7891b2" '
                     'stroke-opacity=".85" stroke-width="1.2"><title>Leurre · colonne '
                     f'{lev+1}, rangée {int(yl)}</title></circle>')
    legend = [
        ("#5bd7ff", "Planète réelle (128)"),
        ("#0b1527", "Leurre (118)"),
        ("#4b6182", "Décoration (102)"),
        ("#73b9f2", "Lien (245)"),
    ]
    lx = 22
    ly = 352
    for col, lab in legend:
        p.append(f'<circle cx="{lx+5}" cy="{ly-4}" r="4.5" fill="{col}" stroke="#7891b2" stroke-width=".8"/>')
        p.append(txt(lx + 15, ly, lab, 10, "#8ea3c0"))
        lx += 170 if lab.startswith("Décoration") else 155
    p.append('</svg>')
    return "".join(p)

def svg_difficulty():
    levels = C["levels"]
    seg = C["summary"]["difficulty"]["segments"]
    W, H = 920, 292
    l, r, t, b = 50, 902, 44, 246
    X = lambda i: l + i / 127 * (r - l)
    Y = lambda v: b - v / 5.5 * (b - t)
    p = [svg_open(W, H, "Courbe de difficulté simulée des 128 niveaux, après modificateurs")]
    p.append('<defs><linearGradient id="gDiff" x1="0" y1="0" x2="0" y2="1">'
             '<stop offset="0" stop-color="#5bd7ff" stop-opacity=".55"/>'
             '<stop offset="1" stop-color="#5bd7ff" stop-opacity="0"/></linearGradient></defs>')
    for i in range(4):
        x1 = X(i * 32)
        x2 = X((i + 1) * 32 - 1)
        if i % 2 == 0:
            p.append(f'<rect x="{x1:.1f}" y="{t}" width="{x2-x1:.1f}" height="{b-t}" fill="#ffffff" opacity=".023"/>')
        key = f"{i*32+1}-{(i+1)*32}"
        s = seg[key]
        p.append(txt((x1 + x2) / 2, 16, f"{i*32+1}–{(i+1)*32} · moy. {fn(s['mean'],2)}", 10.5, "#9db3cf", "middle", "600"))
    for v in (0, 1, 2, 3, 4, 5.5):
        yy = Y(v)
        p.append(f'<line x1="{l}" y1="{yy:.1f}" x2="{r}" y2="{yy:.1f}" stroke="#1c2d48" stroke-dasharray="2 5"/>')
        p.append(txt(l - 8, yy + 3.5, fn(v, 1) if v == 5.5 else str(int(v)), 10, "#7e94b3", "end"))
    pts = [(X(i), Y(lv["difficulty"])) for i, lv in enumerate(levels)]
    area = f'M {pts[0][0]:.1f} {b} ' + " ".join(f'L {x:.1f} {y:.1f}' for x, y in pts) + f' L {pts[-1][0]:.1f} {b} Z'
    line = "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in pts)
    p.append(f'<path d="{area}" fill="url(#gDiff)"/>')
    p.append(f'<path d="{line}" fill="none" stroke="#5bd7ff" stroke-width="2.1" stroke-linejoin="round"/>')
    for i, lv in enumerate(levels):
        tags = lv.get("tags") or []
        col = "#5bd7ff"
        if "difficile" in tags:
            col = "#ffcb6b"
        elif "facile" in tags:
            col = "#7ee2a8"
        elif "variation" in tags:
            col = "#b18cff"
        p.append(f'<circle cx="{pts[i][0]:.1f}" cy="{pts[i][1]:.1f}" r="2.6" fill="{col}" stroke="#08101f" stroke-width=".5">'
                 f'<title>Niv. {lv["number"]} · difficulté {fn(lv["difficulty"],2)} · {esc(", ".join(tags) or "standard")}</title></circle>')
    hard = max(levels, key=lambda v: v["difficulty"])
    hx, hy = pts[hard["number"] - 1]
    p.append(f'<circle cx="{hx:.1f}" cy="{hy:.1f}" r="5.5" fill="none" stroke="#ffcb6b" stroke-width="1.4"/>')
    p.append(f'<line x1="{hx:.1f}" y1="{hy-6:.1f}" x2="{hx+34:.1f}" y2="{hy-22:.1f}" stroke="#ffcb6b" stroke-opacity=".7"/>')
    p.append(txt(hx + 38, hy - 22, f"Niv. {hard['number']} · {fn(hard['difficulty'],2)}", 10.5, "#ffcb6b", "start", "600"))
    for xv, lab in ((0, "1"), (31, "32"), (63, "64"), (95, "96"), (127, "128")):
        p.append(txt(X(xv), b + 17, lab, 10, "#7e94b3", "middle"))
    p.append(txt((l + r) / 2, H - 8, "niveau (1 à 128)", 10.5, "#8ea3c0", "middle"))
    p.append('</svg>')
    return "".join(p)

def svg_load_reward():
    levels = C["levels"]
    W, H = 920, 352
    l, r, t, b = 56, 900, 28, 292
    X = lambda v: l + v / 1120 * (r - l)
    Y = lambda v: b - v / 205 * (b - t)
    p = [svg_open(W, H, "Nuage de points : charge contre récompense effective pour les 128 niveaux")]
    for xv in range(0, 1001, 200):
        xx = X(xv)
        p.append(f'<line x1="{xx:.1f}" y1="{t}" x2="{xx:.1f}" y2="{b}" stroke="#1c2d48" stroke-dasharray="2 5"/>')
        p.append(txt(xx, b + 17, fn(xv), 10, "#7e94b3", "middle"))
    for yv in range(0, 201, 50):
        yy = Y(yv)
        p.append(f'<line x1="{l}" y1="{yy:.1f}" x2="{r}" y2="{yy:.1f}" stroke="#1c2d48" stroke-dasharray="2 5"/>')
        p.append(txt(l - 8, yy + 3.5, str(yv), 10, "#7e94b3", "end"))
    for xv, lab in ((168.25, "seuil bas 168"), (348.51, "seuil haut 349")):
        xx = X(xv)
        p.append(f'<line x1="{xx:.1f}" y1="{t}" x2="{xx:.1f}" y2="{b}" stroke="#8ea3c0" stroke-dasharray="4 4" stroke-opacity=".6"/>')
        p.append(txt(xx + 4, t + 11, lab, 9.5, "#9db3cf"))
    for lv in levels:
        tags = lv.get("tags") or []
        col = "#5bd7ff"
        if "difficile" in tags:
            col = "#ffcb6b"
        elif "facile" in tags:
            col = "#7ee2a8"
        elif "variation" in tags:
            col = "#b18cff"
        rr = 2.5 + math.sqrt(lv["plannedEnemies"]) / 16
        cx, cy = X(lv["loadScore"]), Y(lv["effectiveReward"])
        p.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{rr:.1f}" fill="{col}" fill-opacity=".8" stroke="#08101f" stroke-width=".6">'
                 f'<title>Niv. {lv["number"]} · charge {fn(lv["loadScore"],1)} · récompense {lv["effectiveReward"]} · '
                 f'{lv["plannedEnemies"]} ennemis · {esc(", ".join(tags) or "standard")}</title></circle>')
    top = max(levels, key=lambda v: v["loadScore"])
    p.append(txt(X(top["loadScore"]) - 12, Y(top["effectiveReward"]) - 2, f"Niv. {top['number']}", 10.5, "#ffcb6b", "end", "600"))
    p.append(txt((l + r) / 2, H - 8, "charge du niveau (loadScore)", 10.5, "#8ea3c0", "middle"))
    p.append(f'<text x="14" y="{(t+b)/2}" font-size="10.5" fill="#8ea3c0" text-anchor="middle" transform="rotate(-90 14 {(t+b)/2})">récompense effective (cristaux)</text>')
    p.append('</svg>')
    return "".join(p)

def svg_enemies():
    levels = C["levels"]
    W, H = 920, 236
    l, r, t, b = 52, 902, 26, 196
    X = lambda i: l + i / 127 * (r - l)
    Y = lambda v: b - v / 2650 * (b - t)
    p = [svg_open(W, H, "Nombre d'ennemis prévus par niveau, de 14 à 2 546")]
    p.append('<defs><linearGradient id="gEnemy" x1="0" y1="0" x2="0" y2="1">'
             '<stop offset="0" stop-color="#ffcb6b" stop-opacity=".4"/>'
             '<stop offset="1" stop-color="#ffcb6b" stop-opacity="0"/></linearGradient></defs>')
    for i in range(4):
        x1, x2 = X(i * 32), X((i + 1) * 32 - 1)
        if i % 2 == 0:
            p.append(f'<rect x="{x1:.1f}" y="{t}" width="{x2-x1:.1f}" height="{b-t}" fill="#ffffff" opacity=".023"/>')
        p.append(txt((x1 + x2) / 2, 15, f"{i*32+1}–{(i+1)*32}", 10, "#9db3cf", "middle", "600"))
    for v in (0, 500, 1000, 1500, 2000, 2500):
        yy = Y(v)
        p.append(f'<line x1="{l}" y1="{yy:.1f}" x2="{r}" y2="{yy:.1f}" stroke="#1c2d48" stroke-dasharray="2 5"/>')
        p.append(txt(l - 8, yy + 3.5, fn(v), 10, "#7e94b3", "end"))
    pts = [(X(i), Y(lv["plannedEnemies"])) for i, lv in enumerate(levels)]
    area = f'M {pts[0][0]:.1f} {b} ' + " ".join(f'L {x:.1f} {y:.1f}' for x, y in pts) + f' L {pts[-1][0]:.1f} {b} Z'
    line = "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in pts)
    p.append(f'<path d="{area}" fill="url(#gEnemy)"/>')
    p.append(f'<path d="{line}" fill="none" stroke="#ffcb6b" stroke-width="1.9" stroke-linejoin="round"/>')
    top = max(levels, key=lambda v: v["plannedEnemies"])
    tx_, ty_ = pts[top["number"] - 1]
    p.append(f'<circle cx="{tx_:.1f}" cy="{ty_:.1f}" r="4" fill="#ffcb6b" stroke="#08101f" stroke-width="1"/>')
    p.append(txt(tx_ - 8, ty_ - 6, f"Niv. {top['number']} · {fn(top['plannedEnemies'])}", 10.5, "#ffcb6b", "end", "600"))
    for xv, lab in ((0, "1"), (31, "32"), (63, "64"), (95, "96"), (127, "128")):
        p.append(txt(X(xv), b + 17, lab, 10, "#7e94b3", "middle"))
    p.append('</svg>')
    return "".join(p)

# --------------------------------------------------------------- 2. MODULES

def svg_port():
    P = M["port"]
    order = P["unlockOrder"]
    W, H = 760, 388
    cell, gap, ox, oy = 52, 7, 22, 40
    tiers = [(1, 13, "#5bd7ff"), (14, 21, "#b18cff"), (22, 36, "#ffcb6b"), (37, 45, "#ff7ac6")]
    ship = {(4, 2): "C", (4, 3): "G", (4, 4): "F"}
    p = [svg_open(W, H, "Grille du port 9 par 5 : ordre de déblocage des 45 cases en 4 paliers, modules du vaisseau de départ")]
    p.append(f'<rect x="0" y="0" width="{W}" height="{H}" rx="12" fill="#091120"/>')
    p.append(txt(ox, 22, "PORT 9 × 5 · ordre de déblocage (1 à 45)", 11, "#cfe0f4", "start", "700"))
    for row in range(5):
        for col in range(9):
            val = int(order[row][col])
            colr = next(c for lo, hi, c in tiers if lo <= val <= hi)
            initial = val <= 13
            x = ox + col * (cell + gap)
            y = oy + row * (cell + gap)
            op = ".32" if initial else ".15"
            p.append(f'<rect x="{x}" y="{y}" width="{cell}" height="{cell}" rx="9" fill="{colr}" fill-opacity="{op}" '
                     f'stroke="{colr}" stroke-opacity="{".95" if initial else ".5"}" stroke-width="{1.6 if initial else 1}">'
                     f'<title>Case (col {col+1}, rangée {row+1}) · ordre {val}</title></rect>')
            p.append(txt(x + cell / 2, y + cell / 2 + 6, str(val), 16, "#f2f7ff", "middle", "700"))
            if (col, row) in ship:
                p.append(f'<circle cx="{x+13}" cy="{y+13}" r="9" fill="#ffffff"/>')
                p.append(txt(x + 13, y + 16.5, ship[(col, row)], 10, "#07101c", "middle", "800"))
    # légende paliers
    lx = 574
    p.append(txt(lx, 52, "Paliers", 11, "#cfe0f4", "start", "700"))
    labels = ["1–13 · départ", "14–21 · extension 1", "22–36 · extension 2", "37–45 · port complet"]
    counts = ["13 cases", "8 cases", "15 cases", "9 cases"]
    for i, (lo, hi, colr) in enumerate(tiers):
        yy = 76 + i * 34
        p.append(f'<rect x="{lx}" y="{yy-10}" width="12" height="12" rx="3" fill="{colr}"/>')
        p.append(txt(lx + 19, yy, labels[i], 10.5, "#dbe8f7", "start", "600"))
        p.append(txt(lx + 19, yy + 13, counts[i], 9.5, "#8ea3c0"))
    p.append(txt(lx, 226, "Vaisseau de départ", 11, "#cfe0f4", "start", "700"))
    p.append(txt(lx, 245, "C  CABINE (4,2)", 10, "#b9cbe3"))
    p.append(txt(lx, 261, "G  GRAPPIN (4,3)", 10, "#b9cbe3"))
    p.append(txt(lx, 277, "F  RÉSERVOIR (4,4)", 10, "#b9cbe3"))
    p.append(txt(lx, 309, "50 px par case", 10, "#8ea3c0"))
    p.append(txt(lx, 325, "450 × 250 px", 10, "#8ea3c0"))
    p.append(txt(ox, 366, "Cases pleines = 13 cases ouvertes au départ (portSize 13). Port complet à 45 cases. "
                          "L’ordre suit unlockOrder, pas la distance.", 10, "#8ea3c0"))
    p.append('</svg>')
    return "".join(p)

def donut_path(cx, cy, ro, ri, a0, a1):
    # angles in degrees, 0 = top, clockwise
    def pt(rad, a):
        ang = math.radians(a - 90)
        return cx + rad * math.cos(ang), cy + rad * math.sin(ang)
    large = 1 if (a1 - a0) > 180 else 0
    x0, y0 = pt(ro, a0); x1, y1 = pt(ro, a1)
    x2, y2 = pt(ri, a1); x3, y3 = pt(ri, a0)
    return (f'M {x0:.2f} {y0:.2f} A {ro} {ro} 0 {large} 1 {x1:.2f} {y1:.2f} '
            f'L {x2:.2f} {y2:.2f} A {ri} {ri} 0 {large} 0 {x3:.2f} {y3:.2f} Z')

def svg_family_donut():
    W, H = 500, 300
    cx, cy, ro, ri = 128, 152, 92, 58
    total = sum(f["catalogModules"] for f in M["families"])
    p = [svg_open(W, H, "Répartition des 347 modules du laboratoire par famille")]
    p.append(f'<rect x="0" y="0" width="{W}" height="{H}" rx="12" fill="#091120"/>')
    ang = 0.0
    for f in M["families"]:
        a = f["catalogModules"] / total * 360
        col = FAMIDC[f["id"]]
        p.append(f'<path d="{donut_path(cx, cy, ro, ri, ang, ang + a)}" fill="{col}" stroke="#091120" stroke-width="2">'
                 f'<title>{esc(f["label"])} · {f["typeCount"]} types · {f["catalogModules"]} modules</title></path>')
        ang += a
    p.append(txt(cx, cy - 2, str(total), 30, "#ffffff", "middle", "700"))
    p.append(txt(cx, cy + 17, "modules", 11, "#8ea3c0", "middle"))
    p.append(txt(cx, cy + 33, "20 types", 10, "#5bd7ff", "middle", "600"))
    ly = 52
    for f in M["families"]:
        col = FAMIDC[f["id"]]
        prem = f" · premium {fn(len(f['premiumTypes']))}" if f["premiumTypes"] else ""
        p.append(f'<rect x="262" y="{ly-10}" width="11" height="11" rx="3" fill="{col}"/>')
        p.append(txt(281, ly, f["label"], 11.5, "#e8f1fb", "start", "600"))
        p.append(txt(281, ly + 14, f"{f['typeCount']} types · {f['catalogModules']} modules{prem}", 10, "#8ea3c0"))
        ly += 35
    p.append(txt(22, 286, "347 modules et 1 298 couches de dessin au laboratoire (0 art manquant).", 10, "#8ea3c0"))
    p.append('</svg>')
    return "".join(p)

def svg_price():
    types = [t for t in M["types"] if t.get("priceL1") is not None]
    types.sort(key=lambda t: -t["priceMax"])
    W = 960
    rowH = 25
    top = 42
    H = top + len(types) * rowH + 34
    x0, x1 = 202, 812
    X = lambda v: x0 + (math.log10(max(v, 1)) / 4) * (x1 - x0)
    p = [svg_open(W, H, "Prix des modules au niveau 1 et au niveau maximum, échelle logarithmique")]
    p.append(f'<rect x="0" y="0" width="{W}" height="{H}" rx="12" fill="#091120"/>')
    p.append(f'<rect x="202" y="14" width="9" height="9" rx="2" fill="#5bd7ff"/>')
    p.append(txt(216, 23, "Niveau 1", 10.5, "#b9cbe3"))
    p.append(f'<rect x="282" y="14" width="9" height="9" rx="2" fill="#ffcb6b"/>')
    p.append(txt(296, 23, "Niveau max", 10.5, "#b9cbe3"))
    p.append(txt(392, 23, "★ = premium (non achetable)", 10, "#ffcb6b"))
    p.append(txt(940, 23, "prix en cristaux", 10, "#8ea3c0", "end"))
    for v in (1, 10, 100, 1000, 10000):
        xx = X(v)
        p.append(f'<line x1="{xx:.1f}" y1="30" x2="{xx:.1f}" y2="{H-26}" stroke="#1c2d48" stroke-dasharray="2 5"/>')
        p.append(txt(xx, H - 10, fn(v), 9.5, "#7e94b3", "middle"))
    for i, t in enumerate(types):
        y = top + i * rowH
        col = FAMC.get(t["family"], "#5bd7ff")
        p.append(f'<rect x="6" y="{y+4}" width="4" height="17" rx="2" fill="{col}"/>')
        label = f'{t["nameFr"]} ({t["type"]})'
        prem = ' <tspan fill="#ffcb6b">★</tspan>' if t["premium"] else ""
        p.append(f'<text x="18" y="{y+17}" font-size="11" fill="#dbe8f7" font-weight="600">{esc(label)}{prem}</text>')
        v1, vm = t["priceL1"], t["priceMax"]
        w1 = max(2.0, X(v1) - x0)
        wm = max(2.0, X(vm) - x0)
        p.append(f'<rect x="{x0}" y="{y+5}" width="{w1:.1f}" height="6" rx="2" fill="#5bd7ff" opacity=".8"/>')
        p.append(f'<rect x="{x0}" y="{y+13}" width="{wm:.1f}" height="6" rx="2" fill="#ffcb6b" opacity=".9"/>')
        p.append(txt(826, y + 17, f"{fn(v1)} → {fn(vm)}", 10.2, "#9db3cf"))
    p.append('</svg>')
    return "".join(p)

def svg_damage():
    ws = [t for t in M["types"] if t.get("growth") and "damage" in t["growth"] and t["type"] != 50]
    ws.sort(key=lambda t: -t["statsMax"]["damage"])
    W = 920
    rowH = 33
    top = 44
    H = top + len(ws) * rowH + 36
    x0, x1 = 184, 796
    X = lambda v: x0 + (math.log10(max(v, 1)) / 4) * (x1 - x0)
    p = [svg_open(W, H, "Dégâts par tir des armes au niveau 1 et au niveau 20, échelle logarithmique")]
    p.append(f'<rect x="0" y="0" width="{W}" height="{H}" rx="12" fill="#091120"/>')
    p.append(f'<rect x="184" y="13" width="9" height="9" rx="2" fill="#5bd7ff" opacity=".75"/>')
    p.append(txt(198, 22, "Dégâts niveau 1", 10.5, "#b9cbe3"))
    p.append(f'<rect x="290" y="13" width="9" height="9" rx="2" fill="#ffcb6b"/>')
    p.append(txt(304, 22, "Dégâts niveau 20", 10.5, "#b9cbe3"))
    p.append(txt(900, 22, "échelle log · étoile = premium", 10, "#8ea3c0", "end"))
    for v in (1, 10, 100, 1000, 10000):
        xx = X(v)
        p.append(f'<line x1="{xx:.1f}" y1="32" x2="{xx:.1f}" y2="{H-28}" stroke="#1c2d48" stroke-dasharray="2 5"/>')
        p.append(txt(xx, H - 11, fn(v), 9.5, "#7e94b3", "middle"))
    for i, t in enumerate(ws):
        y = top + i * rowH
        d1, dm = t["statsL1"]["damage"], t["statsMax"]["damage"]
        col = FAMC.get(t["family"], "#ffcb6b")
        p.append(f'<rect x="6" y="{y+8}" width="4" height="17" rx="2" fill="{col}"/>')
        prem = ' <tspan fill="#ffcb6b">★</tspan>' if t["premium"] else ""
        p.append(f'<text x="18" y="{y+21}" font-size="11.5" fill="#dbe8f7" font-weight="600">{esc(t["nameFr"])}{prem}</text>')
        w1 = max(1.5, X(d1) - x0)
        wm = max(1.5, X(dm) - x0)
        p.append(f'<rect x="{x0}" y="{y+8}" width="{w1:.1f}" height="8" rx="2" fill="#5bd7ff" opacity=".55"/>')
        p.append(f'<rect x="{x0}" y="{y+19}" width="{wm:.1f}" height="8" rx="2" fill="#ffcb6b" opacity=".92"/>')
        p.append(txt(810, y + 21, f"{fn(d1)} → {fn(dm)}", 10.5, "#9db3cf"))
    p.append('</svg>')
    return "".join(p)

def svg_unlock_timeline():
    types = M["types"]
    items = [
        (0, "Départ : RÉSERVOIR, FUSIL, LASER, GRAPPIN", "#7ee2a8"),
        (7, "APPEL DE SOUTIEN (57)", "#ff9f5a"),
        (9, "BOMBE ATOMIQUE (55)", "#ff9f5a"),
        (11, "MODULE DE RÉPARATION (56)", "#ff9f5a"),
        (20, "CANON ALIEN (35)", "#ffcb6b"),
        (40, "PROTOBOUCLIER (40)", "#5bd7ff"),
        (60, "RAILGUN (60)", "#ffcb6b"),
        (80, "CANON À PLOMB (61)", "#ffcb6b"),
        (100, "BOBINE TESLA (62)", "#ffcb6b"),
    ]
    W, H = 940, 232
    l, r = 60, 900
    X = lambda lv: l + lv / 127 * (r - l)
    axis = 122
    p = [svg_open(W, H, "Frise des déblocages de modules par récompense de niveau, de 0 à 100")]
    p.append(f'<rect x="0" y="0" width="{W}" height="{H}" rx="12" fill="#091120"/>')
    p.append(f'<line x1="{l}" y1="{axis}" x2="{r}" y2="{axis}" stroke="#2b415f" stroke-width="2"/>')
    for lv in (0, 20, 40, 60, 80, 100, 127):
        xx = X(lv)
        p.append(f'<line x1="{xx:.1f}" y1="{axis-5}" x2="{xx:.1f}" y2="{axis+5}" stroke="#57708f"/>')
        p.append(txt(xx, axis + 18, str(lv), 9.5, "#7e94b3", "middle"))
    lanes_above = [(100, 0), (78, 0), (56, 0)]
    lanes_below = [(178, 0), (202, 0)]
    placed = []
    for lv, lab, col in items:
        w = len(lab) * 5.55 + 14
        cx = X(lv)
        left = max(l, min(cx - w / 2, r - w))
        right = left + w
        chosen = None
        for lane, _ in lanes_above:
            if all(not (left < pr + 8 and right + 8 > pl) for pl, pr, p_lane in placed if p_lane == lane):
                chosen = (lane, "above")
                break
        if chosen is None:
            for lane, _ in lanes_below:
                if all(not (left < pr + 8 and right + 8 > pl) for pl, pr, p_lane in placed if p_lane == lane):
                    chosen = (lane, "below")
                    break
        if chosen is None:
            chosen = (lanes_below[-1][0], "below")
        ly, _ = chosen
        placed.append((left, right, ly))
        bx = max(l, min(cx, r))
        # connecteur
        y_end = ly + 4 if chosen[1] == "above" else ly - 10
        p.append(f'<line x1="{cx:.1f}" y1="{axis - (5 if chosen[1]=="above" else -5)}" x2="{cx:.1f}" y2="{y_end:.1f}" '
                 'stroke="#496182" stroke-width="1"/>')
        p.append(f'<circle cx="{cx:.1f}" cy="{axis}" r="4.2" fill="{col}" stroke="#091120" stroke-width="1.5"/>')
        p.append(txt(left + 2, ly, lab, 10.5, "#dbe8f7", "start", "600"))
    p.append(txt(l, H - 12, "Premium (visibles, non achetables) : GATOR, BISON, GUÉPARD, CANON PLASMA  ·  "
                            "Sans source : CABINE 0  ·  Fabriqué : Arme artisanale 50 (niv. R+G+B−2)",
                 9.8, "#8ea3c0"))
    p.append('</svg>')
    return "".join(p)

# ------------------------------------------------------------------ 3. CODE

def treemap_split(items, x, y, w, h, out):
    if len(items) == 1:
        out[items[0]["key"]] = (x, y, w, h)
        return
    total = sum(i["value"] for i in items)
    best_k, best_diff, acc = 1, None, 0
    for k in range(1, len(items)):
        acc += items[k - 1]["value"]
        diff = abs(acc - total / 2)
        if best_diff is None or diff < best_diff:
            best_diff, best_k = diff, k
    left_group, right_group = items[:best_k], items[best_k:]
    left_sum = sum(i["value"] for i in left_group)
    if w >= h:
        w1 = w * left_sum / total
        treemap_split(left_group, x, y, w1, h, out)
        treemap_split(right_group, x + w1, y, w - w1, h, out)
    else:
        h1 = h * left_sum / total
        treemap_split(left_group, x, y, w, h1, out)
        treemap_split(right_group, x, y + h1, w, h - h1, out)

def svg_treemap():
    folders = [f for f in K["folders"] if f["lines"] > 0]
    folders.sort(key=lambda f: -f["lines"])
    items = []
    for f in folders:
        short = f["path"].replace("scripts/", "")
        if short == "scripts":
            short = "racine"
        items.append({"key": f["path"], "value": f["lines"], "short": short, "f": f})
    W, H = 960, 420
    rects = {}
    treemap_split(items, 0, 0, W, H, rects)
    p = [svg_open(W, H, "Treemap des 18 dossiers de scripts : surface proportionnelle aux lignes, partie hachurée pour les tests")]
    p.append('<defs><pattern id="hatchTests" width="7" height="7" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">'
             '<rect width="7" height="7" fill="#0a1322"/><line x1="0" y1="0" x2="0" y2="7" stroke="#ffffff" stroke-opacity=".32" stroke-width="1.6"/>'
             '</pattern></defs>')
    p.append(f'<rect x="0" y="0" width="{W}" height="{H}" rx="12" fill="#091120"/>')
    for it in items:
        f = it["f"]
        x, y, w, h = rects[it["key"]]
        short = it["short"]
        col = DIRC.get(short, "#7f93ad")
        # marge intérieure
        g = 1.5
        rx, ry, rw, rh = x + g, y + g, max(0, w - 2 * g), max(0, h - 2 * g)
        if rw <= 0 or rh <= 0:
            continue
        test_frac = f["testLines"] / f["lines"] if f["lines"] else 0
        prod_frac = 1 - test_frac
        title = (f'{f["path"]} · {f["files"]} fichiers · {fn(f["lines"])} lignes '
                 f'(production {fn(f["productionLines"])}, tests/outils {fn(f["testLines"])})')
        if prod_frac > 0:
            p.append(f'<rect x="{rx:.1f}" y="{ry:.1f}" width="{rw:.1f}" height="{rh*prod_frac:.1f}" rx="3" fill="{col}" opacity=".82">'
                     f'<title>{esc(title)}</title></rect>')
        if test_frac > 0:
            p.append(f'<rect x="{rx:.1f}" y="{ry+rh*prod_frac:.1f}" width="{rw:.1f}" height="{rh*test_frac:.1f}" rx="3" fill="url(#hatchTests)">'
                     f'<title>{esc(title)}</title></rect>')
        p.append(f'<rect x="{rx:.1f}" y="{ry:.1f}" width="{rw:.1f}" height="{rh:.1f}" rx="3" fill="none" stroke="#091120" stroke-width="1.2"/>')
        if rw >= 66 and rh >= 34:
            fs = 12.5 if rw > 150 and rh > 65 else 10.5
            p.append(f'<text x="{rx+7:.1f}" y="{ry+fs+4:.1f}" font-size="{fs}" fill="#07101c" font-weight="700">{esc(short)}</text>')
            if rh >= (fs + 16):
                p.append(f'<text x="{rx+7:.1f}" y="{ry+fs*2+2:.1f}" font-size="{fs-1.5}" fill="#07101c" fill-opacity=".82" font-weight="600">{fn(f["lines"])} l.</text>')
            if rh >= 72 and rw > 130 and f["testLines"] > 0:
                p.append(f'<text x="{rx+7:.1f}" y="{ry+fs*2+17:.1f}" font-size="9" fill="#07101c" fill-opacity=".72">dont {fn(f["testLines"])} l. tests</text>')
        elif rw >= 34 and rh >= 18:
            p.append(f'<text x="{rx+4:.1f}" y="{ry+12:.1f}" font-size="8.6" fill="#07101c" font-weight="700">{esc(short)}</text>')
    p.append('</svg>')
    return "".join(p)

def svg_dep_arcs():
    edges = K["dependencyEdges"]
    # top 32 arêtes au niveau global (pas un sous-graphe filtré)
    sel = sorted(edges, key=lambda e: -e["weight"])[:32]
    used_src = sorted({e["source"] for e in sel},
                      key=lambda s: -sum(e["weight"] for e in sel if e["source"] == s))
    used_tgt = sorted({e["target"] for e in sel},
                      key=lambda t: -sum(e["weight"] for e in sel if e["target"] == t))
    W, H = 960, 650
    lx, rx_ = 152, 808
    top, bot = 54, 604
    def ypos(i, n):
        return top + (i + 0.5) / n * (bot - top)
    sy = {s: ypos(i, len(used_src)) for i, s in enumerate(used_src)}
    ty = {t: ypos(i, len(used_tgt)) for i, t in enumerate(used_tgt)}
    maxw = max(e["weight"] for e in sel)
    p = [svg_open(W, H, "Graphe des dépendances entre dossiers de production et autoloads : 32 arêtes les plus fortes sur 134")]
    p.append(f'<rect x="0" y="0" width="{W}" height="{H}" rx="12" fill="#091120"/>')
    p.append(txt(24, 24, "SOURCES", 10.5, "#7e94b3", "start", "700"))
    p.append(txt(936, 24, "CIBLES", 10.5, "#7e94b3", "end", "700"))
    for e in sel:
        x1, y1 = lx + 12, sy[e["source"]]
        x2, y2 = rx_ - 12, ty[e["target"]]
        col = "#ffcb6b" if e["target"].startswith("autoload:") else "#5bd7ff"
        wdt = 0.7 + (e["weight"] ** 0.55) * 0.3
        op = 0.18 + 0.32 * (e["weight"] / maxw) ** 0.5
        p.append(f'<path d="M {x1:.1f} {y1:.1f} C {x1+250:.1f} {y1:.1f}, {x2-250:.1f} {y2:.1f}, {x2:.1f} {y2:.1f}" '
                 f'fill="none" stroke="{col}" stroke-width="{wdt:.2f}" stroke-opacity="{op:.2f}">'
                 f'<title>{esc(e["source"])} → {esc(e["target"])} : {e["weight"]} références</title></path>')
    for s in used_src:
        y = sy[s]
        lab = s.replace("scripts/", "") if s != "scripts" else "racine"
        p.append(f'<circle cx="{lx}" cy="{y:.1f}" r="5.5" fill="#5bd7ff"/>')
        p.append(txt(lx - 14, y + 4, lab, 12, "#e8f1fb", "end", "600"))
    for t in used_tgt:
        y = ty[t]
        autoload = t.startswith("autoload:")
        col = "#ffcb6b" if autoload else "#5bd7ff"
        lab = t.replace("autoload:", "") if autoload else (t.replace("scripts/", "") if t != "scripts" else "racine")
        p.append(f'<circle cx="{rx_}" cy="{y:.1f}" r="5.5" fill="{col}"/>')
        p.append(txt(rx_ + 14, y + 4, lab + ("  (autoload)" if autoload else ""), 12, "#ffe3a6" if autoload else "#e8f1fb", "start", "600"))
    p.append(f'<circle cx="26" cy="{H-16}" r="4.5" fill="#5bd7ff"/>')
    p.append(txt(37, H - 12, "cible = dossier", 10, "#9db3cf"))
    p.append(f'<circle cx="150" cy="{H-16}" r="4.5" fill="#ffcb6b"/>')
    p.append(txt(161, H - 12, "cible = autoload", 10, "#9db3cf"))
    p.append(txt(936, H - 12, "épaisseur = occurrences · analyse statique, tests exclus · top 32 arêtes sur 134", 10, "#8ea3c0", "end"))
    p.append('</svg>')
    return "".join(p)

# ----------------------------------------------------------------- ÉCRANS

def gallery_html():
    out = []
    for i, g in enumerate(E["gallery"]):
        wide = " feature" if "module-lab" in g["rel"] else ""
        im = Image.open(os.path.join(ROOT, "docs", g["rel"])).convert("RGB")
        buf = io.BytesIO()
        im.save(buf, "WEBP", quality=84, method=6)
        uri = "data:image/webp;base64," + base64.b64encode(buf.getvalue()).decode("ascii")
        out.append(
            f'<figure class="{wide.strip()}">'
            f'<img src="{uri}" alt="{esc(g["caption"])}" width="{g["width"]}" height="{g["height"]}">'
            f'<figcaption><span class="fig-num">{i+1:02d}</span> {esc(g["caption"])} '
            f'<span class="fig-dim">aperçu WebP intégré · source PNG {g["width"]}×{g["height"]}</span></figcaption></figure>')
    return "".join(out)

def routes_pills():
    routes = sorted(K["routes"], key=lambda r: (-r["callCount"], r["name"]))
    mx = max(r["callCount"] for r in routes) or 1
    out = []
    for r in routes:
        ratio = r["callCount"] / mx
        if r["callCount"] == 0:
            cls = "pill zero"
        elif ratio >= .6:
            cls = "pill hot"
        elif ratio >= .25:
            cls = "pill warm"
        else:
            cls = "pill cool"
        out.append(f'<span class="{cls}"><b>{esc(r["name"])}</b><span>{r["callCount"]}</span></span>')
    return "".join(out)

# ------------------------------------------------------------------ RESSOURCES

def svg_ext_donut():
    exts = R["extensions"]
    png = exts[0]; mp3 = exts[1]; webp = exts[2]
    rest_b = sum(x["bytes"] for x in exts[3:])
    rest_f = sum(x["files"] for x in exts[3:])
    total = sum(x["bytes"] for x in exts)
    slices = [
        (".png", png["files"], png["bytes"], "#5bd7ff"),
        (".mp3", mp3["files"], mp3["bytes"], "#ffcb6b"),
        (".webp", webp["files"], webp["bytes"], "#b18cff"),
        ("autres", rest_f, rest_b, "#7ee2a8"),
    ]
    W, H = 520, 312
    cx, cy, ro, ri = 132, 156, 92, 58
    p = [svg_open(W, H, "Répartition des octets d'assets par extension : PNG 91 %, MP3 6,9 %, WebP 1,9 %")]
    p.append(f'<rect x="0" y="0" width="{W}" height="{H}" rx="12" fill="#091120"/>')
    ang = 0.0
    for name, files, b, col in slices:
        a = b / total * 360
        p.append(f'<path d="{donut_path(cx, cy, ro, ri, ang, ang + a)}" fill="{col}" stroke="#091120" stroke-width="2">'
                 f'<title>{esc(name)} · {files} fichiers · {mo(b)} Mo ({b/total*100:.2f} %)</title></path>')
        ang += a
    p.append(txt(cx, cy - 4, "185,4", 27, "#ffffff", "middle", "700"))
    p.append(txt(cx, cy + 15, "Mio d’assets", 10.5, "#8ea3c0", "middle"))
    p.append(txt(cx, cy + 32, "1 193 fichiers", 10, "#5bd7ff", "middle", "600"))
    ly = 48
    for name, files, b, col in slices:
        p.append(f'<rect x="258" y="{ly-10}" width="11" height="11" rx="3" fill="{col}"/>')
        p.append(txt(276, ly, name, 11.5, "#e8f1fb", "start", "600"))
        p.append(txt(276, ly + 14, f"{fn(files)} fichiers · {mo(b)} Mo · {pct(b/total*100)}", 10, "#8ea3c0"))
        ly += 43
    p.append(txt(20, 300, "Octets des fichiers de assets/ (hors .import) ; total 194 425 898 o.", 10, "#8ea3c0"))
    p.append('</svg>')
    return "".join(p)

def license_bars():
    cats = R["licenses"]["categories"]
    order = ["original", "licensed", "legacy"]
    cols = {"original": "#5bd7ff", "licensed": "#7ee2a8", "legacy": "#ff6b6b"}
    by = {c["key"]: c for c in cats}
    rows = [("Fichiers", "files", "shareFilesPct"), ("Octets", "bytes", "shareBytesPct")]
    out = []
    for lab, key, pkey in rows:
        segs = []
        for k in order:
            c = by[k]
            v = c[pkey]
            segs.append(f'<span class="seg" style="width:{v}%;background:{cols[k]}" title="{esc(c["label"])} : {pct(v)}">'
                        f'{pct(v) if v >= 8 else ""}</span>')
        out.append(f'<div class="lic-row"><span class="lic-lab">{lab}</span><div class="lic-bar">{"".join(segs)}</div></div>')
    legend = "".join(f'<span class="legend-item"><i style="background:{cols[c["key"]]}"></i>{esc(c["label"])} · {fn(c["files"])} fichiers</span>'
                     for c in sorted(cats, key=lambda c: order.index(c["key"])))
    return f'{"".join(out)}<div class="legend" style="margin-top:10px">{legend}</div>'

# --------------------------------------------------------------------- HTML

CSS = r"""
@font-face{font-family:"Days One";src:url(data:font/ttf;base64,__FONT_DATA__) format("truetype");font-display:swap}
:root{
  --bg:#060a12; --panel:#0b1424; --panel2:#0f1a2e; --line:rgba(130,170,220,.14);
  --text:#e9f0fa; --muted:#8ea3c0; --dim:#8198b8; --cyan:#5bd7ff; --violet:#b18cff;
  --gold:#ffcb6b; --pink:#ff7ac6; --green:#7ee2a8; --orange:#ff9f5a; --red:#ff6b6b;
}
*{box-sizing:border-box}
html{scroll-behavior:smooth;scroll-padding-top:64px}
.sr-only{position:absolute;width:1px;height:1px;padding:0;margin:-1px;overflow:hidden;clip:rect(0,0,0,0);white-space:nowrap;border:0}
.skip{position:absolute;left:-999px;top:8px;z-index:99;background:#0d1a30;color:#fff;border:1px solid var(--cyan);padding:6px 12px;border-radius:8px;font-size:12px;text-decoration:none}
.skip:focus{left:12px}
body{margin:0;color:var(--text);font-family:"Segoe UI",system-ui,-apple-system,"Helvetica Neue",Arial,sans-serif;
  font-size:15px;line-height:1.55;
  background:
   radial-gradient(1100px 620px at 88% -8%, rgba(91,215,255,.13), transparent 62%),
   radial-gradient(900px 600px at -5% 18%, rgba(177,140,255,.10), transparent 58%),
   radial-gradient(700px 500px at 55% 75%, rgba(255,203,107,.05), transparent 60%),
   var(--bg);
  -webkit-font-smoothing:antialiased}
a{color:var(--cyan)}
h1,h2,h3,.kpi b,.sec-num{font-family:"Days One","Segoe UI",system-ui,sans-serif;font-weight:400}
.wrap{max-width:1300px;margin:0 auto;padding:0 28px}
.hero{padding:64px 0 26px;position:relative;overflow:hidden}
.hero:before{content:"";position:absolute;inset:0;pointer-events:none;opacity:.55;
  background-image:radial-gradient(1px 1px at 12% 22%, #fff 50%, transparent 51%),
   radial-gradient(1px 1px at 32% 68%, #bfe8ff 50%, transparent 51%),
   radial-gradient(1.4px 1.4px at 57% 18%, #fff 50%, transparent 51%),
   radial-gradient(1px 1px at 73% 54%, #ffd9a0 50%, transparent 51%),
   radial-gradient(1.2px 1.2px at 89% 30%, #fff 50%, transparent 51%),
   radial-gradient(1px 1px at 44% 86%, #c9b8ff 50%, transparent 51%),
   radial-gradient(1px 1px at 8% 78%, #fff 50%, transparent 51%)}
.hero .wrap{position:relative}
.eyebrow{font-size:11.5px;letter-spacing:.18em;text-transform:uppercase;color:var(--cyan);font-weight:700;margin:0}
h1{font-size:clamp(34px,5vw,62px);line-height:1.04;margin:14px 0 16px;letter-spacing:-.01em}
.grad{background:linear-gradient(98deg,#f2f9ff 5%,#7ce0ff 45%,#c0a2ff 82%);-webkit-background-clip:text;background-clip:text;color:transparent}
.sub{max-width:820px;color:#b9cbe3;font-size:16px;margin:0}
.meta{display:flex;flex-wrap:wrap;gap:8px;margin-top:22px}
.chip{font-size:11.5px;color:#b9cbe3;border:1px solid var(--line);background:rgba(12,22,40,.72);
  padding:5px 11px;border-radius:999px;display:inline-flex;gap:7px;align-items:center}
.chip b{color:#fff;font-weight:600}
.chip i{width:6px;height:6px;border-radius:50%;background:var(--cyan);display:inline-block}
.kpis{display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:12px;margin-top:32px}
.kpi{background:linear-gradient(180deg,rgba(17,29,50,.92),rgba(8,14,26,.9));border:1px solid var(--line);
  border-radius:15px;padding:15px 15px 13px;position:relative;overflow:hidden}
.kpi:after{content:"";position:absolute;left:0;top:0;right:0;height:2px;background:var(--kc,var(--cyan));opacity:.8}
.kpi b{display:block;font-size:24px;line-height:1.1;color:#fff;margin-bottom:5px}
.kpi span{font-size:11.5px;color:var(--muted);line-height:1.35;display:block}
.kpi small{display:block;font-size:10px;color:var(--dim);margin-top:4px}
.toc{position:sticky;top:0;z-index:30;background:rgba(6,10,18,.84);backdrop-filter:blur(14px);border-top:1px solid var(--line);border-bottom:1px solid var(--line)}
.toc-inner{max-width:1300px;margin:0 auto;padding:7px 22px;display:flex;gap:4px;overflow-x:auto;scrollbar-width:none}
.toc-inner::-webkit-scrollbar{display:none}
.toc a{color:var(--muted);text-decoration:none;font-size:12.5px;padding:6px 11px;border-radius:999px;white-space:nowrap;font-weight:600}
.toc a:hover{color:#fff;background:rgba(91,215,255,.12)}
.toc a span{color:var(--dim);font-weight:400;margin-right:5px;font-size:11px}
main{padding:8px 0 40px}
section{padding:46px 0 6px;scroll-margin-top:54px}
.sec-head{display:flex;gap:18px;align-items:flex-start;margin-bottom:20px}
.sec-num{font-size:38px;line-height:1;color:transparent;-webkit-text-stroke:1px rgba(91,215,255,.55);min-width:58px;padding-top:2px}
.sec-head h2{font-size:clamp(24px,3vw,32px);line-height:1.12;margin:2px 0 8px;color:#fff}
.sec-head .lead{margin:0;color:#9fb5d1;font-size:14px;max-width:900px}
.grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}
.span-2{grid-column:span 2}
.card{background:linear-gradient(180deg,rgba(15,26,46,.88),rgba(8,15,28,.92));border:1px solid var(--line);
  border-radius:18px;padding:18px 20px 16px;box-shadow:0 22px 46px -34px rgba(0,0,0,.95);min-width:0}
.card-head{display:flex;justify-content:space-between;align-items:flex-start;gap:14px;margin-bottom:12px}
.card h3{font-size:16px;margin:0 0 3px;color:#f4f9ff;letter-spacing:.01em}
.card .kicker{font-size:11px;text-transform:uppercase;letter-spacing:.12em;color:var(--dim);font-weight:700;margin:0 0 4px}
.card p.sub2{margin:0;color:var(--muted);font-size:12.5px}
.chart svg{display:block;width:100%;height:auto}
.legend{display:flex;flex-wrap:wrap;gap:8px 16px;margin-top:10px;font-size:11.5px;color:var(--muted)}
.legend-item{display:inline-flex;align-items:center;gap:6px}
.legend i{width:9px;height:9px;border-radius:3px;display:inline-block}
.note{margin:10px 0 0;font-size:11.5px;color:var(--dim);line-height:1.5}
.callout{border-left:3px solid var(--gold);background:rgba(255,203,107,.06);border-radius:0 10px 10px 0;
  padding:10px 13px;font-size:12.5px;color:#d6c49d;margin:12px 0 0}
.callout b{color:#ffe0a3}
.callout.cy{border-color:var(--cyan);background:rgba(91,215,255,.06);color:#b7d9ea}
.callout.cy b{color:#b8ecff}
.callout.red{border-color:var(--red);background:rgba(255,107,107,.07);color:#f4c1c1}
.callout.red b{color:#ffd0d0}
.mini-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin-bottom:4px}
.mini{border:1px solid var(--line);border-radius:12px;padding:10px 12px;background:rgba(9,17,32,.55)}
.mini b{display:block;font-family:"Days One",sans-serif;font-weight:400;font-size:19px;color:#fff;line-height:1.15}
.mini span{font-size:10.5px;color:var(--muted);display:block;line-height:1.35}
.stack{display:flex;height:14px;border-radius:999px;overflow:hidden;background:rgba(130,170,220,.08);margin:4px 0 2px}
.stack span{display:flex;align-items:center;justify-content:center;height:100%;font-size:9.5px;font-weight:700;line-height:1;color:#06101c;overflow:hidden}
.stack-labels{display:flex;flex-wrap:wrap;gap:6px 14px;font-size:11px;color:var(--muted);margin-top:6px}
.stack-labels i{width:8px;height:8px;border-radius:2px;display:inline-block;margin-right:5px}
.stack-row{margin-top:14px}
.stack-row h4{margin:0 0 4px;font-size:12px;color:#cfe0f4;font-weight:600;display:flex;justify-content:space-between}
.stack-row h4 small{font-weight:400;color:var(--dim)}
.bars{display:flex;flex-direction:column;gap:8px}
.bar-row{display:grid;grid-template-columns:minmax(115px,168px) minmax(0,1fr) auto;gap:10px;align-items:center;font-size:12px}
.bar-row .bl{color:#c9d9ed;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.bar-row .bv{color:var(--muted);font-variant-numeric:tabular-nums;white-space:nowrap;font-size:11.5px}
.bar-track{height:9px;background:rgba(130,170,220,.09);border-radius:999px;overflow:hidden}
.bar-fill{height:100%;border-radius:999px;background:var(--cyan)}
.bar-row.hot .bl{color:#fff;font-weight:600}
.bar-row.dim .bl,.bar-row.dim .bv{color:var(--dim)}
.table-wrap{overflow:auto;max-height:560px;border:1px solid var(--line);border-radius:13px;background:rgba(7,13,24,.5)}
.table-wrap:focus-visible{outline:2px solid var(--cyan);outline-offset:2px}
table{width:100%;border-collapse:collapse;font-size:12px}
th{position:sticky;top:0;z-index:1;background:#0d1a30;color:#b6c9e2;text-align:left;padding:9px 11px;font-weight:600;white-space:nowrap;border-bottom:1px solid var(--line)}
td{padding:7px 11px;border-top:1px solid rgba(130,170,220,.075);white-space:nowrap;color:#d5e2f3}
td.num,th.num{text-align:right;font-variant-numeric:tabular-nums}
tr:hover td{background:rgba(91,215,255,.04)}
.tbl-name{font-weight:600;color:#f2f8ff}
.tbl-sub{color:var(--dim);font-size:10.5px}
.badge{display:inline-block;font-size:9.5px;font-weight:700;letter-spacing:.04em;padding:2px 6px;border-radius:999px;margin-left:5px;vertical-align:1px}
.b-prem{background:rgba(255,203,107,.16);color:#ffd98a;border:1px solid rgba(255,203,107,.35)}
.b-start{background:rgba(126,226,168,.13);color:#9ceebc;border:1px solid rgba(126,226,168,.3)}
.b-craft{background:rgba(177,140,255,.14);color:#cdb6ff;border:1px solid rgba(177,140,255,.32)}
.b-none{background:rgba(130,170,220,.1);color:#a5b9d3;border:1px solid rgba(130,170,220,.2)}
.flow{display:flex;flex-wrap:wrap;align-items:center;gap:7px;margin:6px 0 2px}
.node{font-size:11.5px;padding:5px 10px;border-radius:999px;border:1px solid var(--line);background:rgba(12,22,40,.75);color:#cfe0f4;white-space:nowrap}
.node.primary{border-color:rgba(91,215,255,.4);color:#dff5ff;background:rgba(91,215,255,.09)}
.node.amber{border-color:rgba(255,203,107,.35);color:#ffe1a8;background:rgba(255,203,107,.07)}
.arr{color:#4f6685;font-size:12px}
.flow-label{font-size:10.5px;text-transform:uppercase;letter-spacing:.11em;color:var(--dim);font-weight:700;margin:14px 0 5px}
.pill-cloud{display:flex;flex-wrap:wrap;gap:7px}
.pill{display:inline-flex;align-items:center;gap:7px;font-size:11.5px;padding:5px 10px;border-radius:999px;border:1px solid var(--line);background:rgba(10,19,35,.7);color:#c9d9ed}
.pill b{font-weight:600}
.pill span{font-variant-numeric:tabular-nums;color:var(--muted);font-size:10.5px;background:rgba(130,170,220,.12);border-radius:999px;padding:0 6px;min-width:20px;text-align:center}
.pill.hot{border-color:rgba(91,215,255,.45);background:rgba(91,215,255,.10);color:#e6f8ff}
.pill.hot span{color:#8fe4ff;background:rgba(91,215,255,.16)}
.pill.warm{border-color:rgba(177,140,255,.32);color:#e2d5ff}
.pill.cool{opacity:.86}
.pill.zero{opacity:.5}
.lic-row{display:grid;grid-template-columns:64px 1fr;align-items:center;gap:10px;margin-bottom:9px}
.lic-lab{font-size:11.5px;color:#9fb5d1}
.lic-bar{display:flex;height:28px;border-radius:8px;overflow:hidden;background:rgba(130,170,220,.08)}
.lic-bar .seg{height:100%;display:flex;align-items:center;justify-content:center;font-size:10.5px;font-weight:700;color:#05101c;overflow:hidden;white-space:nowrap}
.gallery{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:16px}
figure{margin:0;background:linear-gradient(180deg,rgba(15,26,46,.88),rgba(8,15,28,.92));border:1px solid var(--line);border-radius:15px;overflow:hidden;min-width:0}
figure img{display:block;width:100%;height:auto;background:#04070d}
figure.feature{grid-column:span 2;display:grid;grid-template-columns:minmax(0,1.15fr) minmax(0,1fr);align-items:stretch}
figure.feature img{max-height:300px;width:auto;max-width:100%;object-fit:contain;margin:auto}
figure.feature figcaption{display:flex;flex-direction:column;justify-content:center}
figcaption{padding:10px 12px 12px;font-size:11.5px;color:var(--muted);line-height:1.5}
.fig-num{font-family:"Days One",sans-serif;color:var(--cyan);margin-right:5px;font-size:11px}
.fig-dim{display:block;color:var(--dim);font-size:10px;margin-top:3px}
details{border:1px solid var(--line);border-radius:12px;background:rgba(9,17,32,.55);margin-top:10px}
summary{cursor:pointer;padding:10px 13px;font-size:12.5px;color:#cfe0f4;font-weight:600}
details .det{padding:0 13px 12px;font-size:12.5px;color:var(--muted)}
.anoms{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}
.anom{border:1px solid var(--line);border-radius:13px;padding:12px 14px 11px;background:rgba(10,19,35,.62);border-left:3px solid var(--gold)}
.anom.doc{border-left-color:var(--violet)}
.anom.risque{border-left-color:var(--red)}
.anom.limite{border-left-color:var(--cyan)}
.anom.perf{border-left-color:var(--green)}
.anom-head{display:flex;align-items:center;gap:8px;margin-bottom:4px}
.anom-code{font-size:10px;font-weight:700;letter-spacing:.06em;color:var(--dim);border:1px solid var(--line);border-radius:6px;padding:1px 5px}
.anom h3{margin:0;font-size:13px;color:#f0f7ff;font-family:inherit;font-weight:600;line-height:1.35}
.anom p{margin:0;font-size:12px;color:var(--muted);line-height:1.5}
.anom .tag{font-size:9.5px;font-weight:700;letter-spacing:.05em;text-transform:uppercase;border-radius:999px;padding:2px 7px;margin-left:auto;white-space:nowrap}
.t-verif{color:#ffd98a;background:rgba(255,203,107,.12)}
.t-doc{color:#cdb6ff;background:rgba(177,140,255,.12)}
.t-risque{color:#ffb3b3;background:rgba(255,107,107,.12)}
.t-limite{color:#a9e8ff;background:rgba(91,215,255,.12)}
.t-perf{color:#a5efc4;background:rgba(126,226,168,.12)}
@media (prefers-reduced-motion: reduce){html{scroll-behavior:auto}}
footer{border-top:1px solid var(--line);margin-top:34px;padding:24px 0 40px;color:var(--dim);font-size:11.5px}
footer .wrap{display:flex;flex-wrap:wrap;justify-content:space-between;gap:12px}
.method-list{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:10px;margin-top:12px}
.method{border:1px solid var(--line);border-radius:12px;padding:11px 12px;background:rgba(9,17,32,.55)}
.method b{display:block;font-size:12px;color:#e8f1fb;margin-bottom:3px}
.method span{font-size:11px;color:var(--muted);line-height:1.4}
.src-list{columns:2;column-gap:26px;font-size:11.5px;color:var(--muted);margin:8px 0 0;padding-left:18px}
.src-list li{break-inside:avoid;margin-bottom:3px}
@media (max-width:1000px){
 .kpis{grid-template-columns:repeat(3,minmax(0,1fr))}
 .grid{grid-template-columns:1fr}.span-2{grid-column:auto}
 .gallery{grid-template-columns:repeat(2,minmax(0,1fr))}
 figure.feature{grid-column:span 2}
 .method-list{grid-template-columns:repeat(2,minmax(0,1fr))}
}
@media (max-width:640px){
 .wrap{padding:0 16px}.hero{padding-top:38px}
 .kpis{grid-template-columns:repeat(2,minmax(0,1fr))}
 .mini-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}
 .gallery,.anoms{grid-template-columns:1fr}
 figure.feature{grid-column:auto;display:block}
 .sec-head{gap:8px}.sec-num{font-size:26px;min-width:38px}
 .bar-row{grid-template-columns:minmax(90px,120px) minmax(0,1fr) auto}
 .src-list{columns:1}
}
@media print{
 body{background:#fff;color:#111}.card,figure,.anom,.kpi{background:#fff;color:#111;border-color:#ccc}
 .toc{display:none}.grad{color:#111;-webkit-text-fill-color:#111}
}
"""

# ---- Modules table and bars
types = M["types"]

def access_label(t):
    if t["premium"]:
        return '<span class="badge b-prem">PREMIUM</span>'
    if t["crafted"]:
        return '<span class="badge b-craft">ATELIER</span>'
    if t["type"] == 0:
        return '<span class="badge b-none">VAISSEAU INITIAL</span>'
    if t["startingUnlock"]:
        return '<span class="badge b-start">DÉPART</span>'
    if t["awardMinLevel"] is not None:
        if t["awardMinLevel"] <= 0:
            return '<span class="badge b-start">RÉCOMP. DÈS LE DÉBUT</span>'
        return f'<span class="badge b-none">RÉCOMP. NIV. {fn(t["awardMinLevel"])}</span>'
    return '<span class="badge b-none">—</span>'

def stat_pair(t, key):
    if t["type"] == 50:
        if key == "price":
            return "12 → 160"
        if key == "HP":
            return "11 → 85"
        if key == "damage":
            return "2 → 39"
        return "—"
    s1, sm = t.get("statsL1"), t.get("statsMax")
    if not s1 or not sm or key not in s1:
        return "—"
    return f'{fn(s1[key])} → {fn(sm[key])}'

module_rows_html = []
for t in types:
    mods = []
    if t["type"] == 0:
        mods.append("aucune source d’achat ou de récompense")
    if t["premium"]:
        mods.append("inachetable (aucun IAP)")
    if t["type"] == 50:
        mods.append("formule R/G/B, plafond 38")
    if t["type"] in (55, 56, 57):
        mods.append("bouton consommable")
    if t["type"] == 25:
        mods.append("PV runtime 5 → 24")
    note = " · ".join(mods) if mods else "—"
    module_rows_html.append(
        f'<tr><td class="num">{t["type"]}</td>'
        f'<td><span class="tbl-name" style="color:{FAMC.get(t["family"], "#fff")}">{esc(t["nameFr"])}</span>'
        f'<span class="tbl-sub"> {esc(t["nameKey"])}</span></td>'
        f'<td>{esc(t["family"])}</td>'
        f'<td class="num">{t["maxLevel"]}</td>'
        f'<td>{access_label(t)}</td>'
        f'<td class="num">{stat_pair(t, "price")}</td>'
        f'<td class="num">{stat_pair(t, "HP")}</td>'
        f'<td class="num">{stat_pair(t, "damage")}</td>'
        f'<td class="tbl-sub" style="white-space:normal;min-width:170px">{esc(note)}</td></tr>')

# ---- Folders table
folder_rows = []
for f in sorted(K["folders"], key=lambda x: -x["lines"]):
    short = f["path"].replace("scripts/", "") if f["path"] != "scripts" else "racine"
    folder_rows.append(
        f'<tr><td>{esc(short)}</td><td class="num">{f["files"]}</td><td class="num">{fn(f["lines"])}</td>'
        f'<td class="num">{fn(f["productionLines"])}</td><td class="num">{fn(f["testLines"])}</td>'
        f'<td>{esc(f["largest"]["path"].split("/")[-1])} <span class="tbl-sub">({fn(f["largest"]["lines"])})</span></td></tr>')

# ---- Resource bars
dirs = R["directories"]

def resource_dir_bars():
    out = []
    for i, d in enumerate(dirs):
        lab = d["path"].replace("assets/", "").replace(" (racine)", " / racine")
        p = d["bytes"] / dirs[0]["bytes"] * 100
        col = "#5bd7ff" if i == 0 else "#3f6d9e"
        cls = "hot" if i == 0 else ""
        out.append(f'<div class="bar-row {cls}"><span class="bl" title="{esc(d["path"])}">{esc(lab)}</span>'
                   f'<div class="bar-track"><div class="bar-fill" style="width:{p:.1f}%;background:{col}"></div></div>'
                   f'<span class="bv">{mo(d["bytes"])} Mo · {pct(d["sharePct"])}</span></div>')
    return f'<div class="bars">{"".join(out)}</div>'

def heavy_bars():
    hg = R["heavyGroups"]
    out = []
    for i, g in enumerate(hg[:4]):
        p = g["bytes"] / hg[1]["bytes"] * 100
        out.append(f'<div class="bar-row"><span class="bl">{esc(g["label"])}</span>'
                   f'<div class="bar-track"><div class="bar-fill" style="width:{p:.1f}%;background:{"#ffcb6b" if i == 0 else "#b18cff"}"></div></div>'
                   f'<span class="bv">{mo(g["bytes"])} Mo · {pct(g["sharePct"])}</span></div>')
    return f'<div class="bars">{"".join(out)}</div>'

def binaries_bars():
    bins = R["binaries"]
    mx = max(b["MiB"] for b in bins)
    out = []
    for b in bins:
        kind = b["kind"]
        short = ("AAB courant (code 1010)" if b.get("current") else
                 "APK universel Reborn (1005)" if "APK universel" in kind else
                 "exe Windows (20 déc.)" if "exécutable" in kind.lower() else
                 "ancien AAB voidframe" if "voidframe" in kind and b["path"].endswith(".aab") else
                 "ancien APK voidframe" if "voidframe" in kind else
                 "ancien APK historique" if b["path"].endswith(".apk") else "ancien AAB historique")
        p = b["MiB"] / mx * 100
        col = "#5bd7ff" if b.get("current") else "#3f6d9e"
        out.append(f'<div class="bar-row {"hot" if b.get("current") else ""}"><span class="bl">{esc(short)}</span>'
                   f'<div class="bar-track"><div class="bar-fill" style="width:{p:.1f}%;background:{col}"></div></div>'
                   f'<span class="bv">{fn(b["MiB"],1)} Mio</span></div>')
    return f'<div class="bars">{"".join(out)}</div>'

def autoload_bars():
    autos = sorted(K["autoloads"], key=lambda a: -a["referenceCount"])
    mx = autos[0]["referenceCount"]
    out = []
    for a in autos:
        p = a["referenceCount"] / mx * 100
        out.append(f'<div class="bar-row"><span class="bl">{esc(a["name"])} <span class="tbl-sub">· {a["lines"]} l.</span></span>'
                   f'<div class="bar-track"><div class="bar-fill" style="width:{p:.1f}%;background:#ffcb6b"></div></div>'
                   f'<span class="bv">{fn(a["referenceCount"])} réf. · {a["referencedByFolders"]} dossiers</span></div>')
    return f'<div class="bars">{"".join(out)}</div>'

def bigfiles_bars():
    files = K["biggestProductionFiles"]
    mx = files[0]["lines"]
    out = []
    for f in files:
        short = f["path"].replace("scripts/", "")
        d = short.split("/")[0]
        col = DIRC.get(d, "#5bd7ff")
        p = f["lines"] / mx * 100
        out.append(f'<div class="bar-row"><span class="bl" title="{esc(f["path"])}">{esc(short)}</span>'
                   f'<div class="bar-track"><div class="bar-fill" style="width:{p:.1f}%;background:{col}"></div></div>'
                   f'<span class="bv">{fn(f["lines"])} l.</span></div>')
    return f'<div class="bars">{"".join(out)}</div>'

def folder_bars():
    fs = sorted(K["folders"], key=lambda f: -f["lines"])
    mx = fs[0]["lines"]
    out = []
    for f in fs:
        short = f["path"].replace("scripts/", "") if f["path"] != "scripts" else "racine"
        col = DIRC.get(short, "#5bd7ff")
        p_prod = f["productionLines"] / mx * 100
        p_test = f["testLines"] / mx * 100
        out.append(
            f'<div class="bar-row"><span class="bl">{esc(short)}</span>'
            f'<div class="bar-track" style="display:flex"><div style="width:{p_prod:.1f}%;background:{col}"></div>'
            f'<div style="width:{p_test:.1f}%;background:repeating-linear-gradient(45deg, rgba(255,255,255,.35) 0 2px, rgba(255,255,255,.08) 2px 5px)"></div></div>'
            f'<span class="bv">{fn(f["lines"])} l. · {fn(f["testsSharePct"] if "testsSharePct" in f else (f["testLines"]/f["lines"]*100 if f["lines"] else 0),0)}% tests</span></div>')
    return f'<div class="bars">{"".join(out)}</div>'

# ---- Stacked bars helpers
def yband_stacks():
    levels = C["levels"]
    out = []
    for q in range(4):
        chunk = levels[q * 32:(q + 1) * 32]
        counts = {y: sum(1 for lv in chunk if lv["yBand"] == y) for y in range(-2, 3)}
        segs = []
        for y in range(-2, 3):
            c = counts[y]
            if c:
                segs.append(f'<span style="width:{c/32*100:.2f}%;background:{YB[y]};opacity:.88" title="Rangée {YBLAB[y]} : {c} niveaux">{c if c >= 3 else ""}</span>')
        out.append(f'<div class="stack-row"><h4><span>Niveaux {q*32+1}–{(q+1)*32}</span><small>'
                   + " · ".join(f"{YBLAB[y]} {counts[y]}" for y in range(-2, 3)) + '</small></h4>'
                   f'<div class="stack">{"".join(segs)}</div></div>')
    return "".join(out)

def mix_bars():
    s = C["summary"]
    envs = [("Astéroïdes", s["environments"]["asteroids"], "#ffcb6b"),
            ("Turbulence", s["environments"]["turbulence"], "#b18cff"),
            ("Gravité", s["environments"]["gravity"], "#5bd7ff"),
            ("Aucun", s["environments"]["none"], "#7ee2a8")]
    waves = [("2 vagues", s["waves"]["2"], "#5bd7ff"), ("3 vagues", s["waves"]["3"], "#b18cff")]
    spies = [("0 espion", s["spies"]["0"], "#3f6d9e"), ("1 espion", s["spies"]["1"], "#5bd7ff"), ("2 espions", s["spies"]["2"], "#ffcb6b")]
    def block(title, entries):
        tot = sum(v for _, v, _ in entries)
        segs = "".join(f'<span style="width:{v/tot*100:.2f}%;background:{col}" title="{esc(lab)} : {v}"></span>' for lab, v, col in entries)
        labs = "".join(f'<span><i style="background:{col}"></i>{esc(lab)} {v}</span>' for lab, v, col in entries)
        return f'<div class="stack-row"><h4><span>{title}</span><small>{tot} niveaux</small></h4><div class="stack">{segs}</div><div class="stack-labels">{labs}</div></div>'
    return block("Environnement", envs) + block("Vagues", waves) + block("Espions par niveau", spies)

def map_decomp():
    s = C["summary"]
    entries = [("Planètes centrales", 128, "#5bd7ff"), ("Leurres", 118, "#b18cff"),
               ("Décorations", 102, "#ffcb6b"), ("Cellules vides", 292, "#314666")]
    segs = "".join(f'<span style="width:{v/640*100:.2f}%;background:{col}" title="{lab} : {v}"></span>' for lab, v, col in entries)
    labs = "".join(f'<span><i style="background:{col}"></i>{lab} {v}</span>' for lab, v, col in entries)
    return f'<div class="stack" style="height:16px">{segs}</div><div class="stack-labels">{labs}</div>'

# ---- Anomalies consolidated
ANOM = [
    ("C3", "verif", "Étiquettes « difficile » et charge ne mesurent pas la même chose",
     "Après overrides, la difficulté simulée plafonne à 5,09 (aucun niveau > 5,5) alors que 45 niveaux gardent l’étiquette difficile et 32 restent au-dessus du seuil de charge haute (348,51)."),
    ("M1", "doc", "4 modules premium visibles mais inaccessibles",
     "CABIN_1, CABIN_2, CABIN_3 (types 1, 2, 3) et PLASMA (36) figurent dans premiumUnlocks et starting_unlocked() mais aucun achat intégré n’existe ; buy_module() les refuse."),
    ("M2", "verif", "CABINE (type 0) sans source de réapprovisionnement",
     "Absente de startingUnlocks, premiumUnlocks et AWARDS : une seule cabine, posée sur le vaisseau par create_default. Aucune cabine supplémentaire n’est achetable ni proposée en récompense."),
    ("M3", "doc", "Plancher de PV runtime différent des tableaux publiés",
     "ModuleCatalog._with_hp_progression impose un plancher : 87 niveaux de 12 types diffèrent de Data/ship_modules.json (ex. GRAPPIN niveau 20 : 5 → 24 ; SHIELD2 niveau 2 : 600 → 660). NUKE passe aussi à 20 / 22 / 24. MODULE-TABLE signale désormais ce plancher."),
    ("M4", "limite", "Variante A/B non confirmée sur appareil",
     "11 types chiffrés sur 16 diffèrent entre les variantes A et B dès le niveau 2 ou 3. La variante B est retenue mais marquée calculated: true ; aucune observation sur appareil ne la confirme."),
    ("S1", "risque", "Couplage fort jeu → hangar et composante de 8 dossiers",
     "game → hangar : 150 références de production (surtout HangarAssets). Huit dossiers forment une seule composante fortement connexe : game, hangar, menu, progression, ship, ui, ux, viewer."),
    ("S2", "risque", "Fichiers massifs et point de passage App",
     "hangar_overlay.gd (3 281 l.), game_view.gd (3 147 l.), ship_state.gd (2 442 l.), game_screen.gd (2 238 l.). App est référencé 616 fois dans 17 dossiers."),
    ("E1", "limite", "Captures absentes ou ancienne",
     "Aucune capture publiée pour language_select, loading, generators et render ; viewer n’a qu’une capture ancienne (1280×720, 1er décembre 2026). 13 écrans ont un rendu courant 820×480."),
    ("R1", "risque", "822 fichiers hérités bloquent la diffusion publique",
     "Les fichiers hérités MyPlayYard restent 68,9 % du nombre de fichiers mais 5,6 % des octets. La licence est le risque principal, pas le poids."),
    ("R2", "perf", "PNG = 91 % des octets ; 10 images de carburant = 21,6 %",
     "1 118 PNG pèsent 176,98 Mo sur 194,43 Mo. Les 10 fuellevel*.png pèsent 42,0 Mo ; les aimants 27,0 Mo ; les nébuleuses 4096×4096 20,0 Mo. Une conversion ou un atlas réduirait le téléchargement."),
    ("R3", "verif", "60 fichiers non référencés à ne pas supprimer sans test",
     "60 candidats (1,70 Mo), surtout dans assets/sprites/turrets/. Des références dynamiques sont résolues (87 fichiers, 74,4 Mo) : contrôler les rendus avant tout retrait."),
]

def anomalies_html():
    out = []
    for code, kind, title, detail in ANOM:
        tag = {"verif": ("À VÉRIFIER", "t-verif"), "doc": ("ÉCART DOC", "t-doc"),
               "risque": ("RISQUE", "t-risque"), "limite": ("LIMITE", "t-limite"),
               "perf": ("OPTIMISATION", "t-perf")}[kind]
        out.append(f'<article class="anom {kind}"><div class="anom-head"><span class="anom-code">{code}</span>'
                   f'<h3>{esc(title)}</h3><span class="tag {tag[1]}">{tag[0]}</span></div>'
                   f'<p>{esc(detail)}</p></article>')
    return "".join(out)

# ---- Data numbers for inline text
sd = C["summary"]
md = M["summary"]
kt = K["total"]
rs = R["summary"]
levels_all = C["levels"]
n_diff = sum(1 for lv in levels_all if "difficile" in (lv.get("tags") or []))
n_fac = sum(1 for lv in levels_all if "facile" in (lv.get("tags") or []))
n_var_only = sum(1 for lv in levels_all if "variation" in (lv.get("tags") or [])
                 and "difficile" not in (lv.get("tags") or []) and "facile" not in (lv.get("tags") or []))
n_both = sum(1 for lv in levels_all if "difficile" in (lv.get("tags") or []) and "variation" in (lv.get("tags") or []))

html_doc = f"""<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Galaxy Siege: Reborn — Analyse graphique</title>
<meta name="description" content="Analyse graphique des cartes, modules, code, écrans et ressources de Galaxy Siege: Reborn (0.10.0, AAB 1010).">
<style>{CSS}</style>
</head>
<body>
<a class="skip" href="#synthese">Aller au contenu</a>
<header class="hero">
 <div class="wrap">
  <p class="eyebrow">Rapport d’analyse · 24 décembre 2026</p>
  <h1><span class="grad">Galaxy Siege: Reborn</span><br>Analyse graphique</h1>
  <p class="sub">Cartes et 128 niveaux, 20 types de modules, architecture du code, écrans et ressources :
  cinq analyses de sous-agents rassemblées en un rapport visuel. Données du dépôt au 24 décembre 2026,
  version 0.10.0, AAB release code 1010.</p>
  <div class="meta">
   <span class="chip"><i></i>Version <b>0.10.0</b></span>
   <span class="chip"><i></i>AAB <b>1010</b> · 153,3 Mio</span>
   <span class="chip"><i></i>Godot <b>4.7.2</b></span>
   <span class="chip"><i></i><b>128</b> niveaux</span>
   <span class="chip"><i></i><b>178</b> scripts GDScript</span>
   <span class="chip"><i></i>5 sous-agents</span>
  </div>
  <div class="kpis">
   <div class="kpi" style="--kc:#5bd7ff"><b>640</b><span>cellules de carte</span><small>128 planètes · 118 leurres · 102 décors</small></div>
   <div class="kpi" style="--kc:#b18cff"><b>20</b><span>types de modules</span><small>6 familles · 347 modules au labo</small></div>
   <div class="kpi" style="--kc:#ffcb6b"><b>{fn(kt["lines"])}</b><span>lignes GDScript</span><small>178 scripts · 34,4 % tests et outils</small></div>
   <div class="kpi" style="--kc:#ff7ac6"><b>1 193</b><span>fichiers d’assets</span><small>194,4 Mo · 185,4 Mio</small></div>
   <div class="kpi" style="--kc:#7ee2a8"><b>18</b><span>routes d’écran</span><small>13 rendus courants 820×480</small></div>
   <div class="kpi" style="--kc:#ff9f5a"><b>153,3</b><span>Mio pour l’AAB</span><small>code 1010 · SHA-256 322ec5fa…</small></div>
  </div>
 </div>
</header>

<nav class="toc" aria-label="Sommaire">
 <div class="toc-inner">
  <a href="#synthese"><span>00</span>Synthèse</a>
  <a href="#cartes"><span>01</span>Cartes</a>
  <a href="#modules"><span>02</span>Modules</a>
  <a href="#code"><span>03</span>Code</a>
  <a href="#ecrans"><span>04</span>Écrans</a>
  <a href="#ressources"><span>05</span>Ressources</a>
  <a href="#anomalies"><span>06</span>Anomalies</a>
  <a href="#methode"><span>07</span>Méthode</a>
 </div>
</nav>

<main class="wrap">

<section id="synthese">
 <div class="sec-head"><div class="sec-num">00</div><div>
  <p class="eyebrow">Lecture rapide</p><h2>Quatre constats, une carte visuelle</h2>
  <p class="lead">Les chiffres viennent des données et des scripts du dépôt. Chaque section montre les graphiques
  et les anomalies à vérifier. Le rapport ne modifie ni le code du jeu ni les exports.</p>
 </div></div>
 <div class="grid">
  <article class="card">
   <p class="kicker">Cartes</p>
   <h3>128 planètes réelles sur 640 cellules</h3>
   <p class="sub2">246 nœuds, 102 décorations, 292 cellules vides et 245 liens sur 26 880 px. 128 niveaux ont un boss
   (cœur, parties latérales, trois paliers) ; les niveaux 1 et 2 n'ont pas de partie centrale en plus. La difficulté simulée est lissée : max 5,09, mais la fin de campagne est très légère
   (moyenne 0,64 sur les niveaux 97–128).</p>
   <p class="note"><a href="#cartes">Voir les cartes et courbes →</a></p>
  </article>
  <article class="card">
   <p class="kicker">Modules</p>
   <h3>Prix ×64,6 ; 4 modules premium inaccessibles</h3>
   <p class="sub2">20 types en 6 familles, port 9×5 (13 → 45 cases). Les prix suivent une règle additive pure.
   Les rôles sont variés (armes, défenses, cabines, carburant, grappin, modules à bouton), mais les 4 types premium
   n’ont aucun achat, et le plancher de PV du runtime diffère des tableaux sur 87 niveaux.</p>
   <p class="note"><a href="#modules">Voir les modules et la grille du port →</a></p>
  </article>
  <article class="card">
   <p class="kicker">Code</p>
   <h3>Un tiers du code est du test ; game dépend du hangar</h3>
   <p class="sub2">178 scripts, 93 207 lignes : 61 169 en production, 32 038 en tests et outils (34,4 %).
   Le couplage le plus fort est game → hangar (150 références), et 8 dossiers forment une seule composante
   fortement connexe. App est le point de passage le plus sollicité (616 références).</p>
   <p class="note"><a href="#code">Voir le treemap et le graphe de dépendances →</a></p>
  </article>
  <article class="card">
   <p class="kicker">Ressources</p>
   <h3>185,4 Mio d’assets, dominés par le PNG</h3>
   <p class="sub2">1 193 fichiers, dont 1 118 PNG (91 % des octets). Les 10 images de carburant font 21,6 % du poids.
   Les 822 fichiers hérités MyPlayYard ne pèsent que 5,6 % des octets mais bloquent une diffusion publique.
   L’AAB courant pèse 153,3 Mio.</p>
   <p class="note"><a href="#ressources">Voir le poids et les licences →</a></p>
  </article>
 </div>
</section>

<section id="cartes">
 <div class="sec-head"><div class="sec-num">01</div><div>
  <p class="eyebrow">Cartographie</p><h2>Cartes &amp; 128 niveaux</h2>
  <p class="lead">La carte est une surface continue de 128 colonnes × 5 rangées, générée par MapModel à partir
  de la graine AS3 d’origine. Chaque niveau possède une planète réelle (isMid) ; les autres cases sont des leurres
  ou des décorations. Les données d’équilibrage viennent de l’audit des 128 niveaux et de la matrice d’équilibrage.</p>
 </div></div>

 <div class="grid">
  <article class="card span-2">
   <div class="card-head"><div><p class="kicker">Vue complète · 26 880 px</p><h3>Les 128 niveaux sur une seule ligne</h3>
    <p class="sub2">246 nœuds et 245 liens ; les 5 couleurs sont les rangées yBand (−2 à +2). Les points gris sont des leurres, les points sombres des décorations.</p></div></div>
   <div class="chart">{svg_map_strip()}</div>
   <div class="legend">
    <span class="legend-item"><i style="background:#ff9f5a"></i>Rangée −2 (23)</span>
    <span class="legend-item"><i style="background:#ffcb6b"></i>Rangée −1 (26)</span>
    <span class="legend-item"><i style="background:#5bd7ff"></i>Rangée 0 (26)</span>
    <span class="legend-item"><i style="background:#7ee2a8"></i>Rangée +1 (23)</span>
    <span class="legend-item"><i style="background:#ff7ac6"></i>Rangée +2 (30)</span>
    <span class="legend-item"><i style="background:#7d94b5"></i>Leurre (118)</span>
    <span class="legend-item"><i style="background:#4b6182"></i>Décoration (102)</span>
   </div>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Zoom · 13 premières colonnes</p><h3>Planètes, leurres et fenêtre 9 × 5</h3>
    <p class="sub2">Le pas est de 210 px en x et 120 px en y, le centre de (410, 240). Chaque colonne a une seule planète réelle, marquée par son numéro de niveau.</p></div></div>
   <div class="chart">{svg_map_zoom()}</div>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Structure</p><h3>640 cellules, 246 nœuds</h3>
    <p class="sub2">Répartition des cellules, puis des nœuds par colonne : 38 niveaux ont 1 nœud, 62 en ont 2, 28 en ont 3.</p></div></div>
   {map_decomp()}
   <div class="mini-kpis" style="margin-top:16px">
    <div class="mini"><b>128</b><span>planètes centrales (une par niveau)</span></div>
    <div class="mini"><b>245</b><span>liens : 127 entre planètes + 118 dans un niveau</span></div>
    <div class="mini"><b>128</b><span>niveaux avec un boss (cœur) ; 126 avec parties centrales</span></div>
    <div class="mini"><b>26 880</b><span>px de large (128 × 210 px)</span></div>
   </div>
   <div class="callout"><b>Bornes de défilement :</b> x ∈ [−26 880 ; 410] px, y ∈ [−400 ; 400] px.
   Le modèle est mis en cache (~30 ms) et reconstruit si la progression ou la langue change.</div>
  </article>

  <article class="card span-2">
   <div class="card-head"><div><p class="kicker">Équilibrage</p><h3>Difficulté simulée sur 128 niveaux</h3>
    <p class="sub2">Après modificateurs (overrides) : min 0,06 · médiane 1,78 · moyenne 1,98 · max 5,09 (niveau 6).
    Points dorés : « difficile » ({n_diff}, dont {n_both} aussi « variation ») ; verts : « facile » ({n_fac}) ; violets : « variation » seule ({n_var_only}).</p></div></div>
   <div class="chart">{svg_difficulty()}</div>
   <p class="note">Avant overrides : médiane 3,01, max 41,34 ; 45 niveaux au-dessus de 5,5 et 3 niveaux tardifs sous 0,20
   ont été corrigés. La moyenne tombe de 2,46 (1–32) à 0,64 sur la dernière tranche (97–128).</p>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Répartition</p><h3>Rangées yBand par tranche de campagne</h3>
    <p class="sub2">Chaque barre = 32 niveaux. La rangée +2 domine légèrement (30 niveaux), la rangée 0 est au centre.</p></div></div>
   {yband_stacks()}
   <div class="legend" style="margin-top:14px">
    <span class="legend-item"><i style="background:#ff9f5a"></i>−2</span>
    <span class="legend-item"><i style="background:#ffcb6b"></i>−1</span>
    <span class="legend-item"><i style="background:#5bd7ff"></i>0</span>
    <span class="legend-item"><i style="background:#7ee2a8"></i>+1</span>
    <span class="legend-item"><i style="background:#ff7ac6"></i>+2</span>
   </div>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Mix de niveaux</p><h3>Environnements, vagues et espions</h3>
    <p class="sub2">Trois environnements se partagent presque tout ; 3 niveaux seulement n’en ont aucun (1 à 3).</p></div></div>
   {mix_bars()}
  </article>

  <article class="card span-2">
   <div class="card-head"><div><p class="kicker">Charge et butin</p><h3>Charge contre récompense effective</h3>
    <p class="sub2">Chaque point est un niveau ; la taille croît avec le nombre d’ennemis prévus. Seuils de charge :
    168,25 (bas) et 348,51 (haut) : 43 niveaux sont sous le seuil bas, 32 au-dessus du seuil haut. Médiane de charge : 240,35.</p></div></div>
   <div class="chart">{svg_load_reward()}</div>
   <div class="legend">
    <span class="legend-item"><i style="background:#5bd7ff"></i>standard</span>
    <span class="legend-item"><i style="background:#ffcb6b"></i>difficile (45)</span>
    <span class="legend-item"><i style="background:#b18cff"></i>variation seule ({n_var_only})</span>
    <span class="legend-item"><i style="background:#7ee2a8"></i>facile ({n_fac})</span>
    <span class="legend-item">{n_both} cumulent difficile + variation</span>
    <span class="legend-item">taille = ennemis prévus (14 à 2 546)</span>
   </div>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Volume</p><h3>Ennemis prévus par niveau</h3>
    <p class="sub2">58 625 ennemis au total, médiane 374,5. Pic à 2 546 au niveau 127.</p></div></div>
   <div class="chart">{svg_enemies()}</div>
   <p class="note">Rôles cumulés : rapide 13 677 · résistant 1 547 · à distance 3 321 · soutien 3 289. Deux vagues pour 64 niveaux, trois pour 64.</p>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Butin</p><h3>Récompenses et terrains</h3>
    <p class="sub2">Récompense de base 11 883, bonus de boss 1 590, récompense effective 13 473 cristaux (de 21 à 196).</p></div></div>
   <div class="mini-kpis">
    <div class="mini"><b>13 473</b><span>cristaux effectifs (base + bonus boss)</span></div>
    <div class="mini"><b>11 883</b><span>récompense de niveau (17 à 176)</span></div>
    <div class="mini"><b>1 590</b><span>bonus de boss (1 846 accordés)</span></div>
    <div class="mini"><b>18–26</b><span>largeur du terrain (hauteur 42–128)</span></div>
   </div>
   <div class="callout"><b>Détail :</b> 13 473 = 11 387 de base + 496 de supplément tardif + 1 590 de bonus de boss.
   GAMEPLAY_SYSTEMS.md, BALANCE-MATRIX.md, TECHNICAL.md et le CSV sont alignés sur ce budget.</div>
  </article>
 </div>
</section>

<section id="modules">
 <div class="sec-head"><div class="sec-num">02</div><div>
  <p class="eyebrow">Hangar, atelier et boutique</p><h2>Modules &amp; port 9 × 5</h2>
  <p class="lead">20 types de modules (17 d’origine et 3 armes 60/61/62), 6 familles, 347 modules et 1 298 couches
  de dessin au laboratoire. Les statistiques viennent de la variante B (calculée), du niveau 1 au niveau maximum.
  Le port est une grille 9 × 5 de 45 cases de 50 px, ouverte de 13 à 45 cases.</p>
 </div></div>

 <div class="grid">
  <article class="card">
   <div class="card-head"><div><p class="kicker">Grille du port</p><h3>Ordre de déblocage des 45 cases</h3>
    <p class="sub2">Chaque case porte son numéro d’ordre (1 = première ouverte). Les 13 cases de départ forment une pyramide centrée en bas.</p></div></div>
   <div class="chart">{svg_port()}</div>
  </article>

  <div style="display:flex;flex-direction:column;gap:16px;min-width:0">
   <article class="card">
    <div class="card-head"><div><p class="kicker">Familles</p><h3>347 modules au laboratoire</h3>
     <p class="sub2">Les armes dominent le catalogue (180 modules), devant les cabines (80) et les défenses (40).</p></div></div>
    <div class="chart">{svg_family_donut()}</div>
   </article>
   <article class="card">
    <div class="card-head"><div><p class="kicker">Accès</p><h3>Déblocages et points manquants</h3></div></div>
    <div class="mini-kpis" style="grid-template-columns:repeat(2,minmax(0,1fr))">
     <div class="mini"><b>4</b><span>types premium : GATOR, BISON, GUÉPARD, PLASMA — aucun IAP</span></div>
     <div class="mini"><b>4</b><span>types débloqués au départ : RÉSERVOIR, FUSIL, LASER, GRAPPIN</span></div>
     <div class="mini"><b>3</b><span>modules à bouton : BOMBE, RÉPARATION, APPEL</span></div>
     <div class="mini"><b>1</b><span>type fabriqué : Arme artisanale 50 (niv. R+G+B−2, max 38)</span></div>
    </div>
    <div class="callout"><b>Synergies :</b> Feu concentré (+10 % dégâts, −10 % délai, 2 armes identiques adjacentes) ·
    Liaison réacteur (+15 % portée près du carburant) · Bouclier en réseau (+15 % PV, 2 boucliers adjacents).</div>
    <div class="callout red"><b>À noter :</b> la CABINE (type 0) n’a aucune source d’achat ou de récompense ;
    le plancher de PV du runtime diffère des tableaux sur 87 niveaux de 12 types.</div>
   </article>
  </div>

  <article class="card span-2">
   <div class="card-head"><div><p class="kicker">Prix · échelle logarithmique</p><h3>Du niveau 1 au niveau maximum</h3>
    <p class="sub2">La règle est additive et sans aléa : tous les types à 20 niveaux passent de ×64,6 à ×64,7.
    Le PROTOBOUCLIER est le plus cher (90 → 5 820), le RÉSERVOIR et le FUSIL les moins chers (3 → 194).</p></div></div>
   <div class="chart">{svg_price()}</div>
   <p class="note">Type 50 (Arme artisanale) hors graphique : prix = 4 × (R+G+B), de 12 à 160 selon les cristaux investis. ★ = premium.
   Le BOUCLIER (20) et le LANCE-ROQUETTES (30) ne sont pas dans startingUnlocks mais dans les récompenses dès le début (minLimit −2).</p>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Armes · échelle logarithmique</p><h3>Dégâts par tir : niveau 1 → 20</h3>
    <p class="sub2">Le LANCE-ROQUETTES est un outlier (×340, 6 → 2 040) ; le RAILGUN suit (×121,5, 8 → 972).</p></div></div>
   <div class="chart">{svg_damage()}</div>
   <p class="note">Délai de recharge : 90 → 8 images pour la plupart (plancher de 10 images en combat réel) ; 250 → 195 pour le LANCE-ROQUETTES.</p>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Déblocages par récompense</p><h3>Frise des niveaux 0 à 100</h3>
    <p class="sub2">Les récompenses de victoire introduisent les modules au fil de la campagne ; les armes 60/61/62 arrivent tard.</p></div></div>
   <div class="chart">{svg_unlock_timeline()}</div>
   <p class="note">La CABINE 0, les 4 premium et l’Arme artisanale 50 ne passent pas par cette frise. Le BOUCLIER (20) et
   le LANCE-ROQUETTES (30) peuvent aussi tomber en récompense dès le début (minLimit −2) et ne sont pas affichés ici.</p>
  </article>

  <article class="card span-2">
   <div class="card-head"><div><p class="kicker">Table complète</p><h3>Les 20 types de modules</h3>
    <p class="sub2">Prix et statistiques aux niveaux 1 et max (variante B, avant plancher de PV runtime). Accès : départ, récompense, premium ou atelier.</p></div></div>
   <div class="table-wrap" role="region" aria-label="Tableau des 20 types de modules" tabindex="0">
    <table>
     <caption class="sr-only">Les 20 types de modules : famille, niveau maximum, accès, prix et statistiques aux niveaux 1 et max.</caption>
     <thead><tr><th scope="col" class="num">Type</th><th scope="col">Module</th><th scope="col">Famille</th><th scope="col" class="num">Niv. max</th><th scope="col">Accès</th>
      <th scope="col" class="num">Prix L1 → max</th><th scope="col" class="num">PV L1 → max</th><th scope="col" class="num">Dégâts L1 → max</th><th scope="col">Note</th></tr></thead>
     <tbody>{''.join(module_rows_html)}</tbody>
    </table>
   </div>
   <p class="note">Données : Data/modules.json, Data/ship_modules.json, docs/module_stats.json, ModuleCatalog.stats_for.
   Variante B calculée (arithmétique entière non signée) ; à confirmer sur appareil. Les PV « runtime » peuvent être plus hauts (plancher).</p>
  </article>
 </div>
</section>

<section id="code">
 <div class="sec-head"><div class="sec-num">03</div><div>
  <p class="eyebrow">Architecture</p><h2>Code &amp; modules GDScript</h2>
  <p class="lead">178 scripts dans 18 dossiers, 93 207 lignes, 21 scènes et 18 routes, 7 autoloads. La production
  représente 61 169 lignes (65,6 %) et les tests et outils 32 038 lignes (34,4 %). Les dépendances sont calculées
  par analyse statique des preload/load et des class_name, hors commentaires et chaînes.</p>
 </div></div>

 <div class="grid">
  <article class="card span-2">
   <div class="card-head"><div><p class="kicker">Treemap · surface = lignes</p><h3>Répartition des 18 dossiers</h3>
    <p class="sub2">Chaque rectangle est un dossier ; la partie colorée est la production, la partie hachurée les tests et outils. game, menu et hangar concentrent le code.</p></div></div>
   <div class="chart">{svg_treemap()}</div>
   <div class="legend">
    <span class="legend-item"><i style="background:#ff7ac6"></i>game 35 336 l.</span>
    <span class="legend-item"><i style="background:#5bd7ff"></i>menu 13 091 l.</span>
    <span class="legend-item"><i style="background:#ffcb6b"></i>hangar 11 003 l.</span>
    <span class="legend-item"><i style="background:#7ee2a8"></i>progression 6 313 l.</span>
    <span class="legend-item"><i style="background:#b18cff"></i>ship 5 553 l.</span>
    <span class="legend-item"><i style="background:repeating-linear-gradient(45deg,#fff 0 2px,#4b6182 2px 4px)"></i>tests et outils (34,4 %)</span>
   </div>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Barres empilées</p><h3>Lignes par dossier : production et tests</h3>
    <p class="sub2">Part hachurée = tests et outils d’audit ou de rendu. Huit dossiers n’ont aucun test dédié : shop, autoload, generators, craft, settings, ux, render et la racine.</p></div></div>
   {folder_bars()}
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Autoloads</p><h3>7 services globaux, 616 références pour App</h3>
    <p class="sub2">Nombre de références de production par autoload et nombre de dossiers clients.</p></div></div>
   {autoload_bars()}
   <div class="callout cy"><b>Points forts :</b> modèles isolés et testables (ShipState, MapModel, ProgressRules, ShipStats, GameState),
   pattern d’écran en 3 fichiers (geometry / skin / overlay), DataStore validateur et Router central.</div>
  </article>

  <article class="card span-2">
   <div class="card-head"><div><p class="kicker">Graphe orienté · top 32 des 134 arêtes</p><h3>Dépendances entre dossiers et autoloads</h3>
    <p class="sub2">Épaisseur = nombre d’occurrences (preload/load, class_name, autoload). En orange, les cibles autoload ; en bleu, les dossiers.</p></div></div>
   <div class="chart">{svg_dep_arcs()}</div>
   <p class="note">134 arêtes de production au total, hors tests. Arêtes marquantes : game → hangar 150 · game → ship 102 · hangar → ship 87 ·
   menu → ship 64 · game → generators 63 · shop → ship 52 · menu → App 85 · menu → DataStore 50 · generators → GeneratorAssets 50.
   Cycles : game ↔ hangar, progression ↔ ship, menu ↔ ui, hangar ↔ ux, hangar ↔ ui, hangar ↔ menu, hangar ↔ progression, hangar ↔ viewer, progression ↔ viewer.</p>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Routes</p><h3>18 routes et leur nombre d’appels</h3>
    <p class="sub2">Occurrences statiques de Router.goto, tests compris. game (19), map (13), hangar (11) et main_menu (10) sont les hubs.</p></div></div>
   <div class="pill-cloud">{routes_pills()}</div>
   <p class="note">render n’a aucun appel statique : main.gd charge render.tscn directement. viewer et generators sont des outils de développement.</p>
  </article>

  <article class="card">
       <div class="card-head"><div><p class="kicker">Parcours joueur</p><h3>Navigation principale</h3>
     <p class="sub2">D’après les appels du routeur : la sélection d’une planète repasse par le hangar, sauf la reprise d’une récompense en attente qui ouvre game directement.</p></div></div>
    <div class="flow-label">Premier lancement</div>
    <div class="flow"><span class="node">language_select</span><span class="arr">→</span><span class="node">loading</span><span class="arr">→</span><span class="node primary">main_menu</span></div>
    <div class="flow-label">Depuis le menu</div>
    <div class="flow"><span class="node">main_menu</span><span class="arr">→</span><span class="node">records</span><span class="node">trophies</span><span class="node">settings</span><span class="arr">→</span><span class="node primary">hangar</span></div>
    <div class="flow-label">Boucle de jeu</div>
    <div class="flow"><span class="node primary">hangar</span><span class="arr">⇄</span><span class="node">map</span><span class="arr">→</span><span class="node">details</span><span class="arr">·</span><span class="node primary">hangar</span><span class="arr">→</span><span class="node amber">game</span><span class="arr">→</span><span class="node">winroom</span><span class="arr">/</span><span class="node">hangar</span></div>
    <div class="flow-label">Branches du hangar</div>
    <div class="flow"><span class="node">shop</span><span class="node">craft</span><span class="node">farm</span><span class="node">settings</span><span class="arr">→</span><span class="node">retour hangar</span></div>
    <div class="flow-label">Outils de développement (CLI ou viewer)</div>
    <div class="flow"><span class="node">modules</span><span class="node">generators</span><span class="node">viewer</span><span class="node">render</span></div>
    <p class="note">modules, generators, viewer et render ne sont pas appelés par le hangar : main.gd les ouvre en CLI ou le viewer y mène.
    La fin de partie revient au hangar (ou ouvre winroom). 21 scènes : 18 scènes de route + main.tscn, fuel_preview_capture.tscn et game_win_panel.tscn.</p>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Fichiers de production</p><h3>Les 12 plus gros fichiers</h3>
    <p class="sub2">Hors tests. Couleur = dossier d’origine.</p></div></div>
   {bigfiles_bars()}
   <p class="note">hangar_overlay.gd garde encore le dessin du hangar ; seuls 10 écrans suivent le pattern geometry / skin / overlay (farm, language_select, loading, viewer et les laboratoires ne l’appliquent pas).</p>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Détail par dossier</p><h3>18 dossiers, fichiers et lignes</h3>
    <p class="sub2">Tri par nombre de lignes décroissant.</p></div></div>
   <div class="table-wrap" style="max-height:430px" role="region" aria-label="Tableau des 18 dossiers de scripts" tabindex="0">
    <table>
     <caption class="sr-only">Les 18 dossiers de scripts : fichiers, lignes totales, production, tests et outils, plus gros fichier.</caption>
     <thead><tr><th scope="col">Dossier</th><th scope="col" class="num">Fichiers</th><th scope="col" class="num">Lignes</th><th scope="col" class="num">Prod</th><th scope="col" class="num">Tests/outils</th><th scope="col">Plus gros fichier</th></tr></thead>
     <tbody>{''.join(folder_rows)}</tbody>
    </table>
   </div>
  </article>
 </div>
</section>

<section id="ecrans">
 <div class="sec-head"><div class="sec-num">04</div><div>
  <p class="eyebrow">Interface et rendus</p><h2>Écrans, cadrage et captures</h2>
  <p class="lead">18 routes, 21 scènes, un stage de référence 820 × 480 comme le SWF d’origine. 13 écrans ont un
  rendu courant 820 × 480 du 23 décembre 2026. Les langues EN, FR et RU couvrent 146 textes de jeu, 386 libellés UI
  et 101 libellés UX par langue. La safe area Android garde 6 % du petit côté pour les coins arrondis.</p>
 </div></div>

 <div class="grid">
  <article class="card">
   <div class="card-head"><div><p class="kicker">Socle UI</p><h3>Cadrage, safe area et pattern 3 fichiers</h3></div></div>
   <div class="mini-kpis">
    <div class="mini"><b>820×480</b><span>stage de référence, étiré ou étendu selon l’écran</span></div>
    <div class="mini"><b>10</b><span>écrans passent par SafeAreaScreen ; le hangar a son repli</span></div>
    <div class="mini"><b>10</b><span>écrans découpés en geometry / skin / overlay</span></div>
    <div class="mini"><b>18</b><span>routes · 13 rendus courants · 4 sans capture</span></div>
   </div>
   <div class="callout cy"><b>Mobile :</b> au-delà de 16:9, étirement horizontal jusqu’à +8 % sur bureau et +60 % sur mobile,
   sinon largeur logique étendue sans étirement (20:9, 21:9) ; le fond reste plein écran et l’overlay est replié dans la zone sûre.</div>
   <div class="callout"><b>Manques :</b> aucune capture publiée pour language_select, loading, generators et render ;
   viewer n’a qu’une image du 1er décembre 2026 (1280×720).</div>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Contrôles</p><h3>Géométrie, navigation et langues</h3></div></div>
   <div class="mini-kpis">
    <div class="mini"><b>69</b><span>contrôles de géométrie (UI JSON)</span></div>
    <div class="mini"><b>694</b><span>contrôles écrans</span></div>
    <div class="mini"><b>351</b><span>contrôles interface du hangar</span></div>
    <div class="mini"><b>123</b><span>contrôles de navigation de la carte</span></div>
   </div>
   <p class="note" style="margin-top:10px">11 fichiers Data/ui/*.json ; les 69 contrôles de géométrie, les 694 contrôles
   écrans, les 351 contrôles hangar UI et les 123 contrôles de navigation carte sont tous OK d’après les rapports publiés.</p>
   <div class="legend" style="margin-top:10px">
    <span class="legend-item"><i style="background:#5bd7ff"></i>EN / FR / RU</span>
    <span class="legend-item">146 textes × 3</span><span class="legend-item">386 libellés UI × 3</span><span class="legend-item">101 libellés UX × 3</span>
   </div>
  </article>
 </div>

 <div class="gallery" style="margin-top:16px">
  {gallery_html()}
 </div>
 <p class="note">Aperçus WebP intégrés au fichier (sources PNG dans docs/renders/ : écrans 820×480 du 23 décembre 2026,
 planche du laboratoire des modules 2000×1700, carte au niveau 100). Aucune image n’est recadrée.</p>
</section>

<section id="ressources">
 <div class="sec-head"><div class="sec-num">05</div><div>
  <p class="eyebrow">Assets, données, binaires</p><h2>Ressources &amp; poids</h2>
  <p class="lead">1 193 fichiers d’assets pour 194 425 898 octets (185,4 Mio), hors fichiers .import. Les PNG font
  91,0 % des octets ; le dossier assets/sprites/ racine en concentre 77,5 %. Licences : 298 créations du projet
  (84,15 % des octets), 73 fichiers sous licence établie CC0/OFL (10,25 %) et 822 fichiers hérités MyPlayYard
  (68,9 % des fichiers, 5,6 % des octets).</p>
 </div></div>

 <div class="grid">
  <article class="card">
   <div class="card-head"><div><p class="kicker">Extensions</p><h3>Octets par type de fichier</h3>
    <p class="sub2">1 118 PNG (176,98 Mo), 65 MP3 (13,44 Mo), 2 WebP (3,64 Mo), 8 autres fichiers.</p></div></div>
   <div class="chart">{svg_ext_donut()}</div>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Dossiers</p><h3>Poids des dossiers d’assets</h3>
    <p class="sub2">Surface relative au dossier le plus lourd, assets/sprites/ racine (150,7 Mo).</p></div></div>
   {resource_dir_bars()}
   <p class="note">assets/sprites/hd/ contient 379 fichiers hérités ou originaux ; assets/audio/ 65 MP3 CC0 (47 effets + 18 musiques).</p>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Licences</p><h3>Le poids ne suit pas le risque</h3>
    <p class="sub2">Les fichiers hérités sont nombreux mais légers ; les créations du projet sont lourdes mais propres.</p></div></div>
   {license_bars()}
   <div class="callout red"><b>Risque juridique :</b> les 822 fichiers hérités MyPlayYard restent sous droits réservés.
   Aucun build n’est distribuable publiquement sans autorisation écrite ou remplacement complet.</div>
  </article>

  <article class="card">
   <div class="card-head"><div><p class="kicker">Groupes lourds</p><h3>Ce qui pèse vraiment</h3>
    <p class="sub2">Part des octets d’assets pour les groupes d’images les plus lourds.</p></div></div>
   {heavy_bars()}
   <p class="note">Top 15 du rapport : 73,57 Mo (37,8 %) à lui seul. Les 3 nébuleuses 4096×4096 pèsent 20,0 Mo.
   Les 1 118 PNG totalisent 300,6 M pixels, soit 1,2 Go une fois décodés en RGBA.</p>
  </article>

  <article class="card span-2">
   <div class="card-head"><div><p class="kicker">Binaires locaux</p><h3>Tailles des exports et archives</h3>
    <p class="sub2">L’AAB release Reborn courant (code 1010) pèse 160 714 551 octets, soit 153,3 Mio. L’APK universel Reborn (code 1005) n’a pas été régénéré.</p></div></div>
   {binaries_bars()}
   <p class="note">Aucun de ces binaires n’est modifié par ce rapport. À la racine, GalaxySiege3.exe (204,5 Mio) ne figure pas dans le rapport de poids.
   Doublons exacts : 19 groupes, 55 fichiers, 482,1 Kio gaspillés. Candidats non référencés : 60 fichiers, 1,70 Mo.</p>
  </article>
 </div>
</section>

<section id="anomalies">
 <div class="sec-head"><div class="sec-num">06</div><div>
  <p class="eyebrow">Points d’attention</p><h2>Anomalies et écarts à vérifier</h2>
  <p class="lead">Écarts relevés par les cinq sous-agents dans les données, la documentation, le code ou les
  ressources. Ils sont classés par type : à vérifier, écart documentaire, risque ou limite de mesure.
  Trois écarts documentaires (C1, C2, M5) ont été corrigés depuis : budget de 13 473 cristaux,
  bonus de boss des niveaux 1–2 documenté (cœur présent) et table MODULE-TABLE complétée pour 50, 55, 56 et 57.</p>
 </div></div>
 <div class="anoms">{anomalies_html()}</div>
</section>

<section id="methode">
 <div class="sec-head"><div class="sec-num">07</div><div>
  <p class="eyebrow">Traçabilité</p><h2>Méthode, sources et limites</h2>
  <p class="lead">Le rapport a été construit à partir de cinq analyses de sous-agents exécutées en parallèle le
  24 décembre 2026, puis rassemblées et vérifiées par recalcul direct sur les sources du dépôt.</p>
 </div></div>
 <div class="grid">
  <article class="card span-2">
   <div class="method-list">
    <div class="method"><b>Cartes</b><span>Port Python de MapModel et AS3Random (état par défaut) : 246 nœuds, 102 décorations, 245 liens ; séries des 128 niveaux depuis l’audit et la matrice d’équilibrage.</span></div>
    <div class="method"><b>Modules</b><span>Data/modules.json, Data/ship_modules.json, docs/module_stats.json, ModuleCatalog, ShipGrid : 20 types, port 9×5, synergies, anomalies détaillées en section 06.</span></div>
    <div class="method"><b>Code</b><span>Analyse statique des 178 scripts : lignes, tests, autoloads, routes et dépendances par dossier (preload/load, class_name, autoload).</span></div>
    <div class="method"><b>Écrans</b><span>Router, scènes, Data/ui, docs/renders : 18 routes, dimensions PNG vérifiées, 12 images retenues pour la galerie.</span></div>
    <div class="method"><b>Ressources</b><span>docs/asset-weight-report.json et recomptage sur assets/ : 1 193 fichiers, 194,4 Mo, licences, binaires, groupes lourds.</span></div>
   </div>
   <details>
    <summary>Sources principales</summary>
    <div class="det"><ul class="src-list">
     <li>scripts/progression/map_model.gd, map_geometry.gd, map_overlay.gd, map_screen.gd, progress_rules.gd</li>
     <li>scripts/generators/as3_random.gd</li>
     <li>Data/levels.json, Data/modules.json, Data/ship_modules.json</li>
     <li>docs/audit/levels.json, docs/balance-matrix.json, docs/module_stats.json, docs/ship-parity.json</li>
     <li>scripts/ship/module_catalog.gd, ship_grid.gd, ship_stats.gd, ship_state.gd</li>
     <li>Data/ui/mapScene.json, Data/ui/hangar.json ; docs/renders/modules/module-lab-report.json</li>
     <li>scripts/autoload/router.gd, scripts/autoload/*.gd, project.godot, scenes/*.tscn</li>
     <li>docs/TECHNICAL_ARCHITECTURE.md, docs/GAMEPLAY_SYSTEMS.md, docs/MODULE-TABLE.md, docs/UI-SCREEN-PATTERN.md</li>
     <li>docs/asset-weight-report.json, docs/APP-WEIGHT-REPORT.md, docs/ASSET_LICENSE_AUDIT.md</li>
     <li>docs/renders/screens/*.png, docs/renders/progress/map-level100.png, docs/renders/modules/module-lab.png</li>
     <li>docs/renders/progress/map-navigation-report.json, docs/renders/progress/verify-report.json</li>
    </ul></div>
   </details>
  </article>
  <article class="card">
   <div class="card-head"><div><p class="kicker">Limites</p><h3>Ce que le rapport ne prouve pas</h3></div></div>
   <ul style="margin:0;padding-left:18px;font-size:12.5px;color:var(--muted);line-height:1.6">
    <li>Les stats de modules sont la variante B <b>calculée</b> ; aucune observation sur appareil ne confirme la sémantique exacte du débordement AS3.</li>
    <li>Le graphe de code est une analyse <b>lexicale</b> : il ne voit pas les signaux, les routes dynamiques, les scènes ni les appels par nom.</li>
    <li>La carte est calculée pour l’<b>état par défaut</b> (niveau courant 0:0, aucun niveau terminé) ; les leurres et décors ne dépendent pas de l’état.</li>
    <li>Aucun test sur appareil Android, aucune mesure FPS ou mémoire : ce rapport est une analyse de données, pas une recette.</li>
    <li>Instantané au <b>24 décembre 2026</b> ; l’AAB 1010 et les autres binaires ne sont pas modifiés.</li>
   </ul>
  </article>
  <article class="card">
   <div class="card-head"><div><p class="kicker">Reproductibilité</p><h3>Données et contrôle</h3></div></div>
   <p class="sub2" style="font-size:12.5px">Les données structurées des cinq sous-agents
   (<code>cartes.json</code>, <code>modules.json</code>, <code>code.json</code>, <code>ecrans.json</code>, <code>ressources.json</code>)
   sont dans <code>docs/analyse-graphique/agents/</code> et le générateur <code>build_report.py</code> dans
   <code>tools/analyse-graphique/</code>, suivis par Git. Régénérer depuis la racine du dépôt :
   <code>python tools/analyse-graphique/build_report.py</code> (Pillow requis). Les sources PNG
   (<code>docs/renders/</code>) et la police Days One (<code>assets/fonts/</code>) sont aussi versionnées.</p>
   <p class="note">Rapport statique autonome : aucune ressource externe. La police Days One du dépôt, les styles et
   les 12 aperçus d’écran (WebP) sont intégrés au fichier HTML.</p>
  </article>
 </div>
</section>

</main>
<footer>
 <div class="wrap">
  <span>Galaxy Siege: Reborn 0.10.0 · analyse graphique du 24 décembre 2026 · usage privé</span>
  <span>AAB release code 1010 · SHA-256 322ec5fa78bfccb5c100987a38db7ac8db90705b098f084847a48585e03b1318</span>
 </div>
</footer>
</body>
</html>
"""

with open(os.path.join(ROOT, "assets", "fonts", "DaysOne-Regular.ttf"), "rb") as f:
    FONT_B64 = base64.b64encode(f.read()).decode("ascii")
html_doc = html_doc.replace("__FONT_DATA__", FONT_B64)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, "w", encoding="utf-8", newline="\n") as f:
    f.write(html_doc)
print("écrit", os.path.relpath(OUT, ROOT), len(html_doc.encode("utf-8")), "octets")
