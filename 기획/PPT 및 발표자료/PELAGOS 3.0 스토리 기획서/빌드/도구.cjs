// PELAGOS 3.0 스토리 기획서 그리기 도구
// 포트폴리오(7-7)의 덱_생성.cjs에서 색·글꼴·출력 방식을 그대로 가져오고, 이야기 그림을 위한 도형(poly)과 그림 조각을 더했다.
// 좌표는 1920×1080 px 기준. pptx는 px/144 인치, 글자 크기는 px×0.5 pt.
'use strict';
const fs = require('fs');
const path = require('path');
const PptxGenJS = require('pptxgenjs');
const ROOT = path.resolve(__dirname, '..');
const IMG = path.resolve(ROOT, '..', '7-7 포트폴리오', '그림'); // 그림은 복사하지 않고 포트폴리오 폴더 것을 같이 쓴다
const PPTX_OUT = process.env.PPTX_OUT || path.join(ROOT, 'PELAGOS_3.0_스토리_기획서.pptx');

const C = { // 12/23 기록책 디자인 색 (기록책 디자인/디자인_기준.md와 같다)
  paper: 'FBFBF8', ink: '10202A', sub: '46565E', faint: 'C3CDCB', win: '1A2A33', stage: '20262C', // stage: 누끼 인물 뒤 먹색 바탕
  ivory: 'F6F6F0', ivorySub: 'B7C2C2', hi: 'E4ECEA',
  a1: '7A5600', a2: '0F6A66', a3: 'A93432', a4: '83400F', a5: '4E4088', a6: '27528A', a7: '1B3540', // 종이 위 글자에 쓰는 층 색 (a6: -420m, a7: -1,200m)
  gauge: '8B9795',
};
const FONT = {
  GB: { pptx: 'Gowun Batang', svg: 'Gowun Batang', w: 400 },
  R: { pptx: 'Pretendard', svg: 'Noto Sans KR', w: 400 },
  M: { pptx: 'Pretendard SemiBold', svg: 'Noto Sans KR', w: 500 },
  // 12/22 디렉터 지시: 글꼴은 경기천년제목. 큰 글씨(30px 이상)는 Bold, 작은 글씨는 Medium
  B: { pptx: 'GyeonggiTitle Bold', svg: 'GyeonggiTitle', w: 700 },
  Md: { pptx: 'GyeonggiTitle Medium', svg: 'GyeonggiTitle', w: 500 },
};
let BIG = 30, MIN = 24; // BIG px 이상이면 Bold, MIN px보다 작은 글자는 없다
const config = o => { if (o.big) BIG = o.big; if (o.min) MIN = o.min; };
const LH_BIG = 120, LH_SMALL = 140; // 줄 간격(%): 큰 글씨 1.2배, 작은 글씨 1.4배
if (process.env.FONT_TEST) Object.values(FONT).forEach(f => { f.pptx = process.env.FONT_TEST; });

// ── 그림 크기 읽기 (PNG·JPEG 머리말) ──────────────────────────────
const dimCache = {};
function dims(file) {
  if (dimCache[file]) return dimCache[file];
  const b = fs.readFileSync(path.join(IMG, file));
  let d;
  if (b[0] === 0x89) d = { w: b.readUInt32BE(16), h: b.readUInt32BE(20) };
  else {
    let i = 2;
    while (i < b.length) {
      const m = b[i + 1], len = b.readUInt16BE(i + 2);
      if (m >= 0xC0 && m <= 0xC3) { d = { h: b.readUInt16BE(i + 5), w: b.readUInt16BE(i + 7) }; break; }
      i += 2 + len;
    }
  }
  return (dimCache[file] = d);
}

// ── 요소 만들기 ───────────────────────────────────────────────
let E = null; // 지금 만드는 장의 요소 목록
const rect = (x, y, w, h, f, o = {}) => E.push({ k: 'r', x, y, w, h, f, ...o });
const line = (x1, y1, x2, y2, c = C.ink, w = 1.5, dash) => E.push({ k: 'l', x1, y1, x2, y2, c, w, dash });
const oval = (cx, cy, r, f, o = {}) => E.push({ k: 'o', cx, cy, r, f, ...o });
// 화살촉: (x, y)가 끝점, ang은 가리키는 방향(라디안), s는 길이
// 여러 꼭짓점 도형. o.open이면 닫지 않은 선
const poly = (p, f, o = {}) => E.push({ k: 'p', p, f, ...o });
const tri = (x, y, ang, s = 18, f = C.ink) => E.push({ k: 'tri', x, y, ang, s, f });
// 글: o = {f:'GB'|'R'|'M', s:px, c, lh:%, ls:px, al:'l'|'c'|'r', w}
function text(x, y, t, o = {}) {
  const s = Math.max(MIN, o.s || MIN), e = { k: 't', x, y, t, f: 'Md', bf: o.f, out: o.out, s, c: o.c || C.ink, lh: s >= BIG ? LH_BIG : LH_SMALL, ls: o.ls || 0, al: o.al || 'l', w: o.w || 900 };
  if (o.fix) e.fix = true;
  if (o.page) e.page = true;
  E.push(e);
  return y + t.split('\n').length * s * e.lh / 100; // 다음 줄 y
}
// 그림을 상자 안에 비율 유지로 넣는다(가운데 정렬)
function img(file, bx, by, bw, bh, align = 'c') {
  const d = dims(file);
  const s = Math.min(bw / d.w, bh / d.h);
  const w = Math.round(d.w * s), h = Math.round(d.h * s);
  const x = align === 'l' ? bx : align === 'r' ? bx + bw - w : Math.round(bx + (bw - w) / 2);
  const y = Math.round(by + (bh - h) / 2);
  E.push({ k: 'i', file, x, y, w, h });
  return { x, y, w, h };
}

