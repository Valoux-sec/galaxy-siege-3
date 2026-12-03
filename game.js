'use strict';

/* =====================================================================
   GALAXY SIEGE 3 — remake HTML5
   Chiffres et sprites issus de l'APK (assets/Executorandroid.swf, Adobe AIR).
   Grille de vaisseau 9 x 5, cellules de 50 px, modules connectés aux cabines.
   ===================================================================== */

const CELL = 50;
const COLS = 9;
const ROWS = 5;
const OCX = 4;          // colonne du centre du vaisseau
const OCY = 2;          // ligne du centre du vaisseau
const MAX_LEVEL = 3;

/* ---------- Table des modules (valeurs niveau 1 de Player.initModilesTable) ---------- */
const TYPES = {
  0: {
    key: 'cabin', name: 'Cabine', sprite: 'cabin', sprScale: 1.2, tint: '#6ff2ff',
    price: 45, hp: 25, controll: 1,
    desc: "Cœur du vaisseau. Si plus aucune cabine n'est intacte, la mission est perdue."
  },
  1: {
    key: 'cabin1', name: 'Cabine tactique', sprite: 'cabin', sprScale: 1.2, tint: '#ffc46b',
    price: 5, hp: 7, controll: 1, firerate: 1,
    desc: 'Cabine blindée : +1 cadence, soit −25 % de délai de tir par module.'
  },
  2: {
    key: 'cabin2', name: 'Cabine bouclier', sprite: 'cabin', sprScale: 1.2, tint: '#8ab4ff',
    price: 5, hp: 8, controll: 1, shieldImprove: 1,
    desc: 'Cabine renforcée : −25 % de dégâts subis par module.'
  },
  3: {
    key: 'cabin3', name: 'Cabine moteur', sprite: 'cabin', sprScale: 1.2, tint: '#ff7fd0',
    price: 5, hp: 6, controll: 1, speed: 1.3,
    desc: 'Cabine de poussée : vitesse du vaisseau ×1,3 par module.'
  },
  5: {
    key: 'fuel', name: 'Réservoir', sprite: 'fuel', sprScale: 1.5, tint: '#ffb347',
    price: 3, hp: 4, fuel: 5,
    desc: '+5 de carburant. À sec, le vaisseau ne peut plus pousser.'
  },
  10: {
    key: 'rifle', name: 'Mitrailleuse', sprite: 'rifle', sprScale: 1.6, tint: '#9fe8ff',
    price: 3, hp: 12,
    gun: { damage: 1, delay: 90, range: 135, bullets: 2, spread: 0.07, speed: 7 },
    desc: '2 balles, 1 dégât, portée 135, un tir toutes les 90 images.'
  },
  15: {
    key: 'laser', name: 'Laser', sprite: 'laser', sprScale: 1.7, tint: '#6ff2ff',
    price: 5, hp: 5,
    gun: { damage: 1, delay: 90, range: 210, bullets: 1, spread: 0, speed: 9 },
    desc: '1 rayon, 1 dégât, portée 210, un tir toutes les 90 images.'
  },
  30: {
    key: 'rocket', name: 'Lance-roquettes', sprite: 'rocket', sprScale: 1.6, tint: '#ffc46b',
    price: 7, hp: 5,
    gun: { damage: 6, delay: 250, range: 150, bullets: 1, spread: 0, speed: 4.5, splash: 42 },
    desc: 'Roquette explosive : 6 dégâts + zone de 42 px, rechargement 250 images.'
  },
  35: {
    key: 'aliengun', name: 'Canon alien', sprite: 'aliengun', sprScale: 1.7, tint: '#b07dff',
    price: 14, hp: 10,
    gun: { damage: 2, delay: 90, range: 180, bullets: 2, spread: 0.09, speed: 8 },
    desc: 'Technologie volée : 2 projectiles, 2 dégâts, portée 180.'
  },
  36: {
    key: 'plasma', name: 'Plasma', sprite: 'plasma', sprScale: 1.6, tint: '#ff5d8f',
    price: 14, hp: 20,
    gun: { damage: 10, delay: 70, range: 220, bullets: 2, spread: 0.08, speed: 6 },
    desc: '2 boules de plasma, 10 dégâts, portée 220, tir toutes les 70 images.'
  },
  20: {
    key: 'shield', name: 'Générateur de bouclier', sprite: 'shield', sprScale: 1.5, tint: '#8ab4ff',
    price: 5, hp: 25, shieldHp: 25, shieldRange: 40,
    desc: '25 PV de bouclier régénérés à 5 PV/s, rayon 40.'
  },
  40: {
    key: 'shield2', name: 'Bouclier lourd', sprite: 'shield2', sprScale: 1.5, tint: '#4fd8ff',
    price: 90, hp: 600, shieldHp: 600, shieldRange: 80,
    desc: '600 PV de bouclier régénérés à 5 PV/s, rayon 80.'
  },
  25: {
    key: 'grabber', name: 'Grappin', sprite: 'magnet', sprScale: 1.5, tint: '#2ee9c6',
    price: 8, hp: 5, capacity: 6, grabRange: 90,
    desc: 'Aspire les cristaux dans un rayon de 90 px (capacité 6).'
  }
};

const BUILD_ORDER = [0, 1, 2, 3, 5, 10, 15, 20, 25, 30, 35, 36, 40];

/* ---------- Envahisseurs (tailles 1 / 4 / 16 cellules de l'original) ---------- */
const ENEMY_TYPES = {
  s: { sprite: 'enemy_s', r: 14, hp: 6, speed: 1.3, accel: 0.05, damage: 1.5, power: 1, reward: 1, shooter: false },
  m: { sprite: 'enemy_m', r: 20, hp: 20, speed: 1.0, accel: 0.045, damage: 3, power: 4, reward: 3, shooter: true },
  b: { sprite: 'enemy_b', r: 30, hp: 60, speed: 0.7, accel: 0.035, damage: 6, power: 10, reward: 7, shooter: true }
};

/* ---------- Utilitaires ---------- */
const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
const rnd = (a, b) => a + Math.random() * (b - a);
const dist = (ax, ay, bx, by) => Math.hypot(ax - bx, ay - by);
const levelMul = (lv) => Math.pow(1.2, 2 * (lv - 1));
const priceOf = (type, level) => Math.round(TYPES[type].price * Math.pow(1.3, level - 1));
const upgradeCost = (type, level) => Math.round(TYPES[type].price * Math.pow(1.3, level - 1) * 0.9 * 2);

/* ---------- Sauvegarde ---------- */
const SAVE_KEY = 'gs3-remake-v1';

function newSave() {
  return {
    gems: 120,
    sector: 1,
    upgrades: {},
    modules: [
      { cx: 4, cy: 2, type: 0, level: 1 },
      { cx: 3, cy: 2, type: 5, level: 1 },
      { cx: 4, cy: 1, type: 10, level: 1 }
    ]
  };
}

let save = loadSave();

function loadSave() {
  try {
    const raw = localStorage.getItem(SAVE_KEY);
    if (!raw) return newSave();
    const s = JSON.parse(raw);
    if (!s || !Array.isArray(s.modules) || !s.modules.length) return newSave();
    s.gems = Math.max(0, Math.floor(s.gems || 0));
    s.sector = Math.max(1, Math.floor(s.sector || 1));
    s.upgrades = s.upgrades || {};
    s.modules = s.modules.filter((m) => TYPES[m.type] && m.cx >= 0 && m.cx < COLS && m.cy >= 0 && m.cy < ROWS);
    if (!s.modules.some((m) => m.type <= 3)) return newSave();
    return s;
  } catch (e) {
    return newSave();
  }
}

function persist() {
  try {
    localStorage.setItem(SAVE_KEY, JSON.stringify(save));
  } catch (e) {
    /* stockage indisponible : la partie reste en mémoire */
  }
}

/* ---------- Modules ---------- */
function modAt(cx, cy) {
  return save.modules.find((m) => m.cx === cx && m.cy === cy) || null;
}

function moduleLevel(type) {
  return clamp(save.upgrades[type] || 1, 1, MAX_LEVEL);
}

function moduleMaxHp(type, level) {
  return Math.round(TYPES[type].hp * levelMul(level));
}

function addModule(type, cx, cy) {
  const level = moduleLevel(type);
  const m = { cx, cy, type, level, hp: moduleMaxHp(type, level) };
  save.modules.push(m);
  return m;
}

function neighbours(cx, cy) {
  return [[cx + 1, cy], [cx - 1, cy], [cx, cy + 1], [cx, cy - 1]];
}

