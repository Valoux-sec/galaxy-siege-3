/* Extraction du PCK embarque (ou autonome) d'un executable Godot exporte.

   Usage :
     node tools/pck/extract_pck.mjs <executable.pck> <dossier_sortie>

   Sert a inspecter ce que contient reellement un export (quels scripts, quelles
   versions compilees) ou a recuperer un etat de reference pour le repacker.
*/
import fs from 'node:fs';
import path from 'node:path';

const MAGIC = 'GDPC';

/** Lit la table des fichiers d'un PCK embarque dans `file`. */
export function readPckTable(buf) {
  const fileSize = buf.length;
  if (buf.toString('ascii', fileSize - 4) !== MAGIC) throw new Error('magic de trailer absent');
  const pckSize = Number(buf.readBigUInt64LE(fileSize - 12));
  const pckStart = fileSize - 12 - pckSize;
  if (buf.toString('ascii', pckStart, pckStart + 4) !== MAGIC) throw new Error('magic d entete absent');
  const version = buf.readUInt32LE(pckStart + 4);
  const fileBase = Number(buf.readBigUInt64LE(pckStart + 24)) + pckStart;
  const dirOffset = Number(buf.readBigUInt64LE(pckStart + 32)) + pckStart;
  if (version < 2 || version > 4) throw new Error('version de PCK non geree : ' + version);

  let p = dirOffset;
  const count = buf.readUInt32LE(p); p += 4;
  const entries = [];
  for (let i = 0; i < count; i++) {
    const nameLen = buf.readUInt32LE(p); p += 4; // inclut le bourrage
    const name = buf.toString('latin1', p, p + nameLen).replace(/\0+$/, '');
    p += nameLen;
    const ofs = Number(buf.readBigUInt64LE(p)) + fileBase; p += 8;
    const size = Number(buf.readBigUInt64LE(p)); p += 8;
    p += 16; // md5
    const flags = buf.readUInt32LE(p); p += 4;
    entries.push({ name, ofs, size, flags });
  }
  return { entries, pckStart, fileBase, dirOffset, tableEnd: p };
}

/** Extrait tous les fichiers vers `outDir`. Retourne le compte par extension. */
export function extractPck(buf, outDir) {
  const { entries } = readPckTable(buf);
  let skipped = 0;
  const byExt = {};
  for (const e of entries) {
    if (e.flags & 2) { skipped++; continue; } // PACK_FILE_REMOVAL
    if (e.flags & 1) throw new Error('fichier chiffre, non gere : ' + e.name);
    const target = path.join(outDir, e.name.split('/').join(path.sep));
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.writeFileSync(target, buf.subarray(e.ofs, e.ofs + e.size));
    const ext = e.name.includes('.') ? e.name.split('.').pop() : '(dir)';
    byExt[ext] = (byExt[ext] || 0) + 1;
  }
  return { total: entries.length, skipped, byExt };
}

// CLI
if (process.argv[1] && process.argv[1].endsWith('extract_pck.mjs') && process.argv[2]) {
  const buf = fs.readFileSync(process.argv[2]);
  const info = extractPck(buf, process.argv[3]);
  console.log(`extrait : ${info.total - info.skipped} fichiers (${info.skipped} supprimes)`);
  console.log('extensions :', JSON.stringify(info.byExt));
}