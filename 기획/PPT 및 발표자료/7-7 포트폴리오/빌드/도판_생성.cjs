// PELAGOS 포트폴리오 도판 생성기: 막 전환 배너 5장(1920×720)과 상징 문양 2장(900×900)을 SVG로 그린다.
// 실행: node 도판_생성.cjs <SVG 출력 폴더>   → 그 뒤 도판_변환.sh가 크롬으로 PNG를 뽑아 그림/에 넣는다.
// 화풍: 일정한 잉크 외곽선(#040A10) + 2~3단 평면 셀. 그라데이션·흐림 효과는 쓰지 않는다.
'use strict';
const fs = require('fs');
const path = require('path');
const OUT = process.argv[2];
const INK = '#040A10';

// ── 도구 ────────────────────────────────────────────────────
let seed = 1, uid = 0, B = [];
const rnd = (a = 1, b) => { seed = (seed * 16807) % 2147483647; const r = (seed - 1) / 2147483646; return b === undefined ? r * a : a + r * (b - a); };
const put = s => B.push(s);
const n1 = v => (+v).toFixed(1);
const poly = p => 'M' + p.map(q => n1(q[0]) + ',' + n1(q[1])).join('L') + 'Z';
// 점들을 부드럽게 잇는다 (닫힘/열림)
function smooth(p, closed = true) {
  const N = p.length, g = i => closed ? p[(i + N) % N] : p[Math.max(0, Math.min(N - 1, i))];
  let d = `M${n1(p[0][0])},${n1(p[0][1])}`;
  for (let i = 0; i < (closed ? N : N - 1); i++) {
    const a = g(i - 1), b = g(i), c = g(i + 1), e = g(i + 2);
    d += `C${n1(b[0] + (c[0] - a[0]) / 6)},${n1(b[1] + (c[1] - a[1]) / 6)} ${n1(c[0] - (e[0] - b[0]) / 6)},${n1(c[1] - (e[1] - b[1]) / 6)} ${n1(c[0])},${n1(c[1])}`;
  }
  return d + (closed ? 'Z' : '');
}
const fill = (d, c, o = 1) => put(`<path d="${d}" fill="${c}"${o < 1 ? ` opacity="${o}"` : ''}/>`);
const stroke = (d, c, w, o = 1) => put(`<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"${o < 1 ? ` opacity="${o}"` : ''}/>`);
const dot = (x, y, r, c, o = 1) => put(`<circle cx="${n1(x)}" cy="${n1(y)}" r="${n1(r)}" fill="${c}"${o < 1 ? ` opacity="${o}"` : ''}/>`);
// 셀 음영: 그늘 바탕 위에 같은 모양을 밀어 중간·밝은 면을 얹고 잉크 선으로 닫는다
function cel(d, [sh, mid, hi], o = {}) {
  const { dx = -12, dy = -8, sw = 5, k = 2.2, inner = '' } = o, id = 'c' + (++uid);
  put(`<clipPath id="${id}"><path d="${d}"/></clipPath><g clip-path="url(#${id})"><path d="${d}" fill="${sh}"/><path d="${d}" fill="${mid}" transform="translate(${dx},${dy})"/>`);
  // 밝은 면은 가장자리 띠로만: 밀어 낸 모양의 바깥쪽
  if (hi) put(`<path d="${d}" fill="none" stroke="${hi}" stroke-width="${Math.abs(dx) * 1.1}" transform="translate(${-dx * 0.15},${-dy * 0.15})" clip-path="url(#${id})" stroke-dasharray="${o.hd || '90 46 30 60'}"/>`);
  if (inner) put(inner);
  put(`</g><path d="${d}" fill="none" stroke="${INK}" stroke-width="${sw}" stroke-linejoin="round"/>`);
}
// 굵은 선(관·줄기·쇠살): 잉크 → 색 → 밝은 줄
function tube(d, w, c, hi, sw = 4) {
  stroke(d, INK, w + sw * 2); stroke(d, c, w);
  if (hi) put(`<path d="${d}" fill="none" stroke="${hi}" stroke-width="${w * 0.28}" stroke-linecap="round" transform="translate(${-w * 0.2},${-w * 0.12})"/>`);
}
const ell = (x, y, rx, ry = rx) => `M${n1(x - rx)},${n1(y)}A${n1(rx)},${n1(ry)} 0 1 1 ${n1(x + rx)},${n1(y)}A${n1(rx)},${n1(ry)} 0 1 1 ${n1(x - rx)},${n1(y)}Z`;
// 손으로 그은 듯한 울퉁불퉁한 다각형
function rough(p, step = 46, amp = 7) {
  const q = [];
  p.forEach((a, i) => {
    const b = p[(i + 1) % p.length], L = Math.hypot(b[0] - a[0], b[1] - a[1]), n = Math.max(1, Math.round(L / step));
    for (let k = 0; k < n; k++) q.push([a[0] + (b[0] - a[0]) * k / n + (k ? rnd(-amp, amp) : 0), a[1] + (b[1] - a[1]) * k / n + (k ? rnd(-amp, amp) : 0)]);
  });
  return poly(q);
}
// 물속 빛의 층 (평면 계단)
const steps = (cx, cy, rx, ry, cols) => cols.forEach((c, i) => {
  const k = 1 - i / cols.length * 0.82, p = [];
  for (let a = 0; a < 18; a++) { const t = a / 18 * Math.PI * 2, r = 1 + rnd(-0.05, 0.05); p.push([cx + Math.cos(t) * rx * k * r, cy + Math.sin(t) * ry * k * r]); }
  fill(smooth(p), c);
});
function ray(x, w0, x2, w1, c, o, h = 720) { fill(poly([[x, -10], [x + w0, -10], [x2 + w1, h], [x2, h]]), c, o); }
function specks(n, c, r0, r1, y0 = 0, y1 = 720, o = 0.8) { for (let i = 0; i < n; i++) dot(rnd(0, 1920), rnd(y0, y1), rnd(r0, r1), c, rnd(o * 0.4, o)); }
function bubble(x, y, r, c) { stroke(ell(x, y, r), c, 3, 0.8); stroke(`M${x - r * 0.5},${y - r * 0.1}A${r * 0.5},${r * 0.5} 0 0 1 ${x - r * 0.05},${y - r * 0.5}`, '#EAF4F7', 2.5, 0.9); }
// 사슬: 점 목록을 따라 고리를 번갈아 놓는다
function chain(p, s, c, hi) {
  const seg = [];
  for (let i = 0; i < p.length - 1; i++) { const a = p[i], b = p[i + 1], L = Math.hypot(b[0] - a[0], b[1] - a[1]), n = Math.max(1, Math.round(L / 6)); for (let k = 0; k < n; k++) seg.push([a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n]); }
  let i = 0, j = 0; const st = Math.max(1, Math.round(s * 1.15 / 6)), L = [];
  for (; i + st < seg.length; i += st, j++) { const a = seg[i], b = seg[i + st]; L.push([(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, Math.atan2(b[1] - a[1], b[0] - a[0]) * 180 / Math.PI, j % 2]); }
  [1, 0].forEach(odd => L.filter(l => l[3] === odd).forEach(([x, y, a]) => {
    put(`<g transform="translate(${n1(x)},${n1(y)}) rotate(${n1(a)})">`);
    if (odd) tube(`M${-s * 0.72},0L${s * 0.72},0`, s * 0.26, c, hi, s * 0.07 + 1.5);
    else { const d = `M${-s * 0.5},${-s * 0.38}L${s * 0.5},${-s * 0.38}A${s * 0.38},${s * 0.38} 0 0 1 ${s * 0.5},${s * 0.38}L${-s * 0.5},${s * 0.38}A${s * 0.38},${s * 0.38} 0 0 1 ${-s * 0.5},${-s * 0.38}Z`; tube(d, s * 0.24, c, hi, s * 0.07 + 1.5); }
    put('</g>');
  }));
}
// 산호: 가지를 모두 모아 잉크 → 색 → 밝은 줄 순서로 그린다
function coral(x, y, h, c, hi, spread = 0.5, lean = 0) {
  const S = [];
  (function br(x, y, a, L, w, d) {
    const x2 = x + Math.sin(a) * L, y2 = y - Math.cos(a) * L, m = [x + Math.sin(a + 0.25) * L * 0.5, y - Math.cos(a + 0.25) * L * 0.5];
    S.push([`M${n1(x)},${n1(y)}Q${n1(m[0])},${n1(m[1])} ${n1(x2)},${n1(y2)}`, w]);
    if (d > 0) { const n = d > 2 ? 3 : 2; for (let i = 0; i < n; i++) br(x2, y2, a + (i - (n - 1) / 2) * spread * 1.5 + rnd(-0.18, 0.18), L * rnd(0.62, 0.82), w * 0.7, d - 1); }
  })(x, y, lean, h * 0.36, h * 0.095, 3);
  S.forEach(([d, w]) => stroke(d, INK, w + 8)); S.forEach(([d, w]) => stroke(d, c, w));
  S.forEach(([d, w]) => put(`<path d="${d}" fill="none" stroke="${hi}" stroke-width="${n1(w * 0.28)}" stroke-linecap="round" transform="translate(${n1(-w * 0.2)},0)"/>`));
}
function wave(x, y, h, amp, n = 7, ph = 0) { const p = []; for (let i = 0; i <= n; i++) p.push([x + Math.sin(i * 1.15 + ph) * amp * (i / n + 0.15), y - h * i / n]); return p; }
// 진주 해초
function kelp(x, y, h, c, hi, pearl, ph = 0) {
  const p = wave(x, y, h, 26, 8, ph);
  p.forEach((q, i) => { if (i && i < 8) { const s = i % 2 ? 1 : -1, L = 58 - i * 4; cel(smooth([[q[0], q[1] + 8], [q[0] + s * L * 0.5, q[1] - 16], [q[0] + s * L, q[1] - 40], [q[0] + s * L * 0.55, q[1] + 6]]), [c, hi, null], { dx: -5 * s, dy: -6, sw: 3.5 }); } });
  tube(smooth(p, false), 10, c, hi, 3.5);
  p.forEach((q, i) => { if (i % 2 === 0 && i) { dot(q[0], q[1], 11, INK); dot(q[0], q[1], 8, pearl); dot(q[0] - 2, q[1] - 2, 3, '#FFFFFF'); } });
}
// 뾰족 아치
const gothic = (x, y, w, h, s = 0.55) => `M${x},${y}L${x},${y - h * (1 - s)}Q${x},${y - h * (1 - s * 0.35)} ${x + w / 2},${y - h}Q${x + w},${y - h * (1 - s * 0.35)} ${x + w},${y - h * (1 - s)}L${x + w},${y}`;
// 돌 벽돌 금
function brick(x, y, w, h, rowH, c, o = 1) { let s = ''; for (let r = 0; r * rowH < h; r++) { s += `M${x},${y + r * rowH}h${w}`; for (let k = (r % 2 ? 0.5 : 0); k * rowH * 1.9 < w; k++) s += `M${n1(x + k * rowH * 1.9)},${y + r * rowH}v${rowH}`; } return `<path d="${s}" stroke="${c}" stroke-width="3" fill="none" opacity="${o}"/>`; }
function crack(x, y, L, a, c, w = 4) { let p = [[x, y]]; const n = 6; for (let i = 1; i <= n; i++) p.push([x + Math.cos(a) * L * i / n + rnd(-14, 14), y + Math.sin(a) * L * i / n + rnd(-14, 14)]); stroke('M' + p.map(q => n1(q[0]) + ',' + n1(q[1])).join('L'), c, w); return p; }
function floor(y, [sh, mid, hi], amp = 10) { const p = [[-30, 760], [-30, y]]; for (let x = 0; x <= 1920; x += 60) p.push([x, y + rnd(-amp, amp)]); p.push([1950, y], [1950, 760]); cel(poly(p), [sh, mid, hi], { dx: 0, dy: 16, sw: 6, hd: '200 80 60 120' }); }
// 해파리
function jelly(x, y, r, pal, o = {}) {
  const [sh, mid, hi, tc] = pal, n = o.n || 7;
  for (let i = 0; i < n; i++) { const X = x - r * 0.72 + r * 1.44 * i / (n - 1), p = []; const L = r * rnd(1.5, 2.6); for (let k = 0; k <= 5; k++) p.push([X + Math.sin(k * 1.3 + i + (o.ph || 0)) * r * 0.16, y + r * 0.1 + L * k / 5]); tube(smooth(p, false), r * (i % 3 === 1 ? 0.1 : 0.05), tc, null, r * 0.02 + 1.2); }
  const p = [[x - r, y + r * 0.12], [x - r * 0.96, y - r * 0.35], [x - r * 0.55, y - r * 0.82], [x, y - r * 0.98], [x + r * 0.55, y - r * 0.82], [x + r * 0.96, y - r * 0.35], [x + r, y + r * 0.12], [x + r * 0.66, y + r * 0.02], [x + r * 0.33, y + r * 0.2], [x, y + r * 0.04], [x - r * 0.33, y + r * 0.2], [x - r * 0.66, y + r * 0.02]];
  cel(smooth(p), [sh, mid, null], { dx: -r * 0.14, dy: -r * 0.12, sw: Math.max(3, r * 0.05) });
  fill(smooth([[x - r * 0.7, y - r * 0.28], [x - r * 0.42, y - r * 0.66], [x - r * 0.08, y - r * 0.8], [x - r * 0.32, y - r * 0.5]]), hi);
  [[0.15, -0.45, 0.1], [0.45, -0.3, 0.07], [0.3, -0.12, 0.06], [-0.2, -0.16, 0.08]].forEach(([a, b, c]) => dot(x + a * r, y + b * r, c * r, hi, 0.85));
}
function save(name, w, h, bg) {
  const s = `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><defs><filter id="pen" x="-2%" y="-2%" width="104%" height="104%"><feTurbulence type="fractalNoise" baseFrequency="0.018" numOctaves="2" seed="7"/><feDisplacementMap in="SourceGraphic" scale="7" xChannelSelector="R" yChannelSelector="G"/></filter></defs><rect width="${w}" height="${h}" fill="${bg}"/><g filter="url(#pen)"><rect x="-20" y="-20" width="${w + 40}" height="${h + 40}" fill="${bg}"/>${B.join('')}</g></svg>`;
  fs.writeFileSync(path.join(OUT, name + '.svg'), s); B = [];
}
fs.mkdirSync(OUT, { recursive: true });

// ── -350m 발광 안개 온실 ─────────────────────────────────────
(() => {
  seed = 350;
  steps(960, 300, 1180, 620, ['#0B2627', '#0F3231', '#15433F', '#1D564F']);
  // 유리 돔: 유리 칸 → 쇠살
  const R = 660, hw = y => R * 1.28 * Math.sqrt(Math.max(0, 1 - ((740 - y) / R) ** 2));
  [[820, 250, 130, 130], [1120, 400, 170, 140], [560, 420, 180, 130], [1350, 260, 120, 120]].forEach(([x, y, w, h]) => fill(poly([[x, y], [x + w, y + 14], [x + w - 8, y + h], [x + 6, y + h - 12]]), '#2B7267', 0.75));
  ray(700, 90, 420, 190, '#90F0D6', 0.09); ray(930, 130, 840, 260, '#90F0D6', 0.1); ray(1200, 80, 1390, 180, '#90F0D6', 0.08);
  const iron = ['#235C55', '#3D877B'];
  [1, 0.74, 0.46, 0.16].forEach(k => tube(`M${960 - R * 1.28 * k},740A${R * 1.28 * k},${R} 0 0 1 ${960 + R * 1.28 * k},740`, k === 1 ? 26 : 13, iron[0], iron[1], 4));
  [560, 400, 250, 140].forEach(y => { const w = hw(y) - 16; tube(`M${960 - w},${y}Q960,${y - 44} ${960 + w},${y}`, 11, iron[0], iron[1], 4); });
  tube(ell(960, 84, 34), 12, '#8A6A2C', '#F2BD54', 4);
  // 뒤쪽 해초 숲 (한 톤)
  for (let i = 0; i < 26; i++) { const x = i * 78 + rnd(-20, 20); stroke(smooth(wave(x, 690, rnd(170, 330), 22, 7, i), false), '#0E3532', rnd(14, 26)); }
  // 안개
  const fog = (y, h, c, o) => { const p = [[-40, y + h]]; for (let x = -40; x <= 1980; x += 110) p.push([x, y + rnd(-22, 22)]); p.push([1980, y + h]); for (let x = 1900; x > 0; x -= 160) p.push([x, y + h + rnd(-16, 16)]); fill(smooth(p), c, o); };
  fog(470, 70, '#90F0D6', 0.1); fog(555, 90, '#90F0D6', 0.13);
  // 화단 단
  cel(rough([[-20, 620], [430, 606], [470, 640], [470, 740], [-20, 740]]), ['#0B2322', '#17423E', '#2B6A60'], { dy: 12, dx: -6 });
  cel(rough([[1460, 622], [1940, 600], [1940, 740], [1440, 740]]), ['#0B2322', '#17423E', '#2B6A60'], { dy: 12, dx: -6 });
  // 진주 해초
  [[70, 620, 420, 1], [170, 618, 330, 2.4], [300, 612, 250, 0.4], [1600, 612, 300, 1.5], [1740, 608, 430, 0], [1860, 606, 350, 2]].forEach(([x, y, h, p]) => kelp(x, y, h, '#17584E', '#2F8A78', '#E8F1EC', p));
  floor(672, ['#081C1C', '#123634', '#24605A']);
  // 적산호 군락
  coral(420, 660, 250, '#C2453A', '#FF8E7E', 0.5, -0.1); coral(520, 684, 170, '#9C332C', '#E0685A', 0.55, 0.2);
  coral(1420, 668, 270, '#C2453A', '#FF8E7E', 0.5, 0.12); coral(1310, 690, 160, '#9C332C', '#E0685A', 0.55, -0.2); coral(1530, 690, 150, '#C2453A', '#FF8E7E', 0.6, 0.15);
  // 진주 조개 덫
  const shell = (x, y, s, up) => { const p = []; for (let i = 0; i <= 8; i++) { const a = Math.PI * i / 8; p.push([x - Math.cos(a) * s * (1 + (i % 2 ? 0.05 : 0)), y + (up ? -1 : 1) * Math.sin(a) * s * (up ? 0.95 : 0.5)]); } return smooth([...p, [x, y + (up ? 10 : -4)]]); };
  put('<g transform="rotate(-38 590 640)">'); cel(shell(706, 634, 112, true), ['#6F918C', '#AFCBC4', '#E8F1EC'], { dx: -14, dy: 8 }); for (let i = 1; i < 6; i++) { const a = Math.PI * i / 6; stroke(`M706,630L${706 - Math.cos(a) * 96},${634 - Math.sin(a) * 92}`, '#55736F', 4); } put('</g>');
  cel(shell(700, 662, 118, false), ['#55736F', '#8FB0A9', '#E8F1EC'], { dx: -12, dy: -10 });
  dot(702, 646, 33, INK); dot(702, 646, 28, '#E8F1EC'); dot(710, 654, 19, '#C9DAD4'); dot(698, 642, 19, '#E8F1EC'); dot(692, 636, 8, '#FFFFFF');
  // 발광 포자꽃
  const fl = (x, y, h, r) => {
    dot(x, y - h, r * 3.4, '#90F0D6', 0.1); dot(x, y - h, r * 2.3, '#90F0D6', 0.16);
    tube(`M${x},${y}Q${x + 26},${y - h * 0.5} ${x},${y - h}`, 11, '#1E6A5C', '#48A48F');
    [-1, 1].forEach(s => cel(smooth([[x + 10, y - h * 0.35], [x + s * 50, y - h * 0.55], [x + s * 92, y - h * 0.5], [x + s * 50, y - h * 0.32]]), ['#17584E', '#2F8A78', null], { sw: 4, dy: -6, dx: 0 }));
    [-1, 0, 1].forEach(k => cel(smooth([[x, y - h + r * 1.5], [x + k * r * 1.2 - r * 0.3, y - h + r * 0.9], [x + k * r * 1.5, y - h - r * 0.1], [x + k * r * 0.9 + r * 0.35, y - h + r * 0.9]]), ['#17584E', '#3A9C86', null], { sw: 4, dx: -4, dy: -4 }));
    dot(x, y - h, r + 4, INK); dot(x, y - h, r, '#F4FCFD'); dot(x + r * 0.24, y - h + r * 0.28, r * 0.62, '#A9EFDC'); dot(x - r * 0.1, y - h - r * 0.12, r * 0.6, '#F4FCFD'); cel(smooth([[x - r * 1.1, y - h + r * 0.25], [x, y - h + r * 0.72], [x + r * 1.1, y - h + r * 0.25], [x + r * 0.6, y - h + r * 1.15], [x, y - h + r * 1.4], [x - r * 0.6, y - h + r * 1.15]]), ['#17584E', '#3A9C86', null], { sw: 4, dx: -5, dy: -5 });
    for (let i = 0; i < 20; i++) { const a = i / 20 * 6.283, q = r * (i % 2 ? 2.7 : 3.5); dot(x + Math.cos(a) * q, y - h + Math.sin(a) * q, i % 2 ? 5 : 7, '#D6FBF0'); }
  };
  fl(1010, 694, 250, 34); fl(1180, 700, 130, 19); fl(884, 704, 110, 16);
  fog(640, 46, '#90F0D6', 0.14);
  specks(70, '#90F0D6', 2, 5, 60, 660, 0.9); specks(16, '#FF8E7E', 3, 5, 200, 640, 0.8);
  save('banner_350_greenhouse', 1920, 720, '#07191A');
})();

// ── -420m 안개 해파리 협곡 ───────────────────────────────────
(() => {
  seed = 420;
  steps(980, 160, 860, 640, ['#0E1930', '#15254A', '#1E3564', '#2B4B80']);
  ray(860, 110, 800, 170, '#7FD6E8', 0.08); ray(1040, 60, 1080, 120, '#7FD6E8', 0.07);
  // 절벽: 바깥에서 안으로 세 겹
  const cliff = (side, xs, pal, o = {}) => { const e = side < 0 ? -40 : 1960, p = [[e, -40]]; xs.forEach(([x, y]) => p.push([side < 0 ? x : 1920 - x, y])); p.push([e, 780]); const d = rough(p, 38, o.amp || 9); o.flat ? fill(d, pal) : cel(d, pal, { dx: side < 0 ? -20 : -16, dy: -6, sw: 6, hd: '120 60 40 80' }); };
  cliff(-1, [[640, -40], [600, 90], [660, 180], [590, 320], [640, 470], [560, 600], [600, 780]], '#172A52', { flat: 1 });
  cliff(1, [[610, -40], [650, 110], [570, 230], [640, 380], [590, 520], [650, 780]], '#172A52', { flat: 1 });
  // 먼 해파리 떼
  const P0 = ['#274A78', '#35608F', '#5C9CC0', '#35608F'];
  [[800, 250, 30], [900, 150, 22], [1010, 230, 34], [1120, 130, 24], [1180, 290, 26], [720, 380, 24], [1090, 400, 20]].forEach(([x, y, r], i) => jelly(x, y, r, P0, { n: 5, ph: i }));
  cliff(-1, [[470, -40], [500, 60], [430, 170], [470, 250], [400, 300], [440, 440], [360, 560], [420, 640], [380, 780]], ['#0F1C38', '#1C3158', '#2F4F82']);
  cliff(1, [[450, -40], [400, 80], [470, 190], [520, 262], [520, 290], [400, 320], [440, 470], [380, 590], [430, 780]], ['#0F1C38', '#1C3158', '#2F4F82']);
  // 바닥 없는 어둠
  [[0.0, '#0B1428', 0.75], [46, '#080F20', 0.85], [92, '#050A17', 0.95]].forEach(([dy, c, o]) => { const p = [[300, 790]]; for (let x = 300; x <= 1640; x += 90) p.push([x, 596 + dy + rnd(-12, 12)]); p.push([1640, 790]); fill(smooth(p), c, o); });
  // 상승 해류와 거품
  [[860, 690, 520], [960, 720, 600], [1060, 690, 480]].forEach(([x, y, h], i) => stroke(smooth(wave(x, y, h, 30, 9, i), false), '#7FD6E8', 7, 0.28));
  for (let i = 0; i < 26; i++) bubble(rnd(840, 1090), rnd(120, 700), rnd(5, 15), '#7FD6E8');
  // 연구관 폐허: 오른쪽 선반 위 수조 셋
  const tank = (x, y, w, h, on) => {
    const d = `M${x},${y}L${x},${y - h + w / 2}A${w / 2},${w / 2} 0 0 1 ${x + w},${y - h + w / 2}L${x + w},${y}Z`;
    cel(d, on ? ['#1F5C7C', '#3287A6', null] : ['#14263F', '#1F3858', null], { dx: -10, dy: 0, sw: 5 });
    if (on) jelly(x + w / 2, y - h * 0.52, w * 0.27, ['#7FD6E8', '#B8EEF6', '#F4FCFD', '#B8EEF6'], { n: 4 });
    else crack(x + w * 0.3, y - h * 0.75, h * 0.5, 1.2, '#7FD6E8', 3);
    stroke(`M${x + 12},${y - 20}L${x + 12},${y - h + w / 2 + 6}`, '#EAF4F7', 5, 0.7);
    [0, -h + w / 2].forEach(v => cel(poly([[x - 8, y + v - 8], [x + w + 8, y + v - 8], [x + w + 8, y + v + 10], [x - 8, y + v + 10]]), ['#6B5220', '#A9823A', null], { sw: 4, dx: 0, dy: -6 }));
  };
  cel(rough([[1376, 290], [1960, 276], [1960, 340], [1400, 336]], 40, 5), ['#16294A', '#2A4674', '#48709F'], { dx: 0, dy: -12 });
  tank(1450, 284, 92, 190, true); tank(1580, 282, 92, 220, false); tank(1710, 280, 92, 190, true);
  tube('M1496,90C1500,40 1600,60 1626,56C1690,50 1750,30 1756,88', 12, '#6B5220', '#C79A48');
  // 왼쪽 선반의 봉인 사슬과 산호
  [[60, 420, 1], [150, 300, 1], [330, 120, 1], [380, 400, 1], [300, 560, 1], [1600, 420, -1], [1560, 560, -1]].forEach(([x, y, k]) => { stroke(`M${x},${y}l${k * 34},${40}l${k * -8},46M${x + k * 34},${y + 40}l${k * 30},10`, '#0F1C38', 5); });
  chain([[120, -20], [200, 120], [330, 210], [470, 150], [560, 20], [590, -60]], 46, '#3B4B66', '#7C90B0');
  // 앞 해파리
  const P1 = ['#3C8FB0', '#7FD6E8', '#F4FCFD', '#A6E4F0'], P2 = ['#4A5FA8', '#8093DA', '#DCE4FF', '#A9B7EC'];
  jelly(650, 250, 112, P1, { n: 9 }); jelly(1235, 430, 78, P2, { n: 7, ph: 2 }); jelly(905, 455, 58, P1, { n: 7, ph: 1 }); jelly(520, 520, 48, P2, { n: 6, ph: 3 }); jelly(1290, 150, 44, P1, { n: 6, ph: 4 });
  // 맨 앞 절벽
  cliff(-1, [[250, 380], [300, 470], [220, 560], [290, 650], [250, 780]].map(q => q), ['#070D1C', '#101C38', '#22396A']);
  cliff(1, [[210, 420], [260, 520], [190, 620], [250, 780]], ['#070D1C', '#101C38', '#22396A']);
  specks(60, '#7FD6E8', 2, 4.5, 0, 700, 0.8);
  save('banner_420_canyon', 1920, 720, '#09101E');
})();

// ── -580m 열수 단조소 · 소금비 대성당 ─────────────────────────
(() => {
  seed = 580;
  // 왼쪽: 단조소
  fill('M0,0H960V720H0Z', '#1B1311'); put('<clipPath id="L"><path d="M-30,-30H970V760H-30Z"/></clipPath><g clip-path="url(#L)">');
  steps(470, 430, 560, 430, ['#2A1813', '#3C2016', '#55291A', '#73351D']);
  // 열수 굴뚝
  const chim = (x, w, h, pal, hot) => {
    const p = [[x - w, 740], [x - w * 0.8, 740 - h * 0.35], [x - w * 0.55, 740 - h * 0.7], [x - w * 0.42, 740 - h], [x - w * 0.1, 740 - h + 14], [x + w * 0.4, 740 - h - 6], [x + w * 0.52, 740 - h * 0.65], [x + w * 0.85, 740 - h * 0.3], [x + w, 740]];
    for (let i = 0; i < 4; i++) { const r = w * (0.45 + i * 0.17); const q = []; for (let a = 0; a < 9; a++) q.push([x + i * 26 * (hot ? 1 : -1) + Math.cos(a / 9 * 6.283) * r * rnd(0.85, 1.12), 740 - h - 40 - i * 72 + Math.sin(a / 9 * 6.283) * r * 0.7]); fill(smooth(q), ['#4A2C22', '#3F2620', '#34201C', '#2A1A18'][i]); }
    cel(rough(p, 44, 7), pal, { dx: -16, dy: -4 });
    for (let i = 0; i < 4; i++) { const q = crack(x + rnd(-w * 0.4, w * 0.4), 740 - h * rnd(0.3, 0.9), 70, rnd(1.1, 2), '#FF8448', 6); stroke('M' + q.map(v => n1(v[0]) + ',' + n1(v[1])).join('L'), '#FFD08A', 2.5); }
    fill(ell(x, 740 - h + 4, w * 0.36, 9), '#FF8448');
  };
  chim(90, 110, 440, ['#1A1414', '#33241F', '#5A3B2C']); chim(250, 70, 300, ['#1A1414', '#33241F', '#5A3B2C'], 1); chim(850, 90, 360, ['#1A1414', '#33241F', '#5A3B2C']);
  // 톱니바퀴
  const gear = (x, y, r, n, pal) => { const p = []; for (let i = 0; i < n * 4; i++) { const a = i / (n * 4) * 6.283, q = (i % 4 < 2) ? r : r * 0.84; p.push([x + Math.cos(a) * q, y + Math.sin(a) * q]); } cel(poly(p), pal, { sw: 5 }); dot(x, y, r * 0.58, INK); dot(x, y, r * 0.54, '#241815'); for (let i = 0; i < 6; i++) { const a = i / 6 * 6.283; tube(`M${x},${y}L${x + Math.cos(a) * r * 0.62},${y + Math.sin(a) * r * 0.62}`, r * 0.1, pal[1], null, 3); } cel(ell(x, y, r * 0.2), pal, { dx: -4, dy: -4 }); };
  gear(700, 130, 128, 14, ['#4D3617', '#8A6428', '#D9A548']); gear(856, 252, 74, 10, ['#3C2C18', '#6C5026', '#B48A40']);
  // 화로
  const fur = 'M300,690L300,430Q300,250 480,250Q660,250 660,430L660,690Z';
  cel(fur, ['#1C1616', '#3A2A25', '#6A4A38'], { inner: brick(300, 250, 360, 450, 46, '#150F0F') });
  const mouth = 'M366,690L366,470Q366,340 480,340Q594,340 594,470L594,690Z';
  fill(mouth, '#7A2A12'); put(`<clipPath id="m1"><path d="${mouth}"/></clipPath><g clip-path="url(#m1)">`);
  fill(ell(480, 700, 190, 300), '#A63A17'); fill(ell(480, 716, 160, 230), '#D5521F'); fill(ell(480, 730, 136, 160), '#FF8448');
  fill(smooth([[350, 640], [400, 618], [440, 634], [490, 612], [540, 632], [612, 620], [620, 740], [340, 740]]), '#FFC46A'); fill(smooth([[350, 668], [410, 652], [470, 666], [530, 648], [612, 660], [620, 740], [340, 740]]), '#FFF0C4');
  [[410, 560, 15], [448, 500, 10], [520, 540, 18], [556, 470, 9], [482, 430, 12], [430, 420, 6], [540, 590, 9]].forEach(([x, y, r]) => { dot(x, y, r + 3, '#7A2A12'); dot(x, y, r, '#FFC46A'); dot(x - r * 0.3, y - r * 0.3, r * 0.35, '#FFF0C4'); });
  put('</g>'); stroke(mouth, INK, 8); tube('M350,690L350,470Q350,322 480,322Q610,322 610,470L610,690', 14, '#6C5026', '#D9A548');
  floor(676, ['#160F0E', '#2E1D18', '#6A3A22']);
  // 모루와 도끼 자루, 끊긴 사슬
  cel(smooth([[640, 590], [700, 582], [820, 582], [836, 606], [780, 622], [768, 650], [800, 690], [690, 690], [712, 650], [700, 622], [652, 612]]), ['#23262B', '#454B52', '#8B949B'], { dx: -6, dy: -10 });
  cel(poly([[716, 566], [806, 560], [810, 582], [718, 584]]), ['#D5521F', '#FFB25C', '#FFF0C4'], { dx: 0, dy: -8, sw: 4 });
  chain([[-20, 30], [90, 100], [210, 120], [330, 70], [380, -30]], 62, '#4A4340', '#9B8A78');
  specks(40, '#FFB25C', 2, 6, 60, 620, 0.95);
  put('</g>');
  // 오른쪽: 대성당
  put('<clipPath id="Rr"><path d="M960,-30H1960V760H960Z"/></clipPath><g clip-path="url(#Rr)">');
  fill('M950,-20H1950V760H950Z', '#0E1628'); steps(1450, 300, 560, 480, ['#131F36', '#1A2B47', '#24395A', '#31506F']);
  // 원경 첨탑
  [[1150, 300, 70], [1260, 220, 60], [1660, 240, 64], [1780, 320, 76]].forEach(([x, y, w]) => fill(poly([[x - w, 740], [x - w, y + 120], [x - w * 0.5, y + 100], [x, y], [x + w * 0.5, y + 100], [x + w, y + 120], [x + w, 740]]), '#1B2C49'));
  // 장미창
  const rx = 1450, ry = 235; dot(rx, ry, 168, INK); dot(rx, ry, 160, '#6B5220'); dot(rx, ry, 142, INK);
  const gl = ['#2C7F8C', '#B8892E', '#4A5C9A', '#5FA8A8', '#8A6A9C', '#D9B25C'];
  for (let i = 0; i < 12; i++) { const a0 = i / 12 * 6.283 + 0.04, a1 = (i + 1) / 12 * 6.283 - 0.04, f = (r, a) => [rx + Math.cos(a) * r, ry + Math.sin(a) * r]; fill(poly([f(66, a0), f(134, a0), f(138, (a0 + a1) / 2), f(134, a1), f(66, a1)]), gl[i % 6]); fill(poly([f(96, a0), f(134, a0), f(138, (a0 + a1) / 2), f(104, (a0 + a1) / 2)]), '#EAF4F7', 0.22); }
  dot(rx, ry, 58, '#B8892E'); dot(rx, ry, 48, INK);
  // 종
  tube(`M${rx},${ry - 46}V${ry - 20}`, 7, '#8A6428', null, 3);
  // 아치 회랑
  [[1000, 250, 620], [1660, 250, 620]].forEach(([x, w, h]) => { fill(gothic(x, 740, w, h) + 'Z', '#14233B'); const id = 'g' + (++uid); put(`<clipPath id="${id}"><path d="${gothic(x, 740, w, h)}Z"/></clipPath><g clip-path="url(#${id})">`); [[0.25, '#2C5A78'], [0.5, '#4F7F98'], [0.72, '#2C5A78']].forEach(([k, c]) => stroke(`M${x + w * k},60V760`, c, 34, 0.55)); put('</g>'); tube(gothic(x, 740, w, h), 34, '#2B3D57', '#5E7A97', 5); tube(gothic(x + 34, 740, w - 68, h - 66), 9, '#1E2E47', '#48637F', 3); });
  // 염수 폭포
  const fall = (x, w, y0) => { const d = rough([[x, y0], [x + w, y0], [x + w * 1.1, 690], [x - w * 0.1, 690]], 60, 6); cel(d, ['#6FA3B8', '#A9D2DC', null], { dx: -w * 0.22, dy: 0, sw: 4 }); for (let i = 0; i < 4; i++) stroke(`M${x + w * (0.2 + i * 0.2)},${y0 + rnd(20, 120)}v${rnd(120, 300)}`, i % 2 ? '#F4FCFD' : '#5B8CA2', 5); for (let i = 0; i < 7; i++) dot(x + w * (i / 6 * 1.3 - 0.15), 684 + rnd(-6, 8), rnd(14, 26), i % 2 ? '#EAF4F7' : '#A9D2DC'); };
  fall(1292, 56, -20); fall(1570, 44, -20);
  for (let i = 0; i < 46; i++) { const x = rnd(990, 1920), y = rnd(0, 620); stroke(`M${n1(x)},${n1(y)}l-7,${n1(rnd(24, 60))}`, '#A9D2DC', 2.5, 0.5); }
  floor(690, ['#0C1424', '#1C2C46', '#4B6A88']);
  // 금 간 종 (바닥에 내려앉음)
  const bell = (x, y, s, pal) => { cel(smooth([[x - s * 0.22, y - s], [x + s * 0.22, y - s], [x + s * 0.42, y - s * 0.72], [x + s * 0.5, y - s * 0.28], [x + s * 0.74, y], [x, y + s * 0.07], [x - s * 0.74, y], [x - s * 0.5, y - s * 0.28], [x - s * 0.42, y - s * 0.72]]), pal, { dx: -s * 0.12, dy: -s * 0.05, sw: 6 }); stroke(`M${x - s * 0.55},${y - s * 0.2}Q${x},${y - s * 0.1} ${x + s * 0.55},${y - s * 0.2}`, INK, 4); stroke(`M${x - s * 0.42},${y - s * 0.7}Q${x},${y - s * 0.62} ${x + s * 0.42},${y - s * 0.7}`, INK, 4); tube(ell(x, y - s * 1.08, s * 0.12), s * 0.06, pal[1], pal[2], 4); };
  put('<g transform="rotate(-9 1450 680)">'); bell(1450, 690, 210, ['#5A431A', '#A07A34', '#E2B85C']); crack(1480, 520, 150, 1.4, INK, 7); put('</g>');
  specks(30, '#EAF4F7', 2, 4, 40, 640, 0.8);
  put('</g>');
  // 가운데 큰 기둥: 두 곳을 나누고, 사슬이 양쪽을 잇는다
  cel(poly([[890, -20], [1030, -20], [1018, 60], [1010, 640], [1040, 700], [1050, 760], [870, 760], [880, 700], [910, 640], [902, 60]]), ['#141A26', '#2A3344', '#5D6B80'], { dx: -22, dy: 0, sw: 7, inner: brick(880, -10, 180, 760, 64, '#0C111B') });
  [70, 630].forEach(y => cel(poly([[876, y], [1044, y], [1034, y + 34], [886, y + 34]]), ['#5A431A', '#A07A34', '#E2B85C'], { dx: 0, dy: -10, sw: 5 }));
  chain([[500, -20], [560, 190], [660, 360], [800, 440], [960, 410], [1110, 330], [1230, 180], [1280, -30]].map(q => [q[0], q[1] - 60]), 56, '#5A5048', '#B49C7C');
  save('banner_580_forge_cathedral', 1920, 720, '#0E1420');
})();

// ── -850m 고래 낙하 영묘 ─────────────────────────────────────
(() => {
  seed = 850;
  steps(960, 330, 1060, 520, ['#111935', '#191F47', '#24285C', '#343474']);
  // 등대 (네레아의 자리): 평면 빛줄기 두 갈래
  fill(poly([[960, 258], [-40, 60], [-40, 330]]), '#A898E8', 0.13); fill(poly([[960, 258], [1960, 60], [1960, 330]]), '#F2BD54', 0.13);
  fill(poly([[960, 258], [-40, 130], [-40, 262]]), '#A898E8', 0.13); fill(poly([[960, 258], [1960, 130], [1960, 262]]), '#F2BD54', 0.13);
  // 먼 언덕과 비석
  fill(smooth([[-40, 600], [300, 560], [620, 586], [960, 520], [1300, 584], [1640, 556], [1960, 604], [1960, 800], [-40, 800]]), '#1B1F48');
  for (let i = 0; i < 15; i++) { const x = 250 + i * 102, h = rnd(40, 76), y = 590 + rnd(-8, 8); if (Math.abs(x - 960) < 120) continue; fill(`M${x},${y}v${-h}a17,17 0 0 1 34,0v${h}Z`, '#2A2E62'); }
  cel(poly([[918, 560], [932, 300], [988, 300], [1002, 560]]), ['#4A4670', '#8C86AE', '#E6ECEE'], { dx: -14, dy: 0 });
  [360, 430, 500].forEach(y => stroke(`M${930 - (y - 300) * 0.05},${y}H${990 + (y - 300) * 0.05}`, '#4A4670', 10));
  cel(poly([[920, 284], [1000, 284], [992, 304], [928, 304]]), ['#5A431A', '#A07A34', '#E2B85C'], { dx: 0, dy: -6, sw: 4 });
  fill(poly([[936, 284], [936, 236], [984, 236], [984, 284]]), '#FFE7A8'); stroke(poly([[936, 284], [936, 236], [984, 236], [984, 284]]), INK, 5); stroke('M960,236V284', INK, 4);
  cel(poly([[926, 238], [960, 198], [994, 238]]), ['#5A431A', '#A07A34', null], { sw: 5, dx: -6 });
  cel(rough([[820, 560], [1100, 560], [1150, 640], [770, 640]], 40, 6), ['#1E2150', '#34387A', '#5A5CA8'], { dx: -6, dy: 10 });
  // 갈비뼈 아치: 먼 것부터
  const rib = (s, pal, sw) => { // s: 0(먼 곳)~1(가까운 곳)
    const cx = 960, top = 176 - 230 * s, W = 300 + 820 * s, H = 330 + 420 * s, t = 15 + 46 * s;
    [-1, 1].forEach(k => {
      const at = a => [cx + k * Math.sin(a) * W, top + (1 - Math.cos(a)) * H / 1.35];
      const out = [], inn = [];
      for (let i = 0; i <= 12; i++) { const a = 0.02 + i / 12 * 2.0, p = at(a), q = at(a + 0.01), L = Math.hypot(q[0] - p[0], q[1] - p[1]), nx = (q[1] - p[1]) / L, ny = -(q[0] - p[0]) / L, w = t * (0.62 + 0.38 * Math.sin(i / 12 * 3.14)) * (i > 10 ? 0.7 : 1); out.push([p[0] + nx * w * k, p[1] + ny * w * k]); inn.unshift([p[0] - nx * w * k, p[1] - ny * w * k]); }
      cel(smooth([...out, ...inn]), pal, { dx: -8 - 12 * s, dy: -8 - 8 * s, sw });
    });
    const r = 30 + 60 * s; // 등뼈 마디: 몸통과 양쪽 돌기
    cel(smooth([[cx - r * 1.5, top - r * 0.2], [cx - r * 0.7, top - r * 0.5], [cx - r * 0.3, top - r * 1.15], [cx + r * 0.3, top - r * 1.15], [cx + r * 0.7, top - r * 0.5], [cx + r * 1.5, top - r * 0.2], [cx + r * 0.8, top + r * 0.35], [cx, top + r * 0.75], [cx - r * 0.8, top + r * 0.35]]), pal, { dx: -8, dy: -8, sw });
    dot(cx, top + r * 0.05, r * 0.24, INK);
  };
  rib(0.02, ['#3A3B78', '#56589A', null], 4); rib(0.14, ['#4C4D88', '#7576B0', '#A3A3D0'], 5); rib(0.32, ['#62639A', '#989BC4', '#C9CCE2'], 5);
  // 바닥
  floor(640, ['#12163A', '#23285E', '#4B4F96'], 14);
  // 비석들
  const grave = (x, y, w, h, t) => { const d = `M${x},${y}L${x + 4},${y - h + w / 2}Q${x + 6},${y - h} ${x + w / 2},${y - h}Q${x + w - 6},${y - h} ${x + w - 4},${y - h + w / 2}L${x + w},${y}Z`; cel(d, ['#2E3160', '#5C5F92', '#A9ABCF'], { dx: -10, dy: -5 }); for (let i = 0; i < t; i++) stroke(`M${x + w * 0.26},${y - h * 0.68 + i * 18}h${w * rnd(0.3, 0.5)}`, '#23264F', 5); };
  grave(560, 676, 82, 130, 4); grave(1290, 672, 78, 118, 3); grave(690, 664, 58, 88, 2); grave(1190, 662, 56, 82, 2); grave(1420, 700, 96, 150, 5);
  // 산호와 촛불빛
  coral(1390, 702, 120, '#7C4A8C', '#C9A0E0', 0.55, -0.2); coral(650, 700, 110, '#7C4A8C', '#C9A0E0', 0.55, 0.15);
  [[670, 694], [900, 690], [1030, 694], [1270, 698]].forEach(([x, y]) => { dot(x, y - 34, 30, '#A898E8', 0.22); cel(poly([[x - 8, y], [x - 7, y - 24], [x + 7, y - 24], [x + 8, y]]), ['#9C94B8', '#E6ECEE', null], { dx: -4, dy: 0, sw: 4 }); dot(x, y - 36, 13, INK); dot(x, y - 36, 9, '#E4DCFF'); dot(x - 2, y - 38, 4, '#FFFFFF'); });
  rib(0.62, ['#6C6E9E', '#B4B8D2', '#E6ECEE'], 6);
  // 앞쪽 고래 머리뼈
  put('<g transform="translate(0,6)">');
  cel(smooth([[-60, 560], [-30, 440], [70, 372], [190, 368], [290, 420], [390, 520], [500, 608], [588, 664], [560, 700], [430, 690], [300, 672], [180, 690], [40, 720], [-60, 730]]), ['#777A9E', '#C3C8D8', '#F2F5F5'], { dx: -18, dy: -16, sw: 7, hd: '160 70 50 90' });
  cel(smooth([[-60, 740], [60, 706], [220, 716], [420, 724], [540, 712], [470, 770], [-60, 790]]), ['#5C5F86', '#9DA2BC', '#D8DDE4'], { dx: -10, dy: -10, sw: 7 });
  fill(smooth([[120, 470], [190, 440], [246, 480], [226, 548], [150, 560], [106, 520]]), '#15193C'); stroke(smooth([[120, 470], [190, 440], [246, 480], [226, 548], [150, 560], [106, 520]]), INK, 6); dot(180, 506, 13, '#A898E8'); dot(180, 506, 6, '#F4FCFD');
  stroke('M300,486Q400,560 520,654', '#777A9E', 7); stroke('M60,420Q110,392 170,396', '#777A9E', 6); crack(40, 560, 110, 0.4, '#5C5F86', 5); put('</g>');
  // 마린 스노우
  specks(150, '#E6ECEE', 1.8, 5, 0, 720, 0.9); specks(26, '#FFFFFF', 5, 8, 0, 700, 0.6);
  save('banner_850_mausoleum', 1920, 720, '#0B1222');
})();

// ── -1,200m 침묵의 잠수 해구 ──────────────────────────────────
(() => {
  seed = 1200;
  steps(900, 380, 980, 480, ['#07111C', '#0B1927', '#102436', '#173247']);
  // 먼 절벽
  const wall = (p, c) => fill(rough(p, 40, 10), c);
  wall([[-40, -40], [420, -40], [360, 120], [400, 260], [300, 400], [330, 560], [260, 780], [-40, 780]], '#0A1623');
  wall([[1960, -40], [1500, -40], [1580, 130], [1530, 280], [1640, 430], [1600, 600], [1680, 780], [1960, 780]], '#0A1623');
  // 심장 박동 파문
  [520, 420, 320, 226].forEach((r, i) => { const p = []; for (let k = 0; k < 40; k++) { const a = k / 40 * 6.283; p.push([790 + Math.cos(a) * r * 1.25, 400 + Math.sin(a) * r * 0.78]); } stroke(smooth(p), '#F4FCFD', 3 + i, 0.16 + i * 0.08); });
  // 오르카노스: 옆으로 누운 거대한 고래
  const body = smooth([[300, 450], [330, 350], [440, 268], [620, 216], [840, 206], [1060, 236], [1260, 296], [1430, 356], [1560, 372], [1600, 396], [1480, 432], [1330, 470], [1180, 526], [980, 580], [760, 606], [540, 592], [380, 544]]);
  // 꼬리
  cel(smooth([[1530, 384], [1600, 330], [1680, 262], [1790, 236], [1760, 310], [1706, 372], [1770, 440], [1800, 520], [1690, 490], [1610, 430]]), ['#0C2230', '#1B4152', '#3C7485'], { dx: -12, dy: -12, sw: 7 });
  const belly = []; for (let i = 0; i < 8; i++) belly.push(`<path d="M${330 + i * 16},${470 + i * 15}Q${640},${540 + i * 17} ${1060 - i * 34},${500 + i * 17}" fill="none" stroke="#6FA0AA" stroke-width="6"/>`);
  cel(body, ['#0C2230', '#1B4152', '#3C7485'], { dx: -14, dy: -34, sw: 8, hd: '240 60 80 100', inner: `<path d="${smooth([[280, 470], [520, 500], [820, 510], [1120, 474], [1300, 470], [1000, 620], [600, 640], [340, 580]])}" fill="#A9C8CC"/><path d="${smooth([[280, 540], [560, 578], [860, 560], [1200, 480], [1000, 620], [600, 640], [340, 620]])}" fill="#7DA5AC"/>${belly.join('')}` });
  // 입과 감은 눈
  stroke('M312,438Q420,482 560,474Q600,470 622,448', INK, 8); stroke('M596,396Q626,420 662,398', INK, 9); stroke('M600,380Q628,368 660,382', '#3C7485', 5);
  // 지느러미
  cel(smooth([[700, 500], [790, 490], [850, 560], [880, 660], [850, 700], [780, 640], [712, 560]]), ['#0C2230', '#1B4152', '#3C7485'], { dx: -12, dy: -10, sw: 7 });
  // 발광 점
  for (let i = 0; i < 26; i++) { const t = i / 25, x = 420 + t * 1080, y = 330 - Math.sin(t * 3.1) * 66 + t * 78; dot(x, y, 10 - t * 5, '#54E8D0', 0.28); dot(x, y, 5.5 - t * 2.5, '#CFFBF2'); }
  for (let i = 0; i < 14; i++) dot(720 + i * 44, 400 - Math.sin(i / 3) * 14 + i * 2, 5 - i * 0.2, '#54E8D0', 0.9);
  // 심장 빛
  const hx = 905, hy = 372; dot(hx, hy, 96, '#F4FCFD', 0.12); dot(hx, hy, 68, '#F4FCFD', 0.22);
  dot(hx, hy, 46, INK); dot(hx, hy, 40, '#BFE6EA'); dot(hx - 5, hy - 5, 32, '#F4FCFD'); for (let i = 0; i < 12; i++) { const a = i / 12 * 6.283, q = i % 2 ? 112 : 132; stroke(`M${hx + Math.cos(a) * 80},${hy + Math.sin(a) * 80}L${hx + Math.cos(a) * q},${hy + Math.sin(a) * q}`, '#F4FCFD', 5, 0.75); }
  // 등의 적산호 침식
  coral(560, 246, 130, '#B8392C', '#FF6B5A', 0.5, -0.25); coral(760, 214, 150, '#B8392C', '#FF6B5A', 0.5, 0.05); coral(1010, 232, 120, '#B8392C', '#FF6B5A', 0.5, 0.2);
  // 사슬 넷
  const cp = ['#6B5220', '#D9A548'];
  chain([[-20, 40], [180, 150], [420, 280], [520, 420], [560, 600], [520, 760]], 58, ...cp);
  chain([[620, -40], [680, 120], [716, 240], [700, 420], [690, 610], [740, 760]], 50, ...cp);
  chain([[1330, -40], [1250, 130], [1170, 260], [1150, 420], [1180, 540], [1260, 760]], 54, ...cp);
  chain([[1960, 130], [1800, 240], [1600, 350], [1440, 360], [1390, 470], [1500, 760]], 50, ...cp);
  // 가까운 절벽
  cel(rough([[-40, -40], [230, -40], [180, 90], [240, 200], [150, 330], [200, 480], [120, 600], [210, 780], [-40, 780]], 40, 10), ['#03070D', '#0D1A27', '#24425A'], { dx: -18, dy: -4, sw: 6 });
  cel(rough([[1960, -40], [1740, -40], [1790, 100], [1850, 190], [1830, 420], [1880, 560], [1800, 780], [1960, 780]], 40, 10), ['#03070D', '#0D1A27', '#24425A'], { dx: -14, dy: -4, sw: 6 });
  floor(668, ['#03070D', '#0D1A27', '#2B4C62'], 12);
  // 잠수부대의 무덤: 낡은 잠수 투구들
  const helm = (x, y, s, r) => { put(`<g transform="rotate(${r} ${x} ${y})">`); cel(smooth([[x - s, y], [x - s * 0.95, y - s * 0.8], [x - s * 0.4, y - s * 1.35], [x + s * 0.4, y - s * 1.35], [x + s * 0.95, y - s * 0.8], [x + s, y]]), ['#3A2E18', '#75602F', '#C79A48'], { dx: -s * 0.2, dy: -s * 0.12, sw: 5 }); cel(poly([[x - s * 1.15, y - s * 0.14], [x + s * 1.15, y - s * 0.14], [x + s * 1.2, y + s * 0.16], [x - s * 1.2, y + s * 0.16]]), ['#3A2E18', '#75602F', '#C79A48'], { dx: 0, dy: -5, sw: 5 }); dot(x, y - s * 0.68, s * 0.5, INK); dot(x, y - s * 0.68, s * 0.4, '#0E2433'); stroke(`M${x - s * 0.4},${y - s * 0.68}H${x + s * 0.4}M${x},${y - s * 1.08}V${y - s * 0.28}`, '#75602F', s * 0.1); put('</g>'); };
  helm(330, 694, 40, -8); helm(440, 706, 32, 12); helm(1010, 700, 36, 6); helm(1090, 708, 28, -14); helm(1640, 700, 42, 9); helm(1560, 710, 28, -10);
  coral(260, 700, 120, '#B8392C', '#FF6B5A', 0.55, 0.2); coral(1730, 706, 130, '#B8392C', '#FF6B5A', 0.55, -0.2);
  specks(70, '#F4FCFD', 1.6, 4, 0, 700, 0.8);
  save('banner_1200_trench', 1920, 720, '#040A12');
})();

// ── 상징 문양 1: 제17호 (깨진 인식표) ──────────────────────────
(() => {
  seed = 17;
  steps(450, 450, 560, 560, ['#141B24', '#1B2732', '#243542']);
  // 봉인 고리: 네 조각 가운데 하나(제4화음)가 비어 있다
  const arc = (r, a0, a1) => `M${450 + Math.cos(a0) * r},${450 + Math.sin(a0) * r}A${r},${r} 0 ${a1 - a0 > Math.PI ? 1 : 0} 1 ${450 + Math.cos(a1) * r},${450 + Math.sin(a1) * r}`;
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 - Math.PI / 2 + 0.1, b = a + Math.PI / 2 - 0.2; if (i === 0) { stroke(arc(372, a, b), '#3C5363', 5); continue; } tube(arc(372, a, b), 26, '#6B5220', '#C79A48', 6); }
  for (let i = 0; i < 48; i++) { const a = i / 48 * 6.283; if (a > 4.75 || a < 0) continue; const r0 = i % 4 ? 326 : 312; stroke(`M${450 + Math.cos(a) * r0},${450 + Math.sin(a) * r0}L${450 + Math.cos(a) * 336},${450 + Math.sin(a) * 336}`, '#8A9BA6', i % 4 ? 4 : 7); }
  // 심해 균열
  const L = [], Rr = []; for (let i = 0; i <= 12; i++) { const y = -20 + i * 79, x = 520 + Math.sin(i * 1.7) * 34 - i * 11, w = 10 + 34 * Math.sin(i / 12 * 3.14); L.push([x - w, y + rnd(-10, 10)]); Rr.unshift([x + w, y + rnd(-10, 10)]); }
  fill(poly([...L, ...Rr].map(([x, y]) => [x + (x < 450 ? -1 : 1) * 10, y])), '#54E8D0'); fill(poly([...L, ...Rr]), '#03070D');
  [[480, 190, 170, -0.5], [500, 250, 150, 3.5], [400, 700, 170, 2.6], [440, 660, 170, 0.5]].forEach(([x, y, l, a]) => { seed += 5; const q = crack(x, y, l, a, '#54E8D0', 11); stroke('M' + q.map(v => n1(v[0]) + ',' + n1(v[1])).join('L'), '#03070D', 6); });
  // 사슬
  chain([[430, -60], [428, 120], [430, 290]], 54, '#4A5560', '#A9B7C0');
  // 깨진 번호판: 두 조각
  const plate = 'M262,236H638Q668,236 668,266V640Q668,670 638,670H262Q232,670 232,640V266Q232,236 262,236Z';
  const half = (id, clip, tr) => {
    put(`<clipPath id="${id}"><path d="${clip}"/></clipPath><g transform="${tr}"><g clip-path="url(#${id})">`);
    cel(plate, ['#56636D', '#93A3AD', '#DCE6EA'], { dx: -16, dy: -14, sw: 14, hd: '260 90 80 140' });
    put('<path d="M276,282H624V624H276Z" fill="none" stroke="#56636D" stroke-width="7"/>');
    dot(450, 264, 16, INK); [[262, 266], [638, 266], [262, 640], [638, 640]].forEach(([x, y]) => { dot(x, y, 10, INK); dot(x - 1, y - 1, 6, '#C79A48'); });
    put(`<path d="M318,390L390,336H414V580H370V398L330,424Z" fill="${INK}"/><path d="M444,336H592V382L526,580H478L542,384H444Z" fill="${INK}"/><path d="M324,396L392,344" stroke="#DCE6EA" stroke-width="5"/>`);
    [[290, 520], [560, 620], [610, 420], [350, 620]].forEach(([x, y]) => stroke(`M${x},${y}l${rnd(20, 44)},${rnd(-16, 16)}`, '#56636D', 5));
    put('</g></g>');
  };
  const C1 = [[430, 200], [470, 290], [420, 372], [462, 452], [414, 540], [452, 610], [420, 720]];
  half('hl', poly([[150, 200], ...C1, [150, 720]]), 'rotate(-4 300 450) translate(-12,4)');
  half('hr', poly([[760, 200], ...C1, [760, 720]]), 'rotate(5 620 450) translate(16,14)');
  coral(286, 716, 170, '#9C332C', '#FF6B5A', 0.5, 0.35); coral(250, 690, 120, '#9C332C', '#FF6B5A', 0.5, -0.35);
  // 깨진 면의 잉크 선
  put(`<path d="${'M' + C1.slice(0).map(q => q.join(',')).join('L')}" fill="none" stroke="${INK}" stroke-width="9" transform="rotate(-4 300 450) translate(-12,4)" clip-path="url(#hl)"/>`);
  specks(0, '#fff', 1, 2); for (let i = 0; i < 26; i++) dot(rnd(40, 860), rnd(40, 860), rnd(2, 5), '#CFFBF2', 0.5);
  save('emblem_17', 900, 900, '#10161D');
})();