/** Indices connectés aux cabines par voisinage orthogonal (comme Node.findLinked). */
function connectedSet(mods) {
  const byCell = new Map();
  mods.forEach((m) => byCell.set(m.cx + ',' + m.cy, m));
  const seen = new Set();
  const queue = [];
  for (const m of mods) {
    if (m.type <= 3) {
      seen.add(m);
      queue.push(m);
    }
  }
  while (queue.length) {
    const cur = queue.pop();
    for (const [nx, ny] of neighbours(cur.cx, cur.cy)) {
      const n = byCell.get(nx + ',' + ny);
      if (n && !seen.has(n)) {
        seen.add(n);
        queue.push(n);
      }
    }
  }
  return seen;
}

function gridStats(mods) {
  const active = connectedSet(mods);
  const st = {
    maxHp: 0, hp: 0, fuelMax: 0, capacity: 0, controll: 0, speedMul: 1,
    firerate: 0, shieldImprove: 0, shieldHp: 0, shieldRange: 0, grabRange: 0,
    guns: 0, cabins: 0, modules: 0
  };
  for (const m of mods) {
    if (!active.has(m)) continue;
    st.modules++;
    const d = TYPES[m.type];
    const mul = levelMul(m.level);
    const maxHp = m.maxHp || Math.round(d.hp * mul);
    st.maxHp += maxHp;
    st.hp += typeof m.hp === 'number' ? m.hp : maxHp;
    st.fuelMax += Math.round((d.fuel || 0) * mul);
    st.capacity += Math.round((d.capacity || 0) * mul);
    st.controll += d.controll || 0;
    if (d.speed) st.speedMul *= d.speed;
    if (d.firerate) st.firerate += d.firerate;
    if (d.shieldImprove) st.shieldImprove += d.shieldImprove;
    if (d.shieldHp) {
      st.shieldHp += Math.round(d.shieldHp * mul);
      st.shieldRange = Math.max(st.shieldRange, Math.round(d.shieldRange * levelMul(m.level)));
    }
    if (d.grabRange) st.grabRange = Math.max(st.grabRange, d.grabRange);
    if (d.gun) st.guns++;
    if (m.type <= 3) st.cabins++;
  }
  return st;
}

/* ---------- Sprites ---------- */
const SPRITE_NAMES = [
  'base', 'dead', 'cabin', 'fuel', 'rifle', 'laser', 'rocket', 'shield', 'shield2',
  'aliengun', 'plasma', 'gun', 'rock', 'shield_front', 'engine', 'magnet',
  'enemy_s', 'enemy_m', 'enemy_b', 'alien_head', 'bullet', 'beam', 'alien_base',
  'star_big', 'star_far',
  'explosion_1', 'explosion_2', 'explosion_3', 'explosion_4',
  'explosion_5', 'explosion_6', 'explosion_7', 'explosion_8'
];
const IMG = {};

function loadSprites() {
  return Promise.all(SPRITE_NAMES.map((name) => new Promise((resolve) => {
    const img = new Image();
    img.onload = () => { IMG[name] = img; resolve(); };
    img.onerror = () => { console.warn('sprite manquant:', name); resolve(); };
    img.src = 'assets/sprites/' + name + '.png';
  })));
}

const EXPLOSION = SPRITE_NAMES.filter((n) => n.startsWith('explosion_'));

/* ---------- État global ---------- */
const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d');
const preview = document.getElementById('preview');
const pctx = preview.getContext('2d');

const screens = {
  menu: document.getElementById('menu'),
  hangar: document.getElementById('hangar'),
  result: document.getElementById('result'),
  pause: document.getElementById('pause')
};

let state = 'menu';      // menu | hangar | game | result
let dragMode = 'build';  // build | remove
let selectedType = 10;
let hoverCell = null;

const game = {
  paused: false,
  time: 0,
  sector: 1,
  arena: { w: 2000, h: 1200 },
  ship: null,
  modules: [],
  stats: null,
  shieldHp: 0,
  lastHit: 0,
  thrusting: false,
  bullets: [], enemyBullets: [], enemies: [], crystals: [], particles: [], booms: [],
  waves: [], waveIndex: 0, waveQueue: [], betweenWaves: 0,
  boss: null, bossSpawned: false,
  kills: 0, earned: 0,
  cam: { x: 0, y: 0, shake: 0 },
  stars: [],
  hudT: 0
};

/* =====================================================================
   HANGAR
   ===================================================================== */

const el = {
  hpFill: document.getElementById('hpFill'),
  fuelFill: document.getElementById('fuelFill'),
  hpText: document.getElementById('hpText'),
  hudLevel: document.getElementById('hudLevel'),
  hudKills: document.getElementById('hudKills'),
  hudGems: document.getElementById('hudGems'),
  bossWrap: document.getElementById('bossWrap'),
  bossFill: document.getElementById('bossFill'),
  toast: document.getElementById('toast'),
  hangarGems: document.getElementById('hangarGems'),
  hangarLevel: document.getElementById('hangarLevel'),
  moduleList: document.getElementById('moduleList'),
  gridHint: document.getElementById('gridHint'),
  previewStats: document.getElementById('previewStats'),
  btnLaunch: document.getElementById('btnLaunch')
};

function showScreen(name) {
  Object.keys(screens).forEach((k) => screens[k].classList.toggle('hidden', k !== name));
  document.getElementById('hud').classList.toggle('hidden', name !== 'game');
}

function openHangar() {
  state = 'hangar';
  screens.menu.classList.add('hidden');
  screens.result.classList.add('hidden');
  screens.pause.classList.add('hidden');
  screens.hangar.classList.remove('hidden');
  document.getElementById('hud').classList.add('hidden');
  refreshHangar();
}

function refreshHangar() {
  el.hangarGems.textContent = save.gems;
  el.hangarLevel.textContent = save.sector;
  const st = gridStats(save.modules);
  el.previewStats.innerHTML =
    `Coque <b>${st.hp} / ${st.maxHp}</b> PV · Bouclier <b>${st.shieldHp}</b> · ` +
    `Carburant <b>${st.fuelMax}</b> · Cabines <b>${st.cabins}</b> · Tourelles <b>${st.guns}</b>`;
  el.btnLaunch.disabled = st.cabins === 0;
  el.btnLaunch.textContent = st.cabins === 0 ? 'Il faut une cabine' : 'Lancer la mission →';
  renderPalette();
  drawHangar();
}

function renderPalette() {
  el.moduleList.innerHTML = '';
  for (const id of BUILD_ORDER) {
    const d = TYPES[id];
    const lv = moduleLevel(id);
    const cost = priceOf(id, lv);
    const div = document.createElement('div');
    div.className = 'module';
    if (id === selectedType) div.classList.add('selected');
    if (cost > save.gems) div.classList.add('poor');
    div.dataset.type = id;

    const eff = describeEffect(id, lv);
    div.innerHTML = `
      <div class="mod-ico"><img src="assets/sprites/${d.sprite}.png" alt=""></div>
      <div class="mod-head">
        <div class="mod-head" style="display:flex;justify-content:space-between;gap:8px;align-items:baseline">
          <h3>${d.name}</h3>
          <span class="pips">${[...Array(MAX_LEVEL)].map((_, i) => `<i class="${i < lv ? 'on' : ''}"></i>`).join('')}</span>
        </div>
      </div>
      <p class="desc">${d.desc}</p>
      <p class="effect">${eff}</p>
      <div class="mod-foot">
        <button class="buy" ${cost > save.gems ? 'disabled' : ''}>Poser · ${cost} ◆</button>
        <button class="upg" ${lv >= MAX_LEVEL ? 'disabled' : ''}>${lv >= MAX_LEVEL ? 'Niv. max' : 'Améliorer · ' + upgradeCost(id, lv) + ' ◆'}</button>
      </div>`;

    div.addEventListener('click', (e) => {
      if (e.target.closest('.upg')) {
        upgradeType(id);
        return;
      }
      selectedType = id;
      dragMode = 'build';
      syncModeButtons();
      renderPalette();
      drawHangar();
    });
    el.moduleList.appendChild(div);
  }

  const noGun = !save.modules.some((m) => TYPES[m.type].gun);
  el.gridHint.textContent = noGun
    ? 'Aucune tourelle : pose au moins une arme, sinon la mission est perdue d\'avance.'
    : dragMode === 'build'
      ? 'Clique une case libre accolée au vaisseau pour poser le module sélectionné.'
      : 'Clique un module du vaisseau pour le démonter (remboursé à 50 %).';
}

function describeEffect(id, lv) {
  const d = TYPES[id];
  const mul = levelMul(lv);
  if (d.gun) {
    const g = d.gun;
    return `${g.bullets}× ${Math.round(g.damage * mul)} dgt · portée ${Math.round(g.range * (1 + 0.15 * (lv - 1)))} · ${Math.round(g.delay / Math.sqrt(mul))} img`;
  }
  if (d.shieldHp) return `${Math.round(d.shieldHp * mul)} PV de bouclier · rayon ${Math.round(d.shieldRange * mul)} · régén 5/s`;
  if (d.fuel) return `+${Math.round(d.fuel * mul)} carburant`;
  if (d.capacity) return `rayon ${d.grabRange} px · capacité ${Math.round(d.capacity * mul)}`;
  if (d.controll) return `${Math.round(d.hp * mul)} PV de coque · cabine`;
  return `${Math.round(d.hp * mul)} PV`;
}

