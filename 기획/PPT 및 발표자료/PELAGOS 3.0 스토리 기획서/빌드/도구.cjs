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

const C = {
  paper: 'F2EEE5', ink: '15191E', sub: '4F565D', faint: 'CEC6B6', win: '1C2024', stage: '20262C', // stage: 누끼 인물 뒤 먹색 바탕
  ivory: 'EEEAE0', ivorySub: 'B9B3A6', hi: 'E7E2D6',
  why: 'E4DED1', whyLine: 'BDB4A3', // '왜' 장(보충 설명) 바탕과 선
  a1: '9A6A0E', a2: '137A6E', a3: 'B8392C', a4: 'A8501E', a5: '5E4FA0',
  gauge: '8B8A83', // '전체 조망' 수심선
};
const FONT = {
  GB: { pptx: 'Gowun Batang', svg: 'Gowun Batang', w: 400 },
  R: { pptx: 'Pretendard', svg: 'Noto Sans KR', w: 400 },
  M: { pptx: 'Pretendard SemiBold', svg: 'Noto Sans KR', w: 500 },
  // 12/22 디렉터 지시: 글꼴은 경기천년제목. 큰 글씨(30px 이상)는 Bold, 작은 글씨는 Medium
  B: { pptx: 'GyeonggiTitle Bold', svg: 'GyeonggiTitle', w: 700 },
  Md: { pptx: 'GyeonggiTitle Medium', svg: 'GyeonggiTitle', w: 500 },
};
const BIG = 30; // 이 크기(px) 이상이면 Bold
const LH_BIG = 120, LH_SMALL = 140; // 줄 간격(%): 큰 글씨 1.2배, 작은 글씨 1.4배
if (process.env.FONT_TEST) Object.values(FONT).forEach(f => { f.pptx = process.env.FONT_TEST; });
const DEPTHS = ['0m', '-150m', '-350m', '-580m', '-850m', '-1,200m'];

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
  const e = { k: 't', x, y, t, f: o.f || 'R', s: o.s || 24, c: o.c || C.ink, lh: o.lh || 150, ls: o.ls || 0, al: o.al || 'l', w: o.w || 900 };
  E.push(e);
  return y + t.split('\n').length * e.s * e.lh / 100; // 다음 줄 y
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

