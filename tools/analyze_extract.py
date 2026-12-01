"""Analyse des donnees XML extraites du SWF de Galaxy Siege 3 (audit)."""
import csv
import os
import re
import xml.etree.ElementTree as ET

D = "apk-work/extract/data"
BD = os.path.join(D, "binaryData")


def find(prefix):
    for f in os.listdir(BD):
        if f.startswith(prefix):
            return os.path.join(BD, f)
    return None


scenes_path = find("5_scenes")
objects_path = find("8_objects")
greest_path = find("1_greest")
text_path = find("3_text")
sounds_path = find("2_sounds")
fonts_path = find("4_fonts")

print("=" * 70)
print("SCENES")
tree = ET.parse(scenes_path)
root = tree.getroot()
print("root tag:", root.tag)
for sc in root:
    nodes = len(list(sc.iter("node")))
    kids = [c.get("ueuaaie") or c.get("name") or "" for c in sc]
    print(f"  scene name={sc.get('ueuaaie')!r} classID={sc.get('classID')} nodes={nodes}")
    print("    direct children:", ", ".join(k for k in kids if k)[:300])

print("=" * 70)
print("OBJECTS")
tree = ET.parse(objects_path)
root = tree.getroot()
print("root tag:", root.tag, "count:", len(list(root)))
names = []
for ob in root:
    names.append(ob.get("ueuaaie") or "?")
print(sorted(names))

print("=" * 70)
print("GREEST (graphics records)")
g = ET.parse(greest_path).getroot()
print("root:", g.tag, g.attrib)
items = list(g.iter("item"))
print("items:", len(items))
by_prefix = {}
for it in items:
    cn = it.get("cn") or ""
    pref = cn.split("_")[0]
    by_prefix[pref] = by_prefix.get(pref, 0) + 1
print("prefixes:", dict(sorted(by_prefix.items(), key=lambda kv: -kv[1])[:25]))
print("sample:", [(i.get('id'), i.get('cn'), i.get('w'), i.get('h')) for i in items[:8]])

print("=" * 70)
print("SOUNDS")
s = ET.parse(sounds_path).getroot()
print("root:", s.tag, s.attrib)
sitems = list(s.iter("item"))
print("items:", len(sitems))
print([(i.get('id'), i.get('cn')) for i in sitems[:10]])

print("=" * 70)
print("FONTS")
f = ET.parse(fonts_path).getroot()
for fo in f:
    print("font", fo.attrib, "chars:", len(list(fo)))

print("=" * 70)
print("TEXT / LOCALISATION")
raw = open(text_path, encoding="utf-8-sig", errors="replace").read()
langs = re.findall(r"^#L_([A-Z_]+)#:\s*(\S+)", raw, re.M)
print("language markers:", langs)
keys = re.findall(r"^#([A-Z0-9_:]+)$", raw, re.M)
print("keys:", len(keys), "unique:", len(set(keys)))

print("=" * 70)
print("SYMBOLS")
rows = list(csv.reader(open(os.path.join(D, "symbolClass", "symbols.csv"), encoding="utf-8-sig"), delimiter=";"))
print("symbol count:", len(rows))
groups = {}
for sid, nm in rows:
    nm = nm.strip('"')
    pref = nm.split("_")[0]
    groups.setdefault(pref, []).append(nm)
for k in sorted(groups, key=lambda k: -len(groups[k]))[:30]:
    print(f"  {k}: {len(groups[k])}")
