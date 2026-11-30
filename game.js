/* লাল বীর (Lal Bir) - game engine, level data and rendering.
   Custom 2D physics: circle player vs. AABB solids, dynamic crates, pendulum hammers.
   Everything (graphics + Web Audio synth) is offline. To add a level: append to LEVELS. */
'use strict';
(() => {
// ---------- Constants & helpers ----------
const G = 520, H = 640, VIEW_H = 520;           // ground line, world height, visible height
const R = 18, GRAV = 1800, MAXV = 270, JUMP = 690;
const $ = id => document.getElementById(id);
const bn = n => String(n).replace(/\d/g, d => '০১২৩৪৫৬৭৮৯'[d]);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const mod = (a, n) => ((a % n) + n) % n;
const cv = $('c'), ctx = cv.getContext('2d');
let scale = 1, VW = 900;
function resize() {
  const d = Math.min(window.devicePixelRatio || 1, 2);
  cv.width = innerWidth * d; cv.height = innerHeight * d;
  scale = cv.height / VIEW_H; VW = cv.width / scale;
}
addEventListener('resize', resize); resize();

// ---------- Audio (synthesized, no files) ----------
let AC = null, muted = false;
function tone(f, d, type = 'square', v = 0.12, slide = 0, delay = 0) {
  if (muted) return;
  try {
    AC = AC || new (window.AudioContext || window.webkitAudioContext)();
    const t = AC.currentTime + delay, o = AC.createOscillator(), g = AC.createGain();
    o.type = type; o.frequency.setValueAtTime(f, t);
    if (slide) o.frequency.exponentialRampToValueAtTime(Math.max(30, f + slide), t + d);
    g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(0.001, t + d);
    o.connect(g); g.connect(AC.destination); o.start(t); o.stop(t + d);
  } catch (e) { /* audio unavailable */ }
}
const SFX = {
  jump: () => tone(300, .18, 'square', .1, 500),
  bounce: () => tone(200, .2, 'sine', .2, 600),
  key: () => { tone(700, .1); tone(1000, .15, 'square', .1, 0, .1); },
  star: () => tone(900, .12, 'triangle', .15, 400),
  hit: () => tone(160, .25, 'sawtooth', .15, -90),
  defeat: () => tone(420, .12, 'square', .12, -250),
  boom: () => { tone(90, .7, 'sawtooth', .25, -60); tone(200, .5, 'square', .1, -150); },
  win: () => [523, 659, 784, 1046].forEach((f, i) => tone(f, .22, 'triangle', .15, 0, i * .12)),
  splash: () => tone(500, .3, 'sine', .12, -350)
};

// ---------- Level data ----------
// solids [x,y,w,h]; water [x,y,w,h]; crates [x,y]; stars [x,y]; keys [x,y,id]; gates [x,y,w,h,id]
// boosts [x,y,w,h,dx,dy]; enemies {x,x0,x1,type?,y0?,y1?}; hammers {x,y,len,amp,sp}; lasers {x,y,len,a0,w}
const gr = (x, w) => [x, G, w, H - G];
const LEVELS = [
  { name: 'প্রান্তর', theme: 0, W: 3200, start: [80, G - 30],
    solids: [gr(0, 700), gr(830, 480), gr(1450, 420), gr(2000, 500), gr(2630, 570), [1000, 410, 140, 20], [1560, 390, 120, 20]],
    water: [[700, G + 10, 130, H], [1310, G + 10, 140, H], [1870, G + 10, 130, H], [2500, G + 10, 130, H]],
    crates: [[350, G - 40], [2200, G - 40], [2200, G - 80]],
    boosts: [[2380, G - 12, 80, 12, 1, 0]],
    stars: [[300, G - 80], [900, G - 60], [1070, 370], [1620, 350], [1700, G - 60], [2260, G - 140], [2560, G - 100], [2900, G - 60]],
    goal: [3100, G - 60] },
  { name: 'বন', theme: 1, W: 3600, start: [80, G - 30],
    solids: [gr(0, 800), gr(900, 900), gr(1900, 700), gr(2700, 900), [1100, 400, 160, 20], [2300, 390, 160, 20]],
    water: [[800, G + 10, 100, H], [1800, G + 10, 100, H], [2600, G + 10, 100, H]],
    crates: [[500, G - 40]],
    boosts: [[690, G - 12, 90, 12, 1, 0]],
    enemies: [{ x: 1250, x0: 1000, x1: 1600 }, { x: 2100, x0: 1950, x1: 2450 }, { x: 2900, x0: 2750, x1: 3300 },
              { type: 'drop', x: 1500, y0: G - 300, y1: G - 34 }],
    hammers: [{ x: 1700, y: G - 270, len: 225, amp: .9, sp: 1.7 }, { x: 3300, y: G - 270, len: 225, amp: .9, sp: 1.5 }],
    stars: [[600, G - 80], [1180, 360], [1400, G - 100], [1950, G - 60], [2380, 350], [2780, G - 60], [3300, G - 130]],
    goal: [3500, G - 60] },
  { name: 'গুহা', theme: 2, W: 3600, start: [80, G - 30],
    solids: [[0, 0, 3600, 70], gr(0, 600), [600, G - 40, 160, 160], [760, G - 80, 160, 200], [920, G - 120, 200, 240],
             [1120, G - 80, 160, 200], [1280, G - 40, 160, 160], gr(1440, 600), gr(2160, 1440)],
    water: [[2040, G + 10, 120, H]],
    crates: [[1700, G - 40]],
    keys: [[1020, G - 165, 'a']],
    gates: [[3000, 70, 30, G - 70, 'a']],
    enemies: [{ x: 1550, x0: 1480, x1: 1950 }, { x: 2400, x0: 2200, x1: 2900 }, { x: 3200, x0: 3050, x1: 3450 }],
    stars: [[300, G - 60], [690, G - 100], [1210, G - 140], [1750, G - 100], [2100, G - 110], [2600, G - 60]],
    goal: [3480, G - 60] },
  { name: 'লেজার ঘাঁটি', theme: 3, W: 3400, start: [80, G - 30],
    solids: [gr(0, 300), [380, G - 40, 140, 20], [600, G - 80, 120, 20], [820, G - 40, 120, 20], [1050, G - 100, 120, 20],
             [1300, G - 60, 200, 20], [1600, G - 120, 120, 20], [1840, G - 60, 140, 20], [2080, G - 100, 200, 20],
             [2400, G - 60, 120, 20], [2640, G - 100, 160, 20], gr(2900, 500)],
    water: [[0, G + 60, 3400, H]],
    boosts: [[200, G - 12, 80, 12, 1, 0]],
    lasers: [{ x: 960, y: G - 170, len: 130, a0: 0, w: 1.2 }, { x: 1400, y: G - 190, len: 150, a0: 2, w: -1.3 },
             { x: 1780, y: G - 200, len: 130, a0: 1, w: 1.4 }, { x: 2340, y: G - 170, len: 140, a0: 3, w: -1.2 },
             { x: 2780, y: G - 150, len: 130, a0: 0, w: 1.5 }],
    stars: [[450, G - 90], [660, G - 130], [1110, G - 150], [1400, G - 110], [1660, G - 170], [2180, G - 150], [2700, G - 150]],
    goal: [3300, G - 60] },
  { name: 'বস যুদ্ধ', theme: 4, W: 1400, start: [100, G - 30],
    solids: [gr(0, 1400), [0, 0, 30, H], [1370, 0, 30, H], [250, G - 120, 160, 20], [990, G - 120, 160, 20], [620, G - 210, 160, 20]],
    crates: [[560, G - 40]],
    stars: [[330, G - 160], [700, G - 250], [1070, G - 160]],
    boss: { x: 1000 }, goalAfter: [700, G - 60] }
];
const THEMES = [
  { sky: ['#6ec6ff', '#e3f5ff'], dirt: '#8b5a2b', top: '#4caf50', water: 'rgba(40,140,235,.75)' },
  { sky: ['#a8e6a1', '#eaf9c9'], dirt: '#6b4423', top: '#2e8b3a', water: 'rgba(30,120,200,.75)' },
  { sky: ['#16101f', '#2c2338'], dirt: '#4d4260', top: '#7d6e94', water: 'rgba(40,110,200,.75)' },
  { sky: ['#262a36', '#4b5060'], dirt: '#505566', top: '#8f96a8', water: 'rgba(90,230,60,.7)' },
  { sky: ['#04051a', '#1b1048'], dirt: '#2f2160', top: '#8a6bff', water: 'rgba(160,60,255,.7)' }
];

// ---------- State ----------
let S = null, P = null, lives = 3, shake = 0, jumpBuf = 0, parts = [], proj = [], hasKey = {};
const cam = { x: 0, y: 0 }, inp = { l: 0, r: 0, j: 0 };
let unlocked = 1;
try { unlocked = Math.max(1, +localStorage.getItem('lalbir_u') || 1); } catch (e) {}

function load(i) {
  const d = LEVELS[i], rect = r => ({ x: r[0], y: r[1], w: r[2], h: r[3] });
  S = { i, d, state: 'play', t: 0,
    solids: d.solids.map(rect), water: (d.water || []).map(rect),
    crates: (d.crates || []).map(c => ({ x: c[0], y: c[1], w: 40, h: 40, vx: 0, vy: 0 })),
    stars: (d.stars || []).map(s => ({ x: s[0], y: s[1], got: false })),
    keys: (d.keys || []).map(k => ({ x: k[0], y: k[1], id: k[2], got: false })),
    gates: (d.gates || []).map(g => ({ x: g[0], y: g[1], w: g[2], h: g[3], id: g[4], open: false })),
    boosts: (d.boosts || []).map(b => ({ x: b[0], y: b[1], w: b[2], h: b[3], dx: b[4], dy: b[5] })),
    enemies: (d.enemies || []).map(e => ({ type: e.type || 'patrol', x: e.x, x0: e.x0, x1: e.x1, y0: e.y0, y1: e.y1,
      y: e.type === 'drop' ? e.y0 : G - 34, w: 34, h: 34, dir: 1, dead: false, vy: 0, fall: false, wait: 0 })),
    hammers: (d.hammers || []).map(h => ({ ...h })), lasers: (d.lasers || []).map(l => ({ ...l })),
    boss: d.boss ? { x: d.boss.x, y: G - 90, w: 90, h: 90, hp: 5, max: 5, vx: 0, vy: 0, inv: 0, jump: 3, fire: 2.5, ground: false } : null,
    goal: d.goal ? { x: d.goal[0], y: d.goal[1], w: 30, h: 60 } : null };
  P = { x: d.start[0], y: d.start[1], vx: 0, vy: 0, rot: 0, ground: false, coy: 0, inv: 0, gt: 0,
        safe: { x: d.start[0], y: d.start[1] }, mood: 'n' };
  proj = []; parts = []; hasKey = {}; lives = 3; shake = 0; jumpBuf = 0;
  inp.l = inp.r = inp.j = 0;
  cam.x = clamp(P.x - VW / 2, 0, Math.max(0, d.W - VW)); cam.y = H - VIEW_H;
  hud();
}

// ---------- Physics helpers ----------
function circRect(p, r) {                      // circle (player) vs rect -> push-out info
  const cx = clamp(p.x, r.x, r.x + r.w), cy = clamp(p.y, r.y, r.y + r.h);
  const dx = p.x - cx, dy = p.y - cy, d2 = dx * dx + dy * dy;
  if (d2 >= R * R) return null;
  if (d2 === 0) return { nx: 0, ny: -1, pen: p.y - r.y + R };
  const d = Math.sqrt(d2); return { nx: dx / d, ny: dy / d, pen: R - d };
}
const overlap = (a, b) => a.x < b.x + b.w && a.x + a.w > b.x && a.y < b.y + b.h && a.y + a.h > b.y;
function segDist(px, py, x1, y1, x2, y2) {
  const dx = x2 - x1, dy = y2 - y1, t = clamp(((px - x1) * dx + (py - y1) * dy) / (dx * dx + dy * dy), 0, 1);
  return Math.hypot(px - (x1 + t * dx), py - (y1 + t * dy));
}
const inWater = (x, y) => S.water.some(w => x > w.x && x < w.x + w.w && y > w.y);
const statics = () => S.solids.concat(S.gates.filter(g => !g.open));

function push(f) {
  if (!f) return;
  P.x += f.nx * f.pen; P.y += f.ny * f.pen;
  const vn = P.vx * f.nx + P.vy * f.ny;
  if (vn < 0) { P.vx -= vn * f.nx; P.vy -= vn * f.ny; }
  if (f.ny < -.5) P.ground = true;
}
function crateCollide(c, axis) {              // rect-vs-rect resolution for crates
  for (const o of statics().concat(S.crates)) {
    if (o === c || !overlap(c, o)) continue;
    const left = c.x + c.w / 2 < o.x + o.w / 2, above = c.y + c.h / 2 < o.y + o.h / 2;
    if (axis === 'x') { c.x = left ? o.x - c.w : o.x + o.w; c.vx = 0; }
    else if (above) { c.y = o.y - c.h; c.vy = 0; c.ground = true; } else { c.y = o.y + o.h; c.vy = 0; }
  }
}
function collide() {
  const obs = statics();
  for (let k = 0; k < 3; k++) {
    for (const r of obs) push(circRect(P, r));
    for (const c of S.crates) {
      let f = circRect(P, c); if (!f) continue;
      if (Math.abs(f.nx) > .7) { c.x -= f.nx * f.pen; crateCollide(c, 'x'); f = circRect(P, c); }  // push crate sideways
      push(f);
    }
  }
}

// ---------- Effects ----------
function burst(x, y, col, n) {
  for (let i = 0; i < n; i++) parts.push({ x, y, vx: Math.random() * 360 - 180, vy: -Math.random() * 320,
    life: .5 + Math.random() * .7, col, s: 3 + Math.random() * 5 });
}
function hud() {
  $('hLives').textContent = '♥'.repeat(Math.max(0, lives)) + '♡'.repeat(Math.max(0, 3 - lives));
  $('hLevel').textContent = 'লেভেল ' + bn(S.i + 1);
  const got = S.stars.filter(s => s.got).length;
  $('hStars').textContent = '★ ' + bn(got) + '/' + bn(S.stars.length);
  $('hKey').textContent = S.keys.length ? (S.keys.every(k => k.got) ? '🗝️ ✔' : '🗝️ ✗') : '';
}
function hurt(dir) {                         // lose a life, knock back, short invulnerability
  if (P.inv > 0 || S.state !== 'play') return;
  lives--; P.inv = 1.6; SFX.hit(); shake = 10; burst(P.x, P.y, '#ff5a5a', 12);
  P.vy = -380; P.vx = dir * 300; hud(); if (lives <= 0) gameOver();
}
function drown() {
  SFX.splash(); burst(P.x, P.y, '#4af', 18); lives--; shake = 8; hud();
  if (lives <= 0) return gameOver();
  P.x = P.safe.x; P.y = P.safe.y - 5; P.vx = P.vy = 0; P.inv = 1.8;
}
function kill(e) { e.dead = true; burst(e.x + 17, e.y + 17, '#333', 14); SFX.defeat(); }
function gameOver() { S.state = 'over'; setTimeout(() => { if (S.state === 'over') show('over'); }, 700); }
function win() {
  S.state = 'won'; SFX.win();
  for (let i = 0; i < 4; i++) burst(P.x, P.y - 20, ['#ffd23f', '#ff5a5a', '#7cf', '#9f6'][i], 20);
  unlocked = Math.max(unlocked, Math.min(LEVELS.length, S.i + 2));
  try { localStorage.setItem('lalbir_u', unlocked); } catch (e) {}
  setTimeout(() => {
    if (S.state !== 'won') return;
    const got = S.stars.filter(s => s.got).length;
    $('cSum').textContent = '★ ' + bn(got) + ' / ' + bn(S.stars.length) + ' তারা';
    $('bNext').classList.toggle('hidden', S.i >= LEVELS.length - 1);
    show('complete');
  }, 1000);
}

// ---------- Update ----------
function stepPlayer(dt, play) {
  const p = P, ax = play ? inp.r - inp.l : 0;
  if (ax) {
    if (Math.abs(p.vx) < MAXV || Math.sign(p.vx) !== ax) p.vx += ax * (p.ground ? 2400 : 1500) * dt;
    else p.vx -= Math.sign(p.vx) * 300 * dt;               // slowly shed boost speed
  } else p.vx *= Math.pow(p.ground ? .03 : .4, dt);
  p.coy = p.ground ? .1 : p.coy - dt; jumpBuf -= dt;        // coyote time + jump buffer
  if (play && jumpBuf > 0 && p.coy > 0) { p.vy = -JUMP; p.coy = 0; jumpBuf = 0; SFX.jump(); burst(p.x, p.y + R, '#fff', 5); }
  p.vy = Math.min(p.vy + GRAV * dt, 950);
  const n = Math.ceil(Math.max(Math.abs(p.vx), Math.abs(p.vy)) * dt / 10) || 1;
  p.ground = false;
  for (let i = 0; i < n; i++) { p.x += p.vx * dt / n; p.y += p.vy * dt / n; collide(); }
  p.x = clamp(p.x, R, S.d.W - R); p.rot += p.vx * dt / R; p.inv -= dt;
  if (p.ground) { p.gt += dt; if (p.gt > .6) p.safe = { x: p.x, y: p.y }; } else p.gt = 0;
}

function update(dt) {
  S.t += dt; shake = Math.max(0, shake - dt * 30);
  const play = S.state === 'play';
  // crates
  for (const c of S.crates) {
    c.vy = Math.min(c.vy + GRAV * dt, 950); c.vx *= Math.pow(c.ground ? .002 : .5, dt);
    c.x += c.vx * dt; crateCollide(c, 'x'); c.ground = false; c.y += c.vy * dt; crateCollide(c, 'y');
    if (inWater(c.x + 20, c.y + 20) || c.y > H + 100) c.dead = true;
  }
  S.crates = S.crates.filter(c => !c.dead);
  stepPlayer(dt, play);
  if (play && (P.y > H + 80 || inWater(P.x, P.y + 6))) drown();

  // pickups
  for (const s of S.stars) if (!s.got && Math.hypot(P.x - s.x, P.y - s.y) < R + 12) { s.got = true; SFX.star(); burst(s.x, s.y, '#ffd23f', 8); hud(); }
  for (const k of S.keys) if (!k.got && Math.hypot(P.x - k.x, P.y - k.y) < R + 14) {
    k.got = true; SFX.key(); hasKey[k.id] = 1; S.gates.forEach(g => { if (g.id === k.id) { g.open = true; burst(g.x + 15, g.y + g.h / 2, '#c9f', 20); } }); hud();
  }
  for (const b of S.boosts) if (play && circRect(P, b)) {
    if (b.dx) P.vx = b.dx * 520; if (b.dy) P.vy = b.dy * -820; if (!b.cd || S.t > b.cd) { SFX.bounce(); b.cd = S.t + .5; }
  }

  // enemies
  for (const e of S.enemies) {
    if (e.dead) continue;
    if (e.type === 'patrol') {
      e.x += e.dir * 70 * dt;
      if (e.x < e.x0) { e.x = e.x0; e.dir = 1; } if (e.x > e.x1) { e.x = e.x1; e.dir = -1; }
    } else {                                   // 'drop' enemy: falls when the player is below
      if (!e.fall && e.wait <= 0 && Math.abs(P.x - (e.x + 17)) < 90 && e.y <= e.y0 + 1) e.fall = true;
      if (e.fall) { e.vy = Math.min(e.vy + 2400 * dt, 900); e.y += e.vy * dt;
        if (e.y >= e.y1) { e.y = e.y1; e.fall = false; e.vy = 0; e.wait = 1; shake = 5; } }
      else { if (e.wait > 0) e.wait -= dt; else e.y = Math.max(e.y0, e.y - 120 * dt); }
    }
    const f = play && circRect(P, e);
    if (f) { if (P.vy > 0 && f.ny < -.3) { kill(e); P.vy = -540; SFX.bounce(); } else hurt(Math.sign(P.x - (e.x + 17)) || 1); }
    for (const c of S.crates) if (!e.dead && overlap(c, e) && (Math.abs(c.vx) > 130 || c.vy > 200)) kill(e);
  }

  // hammers: knock player/crates, kill enemies
  for (const h of S.hammers) {
    const a = h.amp * Math.sin(S.t * h.sp), ad = h.amp * h.sp * Math.cos(S.t * h.sp);
    h.a = a; h.tx = h.x + Math.sin(a) * h.len; h.ty = h.y + Math.cos(a) * h.len;
    const tvx = Math.cos(a) * h.len * ad, hr = 26;
    if (play && Math.hypot(P.x - h.tx, P.y - h.ty) < hr + R) {
      P.vx = clamp(tvx * 1.1, -520, 520); P.vy = Math.min(P.vy, -150);
      if (!h.cd || S.t > h.cd) { SFX.bounce(); h.cd = S.t + .4; }
    }
    for (const e of S.enemies) if (!e.dead && Math.hypot(e.x + 17 - h.tx, e.y + 17 - h.ty) < hr + 20) kill(e);
    for (const c of S.crates) if (Math.hypot(c.x + 20 - h.tx, c.y + 20 - h.ty) < hr + 25) { c.vx = tvx; c.vy = -200; }
  }

  // rotating lasers
  for (const l of S.lasers) {
    l.cur = (l.a0 || 0) + S.t * l.w;
    l.ex = l.x + Math.cos(l.cur) * l.len; l.ey = l.y + Math.sin(l.cur) * l.len;
    if (play && segDist(P.x, P.y, l.x, l.y, l.ex, l.ey) < R - 2) hurt(Math.sign(P.x - l.x) || 1);
  }

  // boss
  const b = S.boss;
  if (b) {
    b.inv -= dt; b.vy = Math.min(b.vy + GRAV * dt, 950);
    const dx = P.x - (b.x + 45), rage = 1 - b.hp / b.max;
    b.vx = Math.abs(dx) < 20 ? 0 : Math.sign(dx) * (60 + rage * 90);
    b.x = clamp(b.x + b.vx * dt, 40, S.d.W - 130); b.y += b.vy * dt;
    if (b.y + b.h >= G) { if (!b.ground && b.vy > 300) shake = 8; b.y = G - b.h; b.vy = 0; b.ground = true; } else b.ground = false;
    b.jump -= dt; if (b.jump <= 0 && b.ground) { b.vy = -760; b.jump = 2.5 + Math.random() * 1.5; }
    b.fire -= dt;
    if (b.fire <= 0) {                           // shoot a projectile at the player
      const sx = b.x + 45, sy = b.y + 35, d = Math.hypot(P.x - sx, P.y - sy) || 1;
      proj.push({ x: sx, y: sy, vx: (P.x - sx) / d * 240, vy: (P.y - sy) / d * 240, life: 4 });
      b.fire = 2.6 - rage * 1.2; tone(120, .2, 'sawtooth', .12, 200);
    }
    const f = play && circRect(P, b);
    if (f) {
      if (P.vy > 0 && f.ny < -.3) {
        P.vy = -640;
        if (b.inv <= 0) {
          b.hp--; b.inv = 1; shake = 16; SFX.hit(); burst(b.x + 45, b.y, '#ff8a3d', 20);
          if (b.hp <= 0) {
            SFX.boom(); shake = 32; for (let i = 0; i < 4; i++) burst(b.x + 45, b.y + 45, ['#ff8a3d', '#ffd23f', '#f33', '#fff'][i], 25);
            S.boss = null; const ga = S.d.goalAfter; S.goal = { x: ga[0], y: ga[1], w: 30, h: 60 };
          }
        }
      } else hurt(Math.sign(P.x - (b.x + 45)) || 1);
    }
  }
  for (const q of proj) {
    q.x += q.vx * dt; q.y += q.vy * dt; q.life -= dt;
    if (play && Math.hypot(P.x - q.x, P.y - q.y) < R + 9) { hurt(Math.sign(q.vx) || 1); q.life = 0; burst(q.x, q.y, '#f80', 6); }
  }
  proj = proj.filter(q => q.life > 0);

  // goal
  if (play && S.goal && circRect(P, S.goal)) win();

  // face mood
  const near = S.enemies.some(e => !e.dead && Math.hypot(e.x + 17 - P.x, e.y + 17 - P.y) < 100) ||
    S.lasers.some(l => segDist(P.x, P.y, l.x, l.y, l.ex, l.ey) < 60) || proj.length > 0 ||
    (S.boss && Math.hypot(S.boss.x + 45 - P.x, S.boss.y + 45 - P.y) < 150);
  P.mood = S.state === 'won' ? 'happy' : (P.vy > 420 || near) ? 'surp' : 'det';

  for (const q of parts) { q.vy += 900 * dt; q.x += q.vx * dt; q.y += q.vy * dt; q.life -= dt; }
  parts = parts.filter(q => q.life > 0);

  // camera
  const W = S.d.W, tx = P.x - VW / 2 + P.vx * .25, ty = P.y - VIEW_H * .6, k = Math.min(1, dt * 5);
  cam.x += (tx - cam.x) * k; cam.y += (ty - cam.y) * k;
  cam.x = W < VW ? -(VW - W) / 2 : clamp(cam.x, 0, W - VW); cam.y = clamp(cam.y, 0, H - VIEW_H);
}

// ---------- Rendering ----------
function ridge(col, f, base, amp, w, shape) {
  ctx.fillStyle = col; ctx.beginPath(); ctx.moveTo(0, VIEW_H);
  for (let x = 0; x <= VW + 20; x += 20) {
    const wx = x + cam.x * f; let y;
    if (shape === 'hill') y = base - amp * (.5 + .5 * Math.sin(wx / w) * Math.cos(wx / (w * 2.3)));
    else if (shape === 'tree') y = base - amp * (1 - Math.abs(mod(wx, w) / w * 2 - 1));
    else y = base - amp * ((Math.floor(wx / w) * 37) % 5) / 4;
    ctx.lineTo(x, y);
  }
  ctx.lineTo(VW + 20, VIEW_H); ctx.fill();
}
function bg() {
  const t = S.d.theme, T = THEMES[t], g = ctx.createLinearGradient(0, 0, 0, VIEW_H);
  g.addColorStop(0, T.sky[0]); g.addColorStop(1, T.sky[1]); ctx.fillStyle = g; ctx.fillRect(0, 0, VW, VIEW_H);
  if (t === 0) {
    ctx.fillStyle = '#fffc';
    for (let i = 0; i < 6; i++) { const x = mod(i * 260 - cam.x * .1, VW + 200) - 100, y = 50 + (i % 3) * 40;
      ctx.beginPath(); ctx.ellipse(x, y, 50, 16, 0, 0, 7); ctx.fill(); ctx.beginPath(); ctx.ellipse(x + 28, y - 8, 32, 14, 0, 0, 7); ctx.fill(); }
    ridge('#8fd48a', .2, 430, 70, 170, 'hill'); ridge('#5fb563', .4, 490, 50, 110, 'hill');
  } else if (t === 1) { ridge('#4ea85a', .25, 430, 110, 90, 'tree'); ridge('#2c6e3a', .45, 490, 120, 70, 'tree'); }
  else if (t === 2) {
    ridge('#2a2038', .25, 450, 80, 150, 'hill'); ctx.fillStyle = '#1a1226';
    for (let i = -1; i < VW / 70 + 2; i++) { const x = i * 70 - mod(cam.x * .5, 70), idx = Math.floor((i * 70 + cam.x * .5) / 70);
      ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x + 40, 0); ctx.lineTo(x + 20, 50 + mod(idx * 7, 5) * 16); ctx.fill(); }
  } else if (t === 3) { ridge('#3a3d4a', .3, 440, 120, 90, 'bld'); ridge('#2a2c36', .5, 490, 100, 60, 'bld'); }
  else {
    for (let i = 0; i < 90; i++) {
      const x = mod(i * 137.5 - cam.x * (.03 + (i % 3) * .03), VW), y = (i * 53) % (VIEW_H - 60);
      ctx.globalAlpha = .5 + .5 * Math.sin(S.t * 2 + i); ctx.fillStyle = '#fff'; ctx.fillRect(x, y, 2 + i % 2, 2 + i % 2);
    }
    ctx.globalAlpha = 1; ctx.fillStyle = '#6a3fd0'; ctx.beginPath(); ctx.arc(VW * .75 - cam.x * .05, 130, 55, 0, 7); ctx.fill();
    ctx.fillStyle = '#8a5cf0'; ctx.beginPath(); ctx.arc(VW * .75 - cam.x * .05 - 14, 116, 40, 0, 7); ctx.fill();
    ridge('#140c30', .3, 500, 60, 140, 'hill');
  }
}
function starShape(x, y, r, col) {
  ctx.beginPath();
  for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i * Math.PI / 5, rr = i % 2 ? r * .45 : r; ctx.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr); }
  ctx.closePath(); ctx.fillStyle = col; ctx.fill(); ctx.strokeStyle = '#b8860b'; ctx.lineWidth = 1.5; ctx.stroke();
}
function drawSolid(r, T) {
  if (r.x > cam.x + VW || r.x + r.w < cam.x) return;
  ctx.fillStyle = T.dirt; ctx.fillRect(r.x, r.y, r.w, r.h);
  ctx.fillStyle = 'rgba(0,0,0,.18)';                         // rocky specks in the dirt
  const n = Math.floor(r.w * r.h / 1500);
  for (let i = 0; i < n; i++) {
    const hx = Math.sin(i * 12.9 + r.x) * 43758.5, hy = Math.sin(i * 78.2 + r.y) * 24634.6;
    ctx.beginPath(); ctx.ellipse(r.x + (hx - Math.floor(hx)) * r.w, r.y + 10 + (hy - Math.floor(hy)) * (r.h - 10), 5, 3.5, 0, 0, 7); ctx.fill();
  }
  ctx.fillStyle = T.top; ctx.fillRect(r.x, r.y === 0 ? r.h - 9 : r.y, r.w, 9);   // grass / surface strip
}
function drawEnemy(x, y, w, h) {
  const u = w / 34;
  ctx.fillStyle = '#22222a'; ctx.fillRect(x, y, w, h); ctx.strokeStyle = '#000'; ctx.lineWidth = 2; ctx.strokeRect(x, y, w, h);
  ctx.fillStyle = '#e53935'; ctx.fillRect(x, y + 8 * u, w, 6 * u); ctx.fillRect(x - 9 * u, y + 10 * u, 10 * u, 4 * u);  // headband
  ctx.fillStyle = '#fff';
  ctx.beginPath(); ctx.moveTo(x + 5 * u, y + 17 * u); ctx.lineTo(x + 15 * u, y + 21 * u); ctx.lineTo(x + 14 * u, y + 27 * u); ctx.lineTo(x + 5 * u, y + 25 * u); ctx.fill();
  ctx.beginPath(); ctx.moveTo(x + w - 5 * u, y + 17 * u); ctx.lineTo(x + w - 15 * u, y + 21 * u); ctx.lineTo(x + w - 14 * u, y + 27 * u); ctx.lineTo(x + w - 5 * u, y + 25 * u); ctx.fill();
  ctx.fillStyle = '#c00'; ctx.fillRect(x + 9 * u, y + 22 * u, 4 * u, 4 * u); ctx.fillRect(x + w - 13 * u, y + 22 * u, 4 * u, 4 * u);
}
function drawPlayer() {
  const p = P; ctx.save(); ctx.translate(p.x, p.y);
  if (p.inv > 0 && Math.floor(S.t * 20) % 2) ctx.globalAlpha = .4;
  ctx.save(); ctx.rotate(p.rot);                                // body rotates as it rolls
  const g = ctx.createRadialGradient(-6, -7, 2, 0, 0, R); g.addColorStop(0, '#ff7b7b'); g.addColorStop(1, '#c40000');
  ctx.fillStyle = g; ctx.beginPath(); ctx.arc(0, 0, R, 0, 7); ctx.fill(); ctx.strokeStyle = '#6a0000'; ctx.lineWidth = 2.5; ctx.stroke();
  ctx.fillStyle = '#ffffff55'; ctx.beginPath(); ctx.ellipse(-7, -9, 5, 3, -.6, 0, 7); ctx.fill();
  ctx.fillStyle = '#9a0000'; ctx.beginPath(); ctx.arc(9, 8, 3.5, 0, 7); ctx.fill();
  ctx.restore();
  const m = p.mood, lx = clamp(p.vx / MAXV, -1, 1) * 2, ly = clamp(p.vy / 900, -1, 1) * 2;
  ctx.strokeStyle = '#300'; ctx.lineWidth = 2; ctx.lineCap = 'round';
  if (m === 'happy') {
    ctx.beginPath(); ctx.arc(-6, -3, 4, Math.PI, 0); ctx.stroke(); ctx.beginPath(); ctx.arc(6, -3, 4, Math.PI, 0); ctx.stroke();
    ctx.beginPath(); ctx.arc(0, 4, 6, .1, Math.PI - .1); ctx.stroke();
  } else {
    const rx = m === 'surp' ? 6 : 5, ry = m === 'surp' ? 7.5 : 6.5;
    ctx.fillStyle = '#fff'; for (const ex of [-6, 6]) { ctx.beginPath(); ctx.ellipse(ex, -4, rx, ry, 0, 0, 7); ctx.fill(); ctx.stroke(); }
    ctx.fillStyle = '#111'; for (const ex of [-6, 6]) { ctx.beginPath(); ctx.arc(ex + lx, -4 + ly, m === 'surp' ? 2 : 2.8, 0, 7); ctx.fill(); }
    ctx.beginPath();
    if (m === 'det') { ctx.moveTo(-12, -13); ctx.lineTo(-2, -9); ctx.moveTo(12, -13); ctx.lineTo(2, -9); ctx.moveTo(-4, 8); ctx.lineTo(4, 8); }
    else { ctx.moveTo(-11, -15); ctx.lineTo(-2, -16); ctx.moveTo(11, -15); ctx.lineTo(2, -16); }
    ctx.stroke();
    if (m === 'surp') { ctx.beginPath(); ctx.arc(0, 8, 3, 0, 7); ctx.stroke(); }
  }
  ctx.restore();
}
function draw() {
  ctx.setTransform(scale, 0, 0, scale, 0, 0); bg();
  const T = THEMES[S.d.theme], t = S.t;
  ctx.save(); ctx.translate(-cam.x + (Math.random() - .5) * shake, -cam.y + (Math.random() - .5) * shake);
  S.solids.forEach(r => drawSolid(r, T));
  for (const g of S.gates) if (!g.open) {                      // locked gate
    ctx.fillStyle = '#6b3fa0'; ctx.fillRect(g.x, g.y, g.w, g.h); ctx.fillStyle = '#b98cf0';
    for (let y = g.y; y < g.y + g.h; y += 26) ctx.fillRect(g.x, y, g.w, 5);
    ctx.fillStyle = '#ffd23f'; ctx.beginPath(); ctx.arc(g.x + g.w / 2, g.y + g.h - 80, 9, 0, 7); ctx.fill();
  }
  for (const b of S.boosts) {                                  // speed pad with arrows
    ctx.fillStyle = '#ff9f1c'; ctx.fillRect(b.x, b.y, b.w, b.h); ctx.fillStyle = '#fff';
    for (let x = b.x + 8; x < b.x + b.w - 8; x += 20) { const o = mod(t * 40, 20); ctx.beginPath(); ctx.moveTo(x + o - 8, b.y + 2); ctx.lineTo(x + o, b.y + b.h / 2); ctx.lineTo(x + o - 8, b.y + b.h - 2); ctx.lineTo(x + o - 4, b.y + b.h / 2); ctx.fill(); }
  }
  for (const c of S.crates) {                                  // wooden crates
    ctx.fillStyle = '#c28840'; ctx.fillRect(c.x, c.y, 40, 40); ctx.strokeStyle = '#6e4a1c'; ctx.lineWidth = 3; ctx.strokeRect(c.x + 1.5, c.y + 1.5, 37, 37);
    ctx.beginPath(); ctx.moveTo(c.x + 4, c.y + 4); ctx.lineTo(c.x + 36, c.y + 36); ctx.moveTo(c.x + 36, c.y + 4); ctx.lineTo(c.x + 4, c.y + 36); ctx.stroke();
  }
  if (S.goal) {                                                // goal flag
    const g = S.goal; ctx.fillStyle = '#eee'; ctx.fillRect(g.x + 4, g.y, 4, g.h); ctx.fillStyle = '#ff3b3b';
    ctx.beginPath(); ctx.moveTo(g.x + 8, g.y + 2); ctx.lineTo(g.x + 36 + Math.sin(t * 6) * 3, g.y + 13); ctx.lineTo(g.x + 8, g.y + 25); ctx.fill();
    ctx.fillStyle = '#ffd23f'; ctx.beginPath(); ctx.arc(g.x + 6, g.y, 5, 0, 7); ctx.fill();
  }
  for (const k of S.keys) if (!k.got) {
    const y = k.y + Math.sin(t * 4) * 4; ctx.strokeStyle = '#ffd23f'; ctx.lineWidth = 4;
    ctx.beginPath(); ctx.arc(k.x, y - 6, 7, 0, 7); ctx.moveTo(k.x, y + 1); ctx.lineTo(k.x, y + 16); ctx.moveTo(k.x, y + 12); ctx.lineTo(k.x + 6, y + 12); ctx.stroke();
  }
  for (const s of S.stars) if (!s.got) starShape(s.x, s.y + Math.sin(t * 3 + s.x) * 3, 13, '#ffd23f');
  for (const e of S.enemies) if (!e.dead) drawEnemy(e.x, e.y, e.w, e.h);
  for (const h of S.hammers) {
    ctx.strokeStyle = '#444'; ctx.lineWidth = 5; ctx.beginPath(); ctx.moveTo(h.x, h.y); ctx.lineTo(h.tx, h.ty); ctx.stroke();
    ctx.save(); ctx.translate(h.tx, h.ty); ctx.rotate(-h.a); ctx.fillStyle = '#7a7f8a'; ctx.fillRect(-28, -22, 56, 44);
    ctx.strokeStyle = '#333'; ctx.lineWidth = 3; ctx.strokeRect(-28, -22, 56, 44); ctx.restore();
    ctx.fillStyle = '#333'; ctx.beginPath(); ctx.arc(h.x, h.y, 8, 0, 7); ctx.fill();
  }
  for (const l of S.lasers) {
    ctx.lineCap = 'round'; ctx.strokeStyle = 'rgba(255,40,40,.3)'; ctx.lineWidth = 12; ctx.beginPath(); ctx.moveTo(l.x, l.y); ctx.lineTo(l.ex, l.ey); ctx.stroke();
    ctx.strokeStyle = '#ff3b3b'; ctx.lineWidth = 4; ctx.stroke(); ctx.strokeStyle = '#fff'; ctx.lineWidth = 1.5; ctx.stroke();
    ctx.fillStyle = '#555'; ctx.beginPath(); ctx.arc(l.x, l.y, 12, 0, 7); ctx.fill(); ctx.fillStyle = '#f33'; ctx.beginPath(); ctx.arc(l.x, l.y, 5, 0, 7); ctx.fill();
  }
  if (S.boss) {
    const b = S.boss; if (b.inv > 0 && Math.floor(t * 20) % 2) ctx.globalAlpha = .5;
    drawEnemy(b.x, b.y, b.w, b.h); ctx.fillStyle = '#ffd23f';
    ctx.beginPath(); ctx.moveTo(b.x + 10, b.y); ctx.lineTo(b.x + 20, b.y - 18); ctx.lineTo(b.x + 45, b.y - 4); ctx.lineTo(b.x + 70, b.y - 18); ctx.lineTo(b.x + 80, b.y); ctx.fill();
    ctx.globalAlpha = 1;
  }
  for (const q of proj) { ctx.fillStyle = '#ff7a00'; ctx.beginPath(); ctx.arc(q.x, q.y, 9, 0, 7); ctx.fill(); ctx.fillStyle = '#ffe08a'; ctx.beginPath(); ctx.arc(q.x, q.y, 4, 0, 7); ctx.fill(); }
  drawPlayer();
  for (const w of S.water) {                                   // water on top, translucent, wavy surface
    if (w.x > cam.x + VW || w.x + w.w < cam.x) continue;
    ctx.fillStyle = T.water; ctx.beginPath(); ctx.moveTo(w.x, w.y + w.h);
    const x0 = Math.max(w.x, cam.x - 20), x1 = Math.min(w.x + w.w, cam.x + VW + 20);
    for (let x = x0; x <= x1; x += 10) ctx.lineTo(x, w.y + Math.sin(x / 18 + t * 3) * 3);
    ctx.lineTo(x1, w.y + w.h); ctx.fill();
  }
  for (const q of parts) { ctx.globalAlpha = clamp(q.life * 2, 0, 1); ctx.fillStyle = q.col; ctx.fillRect(q.x, q.y, q.s, q.s); }
  ctx.globalAlpha = 1; ctx.restore();
  if (S.boss) {                                                // boss health bar
    const w = 300, x = (VW - w) / 2;
    ctx.fillStyle = '#000a'; ctx.fillRect(x - 3, 47, w + 6, 20); ctx.fillStyle = '#e53935'; ctx.fillRect(x, 50, w * S.boss.hp / S.boss.max, 14);
    ctx.fillStyle = '#fff'; ctx.font = 'bold 13px sans-serif'; ctx.textAlign = 'center'; ctx.fillText('বস', VW / 2, 61);
  }
}