function upgradeType(id) {
  const lv = moduleLevel(id);
  if (lv >= MAX_LEVEL) return;
  const cost = upgradeCost(id, lv);
  if (save.gems < cost) return;
  save.gems -= cost;
  save.upgrades[id] = lv + 1;
  for (const m of save.modules) {
    if (m.type !== id) continue;
    const ratio = m.maxHp ? m.hp / m.maxHp : 1;
    m.level = lv + 1;
    m.maxHp = moduleMaxHp(id, m.level);
    m.hp = Math.max(1, Math.round(m.maxHp * ratio));
  }
  persist();
  refreshHangar();
}

function syncModeButtons() {
  document.getElementById('btnModeBuild').classList.toggle('active', dragMode === 'build');
  document.getElementById('btnModeRemove').classList.toggle('active', dragMode === 'remove');
}

document.getElementById('btnModeBuild').addEventListener('click', () => {
  dragMode = 'build';
  syncModeButtons();
  renderPalette();
  drawHangar();
});
document.getElementById('btnModeRemove').addEventListener('click', () => {
  dragMode = 'remove';
  syncModeButtons();
  renderPalette();
  drawHangar();
});

/* --- interaction grille --- */
function previewCell(ev) {
  const rect = preview.getBoundingClientRect();
  const x = ((ev.clientX - rect.left) / rect.width) * preview.width;
  const y = ((ev.clientY - rect.top) / rect.height) * preview.height;
  const cx = Math.round((x - preview.width / 2) / CELL + OCX);
  const cy = Math.round((y - preview.height / 2) / CELL + OCY);
  if (cx < 0 || cx >= COLS || cy < 0 || cy >= ROWS) return null;
  return { cx, cy };
}

function canPlaceAt(cx, cy) {
  if (modAt(cx, cy)) return false;
  return neighbours(cx, cy).some(([nx, ny]) => modAt(nx, ny));
}

preview.addEventListener('pointermove', (e) => {
  hoverCell = previewCell(e);
  drawHangar();
});
preview.addEventListener('pointerleave', () => {
  hoverCell = null;
  drawHangar();
});

preview.addEventListener('pointerdown', (e) => {
  e.preventDefault();
  const cell = previewCell(e);
  if (!cell) return;
  const m = modAt(cell.cx, cell.cy);

  if (dragMode === 'remove') {
    if (!m) return;
    const remaining = save.modules.filter((x) => x !== m);
    if (!remaining.some((x) => x.type <= 3)) {
      flash('Il faut garder au moins une cabine');
      return;
    }
    const alive = remaining.every((x) => connectedSet(remaining).has(x));
    if (!alive) {
      flash('Ce module tient le reste du vaisseau');
      return;
    }
    save.gems += Math.round(TYPES[m.type].price * 0.5);
    save.modules = remaining;
    persist();
    refreshHangar();
    return;
  }

  if (m) {
    selectedType = m.type;
    renderPalette();
    return;
  }

  if (!canPlaceAt(cell.cx, cell.cy)) {
    flash('Case non accolée au vaisseau');
    return;
  }
  const cost = priceOf(selectedType, moduleLevel(selectedType));
  if (cost > save.gems) {
    flash('Pas assez de cristaux');
    return;
  }
  save.gems -= cost;
  addModule(selectedType, cell.cx, cell.cy);
  persist();
  refreshHangar();
});

function flash(msg) {
  el.gridHint.textContent = msg;
}

/* --- rendu du vaisseau (partagé hangar / jeu) --- */
function drawModuleShape(g, m, x, y, s, aim, alpha) {
  const d = TYPES[m.type];
  const dead = m.dead || m.hp <= 0;
  g.save();
  g.globalAlpha = alpha == null ? 1 : alpha;

  if (IMG.base) {
    g.drawImage(IMG.base, x - 25 * s, y - 25 * s, 50 * s, 50 * s);
  } else {
    g.fillStyle = '#0e1626';
    g.fillRect(x - 25 * s, y - 25 * s, 50 * s, 50 * s);
  }

  if (dead) {
    if (IMG.dead) g.drawImage(IMG.dead, x - 26 * s, y - 25 * s, 52 * s, 50 * s);
    g.restore();
    return;
  }

  // liseré coloré du type de module
  g.globalAlpha = (alpha == null ? 1 : alpha) * 0.5;
  g.strokeStyle = d.tint;
  g.lineWidth = 2 * s;
  g.strokeRect(x - 22 * s, y - 22 * s, 44 * s, 44 * s);
  g.globalAlpha = alpha == null ? 1 : alpha;

  const spr = IMG[d.sprite];
  if (spr) {
    const sc = d.sprScale * s;
    g.save();
    g.translate(x, y);
    g.rotate(aim || 0);
    g.drawImage(spr, (-spr.width * sc) / 2, (-spr.height * sc) / 2, spr.width * sc, spr.height * sc);
    g.restore();
  }
  g.restore();
}

function drawShip(g, mods, x, y, rot, s, t, stats, showFlames) {
  g.save();
  g.translate(x, y);
  g.rotate(rot);

  // halo moteur
  if (showFlames) {
    for (const m of mods) {
      if (TYPES[m.type].key !== 'fuel' && !(TYPES[m.type].speed)) continue;
      const mx = (m.cx - OCX) * CELL * s;
      const my = (m.cy - OCY) * CELL * s;
      const flick = 0.6 + 0.4 * Math.sin(t * 0.4 + m.cx);
      g.globalAlpha = 0.55 * flick;
      g.fillStyle = '#6ff2ff';
      g.beginPath();
      g.ellipse(mx, my + 28 * s, 11 * s * flick, 18 * s * flick, 0, 0, Math.PI * 2);
      g.fill();
      g.globalAlpha = 1;
    }
  }

  for (const m of mods) {
    const mx = (m.cx - OCX) * CELL * s;
    const my = (m.cy - OCY) * CELL * s;
    drawModuleShape(g, m, mx, my, s, (m.aim || 0) - rot, 1);
  }

  // bouclier : champ de force animé autour du vaisseau
  if (stats && stats.shieldHp > 0 && game.shieldHp > 0) {
    const ratio = clamp(game.shieldHp / stats.shieldHp, 0, 1);
    let rad = 40;
    for (const m of mods) {
      rad = Math.max(rad, Math.hypot((m.cx - OCX) * CELL, (m.cy - OCY) * CELL));
    }
    // Pulsation lente ; un bouclier abîmé respire plus fort.
    const breathe = 1 + (0.02 + 0.03 * (1 - ratio)) * Math.sin(t * 0.07);
    rad = (rad + 34) * s * breathe;
    g.globalAlpha = 0.08 + 0.16 * ratio;
    g.fillStyle = '#6fd0ff';
    g.beginPath();
    g.arc(0, 0, rad, 0, Math.PI * 2);
    g.fill();
    g.globalAlpha = 0.42 + 0.32 * ratio;
    g.strokeStyle = '#9beeff';
    g.lineWidth = 2 * s;
    g.beginPath();
    g.arc(0, 0, rad, 0, Math.PI * 2);
    g.stroke();

    // Segments Module_shield_f (arc tourné vers +x) répartis sur l'anneau.
    const arcImg = IMG['shield_front'];
    if (arcImg) {
      const segs = rad > 70 ? 18 : 14;
      const tangent = (Math.PI * 2 * rad) / segs;
      const segH = Math.max(7, tangent * 1.35);
      const segW = segH * 0.25;
      const spin = t * 0.012;
      for (let i = 0; i < segs; i++) {
        const ang = (i / segs) * Math.PI * 2 + spin;
        const shimmer = 0.65 + 0.35 * Math.sin(t * 0.11 + i * 2.1);
        g.save();
        g.translate(Math.cos(ang) * rad, Math.sin(ang) * rad);
        g.rotate(ang);
        g.globalAlpha = (0.18 + 0.4 * ratio) * shimmer;
        g.drawImage(arcImg, -segW / 2, -segH / 2, segW, segH);
        g.restore();
      }
      // Balayage brillant qui parcourt le champ.
      g.globalAlpha = 0.18 + 0.3 * ratio;
      g.strokeStyle = '#dff8ff';
      g.lineWidth = 2.5 * s;
      g.beginPath();
      g.arc(0, 0, rad * 0.985, spin * 1.8, spin * 1.8 + Math.PI * 0.55);
      g.stroke();
    }
    g.globalAlpha = 1;
  }

  g.restore();
}

