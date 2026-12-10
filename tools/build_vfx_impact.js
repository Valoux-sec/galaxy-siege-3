/* Construit assets/sprites/vfx/effect_impact.png depuis les frames 60fps de
   VFX Free Pack/Effect_Impact, au même format que small_hit.png / big_hit.png :
   grille de 7 colonnes, cellule réduite au rapport 262/516 (~0.5078) des
   feuilles existantes, marge nulle, dernier rang partiel.

   Effect_Impact est le troisième palier d'impact (le plus lourd) ; les deux
   autres étaient déjà convertis, lui ne l'était pas. */
const fs = require('fs');
const zlib = require('zlib');
const path = require('path');

const REPO = path.resolve(__dirname, '..');
const SRC = path.join(REPO, 'VFX Free Pack/Effect_Impact/60fps/Spritesheets/Effect_Impact_1_305x383.png');
const OUT = path.join(REPO, 'assets/sprites/vfx/effect_impact.png');
const COLUMNS = 7;
const SCALE = 262 / 516; // rapport des deux feuilles déjà converties
const SRC_CELL = [305, 383];

function decodePNG(file) {
  const buf = fs.readFileSync(file);
  let o = 8, ihdr = null;
  const idat = [];
  while (o < buf.length) {
    const len = buf.readUInt32BE(o); o += 4;
    const type = buf.toString('ascii', o, o + 4); o += 4;
    const data = buf.subarray(o, o + len); o += len + 4;
    if (type === 'IHDR') ihdr = { w: data.readUInt32BE(0), h: data.readUInt32BE(4), color: data[9] };
    else if (type === 'IDAT') idat.push(data);
  }
  const raw = zlib.inflateSync(Buffer.concat(idat));
  const { w, h, color } = ihdr;
  const ch = color === 6 ? 4 : color === 4 ? 2 : color === 2 ? 3 : 1;
  const stride = w * ch;
  const px = Buffer.alloc(stride * h);
  let prev = Buffer.alloc(stride);
  for (let y = 0; y < h; y++) {
    const base = y * (stride + 1);
    const ft = raw[base];
    const cur = Buffer.from(raw.subarray(base + 1, base + 1 + stride));
    for (let i = 0; i < stride; i++) {
      const a = i >= ch ? cur[i - ch] : 0, b = prev[i], c = i >= ch ? prev[i - ch] : 0;
      if (ft === 1) cur[i] = (cur[i] + a) & 255;
      else if (ft === 2) cur[i] = (cur[i] + b) & 255;
      else if (ft === 3) cur[i] = (cur[i] + ((a + b) >> 1)) & 255;
      else if (ft === 4) {
        const pa = Math.abs(b - c), pb = Math.abs(a - c), pc = Math.abs(a + b - 2 * c);
        cur[i] = (cur[i] + (pa <= pb && pa <= pc ? a : pb <= pc ? b : c)) & 255;
      }
    }
    cur.copy(px, y * stride);
    prev = cur;
  }
  return { w, h, ch, px };
}

function encodePNG(file, w, h, ch, px) {
  const lines = [];
  for (let y = 0; y < h; y++) {
    const row = Buffer.alloc(1 + w * ch);
    px.copy(row, 1, y * w * ch, (y + 1) * w * ch);
    lines.push(row);
  }
  const imageData = Buffer.concat(lines);
  const maxBlock = 65535, blocks = [];
  for (let i = 0; i < imageData.length; i += maxBlock) {
    const chunk = imageData.subarray(i, i + maxBlock);
    const head = Buffer.alloc(5);
    head[0] = (i + maxBlock >= imageData.length) ? 1 : 0;
    head.writeUInt16LE(chunk.length, 1);
    head.writeUInt16LE(~chunk.length & 0xffff, 3);
    blocks.push(head, chunk);
  }
  let a = 1, s = 0;
  for (const b of imageData) { a = (a + b) % 65521; s = (s + a) % 65521; }
  const zbody = Buffer.concat([Buffer.from([0x78, 0x01]), ...blocks, Buffer.alloc(4)]);
  zbody.writeUInt32BE(((s << 16) | a) >>> 0, zbody.length - 4);
  const crcTable = [];
  for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; crcTable[n] = c >>> 0; }
  const crc32 = (b) => { let c = 0xffffffff; for (const x of b) c = crcTable[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
  const chunkOf = (t, d) => { const len = Buffer.alloc(4); len.writeUInt32BE(d.length, 0); const td = Buffer.concat([Buffer.from(t, 'ascii'), d]); const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(td), 0); return Buffer.concat([len, td, crc]); };
  const sg = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
  const ih = Buffer.alloc(13);
  ih.writeUInt32BE(w, 0); ih.writeUInt32BE(h, 4); ih[8] = 8; ih[9] = ch === 4 ? 6 : ch === 3 ? 2 : ch === 2 ? 4 : 0; ih[10] = 0; ih[11] = 0; ih[12] = 0;
  fs.writeFileSync(file, Buffer.concat([sg, chunkOf('IHDR', ih), chunkOf('IDAT', zbody), chunkOf('IEND', Buffer.alloc(0))]));
}

const src = decodePNG(SRC);
const cellW = Math.round(SRC_CELL[0] * SCALE);
const cellH = Math.round(SRC_CELL[1] * SCALE);
const FRAMES = 60;
const rows = Math.ceil(FRAMES / COLUMNS);
const outW = COLUMNS * cellW;
const outH = rows * cellH;
const ch = src.ch;
const out = Buffer.alloc(outW * outH * ch);

for (let f = 0; f < FRAMES; f++) {
  // Lecture dans la grille source 9 x 7.
  const sRow = Math.floor(f / 9), sCol = f % 9;
  // Écriture dans la grille cible 7 colonnes.
  const oCol = f % COLUMNS, oRow = Math.floor(f / COLUMNS);
  for (let y = 0; y < cellH; y++) {
    for (let x = 0; x < cellW; x++) {
      // Nearest neighbour.
      const sx = sCol * SRC_CELL[0] + Math.floor(x / SCALE);
      const sy = sRow * SRC_CELL[1] + Math.floor(y / SCALE);
      if (sx >= src.w || sy >= src.h) continue;
      const si = sy * src.w * ch + sx * ch;
      const oi = (oRow * cellH + y) * outW * ch + (oCol * cellW + x) * ch;
      for (let c = 0; c < ch; c++) out[oi + c] = src.px[si + c];
    }
  }
}
fs.mkdirSync(path.dirname(OUT), { recursive: true });
encodePNG(OUT, outW, outH, ch, out);
console.log('écrit :', OUT);
console.log('  cellule :', cellW + 'x' + cellH);
console.log('  grille  :', COLUMNS + ' x ' + rows, '(', FRAMES, 'frames )');
console.log('  taille  :', outW + 'x' + outH);