// 상자를 꽉 채우고 넘치는 가장자리는 잘라 낸다
function cover(file, x, y, w, h) { E.push({ k: 'i', file, x, y, w, h, cover: true }); }

function pg(name) { const i = SLIDES.findIndex(q => q.name === name); if (i < 0) throw new Error('없는 장: ' + name); return i + 1; }
const span = (a, b) => pg(a) + '–' + pg(b);
// 누끼 인물 뒤에 먹색 바탕을 깔고, 보스 그림과 같은 얇은 액자를 두른다 (가로 가운데, 발끝은 아래에 맞춘다)
function figure(file, bx, by, bw, bh) {
  const m = Math.min(bw, bh), g = m >= 300 ? 10 : m >= 150 ? 5 : m >= 60 ? 3 : 0, pad = g + (m >= 300 ? 26 : m >= 150 ? 10 : 3);
  if (g) rect(bx, by, bw, bh, null, { s: C.ink, sw: 1.5 });
  rect(bx + g, by + g, bw - 2 * g, bh - 2 * g, C.stage);
  stand(file, bx + pad, by + pad, bw - 2 * pad, bh - 2 * pad);
}
// 바탕 없이 인물만 세운다
function stand(file, bx, by, bw, bh) {
  const d = dims(file), s = Math.min(bw / d.w, bh / d.h), w = Math.round(d.w * s), h = Math.round(d.h * s);
  E.push({ k: 'i', file, x: Math.round(bx + (bw - w) / 2), y: by + bh - h, w, h });
}
const SLIDES = [];
const add = (name, fn) => SLIDES.push({ name, fn });
let CUR = '';
// 원로회 상징 문양 (원화 제작 전 자리). 원화가 오면 이 함수 대신 그림을 넣는다
// 몫(크기가 다른 세 몫) · 장부(부풀린 한 줄) · 배관(온실 쪽만 굵은 관)
function elderMark(kind, x, y, w, h) {
  rect(x, y, w, h, C.stage);
  const cx = x + w / 2, cy = y + h / 2, u = Math.min(w, h) / 100, L = C.ivorySub, G = 'F2BD54', sw = Math.max(1.5, 2.2 * u);
  if (kind === 'share') {
    const P = [0, 1, 2, 3, 4, 5].map(i => [cx + 36 * u * Math.sin(i * Math.PI / 3), cy - 36 * u * Math.cos(i * Math.PI / 3)]);
    P.forEach((q, i) => { const n = P[(i + 1) % 6]; line(q[0], q[1], n[0], n[1], L, sw); });
    oval(cx, cy - 7 * u, 15 * u, G); oval(cx - 12 * u, cy + 18 * u, 4 * u, L); oval(cx + 12 * u, cy + 18 * u, 4 * u, L);
  } else if (kind === 'ledger') {
    rect(cx - 34 * u, cy - 28 * u, 68 * u, 56 * u, null, { s: L, sw });
    line(cx, cy - 28 * u, cx, cy + 28 * u, L, sw);
    [-14, 0, 14].forEach((d, i) => { line(cx - 27 * u, cy + d * u, cx - 8 * u, cy + d * u, L, sw); if (i === 1) rect(cx + 6 * u, cy - 4 * u, 22 * u, 8 * u, G); else line(cx + 8 * u, cy + d * u, cx + 20 * u, cy + d * u, L, sw); });
  } else {
    rect(cx - 40 * u, cy - 6 * u, 32 * u, 12 * u, L);
    rect(cx - 8 * u, cy - 28 * u, 12 * u, 34 * u, G); rect(cx - 8 * u, cy - 28 * u, 48 * u, 12 * u, G);
    rect(cx - 8 * u, cy + 6 * u, 3 * u, 22 * u, L); rect(cx - 8 * u, cy + 25 * u, 48 * u, 3 * u, L);
  }
}


