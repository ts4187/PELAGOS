// 두 덱이 같이 쓰는 책 틀. 도구.cjs(도형·출력)와 잉크_틀.cjs(먹선·액자)를 합쳐, 장 머리·설계 의도·인물·그림 칸을 한 모양으로 그린다.
// open(층)으로 연 장은 옛 좌표(본문 x 240~1824)로 적는다. 다 그린 뒤 새 책 틀 자리로 옮겨진다.
// page(...)로 연 장은 새 좌표(본문 x 112~1712, y 208~1000)로 적는다.
'use strict';
const I = require('./잉크_틀.cjs');
const { T, Q, lo, hi, ink, box, frame, rule, thin } = I;
const { C, raw } = T;
const ZONE = {}, ZTEXT = {};
Q.depth.forEach((d, i) => { ZONE[d] = Q.zone[i]; ZTEXT[d] = Q.zoneText[i]; });
const zi = d => { const i = Q.depth.indexOf(d); return i < 0 ? null : i; };
const zc = d => ZTEXT[d] || Q.sub; // 종이 위 글자에 쓰는 층 색
const START = 888; // 설계 의도 줄의 y (새 좌표)
let CC = Q.sub; // 지금 장의 층 색 (층이 없는 장은 회색)
const fixed = fn => { const n = T.count(); fn(); T.since(n).forEach(e => { e.fix = true; }); };