function drawHangar() {
  const W = preview.width;
  const H = preview.height;
  pctx.clearRect(0, 0, W, H);

  const bg = pctx.createRadialGradient(W / 2, H / 2, 20, W / 2, H / 2, W * 0.62);
  bg.addColorStop(0, 'rgba(28, 74, 120, 0.55)');
  bg.addColorStop(1, 'rgba(4, 9, 20, 0)');
  pctx.fillStyle = bg;
  pctx.fillRect(0, 0, W, H);

  const oy = H / 2;

  // grille
  pctx.lineWidth = 1;
  for (let cx = 0; cx < COLS; cx++) {
    for (let cy = 0; cy < ROWS; cy++) {
      const x = W / 2 + (cx - OCX) * CELL;
      const y = oy + (cy - OCY) * CELL;
      pctx.strokeStyle = canPlaceAt(cx, cy) ? 'rgba(111,242,255,0.14)' : 'rgba(111,242,255,0.05)';
      pctx.strokeRect(x - 23, y - 23, 46, 46);
    }
  }

  // halo de case survolée
  if (hoverCell) {
    const x = W / 2 + (hoverCell.cx - OCX) * CELL;
    const y = oy + (hoverCell.cy - OCY) * CELL;
    const occupied = modAt(hoverCell.cx, hoverCell.cy);
    let ok = false;
    if (dragMode === 'remove') ok = !!occupied;
    else ok = canPlaceAt(hoverCell.cx, hoverCell.cy) &&
      priceOf(selectedType, moduleLevel(selectedType)) <= save.gems;
    pctx.fillStyle = ok ? 'rgba(46,233,198,0.20)' : 'rgba(255,93,143,0.16)';
    pctx.fillRect(x - 23, y - 23, 46, 46);

    if (dragMode === 'build' && !occupied && canPlaceAt(hoverCell.cx, hoverCell.cy) && IMG[TYPES[selectedType].sprite]) {
      pctx.globalAlpha = 0.45;
      const spr = IMG[TYPES[selectedType].sprite];
      const sc = TYPES[selectedType].sprScale;
      pctx.drawImage(spr, x - (spr.width * sc) / 2, y - (spr.height * sc) / 2, spr.width * sc, spr.height * sc);
      pctx.globalAlpha = 1;
    }
  }

  const aim = -Math.PI / 2;
  for (const m of save.modules) {
    const x = W / 2 + (m.cx - OCX) * CELL;
    const y = oy + (m.cy - OCY) * CELL;
    drawModuleShape(pctx, m, x, y, 1, TYPES[m.type].gun ? aim : 0, 1);
  }
}

/* =====================================================================
   MISSION
   ===================================================================== */

function makeModuleInstance(m) {
  const d = TYPES[m.type];
  const level = m.level || 1;
  const maxHp = Math.round(d.hp * levelMul(level));
  return {
    cx: m.cx, cy: m.cy, type: m.type, level, maxHp,
    hp: maxHp, dead: false, aim: -Math.PI / 2, cooldown: Math.floor(rnd(0, 40))
  };
}

function startMission() {
  const st = gridStats(save.modules);
  if (st.cabins === 0) return;

  game.sector = save.sector;
  game.paused = false;
  game.time = 0;
  game.modules = save.modules.map(makeModuleInstance);
  game.stats = gridStats(game.modules);
  game.shieldHp = game.stats.shieldHp;
  game.lastHit = -9999;
  game.ship = {
    x: 420,
    y: game.arena.h / 2,
    vx: 0, vy: 0, r: 0, rs: 0,
    fuel: game.stats.fuelMax,
    fuelMax: game.stats.fuelMax
  };
  game.bullets = [];
  game.enemyBullets = [];
  game.enemies = [];
  game.crystals = [];
  game.particles = [];
  game.booms = [];
  game.boss = null;
  game.bossSpawned = false;
  game.kills = 0;
  game.earned = 0;
  game.waveIndex = 0;
  game.betweenWaves = 0;
  game.spawnCd = 0;
  game.fuelWarned = false;
  game.waves = buildWaves(game.sector);
  game.waveQueue = [];
  game.cam.x = game.ship.x;
  game.cam.y = game.ship.y;
  game.cam.shake = 0;

  if (!game.stars.length) initStars();

  clearTimeout(toastTimer);
  el.bossWrap.classList.add('hidden');

  state = 'game';
  showScreen('game');
  startWave(0);

  toast('SECTEUR ' + game.sector + ' — ' + game.waves.length + ' vagues');
  last = performance.now();
}

function buildWaves(sector) {
  const power = 26 + sector * 20;
  const waveCount = clamp(2 + Math.floor((sector - 1) / 2), 2, 4);
  const perWave = power / waveCount;
  const waves = [];
  for (let w = 0; w < waveCount; w++) {
    const list = [];
    let p = perWave;
    let guard = 0;
    while (p > 0.4 && guard++ < 60) {
      const roll = Math.random();
      let t = roll < 0.6 ? 's' : roll < 0.92 ? 'm' : 'b';
      if (ENEMY_TYPES[t].power > p) t = 's';
      list.push(t);
      p -= ENEMY_TYPES[t].power;
    }
    waves.push(list);
  }
  return waves;
}

function startWave(i) {
  game.waveIndex = i;
  game.waveQueue = game.waves[i].slice();
  game.betweenWaves = 0;
  if (i > 0) toast('VAGUE ' + (i + 1) + ' / ' + game.waves.length);
}

function spawnEnemy(type) {
  const def = ENEMY_TYPES[type];
  const ship = game.ship;
  let x, y, tries = 0;
  do {
    const a = rnd(0, Math.PI * 2);
    const d = rnd(700, 980);
    x = clamp(ship.x + Math.cos(a) * d, 120, game.arena.w - 120);
    y = clamp(ship.y + Math.sin(a) * d, 120, game.arena.h - 120);
    tries++;
  } while (dist(x, y, ship.x, ship.y) < 600 && tries < 20);

  const mul = 1 + (game.sector - 1) * 0.14;
  const e = {
    x, y,
    vx: rnd(-1, 1), vy: rnd(-1, 1),
    type,
    r: def.r,
    hp: Math.round(def.hp * mul),
    maxHp: Math.round(def.hp * mul),
    speed: def.speed,
    accel: def.accel,
    damage: def.damage,
    reward: def.reward,
    shooter: def.shooter && Math.random() < 0.55,
    fireCd: rnd(40, 120),
    dir: Math.random() < 0.5 ? -1 : 1,
    wobble: rnd(0, Math.PI * 2),
    rot: 0
  };
  game.enemies.push(e);
}

function spawnBoss() {
  if (game.bossSpawned) return;
  game.bossSpawned = true;
  const hp = 200 + game.sector * 160;
  game.boss = {
    x: game.arena.w - 300,
    y: game.arena.h / 2,
    vx: 0, vy: 0,
    r: 62,
    hp, maxHp: hp,
    fireCd: 120,
    spawnCd: 240,
    rot: 0,
    wobble: 0
  };
  el.bossWrap.classList.remove('hidden');
  toast('VAISSEAU AMIRAL EN APPROCHE');
}

function pruneSave() {
  const keep = connectedSet(save.modules);
  save.modules = save.modules.filter((m) => keep.has(m));
  if (!save.modules.some((m) => m.type <= 3)) save.modules = newSave().modules;
}

function endMission(win) {
  if (state !== 'game') return;
  state = 'result';
  if (win) {
    const bonus = 20 + game.sector * 10;
    save.gems += game.earned + bonus;
    save.sector += 1;
    // les modules détruits sont perdus, les survivants réparés
    save.modules = game.modules
      .filter((m) => !m.dead && m.hp > 0)
      .map((m) => ({ cx: m.cx, cy: m.cy, type: m.type, level: m.level }));
    pruneSave();
    persist();
    document.getElementById('resultEyebrow').textContent = 'Secteur ' + game.sector + ' nettoyé';
    document.getElementById('resultTitle').textContent = 'Secteur nettoyé';
    document.getElementById('resultText').innerHTML =
      `Cristaux récoltés : <b>${game.earned}</b> · prime de secteur : <b>${bonus}</b> ◆<br>` +
      `Prochain secteur : ${save.sector}. Retourne au chantier réparer et compléter le vaisseau.`;
    const primary = document.getElementById('btnResultPrimary');
    primary.textContent = 'Chantier →';
    primary.dataset.action = 'hangar';
    document.getElementById('btnResultSecondary').textContent = 'Nouvelle partie';
    document.getElementById('btnResultSecondary').dataset.action = 'reset';
  } else {
    save.gems += game.earned;
    save.modules = game.modules
      .filter((m) => !m.dead && m.hp > 0)
      .map((m) => ({ cx: m.cx, cy: m.cy, type: m.type, level: m.level }));
    pruneSave();
    persist();
    document.getElementById('resultEyebrow').textContent = 'Secteur ' + game.sector;
    document.getElementById('resultTitle').textContent = 'Vaisseau détruit';
    document.getElementById('resultText').innerHTML =
      `Cabines hors service. Cristaux récoltés : <b>${game.earned}</b> ◆<br>` +
      `Le chantier a reconstruit une coque de secours.`;
    const primary = document.getElementById('btnResultPrimary');
    primary.textContent = 'Chantier →';
    primary.dataset.action = 'hangar';
    document.getElementById('btnResultSecondary').textContent = 'Nouvelle partie';
    document.getElementById('btnResultSecondary').dataset.action = 'reset';
  }

  document.getElementById('hud').classList.add('hidden');
  screens.result.classList.remove('hidden');
  screens.pause.classList.add('hidden');
}

