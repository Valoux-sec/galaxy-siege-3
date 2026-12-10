/* Construit un executable de test a partir d'un export Godot existant, mais en
   y chargeant les SOURCES .gd du depot au lieu des .gdc compiles.

   Pourquoi ce fichier existe
   --------------------------
   Les binaires Godot distribues (editor comme template d'export) sont compiles
   avec `disable_path_overrides`, donc impossible de leur dire `--path .` pour
   ouvrir le depot. Resultat : sans l'editeur, on ne peut ni compiler un script,
   ni lancer une verification. Comme l'editeur n'est pas toujours installable
   dans l'environnement de travail, on reconstruit ici le PCK embarque dans
   l'executable d'export avec les sources du depot. Le processus Godot compile
   alors les .gd au demarrage, exactement comme l'editeur le ferait.

   Usage :
     node tools/pck/build_runner.mjs [--exe <export.exe>] [--work <dossier>]
                                      [--out <executable>

   Par defaut : exe = GalaxySiege3.exe a la racine du depot,
                work = build/pck-work (ignore par git), out = build/gs3-run.exe

   Puis :
     .\build\gs3-run.exe --headless --quit-after 40
     .\build\gs3-run.exe -- --render-screens=build/renders --verify-screens-compare
     .\build\gs3-run.exe -- --verify-ship
*/
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { packPck } from './pack_pck.mjs';
import { extractPck } from './extract_pck.mjs';

const REPO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const argIndex = (name) => process.argv.indexOf(name);
const argOf = (name, fallback) => {
  const i = argIndex(name);
  return i > 0 && process.argv[i + 1] ? process.argv[i + 1] : fallback;
};

const exePath = path.resolve(argOf('--exe', 'GalaxySiege3.exe'));
const workDir = path.resolve(argOf('--work', 'build/pck-work'));
const outPath = path.resolve(argOf('--out', 'build/gs3-run.exe'));
const reuse = process.argv.includes('--reuse');

function rmrf(dir) { fs.rmSync(dir, { recursive: true, force: true }); }

// 1. ou se trouve le PCK dans l'executable (section PE nommee "pck")
function pckSectionOffset(pe) {
  const peOff = pe.readUInt32LE(0x3c);
  const secCount = pe.readUInt16LE(peOff + 6);
  const optSize = pe.readUInt16LE(peOff + 20);
  const table = peOff + 24 + optSize;
  for (let i = 0; i < secCount; i++) {
    const s = table + i * 40;
    const name = pe.toString('ascii', s, s + 8).replace(/\0.*$/, '');
    if (name === 'pck') return { offset: pe.readUInt32LE(s + 20), header: s };
  }
  throw new Error('section PE "pck" introuvable : cet executable n a pas de PCK embarque');
}

const pe = fs.readFileSync(exePath);
const { offset: pckOffset, header: pckHeader } = pckSectionOffset(pe);
console.log(`export : ${exePath}`);
console.log(`PCK embarque a l offset ${pckOffset} (${pe.length - pckOffset} octets)`);

// 2. extraire puis remplacer les scripts compiles par les sources du depot
if (!reuse) {
  console.log(`extraction du PCK vers ${workDir} ...`);
  rmrf(workDir);
  const info = extractPck(pe, workDir);
  console.log(`  ${info.total - info.skipped} fichiers extraits`);
}

let removed = 0;
(function strip(dir) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, e.name);
    if (e.isDirectory()) { strip(full); continue; }
    if (e.name.endsWith('.gd.remap') || e.name.endsWith('.gdc')) {
      fs.rmSync(full); removed++;
    }
  }
})(workDir);
console.log(`scripts compiles (.gdc) et remaps retires : ${removed}`);

const copyTree = (src, dest, predicate, label) => {
  fs.mkdirSync(dest, { recursive: true });
  let n = 0;
  for (const f of fs.readdirSync(src)) {
    const from = path.join(src, f);
    if (!fs.statSync(from).isFile() || !predicate(f)) continue;
    fs.copyFileSync(from, path.join(dest, f));
    n++;
  }
  console.log(`${label} : ${n} fichiers`);
  return n;
};
// Données du dépôt (Data/ recursif : JSON de jeu mais aussi Data/ui/*.json)
fs.rmSync(path.join(workDir, 'Data'), { recursive: true, force: true });
fs.cpSync(path.join(REPO, 'Data'), path.join(workDir, 'Data'), { recursive: true });