// ── 그림 조각 (모두 도형이라 PowerPoint에서 고칠 수 있다) ─────────────
// 매끄러운 곡선: 지나갈 점들 사이를 잘게 나눈다
function smooth(P, open, n = 6) {
  const N = P.length, at = i => open ? P[Math.max(0, Math.min(N - 1, i))] : P[(i + N) % N], o = [];
  for (let i = 0; i < (open ? N - 1 : N); i++) {
    const [a, b, c, d] = [at(i - 1), at(i), at(i + 1), at(i + 2)];
    for (let k = 0; k < n; k++) { const t = k / n; o.push([0, 1].map(j => 0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t * t * t))); }
  }
  if (open) o.push(P[N - 1]);
  return o;
}
const K = { L: 'C3CDCB', W: 'F1F4EF', G: 'F2BD54', T: '54E8D0', R: 'FF6B5A', V: 'A898E8', B: '7FD6E8', D: '3E4A55', DD: '2C363F' };
// 2D 잉크·셀: 모든 조각에 먹선(INK)을 두르고, 빛이 왼쪽 위에서 오므로 오른쪽과 아래에 한 단 어두운 면을 둔다
const INK = '0B161D', dk = (c, k = 0.32) => [0, 2, 4].map((i, j) => Math.round(parseInt(c.substr(i, 2), 16) * (1 - k) + [6, 18, 26][j] * k).toString(16).padStart(2, '0')).join('').toUpperCase();
const curve = (P, c, w = 3) => poly(smooth(P, true), null, { s: c, sw: w, open: true });
const inked = (P, c, w) => { curve(P, INK, w + Math.max(4, w * 0.7)); curve(P, c, w); }; // 먹선을 두른 굵은 선
const arc = (cx, cy, rx, ry, a0, a1, c, w = 3) => { const P = []; for (let i = 0; i <= 24; i++) { const a = a0 + (a1 - a0) * i / 24; P.push([cx + rx * Math.cos(a), cy + ry * Math.sin(a)]); } poly(P, null, { s: c, sw: w, open: true }); };
// 고래: w = 길이, f = 1이면 오른쪽을 본다. eye: 'open' | 'shut'
function whale(cx, cy, w, o = {}) {
  const f = o.f || 1, q = P => P.map(([a, b]) => [cx + a * w * f, cy + b * w]), c = o.c || '4F7688', sw = Math.max(3, w * 0.02);
  const body = [[0.5, 0.02], [0.44, -0.1], [0.28, -0.17], [0.05, -0.17], [-0.18, -0.1], [-0.34, -0.03], [-0.42, -0.05], [-0.52, -0.14], [-0.47, -0.01], [-0.53, 0.09], [-0.41, 0.04], [-0.3, 0.06], [-0.1, 0.13], [0.15, 0.17], [0.36, 0.14], [0.47, 0.09]];
  poly(smooth(q(body)), c, { s: INK, sw: sw * 1.6 });
  poly(smooth(q([[0.48, 0.03], [0.3, 0.035], [0.08, 0.045], [-0.12, 0.04], [-0.34, 0.01], [-0.44, 0.0], [-0.5, 0.075], [-0.41, 0.035], [-0.3, 0.055], [-0.1, 0.125], [0.15, 0.162], [0.36, 0.134], [0.46, 0.086]])), dk(c));
  poly(smooth(q([[0.48, 0.06], [0.3, 0.07], [0.08, 0.08], [-0.1, 0.115], [0.15, 0.162], [0.36, 0.132], [0.46, 0.088]])), o.belly || 'D5E0DD');
  if (w >= 90) [[0.42, 0.075, 0.06, 0.092], [0.41, 0.1, 0.05, 0.12], [0.36, 0.122, 0.1, 0.144]].forEach(([a, b, d, e]) => { const [A, D] = q([[a, b], [d, e]]); line(A[0], A[1], D[0], D[1], dk(o.belly || 'D5E0DD', 0.4), Math.max(1.5, w * 0.006)); });
  poly(smooth(q([[0.2, 0.08], [0.08, 0.22], [0.02, 0.23], [0.08, 0.09]])), c, { s: INK, sw });
  curve(q([[0.3, -0.145], [0.1, -0.148], [-0.1, -0.1]]), lt(c), Math.max(2, w * 0.012));
  const [[ex, ey]] = q([[0.37, 0.0]]);
  if (o.eye === 'shut') arc(ex, ey, w * 0.028, w * 0.02, 0, Math.PI, o.eyec || K.W, Math.max(2.5, w * 0.011)); else { oval(ex, ey, w * 0.026, INK); oval(ex, ey, w * 0.017, o.eyec || K.T); }
}
const lt = (c, k = 0.32) => [0, 2, 4].map(i => Math.round(parseInt(c.substr(i, 2), 16) * (1 - k) + 255 * k).toString(16).padStart(2, '0')).join('').toUpperCase();
// 사슬: 앞으로 보이는 고리와 옆으로 보이는 고리가 번갈아 이어진다
function chain(x1, y1, x2, y2, c = K.G, r = 9) {
  const L = Math.hypot(x2 - x1, y2 - y1), n = Math.max(1, Math.round(L / (r * 1.75))), ux = (x2 - x1) / (L || 1), uy = (y2 - y1) / (L || 1), at = i => [x1 + (x2 - x1) * i / n, y1 + (y2 - y1) * i / n];
  const ring = (i, col, sw) => { const [x, y] = at(i), P = []; for (let k = 0; k < 16; k++) { const a = k * Math.PI / 8, p = Math.cos(a) * r * 1.2, v = Math.sin(a) * r * 0.78; P.push([x + p * ux - v * uy, y + p * uy + v * ux]); } poly(P, null, { s: col, sw }); };
  const bar = (i, col, sw) => { const [x, y] = at(i); line(x - ux * r * 1.05, y - uy * r * 1.05, x + ux * r * 1.05, y + uy * r * 1.05, col, sw); };
  const b = Math.max(3, r * 0.5);
  for (let i = 0; i <= n; i += 2) { ring(i, INK, b + Math.max(3, r * 0.42)); ring(i, c, b); }
  for (let i = 1; i <= n; i += 2) { bar(i, INK, b * 1.3 + Math.max(3, r * 0.42)); bar(i, dk(c, 0.16), b * 1.3); }
}
function drop(x, y, s, c = K.G) { poly(smooth([[x, y - s], [x + s * 0.55, y + s * 0.1], [x + s * 0.42, y + s * 0.65], [x, y + s * 0.85], [x - s * 0.42, y + s * 0.65], [x - s * 0.55, y + s * 0.1]]), c, { s: INK, sw: Math.max(2, s * 0.2) }); }
function note(x, y, s, c) { const w = Math.max(2, s * 0.1), g = Math.max(3, s * 0.07); [[INK, g], [c, 0]].forEach(([q, k]) => { oval(x - s * 0.2, y + s * 0.32, s * 0.2 + k, q); line(x - s * 0.02, y + s * 0.3, x - s * 0.02, y - s * 0.5, q, w + k * 2); poly([[x - s * 0.02, y - s * 0.52], [x + s * 0.34, y - s * 0.26], [x + s * 0.3, y - s * 0.02], [x - s * 0.02, y - s * 0.24]], q, k ? { s: q, sw: k * 2 } : {}); }); }
function bell(x, y, s, c = K.G, ring) {
  const w = Math.max(3, s * 0.05); oval(x, y - s * 0.52, s * 0.1, null, { s: INK, sw: w * 2.6 }); oval(x, y - s * 0.52, s * 0.1, null, { s: c, sw: w * 1.1 }); oval(x, y + s * 0.38, s * 0.1, dk(c), { s: INK, sw: w });
  poly(smooth([[x, y - s * 0.44], [x + s * 0.24, y - s * 0.32], [x + s * 0.3, y + s * 0.08], [x + s * 0.44, y + s * 0.28], [x, y + s * 0.3], [x - s * 0.44, y + s * 0.28], [x - s * 0.3, y + s * 0.08], [x - s * 0.24, y - s * 0.32]]), c, { s: INK, sw: w * 1.3 });
  poly(smooth([[x + s * 0.08, y - s * 0.38], [x + s * 0.21, y - s * 0.28], [x + s * 0.27, y + s * 0.08], [x + s * 0.38, y + s * 0.25], [x + s * 0.12, y + s * 0.27], [x + s * 0.12, y]]), dk(c)); line(x - s * 0.3, y + s * 0.13, x + s * 0.3, y + s * 0.13, INK, Math.max(2, s * 0.025));
  if (ring) [0.75, 1].forEach(k => { arc(x, y, s * k, s * k, -0.6, 0.6, c, 3); arc(x, y, s * k, s * k, Math.PI - 0.6, Math.PI + 0.6, c, 3); });
}
function dome(x, y, w, h, c, lit) { // (x, y)는 바닥 가운데
  const arcP = (a, b, k) => { const P = []; for (let i = 0; i <= 20; i++) { const t = a + (b - a) * i / 20; P.push([x + w / 2 * k * Math.cos(t), y + h * k * Math.sin(t)]); } return P; }, base = lit ? '7A6228' : '3A5560', m = Math.max(2, w * 0.014);
  poly(arcP(Math.PI, 2 * Math.PI, 1), base, { s: INK, sw: m * 4 }); poly([...arcP(1.62 * Math.PI, 2 * Math.PI, 1), [x + w * 0.24, y]], dk(base)); poly(arcP(Math.PI, 2 * Math.PI, 1), null, { s: c, sw: m * 1.7 });
  [-0.28, 0, 0.28].forEach(k => { const t = Math.sqrt(1 - 4 * k * k); line(x + w * k, y, x + w * k, y - h * t, c, m * 0.9); });
  if (lit) [-0.36, -0.14, 0.14, 0.36].forEach(k => rect(x + w * k - w * 0.03, y - h * 0.36, w * 0.06, h * 0.2, 'FFE3A0', { s: INK, sw: Math.max(1.5, m * 0.6) }));
}
function valve(x, y, r, c = K.R) { [[INK, 1], [c, 0]].forEach(([q, k]) => { const e = k * Math.max(5, r * 0.14); oval(x, y, r, null, { s: q, sw: r * 0.2 + e }); [0.4, 1.45, 2.5].forEach(a => line(x - r * Math.cos(a), y - r * Math.sin(a), x + r * Math.cos(a), y + r * Math.sin(a), q, r * 0.14 + e)); }); oval(x, y, r * 0.24, dk(c), { s: INK, sw: 3 }); }
function book(x, y, w, h, c = K.L, hot = K.G) { // 장부. 가운데 줄 하나가 부풀려져 있다
  const g = 'EEF1EC', l = '5C6B70', m = Math.max(3, w * 0.022); rect(x - w / 2 - m * 1.6, y - h / 2 + m, w + m * 3.2, h + m, '6E2B2A', { s: INK, sw: m }); rect(x - w / 2, y - h / 2, w, h, g, { s: INK, sw: m }); rect(x, y - h / 2 + m / 2, w * 0.07, h - m, 'CBD4D1'); line(x, y - h / 2, x, y + h / 2, INK, m);
  [-0.26, 0, 0.26].forEach((d, i) => { line(x - w * 0.4, y + d * h, x - w * 0.1, y + d * h, l, 3); if (i === 1) rect(x + w * 0.1, y - h * 0.1, w * 0.34, h * 0.2, hot, { s: INK, sw: Math.max(2, m * 0.6) }); else line(x + w * 0.13, y + d * h, x + w * 0.34, y + d * h, l, 3); });
}
function sheet(x, y, w, h, t, c = K.T) { rect(x - w / 2, y - h / 2, w, h, K.W, { s: INK, sw: 4 }); rect(x - w / 2 + 2, y - h / 2 + 2, w - 4, Math.max(6, h * 0.1), c); const s = Math.max(24, Math.min(Math.round(h * 0.42), fit(t, 60, w - 4))); if (wide(t, s) < w) text(x - w / 2, y + h * 0.05 - s * (s >= BIG ? 0.6 : 0.7), t, { s, c: '15191E', w, al: 'c' }); } // 실측 기록
function stele(x, y, w, h, c = 'B7C2C2') { poly([[x - w / 2, y], [x - w / 2, y - h * 0.86], [x, y - h], [x + w / 2, y - h * 0.86], [x + w / 2, y]], c, { s: INK, sw: 5 }); poly([[x + w * 0.32, y], [x + w * 0.32, y - h * 0.9], [x + w / 2 - 2, y - h * 0.85], [x + w / 2 - 2, y]], dk(c)); [0.72, 0.58, 0.44, 0.3].forEach((k, i) => line(x - w * 0.34, y - h * k, x + w * (i % 2 ? 0.08 : 0.22), y - h * k, '3E4A55', 3)); }
function kid(x, y, s, c = K.W, o = {}) { // 골각족 유생 잠수부의 실루엣 (상징)
  const b = o.b || '3A8590', m = Math.max(2.5, s * 0.05); inked([[x + s * 0.18, y + s * 0.46], [x + s * 0.42, y + s * 0.5], [x + s * 0.52, y + s * 0.3]], b, s * 0.1);
  poly(smooth([[x - s * 0.2, y + s * 0.1], [x + s * 0.2, y + s * 0.1], [x + s * 0.24, y + s * 0.5], [x, y + s * 0.66], [x - s * 0.24, y + s * 0.5]]), b, { s: INK, sw: m }); poly(smooth([[x + s * 0.06, y + s * 0.12], [x + s * 0.18, y + s * 0.12], [x + s * 0.21, y + s * 0.48], [x + s * 0.04, y + s * 0.6]]), dk(b));
  oval(x, y - s * 0.14, s * 0.3, c, { s: INK, sw: m });
  if (!o.blank) [-0.11, 0.11].forEach(k => oval(x + s * k, y - s * 0.12, s * 0.055, '1B8F99', { s: INK, sw: Math.max(1.5, s * 0.02) }));
}
function ribs(x, y, w, h, holes) { // 고래 뼈. 구멍은 온기관 자국
  const m = Math.max(7, h * 0.07); inked([[x - w / 2, y], [x - w * 0.2, y - h * 0.08], [x + w * 0.2, y - h * 0.06], [x + w / 2, y]], K.W, m);
  for (let i = 0; i < 5; i++) { const a = x - w * 0.34 + i * w * 0.16, k = 1 - Math.abs(i - 2) * 0.14; inked([[a, y - h * 0.05], [a - w * 0.05, y - h * 0.5 * k], [a + w * 0.03, y - h * k]], K.W, m); if (holes) oval(a - w * 0.045, y - h * 0.5 * k, m * 0.72, 'B8392C', { s: INK, sw: 3 }); }
}
function fork(x, y, s, c = K.R) { [[INK, Math.max(5, s * 0.06)], [c, 0]].forEach(([q, e]) => { curve([[x - s * 0.22, y - s * 0.5], [x - s * 0.22, y - s * 0.02], [x, y + s * 0.12], [x + s * 0.22, y - s * 0.02], [x + s * 0.22, y - s * 0.5]], q, s * 0.09 + e); line(x, y + s * 0.12, x, y + s * 0.5, q, s * 0.09 + e); }); } // 공명 음차
function tag(x, y, s, t, c = K.L) { chain(x - s * 0.2, y - s * 0.75, x, y - s * 0.42, c, Math.max(4, s * 0.06)); rect(x - s * 0.5, y - s * 0.36, s, s * 0.72, '8C999F', { s: INK, sw: Math.max(3, s * 0.05) }); rect(x + s * 0.36, y - s * 0.33, s * 0.11, s * 0.66, '66747B'); if (t.trim()) { const z = Math.max(24, Math.round(s * 0.5)); text(x - s * 0.5, y - z * (z >= BIG ? 0.6 : 0.84), t, { s: z, c: '15191E', w: s, al: 'c' }); } }
function cold(x, y, s, c = K.B) { [0, 1, 2].forEach(i => { const a = i * Math.PI / 3; line(x - s * Math.cos(a), y - s * Math.sin(a), x + s * Math.cos(a), y + s * Math.sin(a), c, Math.max(2, s * 0.16)); }); }
function gate(x, y, w, h, c = K.L) { const m = Math.max(4, w * 0.04); rect(x - w / 2, y - h, w, h, '56656D', { s: INK, sw: m * 2 }); rect(x + w * 0.38, y - h + m, w * 0.12 - m, h - m, '3C4A52'); rect(x - w / 2 + m * 1.4, y - h + m * 1.4, w - m * 2.8, h - m * 1.4, null, { s: c, sw: 3 }); line(x, y - h, x, y, INK, m); [-0.1, 0.1].forEach(k => oval(x + w * k, y - h * 0.45, Math.max(5, w * 0.04), K.G, { s: INK, sw: 2 })); }
function arrow(x1, y1, x2, y2, c = C.ink, w = 3, s = 18) { const a = Math.atan2(y2 - y1, x2 - x1); line(x1, y1, x2 - Math.cos(a) * s * 0.8, y2 - Math.sin(a) * s * 0.8, c, w); tri(x2, y2, a, s, c); }
function pipe(P, c, w) { [[INK, w + Math.max(5, w * 0.35)], [c, w]].forEach(([k, m]) => poly(P, null, { s: k, sw: m, open: true })); }
// 얼굴 칸: 누끼는 먹색 바탕, 보스 그림은 꽉 채운다. boss면 붉은 테두리
function face(f, x, y, s, boss) {
  if (['share', 'ledger', 'pipe'].includes(f)) elderMark(f, x, y, s, s);
  else { rect(x, y, s, s, C.stage); const t = fs.existsSync(path.join(IMG, 'th_' + f)) && s <= 130 ? 'th_' + f : f; if (f.startsWith('cut_')) stand(t, x + 4, y + 4, s - 8, s - 4); else cover(t, x, y, s, s); }
  rect(x, y, s, s, null, { s: boss ? C.a3 : C.ink, sw: boss ? 4 : 1.5 });
}
// ── 출력: SVG ────────────────────────────────────────────────
const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const b64Cache = {};
function b64(file) {
  if (!b64Cache[file]) {
    const mime = file.endsWith('.png') ? 'image/png' : 'image/jpeg';
    b64Cache[file] = `data:${mime};base64,` + fs.readFileSync(path.join(IMG, file)).toString('base64');
  }
  return b64Cache[file];
}
function toSVG(els) {
  const o = ['<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="1080" viewBox="0 0 1920 1080">', `<rect x="0" y="0" width="1920" height="1080" fill="#${C.paper}"/>`];
  for (const e of els) {
    if (e.k === 'r') o.push(`<rect x="${e.x}" y="${e.y}" width="${e.w}" height="${e.h}" fill="${e.f ? '#' + e.f : 'none'}"${e.s ? ` stroke="#${e.s}" stroke-width="${e.sw || 1}"` : ''}/>`);
    else if (e.k === 'l') o.push(`<line x1="${e.x1}" y1="${e.y1}" x2="${e.x2}" y2="${e.y2}" stroke="#${e.c}" stroke-width="${e.w}"${e.dash ? ' stroke-dasharray="8 6"' : ''}/>`);
    else if (e.k === 'o') o.push(`<circle cx="${e.cx}" cy="${e.cy}" r="${e.r}" fill="${e.f ? '#' + e.f : 'none'}"${e.s ? ` stroke="#${e.s}" stroke-width="${e.sw || 1}"` : ''}/>`);
    else if (e.k === 'tri') { const dx = Math.cos(e.ang), dy = Math.sin(e.ang), bx = e.x - dx * e.s, by = e.y - dy * e.s, hw = e.s * 0.42; o.push(`<polygon points="${e.x.toFixed(1)},${e.y.toFixed(1)} ${(bx - dy * hw).toFixed(1)},${(by + dx * hw).toFixed(1)} ${(bx + dy * hw).toFixed(1)},${(by - dx * hw).toFixed(1)}" fill="#${e.f}"/>`); }
    else if (e.k === 'p') o.push(`<${e.open ? 'polyline' : 'polygon'} points="${e.p.map(q => q[0].toFixed(1) + ',' + q[1].toFixed(1)).join(' ')}" fill="${e.f ? '#' + e.f : 'none'}"${e.s ? ` stroke="#${e.s}" stroke-width="${e.sw || 1}"` : ''}/>`);
    else if (e.k === 's4') { const q = e.r * 0.17, p = []; for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4, t = i % 2 ? q * 1.41 : e.r; p.push((e.cx + Math.cos(a) * t).toFixed(1) + ',' + (e.cy + Math.sin(a) * t).toFixed(1)); } o.push(`<polygon points="${p.join(' ')}" fill="#${e.f}"/>`); }
    else if (e.k === 'i' && e.round) o.push(`<clipPath id="r${e.x}_${e.y}"><ellipse cx="${e.x + e.w / 2}" cy="${e.y + e.h / 2}" rx="${e.w / 2}" ry="${e.h / 2}"/></clipPath><image x="${e.x}" y="${e.y}" width="${e.w}" height="${e.h}" preserveAspectRatio="none" clip-path="url(#r${e.x}_${e.y})" href="${b64(e.file)}"/>`);
    else if (e.k === 'i') o.push(`<image x="${e.x}" y="${e.y}" width="${e.w}" height="${e.h}" preserveAspectRatio="${e.cover ? 'xMidYMid slice' : 'none'}" href="${b64(e.file)}"/>`);
    else if (e.k === 't') {
      const F = FONT[e.f], L = e.s * e.lh / 100;
      const ax = e.al === 'c' ? e.x + e.w / 2 : e.al === 'r' ? e.x + e.w : e.x;
      const anchor = e.al === 'c' ? 'middle' : e.al === 'r' ? 'end' : 'start';
      const spans = e.t.split('\n').map((ln, i) => `<tspan x="${ax}" y="${(e.y + L * i + L / 2 + 0.38 * e.s).toFixed(1)}">${esc(ln) || ' '}</tspan>`).join('');
      o.push(`<text font-family="${F.svg}" font-weight="${F.w}" font-size="${e.s}" fill="#${e.c}" text-anchor="${anchor}"${e.ls ? ` letter-spacing="${e.ls}"` : ''}>${spans}</text>`);
    }
  }
  o.push('</svg>');
  return o.join('\n');
}