/* ---------- Étoiles ---------- */
function initStars() {
  game.stars = [];
  for (let i = 0; i < 240; i++) {
    game.stars.push({
      x: rnd(0, game.arena.w),
      y: rnd(0, game.arena.h),
      z: rnd(0.25, 1),
      s: rnd(0.6, 2.1)
    });
  }
}

/* =====================================================================
   BOUCLE DE JEU
   ===================================================================== */

const keys = new Set();
let toastTimer = 0;

function toast(msg) {
  el.toast.textContent = msg;
  el.toast.classList.remove('hidden');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => el.toast.classList.add('hidden'), 1900);
}

window.addEventListener('keydown', (e) => {
  const k = e.key.toLowerCase();
  if (['arrowup', 'arrowdown', 'arrowleft', 'arrowright', ' '].includes(k)) e.preventDefault();
  if (state === 'game' && (k === 'escape' || k === 'p')) {
    game.paused = !game.paused;
    screens.pause.classList.toggle('hidden', !game.paused);
    return;
  }
  keys.add(k);
});
window.addEventListener('keyup', (e) => keys.delete(e.key.toLowerCase()));
window.addEventListener('blur', () => keys.clear());

function axis() {
  let x = 0, y = 0;
  if (keys.has('arrowleft') || keys.has('a') || keys.has('q')) x -= 1;
  if (keys.has('arrowright') || keys.has('d')) x += 1;
  if (keys.has('arrowup') || keys.has('w') || keys.has('z')) y -= 1;
  if (keys.has('arrowdown') || keys.has('s')) y += 1;
  if (x && y) { x *= 0.7071; y *= 0.7071; }
  return { x, y };
}

function update() {
  if (state !== 'game' || game.paused) return;
  game.time++;

  const ship = game.ship;
  const input = axis();
  const st = game.stats;
  const SPEED = 0.015 * Math.pow(1.3, countType(3));

  game.thrusting = false;
  let moved = false;

  if (ship.fuel > 0) {
    ship.vx += input.x * SPEED;
    ship.vy += input.y * SPEED;
    if (input.x || input.y) {
      moved = true;
      game.thrusting = true;
    }
  }
  // rotation : rSpeed glisse vers ±0.06 (Ship.as)
  ship.rs += ((input.x !== 0 ? Math.sign(input.x) * 0.06 : 0) - ship.r) / 1000;
  ship.rs *= 0.95;
  ship.r += ship.rs;
  ship.r = clamp(ship.r, -0.35, 0.35);

  ship.vx *= 0.99;
  ship.vy *= 0.99;
  ship.x += ship.vx;
  ship.y += ship.vy;

  const rad = shipRadius();
  ship.x = clamp(ship.x, rad, game.arena.w - rad);
  ship.y = clamp(ship.y, rad, game.arena.h - rad);

  if (ship.fuel > 0) {
    // L'original tourne à 30 im/s : consommation divisée par deux pour garder
    // la même autonomie en secondes à 60 im/s.
    ship.fuel -= 0.0015 / 2;
    if (moved) ship.fuel -= 0.005 / 2;
    ship.fuel = Math.max(0, ship.fuel);
    if (ship.fuel <= 0 && !game.fuelWarned) {
      game.fuelWarned = true;
      toast('CARBURANT À SEC — plus aucune poussée');
    }
  }
  // à sec on dérive encore
  if (ship.fuel <= 0 && moved) game.thrusting = false;

  // bouclier
  if (game.shieldHp < st.shieldHp && game.time - game.lastHit > 120) {
    game.shieldHp = Math.min(st.shieldHp, game.shieldHp + 5 / 60);
  }

  updateTurrets();
  updateBullets();
  updateEnemies();
  updateBoss();
  updateWaves();
  updateCrystals();
  updateParticles();

  // caméra
  const vw = viewW(), vh = viewH();
  const targetX = clamp(ship.x, vw / 2, Math.max(vw / 2, game.arena.w - vw / 2));
  const targetY = clamp(ship.y, vh / 2, Math.max(vh / 2, game.arena.h - vh / 2));
  game.cam.x += (targetX - game.cam.x) * 0.12;
  game.cam.y += (targetY - game.cam.y) * 0.12;
  game.cam.shake *= 0.9;

  game.hudT++;
  if (game.hudT % 4 === 0) updateHud();
}

function countType(type) {
  return game.modules.filter((m) => !m.dead && m.type === type).length;
}

function shipRadius() {
  let r = 40;
  for (const m of game.modules) {
    if (m.dead) continue;
    r = Math.max(r, Math.hypot((m.cx - OCX) * CELL, (m.cy - OCY) * CELL) + 34);
  }
  return r;
}

function moduleWorld(m) {
  const c = Math.cos(game.ship.r);
  const s = Math.sin(game.ship.r);
  const lx = (m.cx - OCX) * CELL;
  const ly = (m.cy - OCY) * CELL;
  return { x: game.ship.x + lx * c - ly * s, y: game.ship.y + lx * s + ly * c };
}

/* ---------- Tourelles ---------- */
function updateTurrets() {
  const st = game.stats;
  const rateMul = Math.max(0.3, Math.pow(0.75, st.firerate));

  for (const m of game.modules) {
    if (m.dead) continue;
    const d = TYPES[m.type];
    if (!d.gun) continue;
    const mul = levelMul(m.level);
    const range = d.gun.range * (1 + 0.15 * (m.level - 1));

    const target = nearestEnemy(m, range);
    const pos = moduleWorld(m);
    if (target) {
      m.aim = Math.atan2(target.y - pos.y, target.x - pos.x);
    } else {
      m.aim = -Math.PI / 2 + game.ship.r;
    }

    if (m.cooldown > 0) m.cooldown--;
    if (!target || m.cooldown > 0) continue;

    m.cooldown = Math.max(10, Math.round((d.gun.delay * rateMul) / Math.sqrt(mul)));
    fireGun(m, d.gun, pos, mul);
  }
}

function nearestEnemy(m, range) {
  const pos = moduleWorld(m);
  let best = null;
  let bestD = range * range;
  for (const e of game.enemies) {
    const d2 = (e.x - pos.x) ** 2 + (e.y - pos.y) ** 2;
    if (d2 < bestD) { bestD = d2; best = e; }
  }
  if (game.boss && !game.boss.dead) {
    const d2 = (game.boss.x - pos.x) ** 2 + (game.boss.y - pos.y) ** 2;
    if (d2 < bestD) best = game.boss;
  }
  return best;
}

function fireGun(m, gun, pos, mul) {
  const base = m.aim;
  const n = gun.bullets;
  for (let i = 0; i < n; i++) {
    const off = n === 1 ? 0 : (i - (n - 1) / 2) * (gun.spread * 2 || 0.08);
    const a = base + off;
    const muzzle = 24;
    game.bullets.push({
      x: pos.x + Math.cos(a) * muzzle,
      y: pos.y + Math.sin(a) * muzzle,
      vx: Math.cos(a) * gun.speed,
      vy: Math.sin(a) * gun.speed,
      damage: gun.damage * mul,
      splash: gun.splash || 0,
      life: (gun.range / gun.speed) | 0,
      kind: gun.splash ? 'rocket' : gun.speed > 8 ? 'laser' : 'bolt'
    });
  }
  // recul visuel
  game.particles.push({
    x: pos.x + Math.cos(base) * 26, y: pos.y + Math.sin(base) * 26,
    vx: Math.cos(base) * 1.5, vy: Math.sin(base) * 1.5,
    life: 6, max: 6, r: 4, c: '#d9fbff'
  });
}