// project.godot aussi : les autoloads y sont déclarés, et un autoload ajouté
// après l'export n'existe pas dans le PCK d'origine.
fs.copyFileSync(path.join(REPO, 'project.godot'), path.join(workDir, 'project.godot'));
const dataCount = (function countJson(dir) {
  let n = 0;
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const f = path.join(dir, e.name);
    if (e.isDirectory()) n += countJson(f);
    else if (e.name.endsWith('.json')) n++;
  }
  return n;
})(path.join(workDir, 'Data'));
console.log(`donnees Data/ copiees : ${dataCount} fichiers JSON`);

// Les scripts sont copies en profondeur en conservant l'arborescence.
let scripts = 0;
(function copyScripts(dir) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const from = path.join(dir, e.name);
    if (e.isDirectory()) { copyScripts(from); continue; }
    if (!e.name.endsWith('.gd')) continue;
    const rel = path.relative(path.join(REPO, 'scripts'), from);
    const to = path.join(workDir, 'scripts', rel);
    fs.mkdirSync(path.dirname(to), { recursive: true });
    fs.copyFileSync(from, to);
    scripts++;
  }
})(path.join(REPO, 'scripts'));
console.log(`sources .gd copiees : ${scripts}`);

// Assets ajoutés après l'export : le PCK ne les contient pas, donc
// `App.load_texture()` échoue et les nouveaux PNG restent invisibles (fond de
// niveau noir, boucliers sans art, aimants absents). On recopie du dépôt ceux
// qui manquent, sans jamais écraser un fichier déjà présent : les ressources
// que le PCK conserve gardent leur forme importée. Seuls les fichiers absents
// sont ajoutés, donc aucun uid existant n'est déplacé.
let added_assets = 0;
const assetRoot = path.join(REPO, 'assets');
const assetDest = path.join(workDir, 'assets');
fs.mkdirSync(assetDest, { recursive: true });
(function copyMissing(dir) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const from = path.join(dir, e.name);
    const rel = path.relative(assetRoot, from);
    const to = path.join(assetDest, rel);
    if (e.isDirectory()) { copyMissing(from); continue; }
    if (fs.existsSync(to)) continue;
    fs.mkdirSync(path.dirname(to), { recursive: true });
    fs.copyFileSync(from, to);
    added_assets++;
  }
})(assetRoot);
console.log(`assets absents du PCK et ajoutes : ${added_assets}`);

// PAS de copie des scènes : elles sont déjà dans le PCK, et les `.tscn` du
// dépôt référencent les uid des ressources importées sous la forme que le PCK
// conserve. Les remplacer sans remplacer les ressources décale ces uid et le
// décor ne se charge plus (écrans entièrement rouges au golden test).

// 3. repacker et recoller
const pckPath = path.join(path.dirname(outPath), 'run.pck');
fs.mkdirSync(path.dirname(pckPath), { recursive: true });
const info = packPck(workDir, pckPath);
console.log(`PCK reconstruit : ${info.files} fichiers, ${info.size} octets`);

const pck = fs.readFileSync(pckPath);
const out = Buffer.concat([pe.subarray(0, pckOffset), pck]);
// La taille de la section PE doit couvrir le nouveau PCK, sinon le moteur
// borne sa lecture a l'ancienne taille et ne trouve pas la table des fichiers.
out.writeUInt32LE(pck.length, pckHeader + 16);
fs.writeFileSync(outPath, out);
console.log(`executable de test : ${outPath} (${out.length} octets)`);
console.log('');
console.log('Exemples :');
console.log(`  ${outPath} --headless --quit-after 40`);
console.log(`  ${outPath} -- --render-screens=<dossier> --verify-screens-compare`);
console.log(`  ${outPath} -- --verify-ship`);