// 기록책 디자인 도구: 먹선, 액자, 유리관, 종이, 장 틀. 두 덱이 같이 쓴다.
// 먹선과 표는 도형, 글은 글상자라서 PowerPoint에서 바로 고칠 수 있다. 책 틀·봉인·방울만 그림(부품/)이다.
// 좌표는 1920×1080 px 기준. 본문은 x 112~1712, y 208~1000.
'use strict';
const path = require('path');
const T = require('../PELAGOS 3.0 스토리 기획서/빌드/도구.cjs');
const PART = n => path.relative(T.IMG, path.join(__dirname, '부품', n + '.png'));
const Q = {
  ink: '0B161D', text: '10202A', red: 'A93432', teal: '0F6A66', sub: '46565E', line: 'C3CDCB', paper: 'FBFBF8', gold: 'A67C35', stage: '1A2229', art: '20262C',
  depth: ['0m', '-150m', '-350m', '-420m', '-580m', '-850m', '-1,200m'],
  zone: ['B98A33', '2A8580', 'B23C3A', '2F5F9C', '8F4A20', '4E4088', '1B3540'], // 면에 쓰는 층 색
  zoneText: ['7A5600', '0F6A66', 'A93432', '27528A', '83400F', '4E4088', '1B3540'], // 종이 위 글자에 쓰는 층 색
};
const mix = (a, b, k) => [0, 2, 4].map(i => Math.round(parseInt(a.substr(i, 2), 16) * (1 - k) + parseInt(b.substr(i, 2), 16) * k).toString(16).padStart(2, '0')).join('').toUpperCase();
const lo = (c, k = 0.34) => mix(c, '06121A', k), hi = (c, k = 0.34) => mix(c, 'FFFFFF', k);

// ── 먹선: 굵기가 부드럽게 변하는 닫힌 도형 ─────────────────
let seed = 1;
const rng = () => { let a = (seed++) * 7919 + 13; return () => { a = (a * 1103515245 + 12345) & 0x7fffffff; return a / 0x7fffffff * 2 - 1; }; };
function wave(n, step, r) { const k = Array.from({ length: Math.ceil(n / step) + 3 }, r); return Array.from({ length: n }, (_, i) => { const q = i / step, a = Math.floor(q); let f = q - a; f = f * f * (3 - 2 * f); return k[a] * (1 - f) + k[a + 1] * f; }); }
function ink(P, w, c = Q.ink, o = {}) {
  const { t0 = 0.6, t1 = 0.4, jit = 0.8, vary = 0.28, d = 20 } = o, S = [], r = rng();
  P.slice(1).forEach((q, i) => { const p = P[i], n = Math.max(2, Math.round(Math.hypot(q[0] - p[0], q[1] - p[1]) / d)); for (let k = 0; k < n; k++) S.push([p[0] + (q[0] - p[0]) * k / n, p[1] + (q[1] - p[1]) * k / n]); });
  S.push(P[P.length - 1]);
  const n = S.length, N = wave(n, 4.5, r), J = wave(n, 6, r), L = [], R = [];
  S.forEach(([x, y], i) => {
    const a = S[Math.max(0, i - 1)], b = S[Math.min(n - 1, i + 1)], m = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, nx = -(b[1] - a[1]) / m, ny = (b[0] - a[0]) / m, q = i / (n - 1);
    const e = Math.min(1, t0 + (1 - t0) * Math.min(1, q / 0.12)) * Math.min(1, t1 + (1 - t1) * Math.min(1, (1 - q) / 0.16)), h = w / 2 * (1 + vary * N[i]) * e, j = J[i] * jit;
    L.push([x + nx * (h + j), y + ny * (h + j)]); R.unshift([x - nx * (h - j), y - ny * (h - j)]);
  });
  T.poly(L.concat(R), c);
}
const box = (x, y, w, h) => [[x, y], [x + w, y], [x + w, y + h], [x, y + h]];
// 액자: 빛이 왼쪽 위에서 오므로 오른쪽과 아래 선이 굵다
function frame(P, w = 7, over = w > 6 ? 5 : 1, c = Q.ink) {
  P.forEach((a, i) => { const b = P[(i + 1) % P.length], m = Math.hypot(b[0] - a[0], b[1] - a[1]), ux = (b[0] - a[0]) / m, uy = (b[1] - a[1]) / m, right = uy > 0.7, down = ux < -0.7, k = right ? 1.2 : down ? 1.35 : 0.75; ink([[a[0] - ux * over, a[1] - uy * over], [b[0] + ux * over, b[1] + uy * over]], w * k, c, { t0: 0.75, t1: 0.65 }); });
}
const rule = (x, y, w, s = 8, c) => ink([[x, y], [x + w, y]], s, c, { t0: 1, t1: 0.12, jit: 0.6 });
const thin = (x, y, w, c = Q.line, s = 2.4) => ink([[x, y], [x + w, y]], s, c, { t0: 0.7, t1: 0.5, jit: 0.4, d: 40 });
const vline = (x, y, h, c = Q.red, s = 3) => ink([[x, y], [x, y + h]], s, c, { t0: 0.7, t1: 0.6, jit: 0.5, d: 40 });
const ledger = (x, y, h) => { vline(x, y, h); vline(x + 8, y, h, Q.red, 1.8); }; // 장부 표의 붉은 두 줄