// ── 상징 문양 2: 침묵의 합창 (소리 없는 종과 세 겹 음파) ─────────────
(() => {
  seed = 33;
  steps(450, 450, 580, 580, ['#0C1520', '#12202E', '#1A2E3F']);
  // 세 겹 동심 음파: 안쪽일수록 잔잔하다
  [[404, 20, 22, '#4E6E80', 9], [318, 13, 18, '#86A9B6', 11], [236, 7, 14, '#DCEBEE', 13]].forEach(([r, amp, n, c, w]) => { const p = []; for (let i = 0; i < n * 8; i++) { const a = i / (n * 8) * 6.283, q = r + Math.sin(a * n) * amp; p.push([450 + Math.cos(a) * q, 450 + Math.sin(a) * q]); } stroke(smooth(p), INK, w + 9); stroke(smooth(p), c, w); });
  // 음파 위의 빈 투구 여섯: 전멸한 잠수부대
  for (let i = 0; i < 6; i++) { const a = i / 6 * 6.283 - Math.PI / 2 + Math.PI / 6, x = 450 + Math.cos(a) * 318, y = 450 + Math.sin(a) * 318; dot(x, y, 47, INK); dot(x, y, 41, '#75602F'); dot(x - 4, y - 4, 35, '#A8843E'); dot(x, y, 27, INK); dot(x, y, 22, '#0E2433'); stroke(`M${x - 22},${y}H${x + 22}M${x},${y - 22}V${y + 22}`, '#75602F', 6); }
  // 종
  const x = 450, y = 566, s = 250;
  dot(450, 450, 172, '#0C1520');
  fill(ell(x, y - 4, s * 0.6, 26), '#03070D');
  const bd = smooth([[x - s * 0.2, y - s], [x + s * 0.2, y - s], [x + s * 0.4, y - s * 0.74], [x + s * 0.47, y - s * 0.3], [x + s * 0.68, y - 6], [x + s * 0.3, y + 14], [x, y + 18], [x - s * 0.3, y + 14], [x - s * 0.68, y - 6], [x - s * 0.47, y - s * 0.3], [x - s * 0.4, y - s * 0.74]]);
  cel(bd, ['#4A3A1A', '#94732F', '#E2B85C'], { dx: -30, dy: -8, sw: 9, hd: '220 60 60 120' });
  stroke(`M${x - s * 0.56},${y - s * 0.16}Q${x},${y - s * 0.05} ${x + s * 0.56},${y - s * 0.16}`, INK, 6); stroke(`M${x - s * 0.4},${y - s * 0.74}Q${x},${y - s * 0.66} ${x + s * 0.4},${y - s * 0.74}`, INK, 6);
  tube(ell(x, y - s * 1.1, 26), 13, '#94732F', '#E2B85C', 6);
  // 종을 묶은 사슬: 울릴 수 없다
  put(`<clipPath id="bd"><path d="${bd}"/></clipPath><g clip-path="url(#bd)">`); crack(470, 330, 110, 1.4, INK, 7); crack(500, 500, 90, 1.5, INK, 7);
  chain([[250, 400], [350, 452], [450, 474], [550, 452], [650, 400]], 50, '#4A5560', '#C2CFD6'); put('</g>');
  for (let i = 0; i < 24; i++) dot(rnd(30, 870), rnd(30, 870), rnd(2, 5), '#DCEBEE', 0.5);
  save('emblem_chorus', 900, 900, '#0A121B');
})();
console.log('도판 SVG 7장 →', path.basename(OUT));
