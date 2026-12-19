"""Definitions de modules de Galaxy Siege 3, extraites du code AS3.

Source de verite unique pour :
  - tools/compute_module_stats.py  (validation de l'algorithme de croissance)
  - tools/convert_apk.py           (generation de Data/modules.json)

Les valeurs proviennent de `Player.initModilesTable()`, `ParametersSet` et
`Module.updateView()` (scripts decompiles de l'APK). Aucun reglage n'est invente.

Point important : `ParametersSet.setPrice()` ne fait PAS `all.push(price)`.
Le prix n'est donc jamais augmente par les deux pas aleatoires par niveau ; il
ne croit que par `priceStep()`, de facon purement additive.
"""
from __future__ import annotations

import copy

MASK = 0xFFFFFFFF

# Plafonds : 20 niveaux pour les modules standards et les nouvelles armes
# 60/61/62 ; 38 pour le module fabriqué 50 ; plafonds propres pour 55/56/57.
MAX_LEVEL_BY_TYPE = {50: 38, 55: 3, 56: 1, 57: 3}
DEFAULT_MAX_LEVEL = 20


def to_int32(x: int) -> int:
    x &= MASK
    return x - 0x100000000 if x & 0x80000000 else x


class RngA:
    """Variante A : multiplication uint repliee modulo 2^32."""

    def __init__(self, seed: int):
        self.r = seed & MASK

    def g(self) -> int:
        self.r = ((self.r * 1500130885 + 1645853339) & MASK) >> 6
        return self.r // 7493

    def rnd(self) -> float:
        return (self.g() % 200) / 199


class RngB:
    """Variante B : debordement converti en Number (double) puis ToInt32."""

    def __init__(self, seed: int):
        self.r = seed & MASK

    def g(self) -> int:
        prod = float(self.r * 1500130885)
        total = prod + 1645853339
        self.r = (to_int32(int(total)) >> 6) & MASK
        return self.r // 7493

    def rnd(self) -> float:
        return (self.g() % 200) / 199


class Param:
    """Portage de `ParameterRange`."""

    def __init__(self, start, fortune, step_min, step_range,
                 step_abs=0.0, min_abs=0.0, min_val=float("-inf")):
        self.start = start
        self.fortune = fortune / 2
        self.current = start
        self.step_min = step_min
        self.step_range = step_range
        self.step_abs = step_abs
        self.min_abs = min_abs
        self.min_val = min_val

    def reset(self):
        self.current = self.start

    def step(self):
        if self.step_abs > 0:
            self.current += self.step_abs
        nxt = self.current * (self.step_min + self.step_range)
        if self.min_abs != 0:
            nxt = max(self.current + self.min_abs, nxt)
        self.current = nxt
        if self.current <= self.min_val:
            self.current = self.min_val
            self.fortune = -100

    def describe(self):
        return {
            "start": self.start,
            "fortune": self.fortune,
            "stepMin": round(self.step_min, 6),
            "stepRange": round(self.step_range, 6),
            "stepAbs": self.step_abs,
            "minAbs": self.min_abs,
            "minVal": None if self.min_val == float("-inf") else self.min_val,
        }


# --- Constructeurs, calques sur ParametersSet -------------------------------
def hp(p1, p2=1, p3=1):
    return Param(p1, p2, 1 + 0.209 * p3, 0.2 * p3)


def dmg(p1, p2=1, p3=1):
    return Param(p1, p2, 1 + 0.209 * p3, 0.2 * p3)


def rng(p1, p2=1, step_abs=30):
    return Param(p1, p2, 1, 0, step_abs=step_abs)


def fuel(p1, p2=1, p3=1):
    return Param(p1, p2, 1 + 0.209 * p3, 0.2 * p3)


def capacity(p1, p2=1, p3=1):
    return Param(p1, p2, 1 + 0.209 * p3, 0.2 * p3)


def delay(p1, p2=1, p3=1):
    p = Param(p1, p2, 1 + 0.209 * p3, 0.2 * p3)
    p.step_min = 1 / p.step_min
    p.step_range = 1 / (1 + p.step_range) - 1
    p.min_val = 8
    return p


def bullets(p1, p2=1, p3=1):
    return Param(p1, p2, 1, 0, step_abs=p3)