function gauge(cur, ac) {
  const top = 150, h = 780, all = cur === null, base = all ? C.gauge : C.ink;
  rect(84, top, 1.5, h, base);
  DEPTHS.forEach((d, i) => {
    const y = top + h * i / 5, on = d === cur;
    rect(on ? 70 : 78, y - (on ? 2 : 0.75), on ? 30 : 14, on ? 4 : 1.5, on ? ac : base);
    text(108, y - (on ? 17 : 14), d, { f: on ? 'M' : 'R', s: on ? 22 : 18, c: on ? ac : all ? C.gauge : C.sub, w: 120, lh: 120 });
  });
  if (all) text(78, top + h + 34, '전체 조망', { s: 18, c: C.gauge, w: 140, lh: 120 });
  if (cur === '-420m') {
    const y = top + h * (2 + 0.45) / 5;
    rect(84, y - 2, 34, 4, ac);
    text(126, y - 17, '-420m', { f: 'M', s: 22, c: ac, w: 104, lh: 120 });
  }
}
function head(label, title, ac, x = 240, w = 1584) {
  text(x, 90, label, { s: 26, c: ac, w });
  return text(x, 132, title, { s: 50, w });
}
function intent(body, ac, top = 900, label = '설계 의도') {
  line(240, top, 1824, top, C.faint, 1.5);
  text(240, top + 24, label, { s: 24, c: ac, w: 160 });
  text(430, top + 24, body, { s: 25, w: 1394 });
}
function foot(t) { text(1524, 1014, t, { s: 20, c: C.sub, w: 300, al: 'r', lh: 120 }); E[E.length - 1].foot = true; }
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
const K = { L: 'B9B3A6', W: 'EEEAE0', G: 'F2BD54', T: '54E8D0', R: 'FF6B5A', V: 'A898E8', B: '7FD6E8', D: '3E4A55', DD: '2C363F' };
const curve = (P, c, w = 3) => poly(smooth(P, true), null, { s: c, sw: w, open: true });
const arc = (cx, cy, rx, ry, a0, a1, c, w = 3) => { const P = []; for (let i = 0; i <= 24; i++) { const a = a0 + (a1 - a0) * i / 24; P.push([cx + rx * Math.cos(a), cy + ry * Math.sin(a)]); } poly(P, null, { s: c, sw: w, open: true }); };
// 고래: w = 길이, f = 1이면 오른쪽을 본다. eye: 'open' | 'shut'
function whale(cx, cy, w, o = {}) {
  const f = o.f || 1, q = P => P.map(([a, b]) => [cx + a * w * f, cy + b * w]);
  poly(smooth(q([[0.5, 0.02], [0.44, -0.1], [0.28, -0.17], [0.05, -0.17], [-0.18, -0.1], [-0.34, -0.03], [-0.42, -0.05], [-0.52, -0.14], [-0.47, -0.01], [-0.53, 0.09], [-0.41, 0.04], [-0.3, 0.06], [-0.1, 0.13], [0.15, 0.17], [0.36, 0.14], [0.47, 0.09]])), o.c || K.D, { s: o.s || K.L, sw: o.sw || 2 });
  poly(smooth(q([[0.48, 0.06], [0.3, 0.07], [0.08, 0.08], [-0.1, 0.115], [0.15, 0.162], [0.36, 0.132], [0.46, 0.088]])), o.belly || K.L);
  poly(smooth(q([[0.2, 0.08], [0.08, 0.22], [0.02, 0.23], [0.08, 0.09]])), o.c || K.D, { s: o.s || K.L, sw: o.sw || 2 });
  const [[ex, ey]] = q([[0.37, 0.0]]);
  if (o.eye === 'shut') arc(ex, ey, w * 0.028, w * 0.02, 0, Math.PI, o.eyec || K.W, Math.max(2, w * 0.008)); else oval(ex, ey, w * 0.017, o.eyec || K.T);
}
function chain(x1, y1, x2, y2, c = K.G, r = 9) { const L = Math.hypot(x2 - x1, y2 - y1), n = Math.max(1, Math.round(L / (r * 1.5))); for (let i = 0; i <= n; i++) oval(x1 + (x2 - x1) * i / n, y1 + (y2 - y1) * i / n, r, null, { s: c, sw: Math.max(2, r * 0.36) }); }
function drop(x, y, s, c = K.G) { poly(smooth([[x, y - s], [x + s * 0.55, y + s * 0.1], [x + s * 0.42, y + s * 0.65], [x, y + s * 0.85], [x - s * 0.42, y + s * 0.65], [x - s * 0.55, y + s * 0.1]]), c); }
function note(x, y, s, c) { oval(x - s * 0.2, y + s * 0.32, s * 0.2, c); line(x - s * 0.02, y + s * 0.3, x - s * 0.02, y - s * 0.5, c, Math.max(2, s * 0.09)); poly([[x - s * 0.02, y - s * 0.52], [x + s * 0.34, y - s * 0.26], [x + s * 0.3, y - s * 0.02], [x - s * 0.02, y - s * 0.24]], c); }
function bell(x, y, s, c = K.G, ring) {
  oval(x, y - s * 0.52, s * 0.1, null, { s: c, sw: Math.max(2, s * 0.06) });
  poly(smooth([[x, y - s * 0.44], [x + s * 0.24, y - s * 0.32], [x + s * 0.3, y + s * 0.08], [x + s * 0.44, y + s * 0.28], [x, y + s * 0.3], [x - s * 0.44, y + s * 0.28], [x - s * 0.3, y + s * 0.08], [x - s * 0.24, y - s * 0.32]]), c); oval(x, y + s * 0.38, s * 0.1, c);
  if (ring) [0.75, 1].forEach(k => { arc(x, y, s * k, s * k, -0.6, 0.6, c, 3); arc(x, y, s * k, s * k, Math.PI - 0.6, Math.PI + 0.6, c, 3); });
}
function dome(x, y, w, h, c, lit) { // (x, y)는 바닥 가운데
  const P = []; for (let i = 0; i <= 20; i++) { const a = Math.PI + Math.PI * i / 20; P.push([x + w / 2 * Math.cos(a), y + h * Math.sin(a)]); }
  poly(P, lit ? '5A4A22' : K.DD, { s: c, sw: 3 });
  [-0.28, 0, 0.28].forEach(k => { const t = Math.sqrt(1 - 4 * k * k); line(x + w * k, y, x + w * k, y - h * t, c, 1.5); });
  if (lit) [-0.36, -0.14, 0.14, 0.36].forEach(k => rect(x + w * k - w * 0.03, y - h * 0.36, w * 0.06, h * 0.2, K.G));
}
function valve(x, y, r, c = K.R) { oval(x, y, r, null, { s: c, sw: r * 0.2 }); [0.4, 1.45, 2.5].forEach(a => line(x - r * Math.cos(a), y - r * Math.sin(a), x + r * Math.cos(a), y + r * Math.sin(a), c, r * 0.14)); oval(x, y, r * 0.24, c); }
function book(x, y, w, h, c = K.L, hot = K.G) { // 장부. 가운데 줄 하나가 부풀려져 있다
  rect(x - w / 2, y - h / 2, w, h, K.DD, { s: c, sw: 3 }); line(x, y - h / 2, x, y + h / 2, c, 3);
  [-0.26, 0, 0.26].forEach((d, i) => { line(x - w * 0.4, y + d * h, x - w * 0.1, y + d * h, c, 3); if (i === 1) rect(x + w * 0.08, y - h * 0.09, w * 0.36, h * 0.18, hot); else line(x + w * 0.1, y + d * h, x + w * 0.3, y + d * h, c, 3); });
}
function sheet(x, y, w, h, t, c = K.T) { rect(x - w / 2, y - h / 2, w, h, K.W); text(x - w / 2, y - h * 0.4, t, { s: Math.round(h * 0.25), c: '15191E', w, al: 'c' }); rect(x - w / 2, y - h / 2, w, 5, c); } // 실측 기록
function stele(x, y, w, h, c = 'B9B3A6') { poly([[x - w / 2, y], [x - w / 2, y - h * 0.86], [x, y - h], [x + w / 2, y - h * 0.86], [x + w / 2, y]], c); [0.72, 0.58, 0.44, 0.3].forEach((k, i) => line(x - w * 0.3, y - h * k, x + w * (i % 2 ? 0.14 : 0.3), y - h * k, '4F565D', 3)); }
function kid(x, y, s, c = K.W, o = {}) { // 골각족 유생 잠수부의 실루엣 (상징)
  poly(smooth([[x - s * 0.2, y + s * 0.1], [x + s * 0.2, y + s * 0.1], [x + s * 0.24, y + s * 0.5], [x, y + s * 0.66], [x - s * 0.24, y + s * 0.5]]), o.b || '3A8590'); oval(x, y - s * 0.14, s * 0.3, c);
  if (!o.blank) { oval(x - s * 0.11, y - s * 0.12, s * 0.045, '15191E'); oval(x + s * 0.11, y - s * 0.12, s * 0.045, '15191E'); }
  curve([[x + s * 0.18, y + s * 0.46], [x + s * 0.42, y + s * 0.5], [x + s * 0.52, y + s * 0.3]], o.b || '3A8590', s * 0.1);
}
function ribs(x, y, w, h, holes) { // 고래 뼈. 구멍은 온기관 자국
  curve([[x - w / 2, y], [x - w * 0.2, y - h * 0.08], [x + w * 0.2, y - h * 0.06], [x + w / 2, y]], K.W, 9);
  for (let i = 0; i < 5; i++) { const a = x - w * 0.34 + i * w * 0.16, k = 1 - Math.abs(i - 2) * 0.14; curve([[a, y - h * 0.05], [a - w * 0.05, y - h * 0.5 * k], [a + w * 0.03, y - h * k]], K.W, 9); if (holes) oval(a - w * 0.045, y - h * 0.5 * k, 7, 'B8392C', { s: K.R, sw: 3 }); }
}
function fork(x, y, s, c = K.R) { curve([[x - s * 0.22, y - s * 0.5], [x - s * 0.22, y - s * 0.02], [x, y + s * 0.12], [x + s * 0.22, y - s * 0.02], [x + s * 0.22, y - s * 0.5]], c, s * 0.09); line(x, y + s * 0.12, x, y + s * 0.5, c, s * 0.09); } // 공명 음차
function tag(x, y, s, t, c = K.L) { chain(x - s * 0.2, y - s * 0.75, x, y - s * 0.42, c, s * 0.06); rect(x - s * 0.5, y - s * 0.36, s, s * 0.72, '56606A', { s: c, sw: 3 }); text(x - s * 0.5, y - s * 0.3, t, { s: Math.round(s * 0.42), c: K.W, w: s, al: 'c' }); }
function cold(x, y, s, c = K.B) { [0, 1, 2].forEach(i => { const a = i * Math.PI / 3; line(x - s * Math.cos(a), y - s * Math.sin(a), x + s * Math.cos(a), y + s * Math.sin(a), c, Math.max(2, s * 0.16)); }); }
function gate(x, y, w, h, c = K.L) { rect(x - w / 2, y - h, w, h, '39434C', { s: c, sw: 3 }); line(x, y - h, x, y, c, 3); oval(x - w * 0.1, y - h * 0.45, 4, K.G); oval(x + w * 0.1, y - h * 0.45, 4, K.G); }
function arrow(x1, y1, x2, y2, c = C.ink, w = 3, s = 18) { const a = Math.atan2(y2 - y1, x2 - x1); line(x1, y1, x2 - Math.cos(a) * s * 0.8, y2 - Math.sin(a) * s * 0.8, c, w); tri(x2, y2, a, s, c); }
function pipe(P, c, w) { P.slice(1).forEach((q, i) => line(P[i][0], P[i][1], q[0], q[1], c, w)); }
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
function toPptx(pptx, els, name) {
  const s = pptx.addSlide();
  s.background = { color: C.paper };
  for (const e of els) {
    // 기록책 디자인: 틀 그림을 장 바탕으로 깔고, 그림을 정한 자리만 잘라 넣는다 (자른 모양은 그림_모양_자르기.py가 입힌다)
    if (e.k === 'bg') { s.background = { path: e.path }; continue; }
    if (e.k === 'pic') {
      s.addImage({ path: path.join(IMG, e.file), x: IN(e.x), y: IN(e.y), w: IN(e.W), h: IN(e.H), rotate: e.rot || 0, altText: e.alt, sizing: { type: 'crop', x: IN(e.cx), y: IN(e.cy), w: IN(e.w), h: IN(e.h) } });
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
      s.addImage({ path: path.join(IMG, e.file), x: IN(e.x), y: IN(e.y), w: IN(w), h: IN(h), sizing: { type: 'crop', x: IN((w - e.w) / 2), y: IN((h - e.h) / 2), w: IN(e.w), h: IN(e.h) } });
    } else if (e.k === 'i') s.addImage({ path: path.join(IMG, e.file), x: IN(e.x), y: IN(e.y), w: IN(e.w), h: IN(e.h), rounding: !!e.round });
    else if (e.k === 't') {
      const n = e.t.split('\n').length;
      s.addText(e.t, { x: IN(e.x), y: IN(e.y), w: IN(e.w), h: IN(n * e.s * e.lh / 100 + 4), fontFace: FONT[e.f].pptx, fontSize: e.s * 0.5, color: e.c, align: e.al === 'c' ? 'center' : e.al === 'r' ? 'right' : 'left', valign: 'top', margin: 0, lineSpacingMultiple: e.lh / 100 * 0.9, charSpacing: e.ls ? e.ls * 0.5 : undefined, fit: 'none', wrap: true });
    }
  }
}