// ── 출력: PPTX ───────────────────────────────────────────────
const IN = v => v / 144;
// 그림 설명(화면 낭독용). 비워 두면 컴퓨터의 파일 경로가 그대로 적히므로 반드시 채운다
const NAMES = { pilgrim: '제0호', kyle: '카일', orphe: '오르페', cornel: '코넬', bron: '브론', serena: '세레나', nautilarch: '노틸라크', coralia: '코랄리아', pelagia: '펠라기아', aurel: '아우렐', nerea: '네레아', orcanos: '오르카노스', emblem_17: '제17호 상징 문양', emblem_chorus: '침묵의 합창 상징 문양', ending_: '엔딩 그림', ability_: '이동 능력', weapon_: '무기', bl_: '블렌더 가안', title_v2: '제0호와 오르카노스', banner_: '구역 배경', z0: '구역 배경' };
const altOf = e => e.alt || (Object.entries(NAMES).find(([k]) => e.file.includes(k)) || [0, '그림'])[1];
function toPptx(pptx, els, name) {
  const s = pptx.addSlide();
  s.background = { color: C.paper };
  for (const e of els) {
    // 기록책 디자인: 틀 그림을 장 바탕으로 깔고, 그림을 정한 자리만 잘라 넣는다 (자른 모양은 그림_모양_자르기.py가 입힌다)
    if (e.k === 'bg') { s.background = { path: e.path }; continue; }
    if (e.k === 'pic') {
      s.addImage({ path: path.join(IMG, e.file), x: IN(e.x), y: IN(e.y), w: IN(e.W), h: IN(e.H), rotate: e.rot || 0, altText: altOf(e), sizing: { type: 'crop', x: IN(e.cx), y: IN(e.cy), w: IN(e.w), h: IN(e.h) } });
      continue;
    }
    if (e.k === 'r') s.addShape(pptx.ShapeType.rect, { x: IN(e.x), y: IN(e.y), w: IN(e.w), h: IN(e.h), fill: e.f ? { color: e.f } : { type: 'none' }, line: e.s ? { color: e.s, width: (e.sw || 1) * 0.5 } : { type: 'none' } });
    else if (e.k === 'o') s.addShape(pptx.ShapeType.ellipse, { x: IN(e.cx - e.r), y: IN(e.cy - e.r), w: IN(2 * e.r), h: IN(2 * e.r), fill: e.f ? { color: e.f } : { type: 'none' }, line: e.s ? { color: e.s, width: (e.sw || 1) * 0.5 } : { type: 'none' } });
    else if (e.k === 'tri') { const w = e.s * 0.84, h = e.s, cx = e.x - Math.cos(e.ang) * h / 2, cy = e.y - Math.sin(e.ang) * h / 2; s.addShape(pptx.ShapeType.triangle, { x: IN(cx - w / 2), y: IN(cy - h / 2), w: IN(w), h: IN(h), rotate: e.ang * 180 / Math.PI + 90, fill: { color: e.f }, line: { type: 'none' } }); }
    else if (e.k === 'p') {
      const xs = e.p.map(q => q[0]), ys = e.p.map(q => q[1]), x = Math.min(...xs), y = Math.min(...ys), w = Math.max(1, Math.max(...xs) - x), h = Math.max(1, Math.max(...ys) - y);
      const pts = e.p.map((q, i) => ({ x: IN(q[0] - x), y: IN(q[1] - y), ...(i ? {} : { moveTo: true }) })); if (!e.open) pts.push({ close: true });
      s.addShape('custGeom', { x: IN(x), y: IN(y), w: IN(w), h: IN(h), points: pts, fill: e.f ? { color: e.f } : { type: 'none' }, line: e.s ? { color: e.s, width: (e.sw || 1) * 0.5 } : { type: 'none' } });
    }
    else if (e.k === 's4') s.addShape(pptx.ShapeType.star4, { x: IN(e.cx - e.r), y: IN(e.cy - e.r), w: IN(2 * e.r), h: IN(2 * e.r), fill: { color: e.f }, line: { type: 'none' } });
    else if (e.k === 'l') {
      const x = Math.min(e.x1, e.x2), y = Math.min(e.y1, e.y2);
      const flipV = (e.x2 - e.x1) * (e.y2 - e.y1) < 0;
      s.addShape(pptx.ShapeType.line, { x: IN(x), y: IN(y), w: IN(Math.abs(e.x2 - e.x1)), h: IN(Math.abs(e.y2 - e.y1)), flipV, line: { color: e.c, width: e.w * 0.5, dashType: e.dash ? 'dash' : 'solid' } });
    } else if (e.k === 'i' && e.cover) {
      const d = dims(e.file), k = Math.max(e.w / d.w, e.h / d.h), w = d.w * k, h = d.h * k;
      s.addImage({ path: path.join(IMG, e.file), x: IN(e.x), y: IN(e.y), w: IN(w), h: IN(h), altText: altOf(e), sizing: { type: 'crop', x: IN((w - e.w) / 2), y: IN((h - e.h) / 2), w: IN(e.w), h: IN(e.h) } });
    } else if (e.k === 'i') s.addImage({ path: path.join(IMG, e.file), x: IN(e.x), y: IN(e.y), w: IN(e.w), h: IN(e.h), altText: altOf(e), rounding: !!e.round });
    else if (e.k === 't') {
      const n = e.t.split('\n').length;
      // 줄은 미리 나눠 두었으므로, 글꼴이 바뀌어도 PowerPoint가 줄을 새로 바꾸지 않게 한다
      s.addText(e.t, { x: IN(e.x), y: IN(e.y), w: IN(e.w), h: IN(n * e.s * e.lh / 100 + 4), fontFace: FONT[e.f].pptx, fontSize: e.s * 0.5, color: e.c, align: e.al === 'c' ? 'center' : e.al === 'r' ? 'right' : 'left', valign: 'top', margin: 0, lineSpacingMultiple: e.lh / 100 * 0.9, charSpacing: e.ls ? e.ls * 0.5 : undefined, fit: 'none', wrap: !e.t.split('\n').every(l => wide(l, e.s, e.f) <= e.w + 2), ...(e.out ? { outline: { color: e.out[0], size: e.out[1] } } : {}) });
    }
  }
}