/* ---------- Projectiles ---------- */
function updateBullets() {
  for (let i = game.bullets.length - 1; i >= 0; i--) {
    const b = game.bullets[i];
    b.x += b.vx;
    b.y += b.vy;
    b.life--;
    let hit = false;

    for (const e of game.enemies) {
      if (dist(b.x, b.y, e.x, e.y) < e.r + 5) {
        damageEnemy(e, b.damage);
        if (b.splash) splash(b.x, b.y, b.splash, b.damage * 0.5);
        hit = true;
        break;
      }
    }
    if (!hit && game.boss && !game.boss.dead) {
      if (dist(b.x, b.y, game.boss.x, game.boss.y) < game.boss.r + 6) {
        damageBoss(b.damage);
        if (b.splash) splash(b.x, b.y, b.splash, b.damage * 0.5);
        hit = true;
      }
    }
    if (hit || b.life <= 0) {
      game.particles.push({
        x: b.x, y: b.y, vx: 0, vy: 0, life: 8, max: 8,
        r: b.splash ? 16 : 6, c: '#9beeff'
      });
      game.bullets.splice(i, 1);
    }
  }

  for (let i = game.enemyBullets.length - 1; i >= 0; i--) {
    const b = game.enemyBullets[i];
    b.x += b.vx;
    b.y += b.vy;
    b.life--;
    if (b.life <= 0 || b.x < 0 || b.y < 0 || b.x > game.arena.w || b.y > game.arena.h) {
      game.enemyBullets.splice(i, 1);
      continue;
    }
    if (hitShipAt(b.x, b.y, 4)) {
      damageShip(b.damage, b.x, b.y);
      game.enemyBullets.splice(i, 1);
    }
  }
}

function splash(x, y, radius, dmg) {
  for (const e of game.enemies) {
    if (dist(x, y, e.x, e.y) < radius + e.r) damageEnemy(e, dmg);
  }
  if (game.boss && dist(x, y, game.boss.x, game.boss.y) < radius + game.boss.r) damageBoss(dmg);
  boom(x, y, radius * 0.7);
}

function damageEnemy(e, dmg) {
  e.hp -= dmg;
  if (e.hp <= 0 && !e.dead) {
    e.dead = true;
    boom(e.x, e.y, e.r);
    dropCrystals(e);
    game.kills++;
  }
}

function damageBoss(dmg) {
  const b = game.boss;
  if (!b || b.dead) return;
  b.hp -= dmg;
  if (b.hp <= 0) {
    b.dead = true;
    boom(b.x, b.y, 130);
    game.earned += 40 + game.sector * 10;
    for (let i = 0; i < 12; i++) {
      game.crystals.push({
        x: b.x + rnd(-60, 60), y: b.y + rnd(-60, 60),
        vx: rnd(-1.5, 1.5), vy: rnd(-1.5, 1.5),
        v: 2 + Math.floor(Math.random() * 3), life: 1800
      });
    }
    el.bossWrap.classList.add('hidden');
    setTimeout(() => endMission(true), 1400);
  }
}

function dropCrystals(e) {
  const n = 1 + Math.floor(e.r / 18);
  for (let i = 0; i < n; i++) {
    game.crystals.push({
      x: e.x + rnd(-12, 12), y: e.y + rnd(-12, 12),
      vx: rnd(-1.2, 1.2), vy: rnd(-1.2, 1.2),
      v: Math.max(1, Math.round(e.reward / n)), life: 1800
    });
  }
}

/* ---------- Envahisseurs ---------- */
function updateEnemies() {
  const ship = game.ship;
  for (let i = game.enemies.length - 1; i >= 0; i--) {
    const e = game.enemies[i];
    if (e.dead) {
      game.enemies.splice(i, 1);
      continue;
    }
    const dx = ship.x - e.x;
    const dy = ship.y - e.y;
    const d = Math.hypot(dx, dy) || 1;

    const hull = shipRadius();
    if (e.shooter && d > hull + 90) {
      e.vx += (dx / d) * e.accel;
      e.vy += (dy / d) * e.accel;
    } else if (e.shooter) {
      // orbite juste au-dessus de la coque, donc à portée des tourelles
      e.vx += (-dy / d) * e.accel * 1.4 * e.dir;
      e.vy += (dx / d) * e.accel * 1.4 * e.dir;
      if (d < hull + 22) {
        e.vx -= (dx / d) * e.accel * 1.6;
        e.vy -= (dy / d) * e.accel * 1.6;
      }
    } else {
      e.vx += (dx / d) * e.accel * 1.15;
      e.vy += (dy / d) * e.accel * 1.15;
    }

    e.vx *= 0.97;
    e.vy *= 0.97;
    const sp = Math.hypot(e.vx, e.vy);
    const maxSp = e.speed;
    if (sp > maxSp) {
      e.vx = (e.vx / sp) * maxSp;
      e.vy = (e.vy / sp) * maxSp;
    }
    e.x += e.vx;
    e.y += e.vy;
    e.wobble += 0.05;
    e.rot = Math.atan2(e.vy, e.vx);

    // tir
    if (e.shooter) {
      e.fireCd--;
      if (e.fireCd <= 0 && d < 420) {
        e.fireCd = rnd(110, 170);
        const a = Math.atan2(dy, dx);
        game.enemyBullets.push({
          x: e.x + Math.cos(a) * e.r,
          y: e.y + Math.sin(a) * e.r,
          vx: Math.cos(a) * 3.4,
          vy: Math.sin(a) * 3.4,
          damage: Math.max(1, Math.round(e.damage * 0.5)),
          life: 220
        });
      }
    }

    // contact
    if (hitShipAt(e.x, e.y, e.r)) {
      damageShip(e.damage * (e.shooter ? 1 : 2), e.x, e.y);
      boom(e.x, e.y, e.r * 1.4);
      e.dead = true;
      game.enemies.splice(i, 1);
    }
  }

  // séparation légère
  for (let i = 0; i < game.enemies.length; i++) {
    for (let j = i + 1; j < game.enemies.length; j++) {
      const a = game.enemies[i], b = game.enemies[j];
      const dx = b.x - a.x, dy = b.y - a.y;
      const d = Math.hypot(dx, dy) || 1;
      const min = (a.r + b.r) * 0.85;
      if (d < min) {
        const push = (min - d) / d * 0.5;
        a.x -= dx * push; a.y -= dy * push;
        b.x += dx * push; b.y += dy * push;
      }
    }
  }
}

function updateBoss() {
  const b = game.boss;
  if (!b || b.dead) return;
  const ship = game.ship;
  const dx = ship.x - b.x, dy = ship.y - b.y;
  const d = Math.hypot(dx, dy) || 1;
  b.wobble += 0.02;
  b.rot += 0.004;

  // approche lente en oscillant
  const desired = 420;
  if (d > desired) {
    b.vx += (dx / d) * 0.02;
    b.vy += (dy / d) * 0.02;
  } else {
    b.vx -= (dx / d) * 0.012;
    b.vy -= (dy / d) * 0.012;
  }
  b.vx += Math.cos(b.wobble) * 0.008;
  b.vy += Math.sin(b.wobble * 1.3) * 0.008;
  b.vx *= 0.97;
  b.vy *= 0.97;
  b.x = clamp(b.x + b.vx, 120, game.arena.w - 120);
  b.y = clamp(b.y + b.vy, 120, game.arena.h - 120);

  b.fireCd--;
  if (b.fireCd <= 0) {
    b.fireCd = 140;
    const n = 10;
    const base = Math.atan2(dy, dx);
    for (let i = 0; i < n; i++) {
      const a = base + (i / n) * Math.PI * 2;
      game.enemyBullets.push({
        x: b.x + Math.cos(a) * b.r,
        y: b.y + Math.sin(a) * b.r,
        vx: Math.cos(a) * 2.8,
        vy: Math.sin(a) * 2.8,
        damage: 5,
        life: 260
      });
    }
  }

  b.spawnCd--;
  if (b.spawnCd <= 0 && game.enemies.length < 16) {
    b.spawnCd = 300;
    spawnEnemy('s');
    spawnEnemy('s');
  }

  if (hitShipAt(b.x, b.y, b.r * 0.8)) {
    damageShip(10, b.x, b.y);
    b.vx *= -1.2;
    b.vy *= -1.2;
  }
}

function updateWaves() {
  if (game.bossSpawned) {
    if (!game.boss && game.enemies.length === 0) { /* fin gérée par damageBoss */ }
    return;
  }

  if (game.waveQueue.length) {
    if (game.enemies.length < 14) {
      if (!game.spawnCd) game.spawnCd = 0;
      game.spawnCd = (game.spawnCd || 0) - 1;
      if (game.spawnCd <= 0) {
        game.spawnCd = 30;
        spawnEnemy(game.waveQueue.shift());
      }
    }
    return;
  }

  if (game.enemies.length === 0) {
    if (game.waveIndex < game.waves.length - 1) {
      game.betweenWaves++;
      if (game.betweenWaves > 90) startWave(game.waveIndex + 1);
    } else {
      game.betweenWaves++;
      if (game.betweenWaves > 90) spawnBoss();
    }
  }
}

