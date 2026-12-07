/* Extrait la géométrie des overlays d'écran vers Data/ui/*.json et réécrit les
   constantes GDScript pour lire ces fichiers.

   Usage :
     node tools/ui/extract_geometry.mjs [--check]

   --check : vérifie seulement que Data/ui/*.json est à jour par rapport aux
   sources (code de retour 1 si non), sans rien modifier. À brancher en CI.

   Pour chaque écran :
     const MUSIC_RECT := Rect2(428, 188, 64, 64)
   devient :
     static var MUSIC_RECT := UIGeometry.rect("settings", "MUSIC_RECT")
   et la valeur passe dans Data/ui/settings.json. Les usages existants
   (y compris depuis les fichiers de test) sont inchangés.
*/
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const REPO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const CHECK = process.argv.includes('--check');

/** Fichier source -> nom d'écran (clé de Data/ui/<nom>.json). */
const SCREENS = {
	'scripts/hangar/hangar_overlay.gd': 'hangar',
	'scripts/game/game_ui.gd': 'gameHud',
	'scripts/settings/settings_overlay.gd': 'settings',
	'scripts/shop/shop_overlay.gd': 'shop',
	'scripts/craft/craft_overlay.gd': 'craft',
	'scripts/menu/main_menu_overlay.gd': 'mainMenu',
	'scripts/progression/map_overlay.gd': 'mapScene',
	'scripts/menu/trophy_overlay.gd': 'trophyRoom',
	'scripts/menu/details_overlay.gd': 'details',
	'scripts/menu/records_overlay.gd': 'recordsRoom',
	'scripts/menu/winroom_overlay.gd': 'winroom',
};

const DECL = /^(\s*)(const)\s+([A-Z_0-9]+)\s*:?=\s*(Rect2|Vector2)\(([^()]*)\)\s*$/;
const PRELOAD = 'const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")\n\n';

const numbers = (args) => {
	const parts = args.split(',').map((s) => Number(s.trim()));
	if (parts.some((n) => !Number.isFinite(n))) return null;
	return parts;
};

const screens = {};
const rewrittenFiles = [];

for (const [rel, screenName] of Object.entries(SCREENS)) {
	const file = path.join(REPO, rel);
	const raw = fs.readFileSync(file, 'utf8');
	const eol = raw.includes('\r\n') ? '\r\n' : '\n';
	const lines = raw.split(/\r?\n/);
	let entry = screens[screenName] || { screen: screenName, rects: {}, vectors: {}, sizes: {} };
	screens[screenName] = entry;
	let touched = false;
	let hasPreload = /const UIGeometry := preload\("res:\/\/scripts\/ui\/ui_geometry\.gd"\)/.test(raw);

	for (let i = 0; i < lines.length; i++) {
		const m = lines[i].match(DECL);
		if (!m) continue;
		const [, indent, kind, name, ctor, args] = m;
		const values = numbers(args);
		if (!values) throw new Error(`${rel}:${i + 1} definition non litterale (${name})`);
		if (ctor === 'Rect2') {
			if (values.length !== 4) throw new Error(`${rel}:${i + 1} Rect2 attend 4 valeurs`);
			entry.rects[name] = values;
			lines[i] = `${indent}static var ${name} := UIGeometry.rect("${screenName}", "${name}")`;
		} else {
			if (values.length !== 2) throw new Error(`${rel}:${i + 1} Vector2 attend 2 valeurs`);
			// Les tailles (largeur/hauteur) sont distinguees des positions par
			// l'appel : _rect.size est courant, un Vector2 de 2 valeurs reste
			// une position tant qu'elle n'est pas declaree sinon.
			entry.vectors[name] = values;
			lines[i] = `${indent}static var ${name} := UIGeometry.vector("${screenName}", "${name}")`;
		}
		touched = true;
	}

	if (touched) {
		// insérer le preload APRÈS extends (et class_name) : en GDScript,
		// `extends` doit précéder toute déclaration.
		if (!hasPreload) {
			const at = lines.findIndex((l) => /^extends\b/.test(l));
			if (at === -1) throw new Error(`${rel}: pas de ligne extends trouvée`);
			lines.splice(at + 1, 0, '', PRELOAD.trimEnd());
			hasPreload = true;
		}
		const out = lines.join(eol);
		if (out !== raw) {
			rewrittenFiles.push(rel);
			if (!CHECK) fs.writeFileSync(file, out);
		}
	}
}

// --- JSON
fs.mkdirSync(path.join(REPO, 'Data/ui'), { recursive: true });
const report = [];
for (const [name, entry] of Object.entries(screens)) {
	const jsonPath = path.join(REPO, 'Data/ui', `${name}.json`);
	const body = `${JSON.stringify(entry, null, '\t')}\n`;
	const existing = fs.existsSync(jsonPath) ? fs.readFileSync(jsonPath, 'utf8') : null;
	report.push(`${name}: ${Object.keys(entry.rects).length} rects, ${Object.keys(entry.vectors).length} vectors`);
	if (CHECK) {
		if (body !== existing) {
			console.log(`${name}.json OBSOLETE (rsync requis)`);
			process.exitCode = 1;
		}
		continue;
	}
	fs.writeFileSync(jsonPath, body);
}
for (const line of report) console.log(line);
console.log(`fichiers GDScript réécrits : ${rewrittenFiles.length}`);
for (const f of rewrittenFiles) console.log('  ' + f);
if (CHECK && process.exitCode !== 1) console.log('Data/ui/*.json à jour');