// ── 글자 폭 재기와 검사 ──────────────────────────────────────
const GW = JSON.parse(fs.readFileSync(path.join(__dirname, '..', '..', '기록책 디자인', '글자폭.json'), 'utf8'));
const wide = (t, s, f) => [...t].reduce((a, c) => a + (GW[f || (s >= BIG ? 'B' : 'Md')][c] || 0.89), 0) * s;
const SPARE = 1.05; // 맑은 고딕 같은 대체 글꼴이 조금 더 넓다
// 폭 w에 맞춰 줄을 나눈다. 원래 있던 줄바꿈은 지우고, 줄 길이가 고르게 되는 자리를 찾는다
function wrap(t, s, w) {
  const W = t.replace(/\n/g, ' ').split(' '), cut = m => { const L = ['']; for (const q of W) { const n = L[L.length - 1] ? L[L.length - 1] + ' ' + q : q; if (wide(n, s) * SPARE <= m || !L[L.length - 1]) L[L.length - 1] = n; else L.push(q); } return L; };
  const n = cut(w - 14).length; let m = w - 14; while (m > 80 && cut(m - 12).length === n && cut(m - 12).every(l => wide(l, s) * SPARE <= m - 12)) m -= 12;
  return cut(m).join('\n');
}
// 줄바꿈은 그대로 두고, 폭 w에 들어가는 가장 큰 크기(짝수)를 찾는다
function fit(t, s, w, min = MIN) { while (s > min && Math.max(...t.split('\n').map(l => wide(l, s))) * SPARE > w - 12) s -= 2; return s; }
// 눈으로 보기 전에 거르는 검사: 글끼리 겹침, 종이 밖, 상자보다 긴 글
function check(name, i, els) {
  const L = [], out = [];
  els.filter(e => e.k === 't').forEach(e => e.t.split('\n').forEach((ln, k) => { if (!ln.trim()) return; const w = wide(ln, e.s, e.f), h = e.s * e.lh / 100, y = e.y + k * h, x = e.al === 'c' ? e.x + (e.w - w) / 2 : e.al === 'r' ? e.x + e.w - w : e.x; if (w > e.w - 8) out.push(`긴 글 ${Math.round(w)}/${Math.round(e.w)}: ${ln}`); L.push([x, y + h * 0.16, x + w, y + h * 0.5 + e.s * 0.42, ln, e]); }));
  L.forEach((a, m) => { if (!a[5].page && (a[2] > 1722 || a[0] < 104 || a[3] > 1012 || a[1] < 56)) out.push(`종이 밖 ${a.slice(0, 4).map(Math.round)}: ${a[4]}`); L.slice(m + 1).forEach(b => { if (a[5] !== b[5] && !(a[5].page && b[5].page) && a[0] < b[2] - 2 && a[2] > b[0] + 2 && a[1] < b[3] - 1 && a[3] > b[1] + 1) out.push(`글 겹침: ${a[4]} × ${b[4]}`); }); });
  els.filter(e => e.k === 'p').forEach(e => { const ys = e.p.map(q => q[1]), xs = e.p.map(q => q[0]), a = Math.min(...ys), b = Math.max(...ys), l = Math.min(...xs), r = Math.max(...xs), y = (a + b) / 2; if (b - a < 16 && r - l > 100) L.forEach(q => { if (q[0] < r && q[2] > l && y > q[1] + 1 && y < q[3] - 1) out.push(`줄이 글을 지남: ${q[4]}`); }); });
  if (out.length) console.log(`[${i + 1} ${name}]\n  ` + out.join('\n  '));
}
// 옛 좌표(본문 x 240~1824)로 짠 장을 새 책 틀 자리(x 112~1712)로 옮긴다. fix가 붙은 것은 이미 새 자리다
function shift(els) {
  const q = els.find(e => e.k === 'shift'); if (!q) return els;
  const k = 1600 / 1584, X = x => 112 + (x - 240) * k, Y = y => y + q.dy;
  els.forEach(e => {
    if (e.fix || e.k === 'shift' || e.k === 'bg') return;
    if (e.k === 'l') { e.x1 = X(e.x1); e.x2 = X(e.x2); e.y1 = Y(e.y1); e.y2 = Y(e.y2); }
    else if (e.k === 'o' || e.k === 's4') { e.cx = X(e.cx); e.cy = Y(e.cy); }
    else if (e.k === 'p') e.p = e.p.map(([a, b]) => [X(a), Y(b)]);
    else if (e.k === 'tri') { e.x = X(e.x); e.y = Y(e.y); }
    else if (e.k === 'i' && !e.cover || e.k === 'pic') { e.x = X(e.x) + e.w * (k - 1) / 2; e.y = Y(e.y); }
    else { e.x = X(e.x); e.y = Y(e.y); e.w *= k; }
  });
  return els.filter(e => e.k !== 'shift');
}

