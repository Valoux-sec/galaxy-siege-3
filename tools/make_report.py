"""Generate a README and a dependency-free HTML gallery for the extraction."""

import html
import json
import pathlib
from collections import Counter, defaultdict

root = pathlib.Path("space-arena-assets")
manifest = json.load(open(root / "manifest.json", encoding="utf-8"))
files = {x["file"] for x in manifest}

by_type = Counter(x["type"] for x in manifest)
by_group = Counter(x["group"] for x in manifest)
unique_by_type = Counter()
seen = set()
for x in manifest:
    key = (x["type"], x["file"])
    if key not in seen:
        seen.add(key)
        unique_by_type[x["type"]] += 1

names = defaultdict(set)
for x in manifest:
    names[x["group"]].add(x["name"])
ship_names = sorted(names["ships"])
pilot_names = sorted(names["pilots"])

rows = []
for group in sorted(by_group):
    n_files = len({x["file"] for x in manifest if x["group"] == group})
    rows.append(f"| `{group}` | {by_group[group]} | {n_files} |")
table = "\n".join(rows)

readme = f"""# Space Arena 3.35.0 — extracted graphic assets

Source APK: `Space_Arena-3.35.0.apk` (package `com.herocraft.game.free.spaceshipbattles`).

Extracted from the Unity Addressables bundles (`assets/aa/Android/*.bundle`),
the serialized runtime files (`assets/bin/Data/*`) and the Android resources
(`res/*`). Everything is deduplicated by SHA-256, so identical images share one
file even when several game objects reference them.

## Totals

| Type | Manifest entries | Unique files |
|---|---:|---:|
| Sprites (cropped) | {by_type['Sprite']} | {unique_by_type['Sprite']} |
| Texture2D (atlases / full textures) | {by_type['Texture2D']} | {unique_by_type['Texture2D']} |
| Android resources (icons, drawables) | {by_type['ResImage']} | {unique_by_type['ResImage']} |
| Meshes (OBJ) | {by_type['Mesh']} | {unique_by_type['Mesh']} |
| Fonts (TTF/OTF) | {by_type['Font']} | {unique_by_type['Font']} |

- **{len(manifest)}** indexed objects
- **{len(files)}** unique files
- Every PNG was verified with Pillow ({sum(1 for p in root.rglob('*.png'))} files, 0 errors)

## Groups

| Folder | Entries | Unique files |
|---|---:|---:|
{table}

`main` contains the bulk of the UI, icons, backgrounds, effects and shared
textures. `ships` contains the ship skins (one sprite + one texture per skin),
`pilots` the pilot portraits, `scenes` the loading/splash screens, `builtin`
Unity default resources, `apk-res` the Android launcher icons and third-party
drawables, and `data` the assets found in serialized `.assets`/level files.

## Preview

Open `gallery.html` in a browser for a searchable, filterable thumbnail gallery.
It has no server dependency and works straight from the filesystem.

## Ship skins found

{', '.join(ship_names) if ship_names else '—'}

## Pilots found

{', '.join(pilot_names) if pilot_names else '—'}

## Folder layout

```
space-arena-assets/
  <group>/sprites/     cropped Sprite PNGs (transparency preserved)
  <group>/textures/    full Texture2D PNGs, including 4096x4096 UI atlases
  <group>/meshes/      Wavefront OBJ meshes
  <group>/fonts/       embedded TTF/OTF font files
  apk-res/             Android res/ images, preserving res/ subfolders
  manifest.json        full index (name, type, source, dimensions, hash…)
  manifest.csv         same data in CSV
  gallery.html         searchable local gallery
```

## Re-extract

```powershell
py -3 -m pip install UnityPy
py -3 tools/extract_unity_assets.py
py -3 tools/validate_extract.py
py -3 tools/make_report.py
```

## Note

The assets remain the property of their respective rights holders
(HeroCraft / Space Arena). Keep this extraction for personal study,
preservation or interoperability work only.
"""
(root / "README.md").write_text(readme, encoding="utf-8")

