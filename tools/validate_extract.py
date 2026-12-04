import pathlib

from PIL import Image

root = pathlib.Path("space-arena-assets")
files = sorted(root.rglob("*.png"))
bad = []
for p in files:
    try:
        with Image.open(p) as im:
            im.verify()
        with Image.open(p) as im:
            im.load()
    except Exception as exc:
        bad.append((str(p), repr(exc)))
print(f"PNG checked: {len(files)}, bad: {len(bad)}")
for b in bad[:20]:
    print(b)
objs = sorted(root.rglob("*.obj"))
print(f"OBJ: {len(objs)}")
ttf = sorted(root.rglob("*.ttf")) + sorted(root.rglob("*.otf"))
print(f"Fonts: {len(ttf)}")
for p in ttf:
    print("  ", p.name, p.stat().st_size)