function open(depth, dy = -24) {
  const k = zi(depth);
  raw({ k: 'bg', path: require('path').join(__dirname, '부품', `틀_${k === null ? '없음' : ['0m', '150m', '350m', '420m', '580m', '850m', '1200m'][k]}.png`) });
  raw({ k: 'shift', dy }); CC = zc(depth);
}
// 장 머리: 라벨, 제목, 먹선, (있으면) 이야기 줄. 색은 open한 층을 따른다
function head(label, title, story, c = CC) {
  fixed(() => {
    T.text(112, 62, label, { s: 28, c, w: 900 });
    if (story) { const t = T.fit(story, 26, 1000); T.text(1712 - 1060, 64, story, { s: t, c: Q.sub, w: 1060, al: 'r' }); }
    if (title) { T.text(112, 102, title, { s: T.fit(title, 58, 1612, 44), w: 1612 }); rule(112, 190, 1600); }
  });
}
// 장 아래의 설계 의도. 글은 폭에 맞춰 다시 나눈다
function intent(body, label = '설계 의도', c = CC) {
  fixed(() => {
    const keep = body.includes('\n'), W = 1416;
    let s = 28, t = keep && T.fit(body, 28, W) >= 26 ? body : T.wrap(body, 28, W);
    if (keep && t === body) s = T.fit(body, 28, W);
    if (t.split('\n').length > 2) { s = 24; t = T.wrap(body, 24, W); }
    const n = t.split('\n').length, y = n > 2 ? START + 8 : START + 16;
    thin(112, START, 1600, 'A9B8B6', 3);
    T.text(112, y, label, { s: s === 24 ? 26 : s, c, w: 170 });
    T.text(296, y, t, { s, w: W });
  });
}
// 새 좌표로 여는 장. d는 '-350m' 같은 수심이거나 null
function leaf(d, label, title, o = {}) { CC = zc(d); I.page(zi(d), null, null, o); head(label, title, o.story); }
// ── 먹선으로 바꾼 도형 ─────────────────────────────────────
// 긴 가로줄은 장부 줄, 짧은 줄은 붓선으로 긋는다
function line(x1, y1, x2, y2, c = C.ink, w = 1.5, dash) {
  if (dash) return T.line(x1, y1, x2, y2, c, Math.max(2, w), dash);
  const flat = Math.abs(y1 - y2) < 1, L = Math.hypot(x2 - x1, y2 - y1);
  if (flat && c === C.faint) return thin(x1, y1, x2 - x1);
  if (flat && L > 400 && c === C.ink) return rule(x1, y1, x2 - x1, Math.max(5, w * 2), c);
  if (c === C.faint) return ink([[x1, y1], [x2, y2]], 2.4, c, { t0: 0.8, t1: 0.7, jit: 0.4, d: 40 });
  return ink([[x1, y1], [x2, y2]], Math.max(3, w * 1.4), c, { t0: 0.95, t1: 0.9, jit: 0.4 });
}
// 어두운 판: 오른쪽과 아래에 한 단 어두운 면을 둔다
function slab(x, y, w, h, c = C.win, o = {}) {
  T.rect(x, y, w, h, c); const b = h < 80 ? 9 : 14, D = lo(c, 0.5);
  T.poly([[x + w, y], [x + w, y + h], [x, y + h], [x + b, y + h - b], [x + w - b, y + h - b], [x + w - b, y + b]], D);
  frame(box(x, y, w, h), o.w || (h < 80 ? 4.5 : 6));
}
// 옅은 종이 판
function sheet(x, y, w, h, c = 'EEF3F1') { T.rect(x, y, w, h, c); T.poly([[x + w, y], [x + w, y + h], [x, y + h], [x + 10, y + h - 10], [x + w - 10, y + h - 10], [x + w - 10, y + 10]], lo(c, 0.1)); frame(box(x, y, w, h), 5); }
// 이 색으로 칠한 큰 판에는 먹선 액자를 두른다
const BOARD = new Set([C.stage, C.hi, '241F38', '4A3A22', '1E3A3A', '3A2A26', '1E3440']);
function rect(x, y, w, h, f, o = {}) {
  if (f === C.win) return slab(x, y, w, h);
  if (f && !o.s && (h <= 10 || w <= 10) && Math.max(w, h) > 30) return h < w ? ink([[x, y + h / 2], [x + w, y + h / 2]], h * 1.2, f, { t0: 0.9, t1: 0.3 }) : ink([[x + w / 2, y], [x + w / 2, y + h]], w * 1.2, f, { t0: 0.8, t1: 0.35 });
  if (f) T.rect(x, y, w, h, f);
  if (!o.s && BOARD.has(f) && w >= 100 && h >= 60) edge(x, y, w, h);
  if (o.s) frame(box(x, y, w, h), Math.max(4, (o.sw || 1) * 1.3), 1, o.s);
}
// ── 그림 칸 ─────────────────────────────────────────────
const lw = (w, h) => { const m = Math.min(w, h); return m >= 260 ? 7 : m >= 120 ? 5 : 3.6; };
const edge = (x, y, w, h, c) => frame(box(x, y, w, h), c ? lw(w, h) + 1.5 : lw(w, h), 1, c || Q.ink);
function cover(f, x, y, w, h, c) { T.cover(f, x, y, w, h); edge(x, y, w, h, c); }
function stage(x, y, w, h) { T.rect(x, y, w, h, C.stage); }
// 그림 한 장을 먹색 칸에 넣는다. 누끼는 발끝을 아래에, 배경 있는 그림은 꽉 채운다. boss면 붉은 액자
function tile(f, x, y, w, h, boss) {
  if (['share', 'ledger', 'pipe'].includes(f)) T.elderMark(f, x, y, w, h);
  else { stage(x, y, w, h); if (f.includes('cut_')) { const p = Math.min(w, h) > 200 ? 16 : 5; T.stand(f, x + p, y + p, w - 2 * p, h - p - 2); } else if (f.startsWith('ability_')) T.img(f, x + 3, y + 3, w - 6, h - 6); else T.cover(f, x, y, w, h); }
  edge(x, y, w, h, boss ? C.a3 : null);
}
// 배경 그림 앞에 선 누끼 인물. o: {bg, px, H, dx, dy}
const BACK = { '0m': 'z00_harbor_far_band.jpg', '-150m': 'z01_corridor_far_band.jpg', '-350m': 'banner_350_greenhouse.jpg', '-420m': 'banner_420_canyon.jpg', '-580m': 'banner_580_forge_cathedral.jpg', '-850m': 'banner_850_mausoleum.jpg', '-1,200m': 'banner_1200_trench.jpg' };
function scene(depth, P, who = [], o = {}) {
  const ys = P.map(p => p[1]), bot = Math.max(...ys);
  I.panel(BACK[depth] || depth, P, { px: o.px ?? 0.5, py: o.py ?? 0.5, size: o.size, w: o.w || 8, alt: o.alt || '', on: () => { who.forEach(([f, x, y, H, right]) => I.figure(f, x, y, H, bot, '', right)); if (o.on) o.on(); } });
}
// 큰 그림 하나를 비스듬히 걸친 자리 (부 표지와 층을 여는 장)
const WIDE = [[884, 44], [1722, 44], [1750, 72], [1750, 998], [1722, 1026], [800, 1026]];
// 부 표지: 덱의 큰 부분 가운데 어디로 넘어가는지와, 그 안의 차례를 보여 준다
function partPage(PARTS, cur, list, file, o = {}) {
  I.page(null); CC = Q.sub;
  const { text, fit } = T;
  I.panel(file, WIDE, { px: 0.5, py: 0.5, w: 9, alt: PARTS[cur] + '를 여는 그림', ...o });
  let x = 112;
  PARTS.forEach((n, i) => { const w = T.wide(n, 24); text(x, 62, n, { c: i === cur ? Q.text : Q.sub, w: w + 20 }); if (i === cur) rule(x, 106, w, 8); x += w + (700 - 530) / 4 - 8; });
  text(108, 140, PARTS[cur], { s: fit(PARTS[cur], 124, 690), w: 690 });
  const step = Math.min(84, Math.floor(680 / list.length)), y0 = 322;
  rule(112, y0 - 14, 640);
  list.forEach(([l, t], i) => { const y = y0 + i * step, s = step > 74 ? 38 : 34; if (i) thin(112, y - 8, 640); text(114, y + (step - 16 - s * 1.2) / 2, l, { s, w: 540 }); text(640, y + (step - 16 - s * 1.2) / 2, String(T.pg(t)), { s, c: Q.sub, w: 108, al: 'r' }); });
}
// 얼굴 칸: 작은 그림이 따로 있으면 그것을 쓴다
const face = (f, x, y, s, boss) => tile(s <= 130 && require('fs').existsSync(require('path').join(T.IMG, 'th_' + f)) ? 'th_' + f : f, x, y, s, s, boss);
const tag = (x, y, w, h, t, s = 28) => { T.rect(x, y, w, h, Q.paper); frame(box(x, y, w, h), 4); const n = t.split('\n').length, lh = s >= 30 ? 1.2 : 1.4; T.text(x, y + (h - n * s * lh) / 2 - 1, t, { s, w, al: 'c' }); };
module.exports = { ...T, ...I, T, I, ZONE, ZTEXT, zi, zc, BACK, START, open, leaf, head, intent, line, slab, sheet, rect, cover, stage, tile, scene, partPage, WIDE, face, tag, edge, fixed, text: T.text, tx: I.text, rect, figure: tile, bookSheet: T.sheet };