// ── 그림 칸: P는 칸 모양(꼭짓점). size = 그림 전체 폭(px), px·py = 0~1 보여 줄 자리 ──
function pic(file, P, o = {}) {
  const xs = P.map(p => p[0]), ys = P.map(p => p[1]), x = Math.min(...xs), y = Math.min(...ys), w = Math.max(...xs) - x, h = Math.max(...ys) - y;
  const d = T.dims(file), W = Math.max(o.size || 0, w, o.size ? 0 : h * d.w / d.h), H = W * d.h / d.w;
  if (H < h - 0.5) throw new Error('그림이 칸보다 작다: ' + file);
  const rel = P.map(p => ((p[0] - x) / w).toFixed(4) + ' ' + ((p[1] - y) / h).toFixed(4)).join(',');
  T.raw({ k: 'pic', file, x, y, w, h, W, H, cx: (W - w) * (o.px ?? 0.5), cy: (H - h) * (o.py ?? 0.5), alt: `모양:${rel}|${o.alt || ''}` });
}
// 누끼 인물: 높이 H로 (x, y)에 놓고 칸 아래(bottom)에서 자른다
function figure(file, x, y, H, bottom, alt = '', right = 1e9) { // right를 주면 칸 오른쪽에서도 자른다
  const d = T.dims(file), W = H * d.w / d.h, h = Math.min(H, bottom - y);
  T.raw({ k: 'pic', file, x, y, w: Math.min(W, right - x), h, W, H, cx: 0, cy: 0, alt: '|' + alt });
}
const panel = (file, P, o = {}) => { pic(file, P, o); if (o.on) o.on(); frame(P, o.w || 7); };
// 먹색 바탕 위의 무기: 세로 그림을 눕혀 넣는다
function weapon(file, x, y, w, h, o = {}) {
  T.rect(x, y, w, h, Q.art);
  const d = T.dims(file), len = o.len || 204, W = len * d.w / d.h, cw = Math.min(W, h - 4), ch = Math.min(len, w - 4), cx = x + w / 2 + (o.dx || 0), cy = y + h / 2;
  T.raw({ k: 'pic', file, x: cx - cw / 2, y: cy - ch / 2, w: cw, h: ch, W, H: len, cx: (W - cw) / 2, cy: (len - ch) / 2, rot: 270, alt: '|' + (o.alt || '') });
  frame(box(x, y, w, h), 5);
}
// 온기 유리관: 채운 길이 v는 값에 정확히 비례하게 넘긴다
function tube(x, y, L, h, v, c) {
  T.rect(x, y, L, h, 'DDE8E6'); T.rect(x, y + h * 0.74, L, h * 0.26, 'C2D2CF');
  T.rect(x, y, v, h, c); T.rect(x, y + h * 0.66, v, h * 0.34, lo(c, 0.32)); if (v > 24) T.rect(x + 5, y + h * 0.13, v - 10, h * 0.11, hi(c, 0.5));
  for (let i = 0; i < Math.floor(v / 85); i++) T.oval(x + 34 + i * 85 + (i * 37) % 30, y + h * (0.34 + ((i * 29) % 20) / 100), 2.6 + (i * 7) % 3, null, { s: hi(c, 0.55), sw: 2.2 });
  ink([[x, y], [x + L, y]], 4, Q.ink, { t0: 1, t1: 1 }); ink([[x, y + h], [x + L, y + h]], 7, Q.ink, { t0: 1, t1: 1 });
  [x - 20, x + L - 2].forEach(q => { T.rect(q, y - 8, 22, h + 16, lo(Q.gold, 0.36)); T.rect(q, y - 8, 22, (h + 16) * 0.62, Q.gold); T.rect(q + 3, y - 4, 16, (h + 16) * 0.14, hi(Q.gold, 0.55)); frame(box(q, y - 8, 22, h + 16), 4.5, 1); });
}
const part = (n, x, y, w, alt) => { const f = PART(n), d = T.dims(f); T.raw({ k: 'pic', file: f, x, y, w, h: w * d.h / d.w, W: w, H: w * d.h / d.w, cx: 0, cy: 0, alt: '|' + alt }); };
const text = (x, y, t, s, o = {}) => T.text(x, y, t, { s, c: Q.text, w: 900, ...o });
// 장 틀: k = 색인표에서 켤 층(0~6), 없으면 null
function page(k, label, title, o = {}) {
  const n = k === null || k === undefined ? '없음' : ['0m', '150m', '350m', '420m', '580m', '850m', '1200m'][k];
  T.raw({ k: 'bg', path: path.join(__dirname, '부품', `틀_${o.cover ? '표지' : n}.png`) });
  if (label) text(112, 62, label, 28, { c: k === null || k === undefined ? Q.sub : Q.zoneText[k], w: 1000 });
  if (title) { text(112, 100, title, o.s || 58, { w: 1610 }); rule(112, 190, 1600); }
}
module.exports = { T, Q, lo, hi, mix, ink, box, frame, rule, thin, vline, ledger, pic, figure, panel, weapon, tube, part, text, page };