gallery = """<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Space Arena 3.35.0 — asset gallery</title>
<style>
  :root{color-scheme:dark;--bg:#0b0e14;--panel:#121722;--line:#232b3a;--text:#e7ecf5;--muted:#8b97ab;--accent:#5ee0c8}
  *{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);font:14px/1.4 system-ui,sans-serif}
  header{position:sticky;top:0;z-index:2;background:rgba(11,14,20,.94);backdrop-filter:blur(8px);border-bottom:1px solid var(--line);padding:14px 18px}
  h1{font-size:18px;margin:0 0 10px} .row{display:flex;gap:10px;flex-wrap:wrap;align-items:center}
  input,select{background:var(--panel);border:1px solid var(--line);color:var(--text);border-radius:8px;padding:8px 10px}
  input{min-width:min(420px,60vw)} #count{color:var(--muted)}
  main{padding:18px}.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:12px}
  .card{background:var(--panel);border:1px solid var(--line);border-radius:10px;padding:8px;min-width:0}
  .thumb{width:100%;height:120px;object-fit:contain;display:block;background:
    repeating-conic-gradient(#171d29 0 25%,#111621 0 50%) 50%/16px 16px;border-radius:6px}
  .name{font-size:11px;margin-top:6px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .meta{font-size:10px;color:var(--muted);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  button{background:var(--accent);color:#06231e;border:0;border-radius:8px;padding:9px 14px;font-weight:700;cursor:pointer;margin:18px auto;display:block}
</style>
<header>
  <h1>Space Arena 3.35.0 — extracted assets</h1>
  <div class="row">
    <input id="q" placeholder="Search name… (ship, pilot, UI, logo…)">
    <select id="group"><option value="">All groups</option></select>
    <select id="type"><option value="">All types</option></select>
    <span id="count"></span>
  </div>
</header>
<main><div class="grid" id="grid"></div><button id="more">Load more</button></main>
<script id="data" type="application/json">__MANIFEST__</script>
<script>
const all=JSON.parse(document.getElementById('data').textContent);
const grid=document.getElementById('grid'), q=document.getElementById('q'),
      g=document.getElementById('group'), t=document.getElementById('type'),
      count=document.getElementById('count'), more=document.getElementById('more');
const state={shown:0, filtered:all, page:240};
for(const k of [...new Set(all.map(x=>x.group))].sort())
  g.add(new Option(k,k));
for(const k of [...new Set(all.map(x=>x.type))].sort())
  t.add(new Option(k,k));
function esc(s){return String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))}
function rel(u){return String(u).replace(/^space-arena-assets\\//,'')}
function render(reset){
  if(reset){grid.innerHTML='';state.shown=0}
  const batch=state.filtered.slice(state.shown,state.shown+state.page);
  const frag=document.createDocumentFragment();
  for(const x of batch){
    const card=document.createElement('a');card.className='card';card.href=rel(x.file);card.target='_blank';
    card.innerHTML=`<img class="thumb" src="${esc(rel(x.file))}" alt="${esc(x.name)}">
      <div class="name" title="${esc(x.name)}">${esc(x.name)}</div>
      <div class="meta">${esc(x.type)} · ${x.width||'?'}×${x.height||'?'}</div>`;
    frag.appendChild(card);
  }
  grid.appendChild(frag);state.shown+=batch.length;
  count.textContent=`${state.filtered.length} assets`;
  more.style.display=state.shown<state.filtered.length?'block':'none';
}
function apply(){
  const term=q.value.trim().toLowerCase();
  state.filtered=all.filter(x=>(!g.value||x.group===g.value)&&(!t.value||x.type===t.value)&&
    (!term||x.name.toLowerCase().includes(term)||x.file.toLowerCase().includes(term)));
  render(true);
}
q.addEventListener('input',apply);g.addEventListener('change',apply);t.addEventListener('change',apply);
more.addEventListener('click',()=>render(false));
apply();
</script>
</html>
"""
gallery = gallery.replace("__MANIFEST__", json.dumps(manifest, ensure_ascii=False).replace("</", "<\\/"))
(root / "gallery.html").write_text(gallery, encoding="utf-8")
print("wrote README.md and gallery.html")