/* ---------- Cristaux ---------- */
function updateCrystals() {
  const ship = game.ship;
  const grab = game.stats.grabRange;
  for (let i = game.crystals.length - 1; i >= 0; i--) {
    const c = game.crystals[i];
    c.life--;
    const d = dist(c.x, c.y, ship.x, ship.y);
    if (grab > 0 && d < grab) {
      const a = Math.atan2(ship.y - c.y, ship.x - c.x);
      c.vx += Math.cos(a) * 0.55;
      c.vy += Math.sin(a) * 0.55;
    }
    c.vx *= 0.96;
    c.vy *= 0.96;
    c.x += c.vx;
    c.y += c.vy;

    if (d < 34 || c.life <= 0) {
      if (d < 34) {
        game.earned += c.v;
        game.particles.push({ x: c.x, y: c.y, vx: 0, vy: -0.6, life: 22, max: 22, r: 5, c: '#7fe9ff', text: '+' + c.v });
      }
      game.crystals.splice(i, 1);
    }
  }
}

/* ---------- Dégâts au vaisseau ---------- */
function hitShipAt(wx, wy, r) {
  const c = Math.cos(-game.ship.r), s = Math.sin(-game.ship.r);
  const dx = wx - game.ship.x, dy = wy - game.ship.y;
  const lx = dx * c - dy * s;
  const ly = dx * s + dy * c;
  for (const m of game.modules) {
    if (m.dead) continue;
    const mx = (m.cx - OCX) * CELL;
    const my = (m.cy - OCY) * CELL;
    if (Math.abs(lx - mx) < 25 + r && Math.abs(ly - my) < 25 + r) return m;
  }
  return null;
}

function damageShip(amount, wx, wy) {
  let dmg = amount;
  // Cabine bouclier : −25 % de dégâts par module
  dmg *= Math.max(0.25, 1 - 0.25 * game.stats.shieldImprove);
  dmg = Math.round(dmg);

  game.lastHit = game.time;
  game.cam.shake = Math.min(14, game.cam.shake + dmg * 0.5);

  if (game.shieldHp > 0) {
    const absorbed = Math.min(game.shieldHp, dmg);
    game.shieldHp -= absorbed;
    dmg -= absorbed;
    for (let i = 0; i < 3; i++) {
      game.particles.push({
        x: wx + rnd(-14, 14), y: wy + rnd(-14, 14),
        vx: rnd(-1, 1), vy: rnd(-1, 1), life: 16, max: 16, r: 4, c: '#9beeff'
      });
    }
    if (dmg <= 0) return;
  }

  const target = hitShipAt(wx, wy, 0) || pickModule();
  if (!target) return;
  target.hp -= dmg;
  if (target.hp <= 0) {
    target.hp = 0;
    target.dead = true;
    const pos = moduleWorld(target);
    boom(pos.x, pos.y, 46);
  }
  refreshCombatStats();
}

function pickModule() {
  const alive = game.modules.filter((m) => !m.dead);
  return alive.length ? alive[Math.floor(Math.random() * alive.length)] : null;
}

function refreshCombatStats() {
  const prevMax = game.stats ? game.stats.maxHp : 0;
  const prevShield = game.stats ? game.stats.shieldHp : 0;
  game.stats = gridStats(game.modules);
  if (game.stats.shieldHp > prevShield) game.shieldHp += game.stats.shieldHp - prevShield;
  game.shieldHp = Math.min(game.shieldHp, game.stats.shieldHp);
  if (prevMax && game.stats.maxHp <= 0) return;
  if (game.stats.controll <= 0) {
    setTimeout(() => endMission(false), 900);
  }
}

/* ---------- Particules / explosions ---------- */
function boom(x, y, r) {
  game.booms.push({ x, y, r, life: 0, max: 34, scale: Math.max(0.6, r / 42) });
  game.cam.shake = Math.min(18, game.cam.shake + r * 0.08);
}

function updateParticles() {
  for (let i = game.particles.length - 1; i >= 0; i--) {
    const p = game.particles[i];
    p.x += p.vx;
    p.y += p.vy;
    p.vx *= 0.97;
    p.vy *= 0.97;
    p.life--;
    if (p.life <= 0) game.particles.splice(i, 1);
  }
  for (let i = game.booms.length - 1; i >= 0; i--) {
    game.booms[i].life++;
    if (game.booms[i].life > game.booms[i].max) game.booms.splice(i, 1);
  }
}

/* =====================================================================
   RENDU
   ===================================================================== */

let dpr = 1;

function resize() {
  const rect = canvas.getBoundingClientRect();
  dpr = Math.min(2, window.devicePixelRatio || 1);
  canvas.width = Math.max(1, Math.round(rect.width * dpr));
  canvas.height = Math.max(1, Math.round(rect.height * dpr));
}

function viewW() { return canvas.width / dpr / zoom(); }
function viewH() { return canvas.height / dpr / zoom(); }
function zoom() {
  const rect = canvas.getBoundingClientRect();
  return clamp(Math.min(rect.width / 1000, rect.height / 660), 0.55, 1.15) || 1;
}

function render() {
  const W = canvas.width, H = canvas.height;
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.fillStyle = '#04060e';
  ctx.fillRect(0, 0, W, H);

  const z = zoom() * dpr;
  ctx.setTransform(z, 0, 0, z, 0, 0);

  const vw = W / z, vh = H / z;

  if (state === 'game' && game.ship) {
    ctx.save();
    const shakeX = game.cam.shake ? rnd(-game.cam.shake, game.cam.shake) : 0;
    const shakeY = game.cam.shake ? rnd(-game.cam.shake, game.cam.shake) : 0;
    ctx.translate(-game.cam.x + vw / 2 + shakeX, -game.cam.y + vh / 2 + shakeY);
    drawSpace(vw, vh);
    drawArena();
    drawCrystals();
    drawEnemies();
    drawBoss();
    drawBullets();
    drawShip(ctx, game.modules, game.ship.x, game.ship.y, game.ship.r, 1, game.time, game.stats, game.thrusting);
    drawParticles();
    drawBooms();
    ctx.restore();
  } else {
    drawMenuSpace(vw, vh);
  }
}

function drawSpace(vw, vh) {
  const g = ctx.createRadialGradient(game.cam.x, game.cam.y, 40, game.cam.x, game.cam.y, Math.max(vw, vh) * 0.8);
  g.addColorStop(0, '#0a1430');
  g.addColorStop(1, '#04060e');
  ctx.fillStyle = g;
  ctx.fillRect(game.cam.x - vw, game.cam.y - vh, vw * 2, vh * 2);

  for (const s of game.stars) {
    const x = s.x + (game.ship.x - game.cam.x) * s.z * 0.25;
    const y = s.y + (game.ship.y - game.cam.y) * s.z * 0.25;
    ctx.globalAlpha = 0.25 + s.z * 0.65;
    ctx.fillStyle = s.z > 0.7 ? '#cfe9ff' : '#7fa6d0';
    ctx.fillRect(x, y, s.s, s.s);
  }
  ctx.globalAlpha = 1;
}

function drawMenuSpace() {
  const W = canvas.width, H = canvas.height;
  const g = ctx.createRadialGradient(W / 2, H * 0.45, 30, W / 2, H * 0.45, Math.max(W, H) * 0.75);
  g.addColorStop(0, '#0b1738');
  g.addColorStop(1, '#04060e');
  ctx.fillStyle = g;
  ctx.fillRect(0, 0, W / (zoom() * dpr), H / (zoom() * dpr));
  const t = performance.now() * 0.02;
  for (let i = 0; i < 120; i++) {
    const x = (i * 137.5) % 1600;
    const y = (i * 93.7) % 900;
    ctx.globalAlpha = 0.2 + ((i % 7) / 7) * 0.7;
    ctx.fillStyle = '#9fc4ee';
    ctx.fillRect(x, y + Math.sin(t + i) * 4, 1.6, 1.6);
  }
  ctx.globalAlpha = 1;
}

function drawArena() {
  ctx.strokeStyle = 'rgba(111,242,255,0.16)';
  ctx.lineWidth = 3;
  ctx.strokeRect(0, 0, game.arena.w, game.arena.h);
  ctx.strokeStyle = 'rgba(111,242,255,0.05)';
  ctx.lineWidth = 14;
  ctx.strokeRect(0, 0, game.arena.w, game.arena.h);
}

function drawCrystals() {
  for (const c of game.crystals) {
    const pulse = 4 + Math.sin(game.time * 0.12 + c.x) * 1.2;
    ctx.save();
    ctx.translate(c.x, c.y);
    ctx.rotate(Math.PI / 4);
    ctx.globalAlpha = c.life < 120 ? 0.4 + 0.6 * (c.life / 120) : 1;
    ctx.fillStyle = '#7fe9ff';
    ctx.shadowColor = '#4fd8ff';
    ctx.shadowBlur = 10;
    ctx.fillRect(-pulse / 2, -pulse / 2, pulse, pulse);
    ctx.restore();
  }
  ctx.shadowBlur = 0;
  ctx.globalAlpha = 1;
}

