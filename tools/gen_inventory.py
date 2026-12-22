"""Genere docs/ASSET-INVENTORY.md : inventaire complet des ressources de l'APK."""
import csv
import glob
import os
import struct
import xml.etree.ElementTree as ET

B = "apk-work/extract/data/binaryData"
OUT = "docs/ASSET-INVENTORY.md"


def find(prefix):
    return glob.glob(os.path.join(B, prefix + "*"))[0]


def png_size(path):
    with open(path, "rb") as f:
        head = f.read(33)
    if head[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    return struct.unpack(">II", head[16:24])


lines = []
add = lines.append

add("# Galaxy Siege 3 — Inventaire des ressources originales")
add("")
add("Inventaire généré automatiquement depuis `galaxy-siege-3.apk` "
    "(APK Adobe AIR, `assets/Executorandroid.swf`, version 1.1.0, package `com.myplayyard.gs3`).")
add("")
add("## 1. Volumétrie")
add("")
add("| Type | Quantité | Emplacement d'extraction |")
add("| --- | --- | --- |")
counts = [
    ("Classes ActionScript décompilées", len(glob.glob("apk-work/decompiled/scripts/scripts/**/*.as", recursive=True)), "`apk-work/decompiled/scripts/scripts/`"),
    ("Sprites (MovieClips) exportés en PNG", len(glob.glob("apk-work/decompiled/sprites/*/*.png")), "`apk-work/decompiled/sprites/`"),
    ("Images bitmap (JPEG/PNG)", len(glob.glob("apk-work/decompiled/images/*")), "`apk-work/decompiled/images/`"),
    ("Formes vectorielles (SVG)", len(glob.glob("apk-work/decompiled/shapes/*.svg")), "`apk-work/decompiled/shapes/`"),
    ("Sons / musiques (MP3)", len(glob.glob("apk-work/decompiled/sounds/*.mp3")), "`apk-work/decompiled/sounds/`"),
    ("Polices TTF", len(glob.glob("apk-work/extract/data/fonts/*.ttf")), "`apk-work/extract/data/fonts/`"),
    ("Symbols exportés (mapping classe → id)", len(list(csv.reader(open("apk-work/extract/data/symbolClass/symbols.csv", encoding="utf-8-sig"), delimiter=";"))), "`apk-work/extract/data/symbolClass/symbols.csv`"),
]
for name, n, path in counts:
    add(f"| {name} | {n} | {path} |")
add("")
add("Données d'éditeur extraites (`DefineBinaryData`) :")
add("")
add("| Fichier | Taille | Contenu |")
add("| --- | --- | --- |")
DESCRIPTIONS = {
    'greest': 'Registre des textures (205 entrées : id, classe, rect)',
    'sounds': 'Registre des sons (62 entrées id → classe)',
    'text': 'Localisation EN + RU (143 clés)',
    'fonts': 'Définition des 2 polices bitmap (155 et 189 glyphes)',
    'scenes': 'Arborescence complète des 11 scènes (+402 entrées HISTORY)',
    'reflections': 'Métadonnées de classes (champs sérialisés)',
    'classes': "Registre des classes d'objets",
    'objects': "127 définitions d'objets (ennemis, modules, UI, effets)",
}
for f in sorted(glob.glob(B + "/*")):
    size = os.path.getsize(f)
    base = os.path.basename(f).lower()
    desc = next((v for k, v in DESCRIPTIONS.items() if k in base), 'données binaires')
    add(f"| `{os.path.basename(f)}` | {size} o | {desc} |")
add("")

# symbols
add("## 2. Catalogue des symboles (classe → id de caractère SWF)")
add("")
rows = [(int(a), b.strip('"')) for a, b in
        csv.reader(open("apk-work/extract/data/symbolClass/symbols.csv", encoding="utf-8-sig"), delimiter=";")]
rows.sort()
add(f"{len(rows)} symboles nommés. Les identifiants sont ceux du SWF ; ils servent de référence pour ré-exporter "
    "n'importe quel élément à l'identique.")
add("")
add("| id | nom | id | nom | id | nom |")
add("| --- | --- | --- | --- | --- | --- |")
for i in range(0, len(rows), 3):
    chunk = rows[i:i + 3]
    cells = []
    for sid, name in chunk:
        cells += [str(sid), f"`{name}`"]
    while len(cells) < 6:
        cells += ["", ""]
    add("| " + " | ".join(cells) + " |")
add("")

# sounds
add("## 3. Sons et musiques")
add("")
add("| id | classe | fichier | taille |")
add("| --- | --- | --- | --- |")
snd = ET.parse(find("2_sounds")).getroot()
by_class = {}
for it in snd.iter("item"):
    if it.get("id"):
        by_class[it.get("cn")] = it.get("id")
for f in sorted(glob.glob("apk-work/decompiled/sounds/*.mp3")):
    base = os.path.basename(f)
    name = base.split("_", 1)[1][:-4]
    add(f"| {by_class.get(name, '?')} | `{name}` | `{base}` | {os.path.getsize(f)} o |")
add("")
add("Musiques : `Mus_title`, `Mus_hangar`, `Mus_map`, `Mus_shop`, `Mus_settings`, `Mus_preview`, `Mus_win`, "
    "`Mus_f3`, `Mus_fn3`, `Mus_boss` + variantes d'intro `_i` (boucle/intro séparées, système `Music.playMusic(intro, loop)`).")
add("")

# fonts
add("## 4. Polices")
add("")
add("| id | texture bitmap | glyphes | fichier TTF |")
add("| --- | --- | --- | --- |")
for fo, tf in zip(ET.parse(find("4_fonts")).getroot(), sorted(glob.glob("apk-work/extract/data/fonts/*.ttf"))):
    add(f"| {fo.get('id')} | texture {fo.get('texture')} | {len(list(fo))} | `{os.path.basename(tf)}` ({os.path.getsize(tf)} o) |")
add("")
add("Le jeu n'utilise pas le rendu TTF à l'exécution : chaque glyphe est une découpe (l, r, t, b normalisés) "
    "dans une texture d'atlas, rendue par `MTextField` à partir des mêmes TTF. Les deux TTF sont récupérables tels quels.")
add("")

# scenes
add("## 5. Scènes (UI et jeu) — arborescence complète")
add("")
scenes = ET.parse(find("5_scenes")).getroot()
add("| scène | classID | nœuds | enfants directs |")
add("| --- | --- | --- | --- |")
hist = 0
for sc in scenes:
    name = sc.get("ueuaaie") or ""
    if name.startswith("HISTORY"):
        hist += 1
        continue
    kids = [c.get("ueuaaie") or c.get("name") or "?" for c in sc]
    add(f"| `{name}` | {sc.get('classID')} | {len(list(sc.iter('node')))} | {', '.join(kids)} |")
add("")
add(f"Le fichier contient également {hist} entrées `HISTORY:*` : ce sont les états d'historique (undo) de l'éditeur "
    "interne du studio, sans intérêt pour le jeu, mais elles confirment que tout le contenu est piloté par données.")
add("")

# objects
add("## 6. Objets (127 définitions)")
add("")
objs = [(o.get("ueuaaie") or "?") for o in ET.parse(find("8_objects")).getroot()]
for i in range(0, len(objs), 6):
    add("- " + " · ".join(f"`{n}`" for n in objs[i:i + 6]))
add("")

# greest
add("## 7. Registre des textures (`greest`)")
add("")
add("Chaque entrée décrit une texture générée au démarrage : id, classe AS3 source, rectangle, point milieu.")
add("")
add("| id | classe | w | h |")
add("| --- | --- | --- | --- |")
for it in ET.parse(find("1_greest")).getroot().iter("item"):
    if it.get("id"):
        add(f"| {it.get('id')} | `{it.get('cn')}` | {it.get('w')} | {it.get('h')} |")
add("")

# sprites frames
add("## 8. Sprites animés (MovieClips multi-images)")
add("")
add("| sprite | images |")
add("| --- | --- |")
frame_counts = {}
for p in glob.glob("apk-work/decompiled/sprites/*/*.png"):
    d = os.path.basename(os.path.dirname(p))
    frame_counts[d] = frame_counts.get(d, 0) + 1
for d, n in sorted(frame_counts.items(), key=lambda kv: -kv[1])[:40]:
    add(f"| `{d}` | {n} |")
add("")
add(f"Total : {len(frame_counts)} sprites, {sum(frame_counts.values())} images PNG exportées "
    f"({sum(1 for n in frame_counts.values() if n > 1)} sprites animés).")
add("")

# existing
add("## 9. Ressources déjà présentes dans le dépôt (`assets/sprites/`)")
add("")
add("| fichier | dimensions |")
add("| --- | --- |")
for f in sorted(glob.glob("assets/sprites/*.png")):
    size = png_size(f)
    add(f"| `{os.path.basename(f)}` | {size[0]}×{size[1]} |")
add("")
add("33 fichiers, 170 Ko : uniquement quelques modules, les 8 images d'explosion, 3 ennemis et 2 fonds d'étoiles. "
    "Aucun son, aucune police, aucune interface, aucun boss, aucun décor de terrain.")
add("")

# level tiles
add("## 10. Décors et terrain")
add("")
add("| élément | symbole | rôle |")
add("| --- | --- | --- |")
add("| Fonds d'espace | `BG_mainMenu` (979), `BG_theend` (981), `BGG_1` (184) | fonds plein écran |")
add("| Planètes de fond | `Space_p1/p2/p3` (630/632/634), `Space_StarB_pic`, `Space_StarF_pic` | parallaxe ; images HD régénérées par IA le 20 décembre 2026 (inspiration Space Arena, `docs/ART-INSPIRATION-APK.md`) |")
add("| Tilesets de sol | `Tiles_s1..s4` (655/684/706/724) | 4 variantes, choisies par le générateur ; atlas originaux de `tools/build_original_world_art.py` (masques d'autotile, motifs périodiques) depuis le 22 décembre 2026 |")
add("| Sol / bordures | `GA_groundPart` (328), `GA_cell`, `GA_lockedCell`, `GA_noise` | assemblage des bordures |")
add("| Lave / lair | `Lair_pipes`, `Lair_pipes2`, `Lair_pipesS`, `Lair_past`, `Lair_eye`, `Lair_shield` | base alien |")
add("")
add("Le terrain est un autotile 8×8 sous-cellules par case de 50 px, rendu par `MTile8x8`/`MTileGrid` avec "
    "bitmask de voisinage (0-15) calculé dans `Galaxy.refreshMapTileView()`.")
add("")

open(OUT, "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("écrit", OUT, len(lines), "lignes")
