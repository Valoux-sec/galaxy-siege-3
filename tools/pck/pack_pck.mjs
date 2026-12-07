/* Emballage d'un PCK Godot (format v3/v4, celui des exports 4.5+).

   Godot ne propose pas d'outil en ligne de commande pour fabriquer un .pck :
   seul l'editeur sait exporter. Ce script reproduit exactement la structure
   ecrite par EditorExportPlatform::save_pack(), ce qui permet de reconstruire
   un paquet jouable depuis un dossier de fichiers.

   Usage :
     node tools/pck/pack_pck.mjs <dossier_source> <pck_sortie>

   Structure produite (tout en little-endian) :
     entete  : "GDPC", version, version moteur, flags, file_base, dir_offset,
              puis 64 octets reserves, enfin bourrage jusqu'a un multiple de 16
     fichiers: bourres a 16 octets (PCK_PADDING)
     table   : uint32 nb_fichiers puis, par fichier, [uint32 longueur_paddée]
              [chemin] [uint64 offset relatif a file_base] [uint64 taille]
              [16 octets md5] [uint32 flags]
     trailer : bourrage a 8 octets, uint64 taille du pck, "GDPC"
*/
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';

const MAGIC = 'GDPC';
const VERSION = 4;
const ENGINE = [4, 7, 2];
const FLAGS = 2; // PACK_REL_FILEBASE (obligatoire en v3/v4)
const PCK_PADDING = 16;
const HEADER_SIZE = 104; // 24 + 8 + 8 + 64 reserves

const pad = (n, alignment) => (n % alignment ? alignment - (n % alignment) : 0);
const md5 = (buf) => crypto.createHash('md5').update(buf).digest();

function walk(dir) {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) out.push(...walk(full));
    else out.push(full);
  }
  return out;
}

/** Emballe `srcDir` dans `outPath` et retourne le nombre de fichiers. */
export function packPck(srcDir, outPath) {
  const files = walk(srcDir).sort();
  if (!files.length) throw new Error('aucun fichier dans ' + srcDir);

  let rel = HEADER_SIZE;
  const headerPad = pad(rel, PCK_PADDING);
  rel += headerPad;
  const fileBase = rel;

  const entries = [];
  for (const file of files) {
    const data = fs.readFileSync(file);
    entries.push({
      path: path.relative(srcDir, file).split(path.sep).join('/'),
      rel,
      size: data.length,
      data,
    });
    rel += data.length + pad(data.length, PCK_PADDING);
  }

  let tableSize = 4;
  for (const e of entries) {
    const n = Buffer.byteLength(e.path, 'utf8');
    tableSize += 4 + n + pad(n, 4) + 8 + 8 + 16 + 4;
  }
  const dirOffset = rel + pad(rel, PCK_PADDING);

  const out = Buffer.alloc(dirOffset + tableSize + 12 + 8, 0);
  let p = 0;
  out.write(MAGIC, p, 'ascii'); p += 4;
  out.writeUInt32LE(VERSION, p); p += 4;
  out.writeUInt32LE(ENGINE[0], p); p += 4;
  out.writeUInt32LE(ENGINE[1], p); p += 4;
  out.writeUInt32LE(ENGINE[2], p); p += 4;
  out.writeUInt32LE(FLAGS, p); p += 4;
  p += 8; // file_base, corrige plus bas
  p += 8; // dir_offset, corrige plus bas
  p += 64; // reserves
  if (p !== HEADER_SIZE) throw new Error('entete inattendue : ' + p);
  p += headerPad;

  for (const e of entries) {
    if (p !== e.rel) throw new Error('fichier desaligne : ' + e.path);
    e.data.copy(out, p);
    p += e.size + pad(e.size, PCK_PADDING);
  }
  if (p !== dirOffset) throw new Error('debut de table inattendu : ' + p);

  out.writeUInt32LE(entries.length, p); p += 4;
  for (const e of entries) {
    const utf8 = Buffer.from(e.path, 'utf8');
    const padded = utf8.length + pad(utf8.length, 4);
    out.writeUInt32LE(padded, p); p += 4;
    utf8.copy(out, p); p += padded;
    // Godot stocke l'offset relatif a file_base.
    out.writeBigUInt64LE(BigInt(e.rel - fileBase), p); p += 8;
    out.writeBigUInt64LE(BigInt(e.size), p); p += 8;
    md5(e.data).copy(out, p); p += 16;
    out.writeUInt32LE(0, p); p += 4;
  }

  out.writeBigUInt64LE(BigInt(fileBase), 24);
  out.writeBigUInt64LE(BigInt(dirOffset), 32);

  const dirEnd = p;
  const tailPad = pad(dirEnd + 12, 8);
  const pckSize = dirEnd + tailPad;
  out.writeBigUInt64LE(BigInt(pckSize), p + tailPad); p += tailPad + 8;
  out.write(MAGIC, p, 'ascii'); p += 4;

  fs.writeFileSync(outPath, out.subarray(0, p));
  return { files: entries.length, size: p, fileBase, dirOffset };
}

// CLI : node tools/pck/pack_pck.mjs <src> <out>
if (process.argv[1] && process.argv[1].endsWith('pack_pck.mjs') && process.argv[2]) {
  const info = packPck(process.argv[2], process.argv[3]);
  console.log(`pck ecrit : ${process.argv[3]} (${info.size} octets, ${info.files} fichiers)`);
}