function drawEnemies() {
  for (const e of game.enemies) {
    const def = ENEMY_TYPES[e.type];
    const spr = IMG[def.sprite];
    ctx.save();
    ctx.translate(e.x, e.y);
    ctx.rotate(e.rot + Math.PI / 2);
    if (spr) {
      const sc = (e.r * 2.35) / Math.max(spr.width, spr.height);
      ctx.drawImage(spr, (-spr.width * sc) / 2, (-spr.height * sc) / 2, spr.width * sc, spr.height * sc);
    } else {
      ctx.fillStyle = '#ff3b62';
      ctx.beginPath();
      ctx.arc(0, 0, e.r, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();

    // œil
    ctx.fillStyle = '#0a0612';
    ctx.beginPath();
    ctx.arc(e.x + Math.cos(e.rot) * e.r * 0.35, e.y + Math.sin(e.rot) * e.r * 0.35, e.r * 0.28, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = '#ffd166';
    ctx.beginPath();
    ctx.arc(e.x + Math.cos(e.rot) * e.r * 0.35, e.y + Math.sin(e.rot) * e.r * 0.35, e.r * 0.11, 0, Math.PI * 2);
    ctx.fill();

    // barre de vie
    if (e.hp < e.maxHp) {
      const w = e.r * 2;
      ctx.fillStyle = 'rgba(0,0,0,0.5)';
      ctx.fillRect(e.x - w / 2, e.y - e.r - 9, w, 3);
      ctx.fillStyle = '#ff5d8f';
      ctx.fillRect(e.x - w / 2, e.y - e.r - 9, w * clamp(e.hp / e.maxHp, 0, 1), 3);
    }
  }
}

function drawBoss() {
  const b = game.boss;
  if (!b || b.dead) return;
  const pulse = 1 + Math.sin(game.time * 0.06) * 0.03;
  ctx.save();
  ctx.translate(b.x, b.y);
  ctx.rotate(b.rot * 0.4);
  const spr = IMG.alien_base;
  if (spr) {
    const sc = (b.r * 2.5 * pulse) / Math.max(spr.width, spr.height);
    ctx.drawImage(spr, (-spr.width * sc) / 2, (-spr.height * sc) / 2, spr.width * sc, spr.height * sc);
  } else {
    ctx.fillStyle = '#5a1230';
    ctx.beginPath();
    ctx.arc(0, 0, b.r, 0, Math.PI * 2);
    ctx.fill();
  }
  ctx.restore();

  const eye = IMG.alien_head;
  if (eye) {
    ctx.save();
    ctx.translate(b.x, b.y + Math.sin(game.time * 0.04) * 4);
    ctx.drawImage(eye, -eye.width * 0.5, -eye.height * 0.5, eye.width, eye.height);
    ctx.restore();
  }
}

function drawBullets() {
  for (const b of game.bullets) {
    ctx.save();
    if (b.kind === 'laser') {
      ctx.strokeStyle = '#6ff2ff';
      ctx.lineWidth = 3;
      ctx.shadowColor = '#6ff2ff';
      ctx.shadowBlur = 12;
      ctx.beginPath();
      ctx.moveTo(b.x, b.y);
      ctx.lineTo(b.x - b.vx * 2.2, b.y - b.vy * 2.2);
      ctx.stroke();
    } else if (b.kind === 'rocket') {
      ctx.translate(b.x, b.y);
      ctx.rotate(Math.atan2(b.vy, b.vx));
      ctx.fillStyle = '#ffc46b';
      ctx.shadowColor = '#ff9d3c';
      ctx.shadowBlur = 12;
      ctx.fillRect(-7, -3, 14, 6);
    } else {
      ctx.fillStyle = '#d9fbff';
      ctx.shadowColor = '#6ff2ff';
      ctx.shadowBlur = 10;
      ctx.beginPath();
      ctx.arc(b.x, b.y, 4, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();
  }

  for (const b of game.enemyBullets) {
    ctx.save();
    ctx.fillStyle = '#ff6b8f';
    ctx.shadowColor = '#ff2e6e';
    ctx.shadowBlur = 12;
    ctx.beginPath();
    ctx.arc(b.x, b.y, 5, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }
}

function drawParticles() {
  for (const p of game.particles) {
    const a = p.life / p.max;
    ctx.globalAlpha = a;
    if (p.text) {
      ctx.fillStyle = p.c;
      ctx.font = '600 13px ui-monospace, monospace';
      ctx.fillText(p.text, p.x, p.y);
    } else {
      ctx.fillStyle = p.c;
      ctx.beginPath();
      ctx.arc(p.x, p.y, p.r * (0.4 + a * 0.6), 0, Math.PI * 2);
      ctx.fill();
    }
  }
  ctx.globalAlpha = 1;
}

function drawBooms() {
  for (const b of game.booms) {
    const idx = Math.min(EXPLOSION.length - 1, Math.floor((b.life / b.max) * EXPLOSION.length));
    const spr = IMG[EXPLOSION[idx]];
    if (!spr) continue;
    const sc = (b.r * 3 * b.scale) / Math.max(spr.width, spr.height);
    ctx.save();
    ctx.globalAlpha = 1 - b.life / b.max;
    ctx.drawImage(spr, b.x - (spr.width * sc) / 2, b.y - (spr.height * sc) / 2, spr.width * sc, spr.height * sc);
    ctx.restore();
  }
  ctx.globalAlpha = 1;
}

/* ---------- HUD ---------- */
function updateHud() {
  const st = game.stats;
  const hpPct = clamp(st.hp / Math.max(1, st.maxHp), 0, 1);
  el.hpFill.style.width = (hpPct * 100).toFixed(1) + '%';
  el.hpFill.style.background = hpPct < 0.3
    ? 'linear-gradient(90deg, #ff4d4d, #ff8a4d)'
    : 'linear-gradient(90deg, #2ee9c6, #6ff2ff)';
  el.hpText.textContent = `${Math.max(0, Math.ceil(st.hp))} / ${st.maxHp}`;

  const fPct = clamp(game.ship.fuel / Math.max(1, game.ship.fuelMax), 0, 1);
  el.fuelFill.style.width = (fPct * 100).toFixed(1) + '%';
  el.fuelFill.classList.toggle('low', fPct < 0.25);

  el.hudLevel.textContent = 'SECTEUR ' + game.sector;
  el.hudKills.textContent = game.boss ? 'AMIRAL' : `VAGUE ${Math.min(game.waveIndex + 1, game.waves.length)} / ${game.waves.length}`;
  el.hudGems.textContent = save.gems + game.earned;

  if (game.boss) {
    el.bossFill.style.width = clamp(game.boss.hp / game.boss.maxHp, 0, 1) * 100 + '%';
  }
}

/* =====================================================================
   DÉMARRAGE
   ===================================================================== */

let last = 0;
let acc = 0;

function loop(now) {
  requestAnimationFrame(loop);
  if (!last) last = now;
  let dt = now - last;
  last = now;
  if (dt > 250) dt = 250;
  acc += dt;

  if (state === 'game' && !game.paused) {
    let steps = 0;
    while (acc >= 16.6667 && steps < 4) {
      update();
      acc -= 16.6667;
      steps++;
    }
  } else {
    acc = 0;
  }
  render();
}

/* ---------- Boutons ---------- */
document.getElementById('btnStart').addEventListener('click', () => {
  openHangar();
});

document.getElementById('btnLaunch').addEventListener('click', () => {
  const st = gridStats(save.modules);
  if (st.cabins === 0) return;
  if (!st.guns) {
    flash('Pose au moins une tourelle avant de partir');
    return;
  }
  if (st.fuelMax <= 0) {
    flash('Pose un réservoir : sans carburant, aucune poussée');
    return;
  }
  startMission();
});

document.getElementById('btnReset').addEventListener('click', () => {
  if (!confirm('Repartir de zéro ? Cristaux et vaisseau seront perdus.')) return;
  save = newSave();
  persist();
  selectedType = 10;
  refreshHangar();
});

document.getElementById('btnResultPrimary').addEventListener('click', () => {
  screens.result.classList.add('hidden');
  openHangar();
});

document.getElementById('btnResultSecondary').addEventListener('click', (e) => {
  if (e.currentTarget.dataset.action === 'reset') {
    save = newSave();
    persist();
    selectedType = 10;
  }
  screens.result.classList.add('hidden');
  openHangar();
});

document.getElementById('btnResume').addEventListener('click', () => {
  game.paused = false;
  screens.pause.classList.add('hidden');
});

document.getElementById('btnAbandon').addEventListener('click', () => {
  game.paused = false;
  screens.pause.classList.add('hidden');
  endMission(false);
});

window.addEventListener('resize', () => {
  resize();
  drawHangar();
});

document.addEventListener('visibilitychange', () => {
  if (document.hidden && state === 'game' && !game.paused) {
    game.paused = true;
    screens.pause.classList.remove('hidden');
  }
});

/* ---------- Init ---------- */
loadSprites().then(() => {
  resize();
  syncModeButtons();
  refreshHangar();
  requestAnimationFrame(loop);
});