# --- Table des modules (ordre exact de `all`) -------------------------------
# `price` est hors de `all` : c'est un simple point de depart + priceStep().
MODULE_SPEC = {
    10: {
        "nameKey": "RIFFLE",
        "price": 3,
        "visual": {"animation": 44, "gunTexture": 37, "bulletType": 0, "isShooter": True},
        "params": [("HP", hp(12)), ("delay", delay(90)),
                   ("bulletsCount", bullets(2, 0.6)), ("damage", dmg(1)),
                   ("range", rng(135, 0.7))],
    },
    15: {
        "nameKey": "LASER",
        "price": 5,
        "visual": {"animation": 44, "gunTexture": 39, "bulletType": 1, "isShooter": True},
        "params": [("range", rng(210, 0.7)), ("damage", dmg(1)),
                   ("delay", delay(90)), ("HP", hp(5))],
    },
    30: {
        "nameKey": "ROCKET",
        "price": 7,
        "visual": {"animation": 44, "gunTexture": 34, "bulletName": "rocket", "isShooter": True},
        "params": [("damage", dmg(6)), ("HP", hp(5)), ("range", rng(150)),
                   ("delay", delay(250, 0.6, 0.6))],
    },
    0: {
        "nameKey": "CABIN",
        "price": 45,
        "visual": {"animation": 182, "animSpeed": 0.02, "controll": 1},
        "params": [("HP", hp(25))],
    },
    1: {
        "nameKey": "CABIN_1",
        "price": 5,
        "premium": True,
        "visual": {"animation": 196, "animSpeed": 0.021, "controll": 1},
        "params": [("HP", hp(7))],
    },
    2: {
        "nameKey": "CABIN_2",
        "price": 5,
        "premium": True,
        "visual": {"animation": 197, "animSpeed": 0.022, "controll": 1},
        "params": [("HP", hp(8))],
    },
    3: {
        "nameKey": "CABIN_3",
        "price": 5,
        "premium": True,
        "visual": {"animation": 198, "animSpeed": 0.023, "controll": 1},
        "params": [("HP", hp(6))],
    },
    5: {
        "nameKey": "FUEL",
        "price": 3,
        "visual": {"animation": 51, "detailAnimation": 54},
        "params": [("fuel", fuel(5)), ("HP", hp(4))],
    },
    20: {
        "nameKey": "SHIELD",
        "price": 5,
        "visual": {"animation": 51, "detailAnimation": 52},
        "params": [("HP", hp(25, 1, 0.9)), ("range", rng(40, 1.1, 10))],
    },
    40: {
        "nameKey": "SHIELD2",
        "price": 90,
        "visual": {"animation": 51, "detailAnimation": 138},
        "params": [("HP", hp(600, 1, 0.9)), ("range", rng(80, 1, 10))],
    },
    25: {
        "nameKey": "GRABBER",
        "price": (8, 3),
        "visual": {"animation": 44},
        "params": [("capacity", capacity(6, 2, 2.5)),
                   ("range", rng(90, 2, 70)), ("HP", hp(5))],
    },
    35: {
        "nameKey": "ALIENGUN",
        "price": 14,
        "visual": {"animation": 55, "gunTexture": 41, "bulletType": 4, "isShooter": True},
        "params": [("HP", hp(10)), ("delay", delay(90)),
                   ("bulletsCount", bullets(2, 0.6)), ("damage", dmg(2)),
                   ("range", rng(180, 0.7))],
    },
    36: {
        "nameKey": "PLASMA",
        "price": 14,
        "premium": True,
        "visual": {"animation": 44, "gunTexture": 163, "bulletType": 5, "isShooter": True},
        "params": [("damage", dmg(10)), ("range", rng(220)), ("HP", hp(20)),
                   ("delay", delay(70)), ("bulletsCount", bullets(2, 0.6))],
    },
    50: {
        "nameKey": "CRAFTED",
        "price": None,
        "visual": {"animation": 44, "gunTexture": 45, "bulletType": 0, "isShooter": True},
        "params": [],
        "crafted": True,
    },
    60: {
        "nameKey": "RAILGUN",
        "price": 18,
        "visual": {"animation": 44, "gunTexture": 37, "bulletType": 6, "isShooter": True},
        "params": [("HP", hp(14)), ("delay", delay(160, 0.7, 0.7)),
                   ("damage", dmg(8)), ("range", rng(260, 0.8))],
    },
    61: {
        "nameKey": "SCATTER",
        "price": 16,
        "visual": {"animation": 44, "gunTexture": 37, "bulletType": 7, "isShooter": True},
        "params": [("HP", hp(10)), ("delay", delay(120, 0.7, 0.7)),
                   ("damage", dmg(3)), ("range", rng(110, 0.5)),
                   ("pellets", bullets(3, 0.5, 0.5))],
    },
    62: {
        "nameKey": "TESLA",
        "price": 20,
        "visual": {"animation": 44, "gunTexture": 37, "bulletType": 8, "isShooter": True},
        "params": [("HP", hp(12)), ("delay", delay(110, 0.7, 0.7)),
                   ("damage", dmg(4)), ("range", rng(170, 0.8)),
                   ("chain", bullets(2, 0.5, 0.5))],
    },
    55: {
        "nameKey": "NUKE",
        "price": None,
        "visual": {"animation": 44, "button": "mod_nuke"},
        "params": [],
        "special": {"button": True, "priceByLevel": [100, 300, 600], "HP": 20},
    },
    56: {
        "nameKey": "HEAL",
        "price": None,
        "visual": {"animation": 44, "button": "mod_heal"},
        "params": [],
        "special": {"button": True, "priceFormula": "50 * (int(level*level) / 2 + 1)", "HP": 15},
    },
    57: {
        "nameKey": "CALL",
        "price": None,
        "visual": {"animation": 44, "button": "mod_call"},
        "params": [],
        "special": {"button": True, "priceByLevel": [100, 300, 600], "HP": "10 * level"},
    },
}

