"""Extract every usable graphic asset from the Space Arena Unity APK.

Sources:
  - apk3-work/apk/assets/aa/Android/*.bundle  (Unity Addressables bundles)
  - apk3-work/apk/assets/bin/Data/*           (serialized Unity files, scenes, etc.)

Outputs (in space-arena-assets/):
  - <group>/textures/*.png   full Texture2D images / atlas sheets
  - <group>/sprites/*.png    cropped Sprite images
  - <group>/meshes/*.obj     Mesh objects exported as Wavefront OBJ
  - <group>/fonts/*.ttf      embedded font files
  - apk-res/…                launcher icons and other plain Android drawables
  - manifest.json / manifest.csv  index of every extracted asset

Identical images are only written once (deduplicated by SHA-256), but every
source object is still listed in the manifest.
"""

from __future__ import annotations

import csv
import hashlib
import io
import json
import os
import re
import warnings
from collections import Counter
from pathlib import Path

import UnityPy
from UnityPy.exceptions import UnityVersionFallbackWarning

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "apk3-work" / "apk" / "assets"
OUT = ROOT / "space-arena-assets"

UnityPy.config.FALLBACK_UNITY_VERSION = os.environ.get("UNITY_VERSION", "2022.3.20f1")
warnings.simplefilter("ignore", UnityVersionFallbackWarning)


def safe_name(name: str | None, fallback: str) -> str:
    if not name:
        name = fallback
    name = re.sub(r'[^A-Za-z0-9._ -]+', "_", name).strip(" ._-")
    return name[:110] or fallback


def group_for(path: Path) -> str:
    if path.suffix == ".bundle":
        m = re.match(r"([a-z]+)_assets", path.name)
        return m.group(1) if m else path.name.split("_")[0]
    if path.parent.name == "Resources":
        return "builtin"
    return "data"


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def image_to_png(img) -> bytes:
    if img.mode not in ("1", "L", "LA", "P", "RGB", "RGBA"):
        img = img.convert("RGBA")
    buf = io.BytesIO()
    img.save(buf, format="PNG", optimize=False)
    return buf.getvalue()