// ── 실행 ────────────────────────────────────────────────────
function build(SVG_OUT) {
fs.mkdirSync(SVG_OUT, { recursive: true });
const pptx = new PptxGenJS();
pptx.layout = 'LAYOUT_WIDE';
pptx.title = process.env.PPTX_TITLE || 'PELAGOS 3.0 스토리 기획서';
const allText = [], layout = [];
SLIDES.forEach((sl, i) => {
  E = [];
  CUR = sl.name;
  sl.fn();
  E.forEach(e => {
    if (e.k !== 't') return;
    e.f = e.s >= BIG ? 'B' : 'Md';
    e.lh = e.s >= BIG ? LH_BIG : LH_SMALL; // 12/22 디렉터 지시: 줄 간격은 두 가지만
    e.t = e.t.replace(/[–—]/g, '~'); // 경기천년제목에 없는 줄표는 물결표로
    if (e.foot) e.t = e.t.replace(/\d+$/, String(i + 1));
  });
  fs.writeFileSync(path.join(SVG_OUT, `s${String(i).padStart(2, '0')}.svg`), toSVG(E));
  toPptx(pptx, E, sl.name);
  layout.push(E.filter(e => e.k === 't'));
  allText.push(`## ${i} ${sl.name}\n` + E.filter(e => e.k === 't').map(e => e.t).join('\n'));
});
fs.writeFileSync(path.join(SVG_OUT, '글_배치.json'), JSON.stringify(layout)); // 폭_검사.py가 읽는다
fs.writeFileSync(path.join(SVG_OUT, '전체_글.txt'), allText.join('\n\n'));
pptx.writeFile({ fileName: PPTX_OUT }).then(f => console.log('장 수', SLIDES.length, '→', path.basename(f)));
}

module.exports = { raw: e => E.push(e), dims, C, K, IMG, SLIDES, add, pg, span, rect, line, oval, poly, tri, text, img, cover, gauge, head, intent, foot, figure, stand, elderMark, smooth, curve, arc, whale, chain, drop, note, bell, dome, valve, book, sheet, stele, kid, ribs, fork, tag, cold, gate, arrow, pipe, face, build };