// ---------- Screens & input ----------
const coarse = window.matchMedia && matchMedia('(pointer:coarse)').matches;
function show(id) {
  document.querySelectorAll('.screen').forEach(s => s.classList.toggle('hidden', s.id !== id));
  $('hud').classList.toggle('hidden', !!id); $('touch').classList.toggle('hidden', !!id || !coarse);
  if (id === 'levels') buildGrid();
}
function startLevel(i) { load(i); show(null); }
function toMenu() { load(0); S.state = 'menu'; show('title'); }
function buildGrid() {
  const g = $('grid'); g.innerHTML = '';
  LEVELS.forEach((l, i) => {
    const b = document.createElement('button'); b.className = 'lv'; b.disabled = i >= unlocked;
    b.innerHTML = bn(i + 1) + '<small>' + l.name + '</small>'; b.onclick = () => startLevel(i); g.appendChild(b);
  });
}
const restart = () => { if (S && S.state !== 'menu') startLevel(S.i); };
$('bStart').onclick = () => startLevel(0);
$('bLevels').onclick = () => show('levels');
$('bBack').onclick = () => show('title');
$('bRestart').onclick = restart; $('bAgain').onclick = restart; $('bRetry').onclick = restart;
$('bNext').onclick = () => startLevel(S.i + 1);
['bMenu', 'bMenu2', 'bMenu3'].forEach(id => $(id).onclick = toMenu);
document.querySelectorAll('.snd').forEach(b => b.onclick = () => {
  muted = !muted;
  document.querySelectorAll('.snd').forEach(x => x.textContent = x.classList.contains('big') ? (muted ? '🔇 শব্দ বন্ধ' : '🔊 শব্দ চালু') : (muted ? '🔇' : '🔊'));
});
const KM = { ArrowLeft: 'l', a: 'l', A: 'l', ArrowRight: 'r', d: 'r', D: 'r', ArrowUp: 'j', w: 'j', W: 'j', ' ': 'j' };
addEventListener('keydown', e => {
  const k = KM[e.key];
  if (k && S && S.state === 'play') { e.preventDefault(); if (k === 'j' && !inp.j) jumpBuf = .12; inp[k] = 1; }
  else if (e.key === 'r' || e.key === 'R') restart();
});
addEventListener('keyup', e => { const k = KM[e.key]; if (k) inp[k] = 0; });
addEventListener('blur', () => { inp.l = inp.r = inp.j = 0; });
[['tL', 'l'], ['tR', 'r'], ['tJ', 'j']].forEach(([id, k]) => {
  const b = $(id);
  b.addEventListener('pointerdown', e => { e.preventDefault(); if (k === 'j' && !inp.j) jumpBuf = .12; inp[k] = 1; });
  ['pointerup', 'pointercancel', 'pointerleave'].forEach(ev => b.addEventListener(ev, e => { e.preventDefault(); inp[k] = 0; }));
});
document.addEventListener('contextmenu', e => e.preventDefault());

// ---------- Main loop (fixed 60 Hz physics step) ----------
let last = 0, acc = 0;
function frame(ts) {
  requestAnimationFrame(frame);
  const dt = Math.min((ts - last) / 1000, .1); last = ts; acc += dt;
  while (acc >= 1 / 60) { if (S.state !== 'menu') update(1 / 60); else S.t += 1 / 60; acc -= 1 / 60; }
  draw();
}
toMenu();
requestAnimationFrame(frame);
})();