def main() -> None:
    bundle_files = sorted(SRC.glob("**/*.bundle"))
    data_dir = SRC / "bin" / "Data"
    data_files = sorted(
        p
        for p in data_dir.rglob("*")
        if p.is_file() and p.parent.name != "Managed" and ".split" not in p.name
    )

    # (source to open, display path, output group)
    sources: list[tuple[object, Path, str]] = [
        (p, p, group_for(p)) for p in bundle_files + data_files
    ]

    # APK asset packaging can split large serialized files into .split0..So.
    # Reassemble them so UnityPy can read the complete object table.
    split_bases = sorted(
        {p.with_suffix("") for p in data_dir.glob("*.split*")}, key=str
    )
    for base in split_bases:
        parts = sorted(data_dir.glob(f"{base.name}.split*"))
        if parts:
            sources.append((b"".join(p.read_bytes() for p in parts), base, group_for(base)))
    sources.sort(key=lambda s: str(s[1]).lower())

    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").write_text("", encoding="utf-8")

    # Addressables bundles can reference CABs stored in other bundles.
    # Build a shared CAB index and inject it into every environment.
    shared_cabs: dict[str, object] = {}
    for _raw, display, _group in sources:
        if display.suffix != ".bundle":
            continue
        try:
            shared_cabs.update(UnityPy.load(str(display)).cabs)
        except Exception:
            pass

    # Hash already extracted files so repeated runs stay idempotent.
    by_hash: dict[str, Path] = {}
    for p in OUT.rglob("*"):
        if p.is_file() and p.suffix.lower() in (".png", ".obj", ".ttf", ".otf"):
            by_hash.setdefault(sha256(p.read_bytes()), p)

    manifest: list[dict] = []
    errors: list[dict] = []
    stats: Counter = Counter()

    for raw, path, group in sources:
        try:
            env = UnityPy.load(str(raw) if isinstance(raw, Path) else raw)
            env.cabs.update(shared_cabs)
        except Exception as exc:  # not a Unity file (json, config, ...)
            continue
        objects = list(env.objects)
        stats[f"files:{group}"] += 1
        for obj in objects:
            kind = obj.type.name
            if kind not in ("Texture2D", "Sprite", "Mesh", "Font"):
                continue
            try:
                data = obj.read()
                name = getattr(data, "m_Name", None) or kind
                ident = f"{obj.path_id}"
                if kind == "Mesh":
                    payload = str(data.export("obj")).encode("utf-8")
                    ext, sub = "obj", "meshes"
                    width = height = None
                elif kind == "Font":
                    raw = getattr(data, "m_FontData", None)
                    if not raw:
                        continue
                    payload = bytes(raw)
                    ext = "otf" if payload[:4] in (b"OTTO", b"true") else "ttf"
                    sub = "fonts"
                    width = height = None
                else:
                    # Placeholder textures (used by fonts) have no image at all.
                    if kind == "Texture2D" and (
                        getattr(data, "m_Width", 0) <= 0 or getattr(data, "m_Height", 0) <= 0
                    ):
                        continue
                    img = getattr(data, "image", None)
                    if img is None:
                        continue
                    payload = image_to_png(img)
                    ext, sub = "png", "sprites" if kind == "Sprite" else "textures"
                    width, height = img.size

                digest = sha256(payload)
                target = by_hash.get(digest)
                if target is None:
                    folder = OUT / group / sub
                    folder.mkdir(parents=True, exist_ok=True)
                    target = folder / f"{safe_name(name, kind)}_{ident[:12]}.{ext}"
                    n = 1
                    while target.exists():
                        target = folder / f"{safe_name(name, kind)}_{ident[:12]}_{n}.{ext}"
                        n += 1
                    target.write_bytes(payload)
                    by_hash[digest] = target
                    stats[f"written:{sub}"] += 1

                stats[f"found:{sub}"] += 1
                manifest.append(
                    {
                        "name": name,
                        "type": kind,
                        "source": str(path.relative_to(ROOT)).replace("\\", "/"),
                        "group": group,
                        "path_id": ident,
                        "width": width,
                        "height": height,
                        "file": str(target.relative_to(ROOT)).replace("\\", "/") if target else "",
                        "sha256": digest,
                        "bytes": len(payload),
                    }
                )
            except Exception as exc:
                errors.append(
                    {
                        "source": str(path.relative_to(ROOT)).replace("\\", "/"),
                        "type": kind,
                        "path_id": str(obj.path_id),
                        "error": repr(exc),
                    }
                )

    # Plain Android resources (launcher icons, drawables, ad SDK images).
    # Kept in their own apk-res/ tree so they are easy to distinguish.
    res_dir = SRC.parent / "res"
    for p in sorted(res_dir.rglob("*")):
        if p.suffix.lower() not in (".png", ".jpg", ".jpeg", ".webp", ".gif", ".svg"):
            continue
        payload = p.read_bytes()
        digest = sha256(payload)
        target = by_hash.get(digest)
        if target is None:
            target = OUT / "apk-res" / p.relative_to(res_dir)
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(payload)
            by_hash[digest] = target
            stats["written:res"] += 1
        width = height = None
        if p.suffix.lower() != ".svg":
            try:
                from PIL import Image

                with Image.open(p) as im:
                    width, height = im.size
            except Exception:
                pass
        stats["found:res"] += 1
        manifest.append(
            {
                "name": p.stem,
                "type": "ResImage",
                "source": str(p.relative_to(ROOT)).replace("\\", "/"),
                "group": "apk-res",
                "path_id": "",
                "width": width,
                "height": height,
                "file": str(target.relative_to(ROOT)).replace("\\", "/"),
                "sha256": digest,
                "bytes": len(payload),
            }
        )

    manifest.sort(key=lambda e: (e["group"], e["type"], e["name"].lower()))
    (OUT / "manifest.json").write_text(
        json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8"
    )
    with (OUT / "manifest.csv").open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=list(manifest[0]) if manifest else ["name"])
        writer.writeheader()
        writer.writerows(manifest)
    (OUT / "errors.json").write_text(
        json.dumps(errors, indent=2, ensure_ascii=False), encoding="utf-8"
    )

    print("Files scanned:", stats["files:main"] and sum(v for k, v in stats.items() if k.startswith("files:")))
    for key, value in sorted(stats.items()):
        print(f"  {key}: {value}")
    print("Errors:", len(errors))
    print("Output:", OUT)


if __name__ == "__main__":
    main()