// ── 실행 ────────────────────────────────────────────────────
// 일부만 뽑아 볼 때: ONLY=3,5,7 (장 번호). 쪽번호와 목차는 전체 기준 그대로다
function build(SVG_OUT, o = {}) {
  const out = process.env.PPTX_OUT || o.out || PPTX_OUT, only = process.env.ONLY && process.env.ONLY.split(',').map(Number);
  fs.mkdirSync(SVG_OUT, { recursive: true });
  const pptx = new PptxGenJS();
  pptx.layout = 'LAYOUT_WIDE';
  pptx.title = process.env.PPTX_TITLE || o.title || 'PELAGOS 3.0 스토리 기획서';
  const allText = [], layout = [];
  SLIDES.forEach((sl, i) => {
    if (only && !only.includes(i + 1)) return;
    E = [];
    CUR = sl.name;
    sl.fn();
    E = shift(E);
    const no = o.num ? o.num(sl.name) : i + 1;
    if (o.pages && i && no) E.push({ k: 't', x: 1776, y: o.num ? 984 : 990, t: String(no), s: o.num ? 36 : 32, c: C.sub, ls: 0, al: 'c', w: 124, page: true }); // 쪽번호는 색인표 아래
    E.forEach(e => {
      if (e.k !== 't') return;
      e.s = Math.max(MIN, e.s);
      e.f = e.bf || (e.s >= BIG ? 'B' : 'Md');
      e.lh = e.s >= BIG ? LH_BIG : LH_SMALL; // 12/22 디렉터 지시: 줄 간격은 두 가지만
      e.t = e.t.replace(/[–—]/g, '~'); // 경기천년제목에 없는 줄표는 물결표로
    });
    if (o.pages) check(sl.name, i, E);
    if (process.env.SVG) fs.writeFileSync(path.join(SVG_OUT, `s${String(i).padStart(2, '0')}.svg`), toSVG(E));
    toPptx(pptx, E, sl.name);
    layout.push(E.filter(e => e.k === 't'));
    allText.push(`## ${i + 1} ${sl.name}\n` + E.filter(e => e.k === 't').map(e => e.t).join('\n'));
  });
  fs.writeFileSync(path.join(SVG_OUT, '글_배치.json'), JSON.stringify(layout)); // 폭_검사.py가 읽는다
  fs.writeFileSync(path.join(SVG_OUT, '전체_글.txt'), allText.join('\n\n'));
  return pptx.writeFile({ fileName: out }).then(f => console.log('장 수', layout.length, '→', path.basename(f)));
}

module.exports = { config, raw: e => { E.push(e); return e; }, cur: () => CUR, count: () => E.length, since: n => E.slice(n), wide, wrap, fit, dims, C, K, IMG, SLIDES, add, pg, span, rect, line, oval, poly, tri, text, img, cover, figure, stand, elderMark, smooth, curve, arc, whale, chain, drop, note, bell, dome, valve, book, sheet, stele, kid, ribs, fork, tag, cold, gate, arrow, pipe, face, build };