STARTING_UNLOCKS = [[5, 1], [10, 1], [15, 1], [25, 1]]
PREMIUM_UNLOCKS = [[36, 1], [36, 3], [36, 5], [36, 10], [1, 5], [2, 5], [3, 5]]
# Prix constates dans l'original (USD, achats integres). Ils restent
# documentaires : les IAP sont exclus du remake.
PREMIUM_PRICES = [0, 0.99, 0.99, 1.99, 1.99, 2.99, 2.99, 2.99, 2.99, 2.99,
                  3.99, 3.99, 3.99, 3.99]


def _price_start(spec) -> float:
    price = spec["price"]
    return price[0] if isinstance(price, tuple) else price


def module_records() -> dict:
    """Representation serialisable des modules (Data/modules.json)."""
    types = {}
    for type_id, spec in MODULE_SPEC.items():
        start = _price_start(spec)
        record = {
            "type": type_id,
            "nameKey": spec["nameKey"],
            "premium": bool(spec.get("premium")),
            "premiumPriceUsd": None,
            "visual": spec["visual"],
            "effects": {},
            "price": None if start is None else {
                "start": start,
                "growth": "additive",
                "stepRule": "start * max(2, level) / 3",
                "note": "setPrice() n'est pas ajoute a `all` : jamais de pas aleatoire",
            },
            "parameters": [dict({"key": key}, **param.describe())
                           for key, param in spec["params"]],
        }
        if spec.get("premium"):
            record["effects"]["premiumOnly"] = True
        if "crafted" in spec:
            record["crafted"] = True
        if "special" in spec:
            record["special"] = spec["special"]
        types[str(type_id)] = record
    return {
        "types": types,
        "startingUnlocks": STARTING_UNLOCKS,
        "premiumUnlocks": PREMIUM_UNLOCKS,
        "premiumPricesUsdByLevel": PREMIUM_PRICES,
        "purchaseModel": "none — achats integres exclus du remake",
        "crafted": {
            "type": 50,
            "levelFormula": "R + G + B - 2",
            "damage": "R + 1",
            "range": "95 + 25 * G",
            "bulletsCount": "B",
            "HP": "5 + 2 * (R + G + B)",
            "price": "4 * (R + G + B)",
            "engineersUsed": "R + G + B",
        },
        "notes": {
            "growth": "ParametersSet.getValues(): 2 pas aleatoires par niveau, amorce par type*12567",
            "order": "l'ordre des parametres est celui de `all` (determinant pour les pas)",
            "premium": "types 1, 2, 3 et 36 : debloques par achat integre dans l'original",
        },
    }


def max_level(type_id: int) -> int:
    return MAX_LEVEL_BY_TYPE.get(type_id, DEFAULT_MAX_LEVEL)


def compute_values(type_id: int, level: int, rng_cls=RngB) -> dict:
    """Valeurs effectives (entiers) d'un module a un niveau donne."""
    spec = MODULE_SPEC[type_id]
    # Copie profonde : `compute_values` ne doit pas laisser `fortune` a -100
    # dans la table partagee (le vrai `getValues` part d'un etat neuf).
    entries = copy.deepcopy(list(spec["params"]))
    params = [p for _, p in entries]
    if not params and spec["price"] is None:
        return {}
    rng = rng_cls(type_id * 12567)
    for p in params:
        p.reset()
    price = float(_price_start(spec) or 0)
    for lv in range(1, level):
        i = 0
        done = 0
        while done < 2:
            p = params[i]
            if p.fortune >= rng.rnd():
                p.step()
                done += 1
            i += 1
            if i >= len(params):
                i = 0
        price += _price_start(spec) * max(2, lv) / 3
    values = {"price": int(price // 1)}
    values.update({key: int(p.current // 1) for key, p in entries})
    return values
