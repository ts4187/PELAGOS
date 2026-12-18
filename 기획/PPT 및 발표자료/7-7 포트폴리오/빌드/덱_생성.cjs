// PELAGOS 7-7 포트폴리오 덱 생성기
// 한 벌의 장 정의에서 .pptx(PptxGenJS)와 장별 SVG(Figma 가져오기·미리보기용)를 함께 만든다.
// 실행: NODE_PATH=<pptxgenjs가 설치된 node_modules> node 덱_생성.cjs <SVG 출력 폴더>
// 좌표는 모두 1920×1080 px 기준. pptx는 px/144 인치, 글자 크기는 px×0.5 pt로 바꾼다.
'use strict';
const fs = require('fs');
const path = require('path');
const PptxGenJS = require('pptxgenjs');

const ROOT = path.resolve(__dirname, '..');
const IMG = path.join(ROOT, '그림');
const SVG_OUT = process.argv[2] || path.join(ROOT, '빌드', 'svg');
// 폴백 시험: FONT_TEST='Malgun Gothic' PPTX_OUT=<다른 파일>로 실행하면 모든 글꼴을 그 글꼴로 바꿔 만든다
const PPTX_OUT = process.env.PPTX_OUT || path.join(ROOT, 'PELAGOS_게임기획_포트폴리오.pptx');

// ── 디자인 상수 (DESIGN_SYSTEM.md와 같다) ─────────────────────────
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
};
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

// ── 공통 틀 ──────────────────────────────────────────────────
// 왼쪽 수심선. cur가 null이면 '전체 조망'(모두 같은 옅은 회색).
// -420m는 -350m의 하위 눈금이라, 축 오른쪽에만 짧게 긋고 이름도 한 칸 들여 쓴다.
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
  text(x, 90, label, { f: 'M', s: 26, c: ac, w, lh: 120 });
  return text(x, 132, title, { f: 'GB', s: 50, w, lh: 130 });
}
// 설계 의도. 좁은 칸에서 세 줄이 필요하면 top을 올려 쪽 표시(y=1010)와 12px 넘게 띄운다
function intent(body, ac, x = 240, w = 1584, top = 900) {
  const three = body.split('\n').length > 2, s = three ? 22 : 24;
  line(x, top, x + w, top, C.faint, 1.5);
  text(x, top + (three ? 18 : 24), '설계 의도', { f: 'M', s: 24, c: ac, w: 160, lh: three ? 135 : 150 });
  text(x + (w < 1000 ? 150 : 190), top + (three ? 18 : 24), body, { s, w: w - (w < 1000 ? 150 : 190), lh: three ? 145 : 150 });
}
function foot(t) { text(1524, 1014, t, { s: 20, c: C.sub, w: 300, al: 'r', lh: 120 }); E[E.length - 1].foot = true; }
// 배경까지 그린 그림(보스 4종·상징 문양)의 액자: 어디서나 얇은 잉크 테두리 한 줄 + 크기에 맞춘 틈
function framed(file, x, y, s) {
  const g = s >= 300 ? 10 : s >= 150 ? 5 : 3;
  rect(x, y, s, s, null, { s: C.ink, sw: 1.5 });
  img(file, x + g, y + g, s - 2 * g, s - 2 * g);
}
// 장 이름으로 실제 장 번호를 찾는다 (장을 끼워 넣어도 목차·본문 번호가 어긋나지 않는다)
function pg(name) { const i = SLIDES.findIndex(q => q.name === name); if (i < 0) throw new Error('없는 장: ' + name); return i; }
const span = (a, b) => pg(a) + '–' + pg(b);
// 표 한 줄: cols = [[x, w, 글, 선택사항]]
function row(y, cols, o = {}) {
  cols.forEach(([x, w, t, oo]) => text(x, y, t, { s: 24, w, lh: 145, ...o, ...(oo || {}) }));
}
// 인물 도감 줄 (라벨 | 내용)
// bottom을 주면 줄 사이를 고르게 벌려 그 높이까지 채운다 (설계 의도 위쪽 빈 곳을 줄인다)
function dossier(x, y, w, items, ac, bottom) {
  line(x, y, x + w, y, C.ink, 1.5);
  const natural = y + 18 + items.reduce((a, [, v]) => a + v.split('\n').length * 36.25 + 26, 0) - 4;
  const e = bottom ? Math.max(0, Math.min(34, (bottom - natural) / items.length)) : 0;
  let yy = y + 18;
  items.forEach(([k, v], i) => {
    yy += e / 2;
    text(x, yy + 2, k, { s: 20, c: C.sub, w: 140, lh: 150 });
    const ny = text(x + 150, yy, v, { s: 25, w: w - 150, lh: 145 });
    yy = ny + 14 + e / 2;
    if (i < items.length - 1) line(x, yy - 4, x + w, yy - 4, C.faint, 1);
    yy += 12;
  });
  line(x, yy - 4, x + w, yy - 4, C.faint, 1);
  return yy;
}
// 두 사람 장의 짧은 칸 (라벨 | 한 줄)
function miniRows(x, y, w, items) {
  items.forEach(([k, v], i) => {
    const yy = y + i * 44;
    text(x, yy + 2, k, { s: 19, c: C.sub, w: 110, lh: 140 });
    text(x + 120, yy, v, { s: 22, w: w - 120, lh: 140 });
  });
}
// 막 전환 장: 위쪽 0~720 띠 그림 + 아래 이름과 수심 + 가로 수심선
function transition(o) {
  img(o.far, 0, 0, 1920, 720); if (o.mid) img(o.mid, 0, 0, 1920, 720);
  text(240, 770, o.step, { f: 'M', s: 26, c: o.ac, w: 900, lh: 130 });
  text(240, 812, o.name, { f: 'GB', s: 80, w: 1200, lh: 120 });
  text(1224, 770, o.depth, { f: 'GB', s: 120, w: 600, al: 'r', lh: 110 });
  // 가로 수심선
  const x0 = 240, x1 = 1824, y = 990;
  line(x0, y, x1, y, C.ink, 1.5);
  DEPTHS.forEach((d, i) => {
    const x = x0 + (x1 - x0) * i / 5;
    const on = d === o.depth;
    rect(x - (on ? 2 : 0.75), y - (on ? 14 : 7), on ? 4 : 1.5, on ? 28 : 14, on ? o.ac : C.ink);
    const last = i === DEPTHS.length - 1;
    text(last ? x - 150 : x + 10, y + 12, d, { f: on ? 'M' : 'R', s: on ? 20 : 18, c: on ? o.ac : C.sub, w: 140, lh: 120, al: last ? 'r' : 'l' });
  });
  if (o.depth === '-420m') { // -350m의 하위 눈금: 축 아래로만 긋고 이름은 한 줄 내려 쓴다
    const x = x0 + (x1 - x0) * 2.45 / 5;
    rect(x - 2, y, 4, 24, o.ac);
    text(x + 10, y + 12, '-420m', { f: 'M', s: 20, c: o.ac, w: 140, lh: 120 });
  }
}
// 누끼 인물 뒤에 먹색 바탕을 깔고, 보스 그림과 같은 얇은 액자를 두른다 (가로 가운데, 발끝은 아래에 맞춘다)
function figure(file, bx, by, bw, bh, cap) {
  const m = Math.min(bw, bh), g = m >= 300 ? 10 : m >= 150 ? 5 : m >= 60 ? 3 : 0, pad = g + (m >= 300 ? 26 : m >= 150 ? 10 : 3);
  if (g) rect(bx, by, bw, bh, null, { s: C.ink, sw: 1.5 });
  rect(bx + g, by + g, bw - 2 * g, bh - 2 * g, C.stage);
  stand(file, bx + pad, by + pad, bw - 2 * pad, bh - 2 * pad);
  if (cap) text(bx, by + bh + 14, cap, { s: 20, c: C.sub, w: bw, lh: 120 });
}
// 바탕 없이 인물만 세운다
function stand(file, bx, by, bw, bh) {
  const d = dims(file), s = Math.min(bw / d.w, bh / d.h), w = Math.round(d.w * s), h = Math.round(d.h * s);
  E.push({ k: 'i', file, x: Math.round(bx + (bw - w) / 2), y: by + bh - h, w, h });
}
// 어두운 창 + 인물 그림 (인물 PNG는 어두운 바탕에만 둔다)
function darkWindow(x, y, w, h, file, pad = 60, cap) {
  rect(x, y, w, h, C.win);
  if (file) img(file, x + pad, y + pad, w - 2 * pad, h - 2 * pad - (cap ? 30 : 0));
  if (cap) text(x + 28, y + h - 52, cap, { s: 20, c: C.ivorySub, w: w - 56, lh: 120 });
}

// '왜' 장(보충 설명): 한 단계 어두운 종이색 바탕, 왼쪽 질문과 답, 오른쪽 이유 셋, 아래 근거 문서
function why(o) {
  rect(0, 0, 1920, 1080, C.why);
  gauge(o.depth, o.ac);
  text(240, 92, o.label + ' · 보충 설명', { f: 'M', s: 22, c: o.ac, w: 620, lh: 120 });
  let y = text(240, 150, o.q, { f: 'GB', s: 46, c: C.sub, w: 620, lh: 135 });
  rect(240, y + 34, 60, 4, o.ac);
  text(240, y + 66, o.a, { f: 'GB', s: 36, w: 620, lh: 145 });
  rect(900, 150, 1.5, 700, C.whyLine);
  // 이유 셋을 같은 간격(240px 칸)으로 놓아 오른쪽이 아래까지 고르게 찬다
  o.reasons.forEach(([k, v], i) => {
    const y = 170 + i * 240;
    if (i) line(960, y - 40, 1824, y - 40, C.whyLine, 1);
    text(960, y - 6, String(i + 1), { f: 'GB', s: 56, c: o.ac, w: 60, lh: 110 });
    text(1040, y, k, { f: 'M', s: 28, w: 784, lh: 130 });
    text(1040, y + 52, v, { s: 24, w: 784, lh: 152 });
  });
  line(240, 900, 1824, 900, C.whyLine, 1.5);
  text(240, 924, '근거', { f: 'M', s: 24, c: o.ac, w: 180, lh: 150 });
  text(430, 926, o.src, { s: 22, c: C.sub, w: 1394, lh: 150 });
  foot(o.foot);
}

// ── 장 정의 ──────────────────────────────────────────────────
const SLIDES = [];
const add = (name, fn) => SLIDES.push({ name, fn });
// 층마다 대표 색: 각 층의 빛 색을 아이보리 바탕에서 보이게 낮춘 값
const ZONE = { '0m': 'B8862F', '-150m': '2F9C8C', '-350m': 'C9554A', '-420m': '3D62A6', '-580m': 'B85C26', '-850m': '6E5FB0', '-1,200m': '1C2A3A' };

// 부 표지: 다섯 부분 중 어디로 넘어가는지 보여 준다. 첫 항목이 바로 다음 장이다
function section(cur, list, pic) {
  gauge(null, C.a1);
  ['게임 소개', '게임 규모', '수심별 내용', '이야기 정리', '제작 방법'].forEach((n, i) => {
    const x = 240 + i * 320, on = i === cur;
    rect(x, 96, 300, on ? 6 : 1.5, on ? C.a1 : C.faint);
    text(x, 116, n, { f: on ? 'M' : 'R', s: 26, c: on ? C.ink : C.gauge, w: 300, lh: 130 });
  });
  const name = ['게임 소개', '게임 규모', '수심별 내용', '이야기 정리', '제작 방법'][cur];
  text(240, 196, name, { f: 'GB', s: 104, w: 1200, lh: 120 });
  const step = Math.min(92, Math.floor(560 / list.length));
  list.forEach(([label, target], i) => {
    const y = 380 + i * step, first = i === 0;
    if (first) rect(240, y - 10, 700, step - 6, C.win);
    text(264, y, label, { f: first ? 'M' : 'R', s: 34, c: first ? C.ivory : C.ink, w: 520, lh: 130 });
    text(816, y + 6, String(pg(target)), { s: 26, c: first ? C.ivory : C.sub, w: 100, al: 'r', lh: 130 });
    if (!first) line(240, y + step - 14, 940, y + step - 14, C.faint, 1);
  });
  cover(pic, 1040, 370, 784, 570);
  foot(name + ' · 1');
}

// 0 표지
add('표지', () => {
  gauge('0m', C.a1);
  text(240, 296, '게임 기획 포트폴리오', { s: 26, c: C.sub, w: 500, ls: 2, lh: 120 });
  text(232, 344, 'PELAGOS', { f: 'GB', s: 124, w: 600, lh: 120 });
  text(240, 488, '펠라고스', { f: 'GB', s: 48, w: 400, lh: 120 });
  rect(240, 600, 380, 1.5, C.ink);
  text(240, 626, '심해 메트로배니아 + 탄막 보스전', { f: 'M', s: 26, w: 560, lh: 130 });
  text(240, 670, 'Godot 4 · 2D 잉크·셀', { s: 26, c: C.sub, w: 560, lh: 130 });
  rect(820, 190, 1004, 574, null, { s: C.ink, sw: 1.5 });
  img('title_v2.jpg', 831, 201, 982, 552);
  text(820, 782, '도판 0 · 타이틀 원화', { s: 20, c: C.sub, w: 600, lh: 120 });
  foot('0m · 등대 항구에서 출발');
});

// 목차: 줄마다 그 장에 실제로 있는 내용을 적는다. 쪽번호는 장 이름으로 찾는다
add('목차', () => {
  gauge(null, C.a1);
  text(240, 70, '목차', { f: 'GB', s: 92, w: 400, lh: 120 });
  const part = (x, y, w, title, a, b) => {
    line(x, y, x + w, y, C.ink, 1.5);
    text(x, y + 14, title, { f: 'M', s: 30, c: C.a1, w: w - 130, lh: 130 });
    text(x + w - 120, y + 20, b ? span(a, b) : String(pg(a)), { f: 'M', s: 22, c: C.sub, w: 120, al: 'r', lh: 130 });
  };
  const item = (x, y, w, name, desc, page) => {
    text(x, y, name, { s: 24, w: w - 100, lh: 130 });
    if (desc) text(x, y + 32, desc, { s: 19, c: C.sub, w: w - 60, lh: 130 });
    text(x + w - 90, y, page, { s: 22, c: C.sub, w: 90, al: 'r', lh: 130 });
    line(x, y + (desc ? 64 : 38), x + w, y + (desc ? 64 : 38), C.faint, 1);
  };
  const one = n => String(pg(n));

  part(240, 236, 430, '게임 소개', '부 소개', '프롤로그');
  [['한 줄 소개', '장르 · 엔진 · 출시 목표', '한 줄 소개'], ['핵심 재미', '탐험 · 전투 · 선택', '핵심 재미'], ['프롤로그', '300년 전에 벌어진 일', '프롤로그']]
    .forEach(([k, v, n], i) => item(240, 304 + i * 76, 430, k, v, one(n)));
  part(240, 556, 430, '게임 규모', '부 규모', '규모 인물');
  [['방 32개', '규모 방'], ['보스 6 + 히든 1', '규모 보스'], ['이동 능력 4종', '규모 이동'], ['무기 5종', '규모 무기'], ['엔딩 3갈래', '규모 엔딩'], ['등장인물 13명', '규모 인물']]
    .forEach(([k, n], i) => item(240, 622 + i * 54, 430, k, '', one(n)));

  part(720, 236, 640, '수심별 내용', '부 수심', '왜 엔딩');
  item(720, 304, 640, '전체 지도와 구역별 빛의 색', '', span('내려가는 길', '구역별 색'));
  [['0m 등대 항구', '주인공 · 오르페 · 수중 규칙 · 4버튼', 'z00_harbor_far_band.jpg', '전환 0m', '4버튼'],
    ['-150m 유리 회랑', '코넬 카일 · 보스 규칙 · 노틸라크', 'z01_corridor_far_band.jpg', '전환 -150m', '노틸라크'],
    ['-350m 발광 안개 온실', '온실 지도 · 코랄리아 · 무기 5종', 'banner_350_greenhouse.jpg', '전환 -350m', '무기 5종'],
    ['-420m 해파리 협곡', '펠라기아 · 카일의 고백 · 공명 주문', 'banner_420_canyon.jpg', '전환 -420m', '보스 수업'],
    ['-580m 단조소 · 대성당', '브론 · 아우렐 · 제17호', 'banner_580_forge_cathedral.jpg', '전환 -580m', '제17호'],
    ['-850m 고래 낙하 영묘', '네레아 · 세 봉인', 'banner_850_mausoleum.jpg', '전환 -850m', '세 봉인'],
    ['-1,200m 침묵의 해구', '오르카노스 · 최종전 · 엔딩', 'banner_1200_trench.jpg', '전환 -1200m', '왜 엔딩']]
    .forEach(([k, v, f, a, b], i) => {
      const y = 360 + i * 86;
      cover(f, 720, y, 140, 68);
      text(880, y + 2, k, { f: 'M', s: 24, w: 380, lh: 130 });
      text(880, y + 36, v, { s: 19, c: C.sub, w: 390, lh: 130 });
      text(1270, y + 20, span(a, b), { s: 22, c: C.sub, w: 90, al: 'r', lh: 130 });
      line(720, y + 77, 1360, y + 77, C.faint, 1);
    });

  part(1410, 236, 414, '이야기 정리', '부 정리', '기대 효과');
  [['원인과 결과', '300년 전 일이 지금 남긴 것', '원인과 결과'], ['인물 관계도', '누가 누구와 이어지는지', '인물 관계도'], ['열세 명의 종족', '모두 심해 생물', '13인'], ['기대 효과', '플레이어에게 남기려는 것', '기대 효과']]
    .forEach(([k, v, n], i) => item(1410, 304 + i * 76, 414, k, v, one(n)));
  part(1410, 632, 414, '제작 방법', '부 제작', '16일');
  [['화풍 기준', '2D 잉크·셀 그림 규칙', '화풍 기준'], ['9개 파트 분업', '사람과 AI 에이전트의 역할', '9파트'], ['16일 기록', '방향을 바꾼 네 번', '16일']]
    .forEach(([k, v, n], i) => item(1410, 700 + i * 76, 414, k, v, one(n)));
  line(1410, 942, 1824, 942, C.ink, 1.5);
  item(1410, 954, 414, '크레딧', '', one('크레딧'));
  foot('목차 · 1');
});

// 한 줄 소개
add('부 소개', () => section(0, [['한 줄 소개', '한 줄 소개'], ['핵심 재미', '핵심 재미'], ['프롤로그', '프롤로그']], 'z00_harbor_far_band.jpg'));
add('한 줄 소개', () => {
  gauge(null, C.a1);
  head('게임 소개 · 한 줄 소개', '식어 가는 고래의 체온으로 사는 도시.\n그 고래의 마지막을 한 잠수부가 정한다', C.a1);
  [['장르', '심해 메트로배니아 + 탄막 보스전'], ['엔진', 'Godot 4.3+'], ['출시 목표', 'Steam (Windows, macOS, Steam Deck)']].forEach(([k, v], i) => {
    const y = 340 + i * 180;
    line(240, y, 1180, y, i ? C.faint : C.ink, 1.5);
    text(240, y + 40, k, { s: 24, c: C.sub, w: 200, lh: 130 });
    text(240, y + 88, v, { f: 'GB', s: 42, w: 940, lh: 130 });
  });
  cover('boss_orcanos.jpg', 1264, 340, 560, 520);
  intent('처음 계획보다 구역과 보스를 절반 아래로 줄였다.\n넓히기보다 32방 안에 이야기를 촘촘히 넣는 쪽을 골랐다.', C.a1);
  foot('게임 소개 · 1');
});

// 핵심 재미 셋
add('핵심 재미', () => {
  gauge(null, C.a1);
  head('게임 소개 · 핵심 재미', '길을 찾고, 노래를 받아치고, 고래의 마지막을 고른다', C.a1);
  const cols = [
    ['탐험', '비선형 개미굴.\n보스에게서 얻은 이동 능력으로\n막혀 있던 길이 열린다.'],
    ['전투', '버튼 네 개.\n적의 음표탄을 무기로 받아치는\n\'공명 조율\'.'],
    ['선택', '악당이 없는 비극.\n심장 앞에서 엔딩 세 갈래 중\n하나를 고른다.'],
  ];
  cols.forEach(([k, v], i) => {
    const x = 240 + i * 540;
    text(x, 300, String(i + 1), { f: 'GB', s: 140, c: C.faint, w: 200, lh: 100 });
    text(x, 470, k, { f: 'GB', s: 60, w: 480, lh: 120 });
    rect(x, 560, 60, 4, C.a1);
    text(x, 596, v, { s: 27, w: 480, lh: 155 });
  });
  intent('세 재미가 모두 \'고래의 노래\' 하나로 묶인다. 길을 여는 능력도, 받아치는 음표탄도, 마지막 선택도 그 노래에서 나온다.', C.a1);
  foot('게임 소개 · 2');
});

// 프롤로그
add('프롤로그', () => {
  gauge(null, C.sub);
  head('게임 소개 · 프롤로그', '300년 전, 4만 명을 살리려고 신을 묶었다', C.ink);
  const steps = [
    ['그 전', '유리 도시 펠라고스는\n늙은 발광 고래\n오르카노스의 체온으로\n살았다.'],
    ['300년 전', '고래가 식어 간다.\n72시간 안에 4만 명이\n얼어 죽을 상황.'],
    ['대동결의 밤', '평의회 의장 아우렐이\n고래를 사슬로 묶고 노래를\n자장가·찬가·만가로 찢었다.'],
    ['그 뒤', '묶인 고래가 폭주했다.\n가라앉히러 내려간\n잠수부대는 해구에서\n전멸했다.'],
    ['지금', '생존자 제0호가\n깨어난다.'],
  ];
  const y = 420;
  line(240, y, 1824, y, C.ink, 1.5);
  steps.forEach(([k, v], i) => {
    const x = 240 + i * 320;
    const last = i === steps.length - 1;
    rect(x, y - 10, last ? 6 : 1.5, 20, last ? C.a3 : C.ink);
    text(x, y - 66, k, { f: 'M', s: 24, c: last ? C.a3 : C.sub, w: 300, lh: 130 });
    text(x, y + 40, v, { s: 24, w: 316, lh: 155, f: last ? 'M' : 'R' });
  });
  intent('비극의 원인을 탐욕 대신 \'살리려던 선택\'에 두었다.\n그래서 이 이야기에는 손가락질할 악당이 없다.', C.ink);
  foot('게임 소개 · 3');
});

// 게임 규모: 숫자 하나에 장 하나
function scaleHead(num, unit, ux, msg) {
  const sub = unit === '방' ? '방' : unit;
  gauge(null, C.a1);
  text(240, 36, '게임 규모 · ' + sub, { f: 'M', s: 26, c: C.a1, w: 400, lh: 120 });
  text(240, 68, num, { f: 'GB', s: 116, w: ux + 60, lh: 116 });
  text(240 + ux + 30, 132, unit, { f: 'M', s: 40, w: 260, lh: 120 });
  text(720, 132, msg, { s: 32, w: 1104, al: 'r', lh: 130 });
  line(240, 210, 1824, 210, C.ink, 2);
}
function scaleFoot(t) {
  line(240, 976, 1824, 976, C.faint, 1);
  text(240, 992, t, { s: 26, w: 1240, lh: 130 });
  foot('게임 규모 · 1');
}
// 먹색 바탕 위에 그림 한 장 (누끼는 발끝을 아래에, 배경 있는 그림은 가운데)
function tile(file, x, y, w, h) {
  rect(x, y, w, h, C.stage);
  if (file.includes('cut_')) stand(file, x + 4, y + 4, w - 8, h - 4); else img(file, x + 3, y + 3, w - 6, h - 6);
}

add('부 규모', () => section(1, [['방 32개', '규모 방'], ['보스 6 + 히든 1', '규모 보스'], ['이동 능력 4종', '규모 이동'], ['무기 5종', '규모 무기'], ['엔딩 3갈래', '규모 엔딩'], ['등장인물 13명', '규모 인물']], 'banner_580_forge_cathedral.jpg'));
add('규모 방', () => {
  scaleHead('32', '방', 130, '항구에서 해구까지 일곱 구간을 내려간다');
  const R = [['0m', '등대 항구', 2, 'z00_harbor_far_band.jpg'], ['-150m', '유리 회랑', 6, 'z01_corridor_far_band.jpg'], ['-350m', '발광 안개 온실', 4, 'banner_350_greenhouse.jpg'], ['-420m', '해파리 협곡', 4, 'banner_420_canyon.jpg'], ['-580m', '단조소 · 대성당', 8, 'banner_580_forge_cathedral.jpg'], ['-850m', '고래 낙하 영묘', 4, 'banner_850_mausoleum.jpg'], ['-1,200m', '침묵의 잠수 해구', 4, 'banner_1200_trench.jpg']];
  R.forEach(([d, n, c, f], i) => {
    const y = 236 + i * 104;
    text(240, y + 28, d, { f: 'M', s: 28, w: 130, lh: 130 });
    cover(f, 372, y, 500, 94);
    text(896, y + 28, n, { s: 28, w: 300, lh: 130 });
    for (let k = 0; k < c; k++) rect(1214 + k * 62, y + 22, 48, 50, ZONE[d]);
    text(1724, y + 20, String(c), { f: 'GB', s: 40, w: 100, al: 'r', lh: 130 });
  });
  scaleFoot('네모 하나가 방 하나. 2 + 6 + 4 + 4 + 8 + 4 + 4 = 32방');
});

add('규모 보스', () => {
  scaleHead('6+1', '보스', 196, '내려가며 차례로 만나고, 마지막은 오르카노스');
  const B = [['-150m', '노틸라크', 'th_cut_nautilarch_f1.png', '조류 대시'], ['-350m', '코랄리아', 'th_cut_coralia.png', '산호 쌍단검'], ['-420m', '펠라기아', 'th_boss_pelagia.jpg', '해파리 활공'], ['-580m', '아우렐', 'th_boss_aurel.jpg', '부력 도약'], ['-580m', '제17호', 'th_emblem_17.png', '히든 보스'], ['-850m', '네레아', 'th_boss_nerea.jpg', '고래 음파\n심해종 망치']];
  B.forEach(([d, n, f, r], i) => {
    const x = 240 + i * 186, y = 232 + i * 46;
    text(x, y, d, { f: 'M', s: 24, c: C.sub, w: 174, lh: 130 });
    tile(f, x, y + 40, 174, 320);
    if (n === '제17호') [[x, y + 40, x + 174, y + 40], [x, y + 360, x + 174, y + 360], [x, y + 40, x, y + 360], [x + 174, y + 40, x + 174, y + 360]].forEach(p => line(...p, C.a1, 3, true));
    text(x, y + 372, n, { f: 'M', s: 29, w: 180, lh: 130 });
    text(x, y + 416, r, { s: 22, c: C.sub, w: 180, lh: 135 });
  });
  text(1370, 232, '-1,200m · 마지막', { f: 'M', s: 26, c: C.a1, w: 454, lh: 130 });
  cover('boss_orcanos.jpg', 1370, 276, 454, 560);
  text(1370, 852, '오르카노스', { f: 'M', s: 36, w: 454, lh: 130 });
  text(1370, 904, '앞에서 코랄리아와 두 번째 대결', { s: 22, c: C.sub, w: 454, lh: 135 });
  scaleFoot('정식 보스 6 + 숨은 보스 1. 아래 글은 이겨서 얻는 것');
});

add('규모 이동', () => {
  scaleHead('4', '이동 능력', 66, '보스를 이기면 막혀 있던 길이 열린다');
  const A = [['조류 대시', 'th_cut_nautilarch_f1.png', '노틸라크', '-150m'], ['해파리 활공', 'th_boss_pelagia.jpg', '펠라기아', '-420m'], ['부력 도약', 'th_boss_aurel.jpg', '아우렐', '-580m'], ['고래 음파', 'th_boss_nerea.jpg', '네레아', '-850m']];
  A.forEach(([n, f, bn, d], i) => {
    const x = 240 + i * 406, w = 366;
    text(x, 236, `${i + 1}번째 열쇠 · ${d}`, { f: 'M', s: 28, c: C.sub, w, lh: 130 });
    img(['ability_current_dash', 'ability_jelly_glide', 'ability_buoyancy_jump', 'ability_whale_sonar'][i] + '.png', x, 288, w, 430);
    text(x, 736, n, { f: 'GB', s: 44, w, lh: 130 });
    line(x, 814, x + w, 814, C.faint, 1.5);
    tile(f, x, 836, 112, 120);
    text(x + 132, 856, '이 보스에게서', { s: 22, c: C.sub, w: 230, lh: 130 });
    text(x + 132, 894, bn, { f: 'M', s: 30, w: 230, lh: 130 });
    if (i < 3) text(x + w - 6, 476, '→', { s: 36, c: C.sub, w: 52, al: 'c', lh: 130 });
  });
  scaleFoot('순서가 곧 진행 순서다');
});

add('규모 무기', () => {
  scaleHead('5', '무기', 70, '가벼운 무기는 자리를 잡고, 무거운 무기는 한 방');
  const P = [['작살 세검', '조류 끌기', 'th_cut_orphe.png', '오르페가 줌'], ['산호 쌍단검', '가시꽃', 'th_cut_coralia.png', '코랄리아 1차전'], ['수압 도끼', '열수 균열', 'th_cut_bron.png', '브론이 줌'], ['선박 닻 대검', '닻 소용돌이', null, '숨은 제단'], ['심해종 망치', '메아리 종', 'th_boss_nerea.jpg', '네레아 보상']];
  text(240, 232, '핵심 3', { f: 'M', s: 28, w: 300, lh: 130 });
  text(1206, 232, '히든 2', { f: 'M', s: 28, c: C.a1, w: 300, lh: 130 });
  line(1188, 236, 1188, 962, C.a1, 2);
  P.forEach(([n, m, f, src], i) => {
    const x = 240 + i * 314 + (i > 2 ? 24 : 0), w = 278;
    img('weapon_' + ['harpoon_rapier', 'coral_daggers', 'pressure_axe', 'anchor_greatsword', 'bell_hammer'][i] + '.png', x, 288, w, 500);
    text(x, 804, n, { f: 'M', s: 34, w, lh: 130 });
    text(x, 852, '모으기 · ' + m, { s: 24, c: C.sub, w, lh: 130 });
    if (f) tile(f, x, 892, 72, 74);
    else { rect(x, 892, 72, 74, C.stage); text(x, 908, '?', { f: 'GB', s: 32, c: C.ivory, w: 72, al: 'c', lh: 130 }); }
    text(x + 86, 914, src, { s: 22, w: 192, lh: 130 });
  });
  scaleFoot('핵심 3개를 먼저, 히든 2개를 오른쪽에. 무기는 벤치에서만 바꾼다');
});

add('규모 엔딩', () => {
  scaleHead('3', '엔딩', 68, '심장 앞에서 고른다');
  cover('boss_orcanos.jpg', 240, 248, 560, 708);
  rect(240, 892, 560, 64, C.win);
  text(264, 904, '고래의 심장 앞', { f: 'M', s: 32, c: C.ivory, w: 512, lh: 130 });
  line(800, 600, 850, 600, C.ink, 3);
  line(850, 364, 850, 836, C.ink, 3);
  const Z = [['A', '영원한 온실', '조건 없음', '4만 명은 살고\n고래의 고통은 영원하다'], ['B', '정직한 겨울', '조건 없음', '온실은 꺼지고\n바다가 100년에 걸쳐 살아난다'], ['C', '새벽의 첫 숨결', '진실 각성 + 공명 음차', '늙은 고래가\n어린 고래에게 노래를 물려준다']];
  Z.forEach(([k, n, c, d], i) => {
    const y = 250 + i * 236, col = k === 'C' ? C.a5 : C.ink;
    line(850, y + 114, 896, y + 114, col, 3);
    img('ending_' + k.toLowerCase() + '.png', 900, y, 380, 224);
    text(1310, y + 16, k, { f: 'GB', s: 76, c: col, w: 80, lh: 120 });
    text(1400, y + 36, n, { f: 'M', s: 40, w: 424, lh: 130 });
    text(1400, y + 98, c, { s: 24, c: col, w: 424, lh: 130 });
    text(1400, y + 140, d, { s: 24, c: C.sub, w: 424, lh: 145 });
  });
  scaleFoot('정답 대신 무엇을 잃을지를 고른다');
});

add('규모 인물', () => {
  scaleHead('13', '등장인물', 126, '모두 심해 생물이다');
  text(240, 236, '길에서 만나는 다섯', { f: 'M', s: 28, w: 560, lh: 130 });
  [['cut_serena', '세레나'], ['cut_orphe', '오르페'], ['cut_cornel', '코넬'], ['cut_kyle', '카일'], ['cut_bron', '브론']].forEach(([f, n], i) => {
    const x = 240 + (i % 2) * 292, y = 290 + Math.floor(i / 2) * 224;
    tile('th_' + f + '.png', x, y, 276, 176);
    text(x, y + 180, n, { f: 'M', s: 26, w: 276, lh: 130 });
  });
  text(836, 236, '주인공', { f: 'M', s: 28, c: C.a1, w: 392, al: 'c', lh: 130 });
  tile('cut_pilgrim.png', 836, 290, 392, 620);
  text(836, 920, '제0호', { f: 'M', s: 36, w: 392, al: 'c', lh: 130 });
  text(1256, 236, '맞서 싸우는 일곱', { f: 'M', s: 28, w: 560, lh: 130 });
  [['th_cut_nautilarch_f1.png', '노틸라크'], ['th_cut_coralia.png', '코랄리아'], ['th_boss_pelagia.jpg', '펠라기아'], ['th_boss_aurel.jpg', '아우렐'], ['th_emblem_17.png', '제17호'], ['th_boss_nerea.jpg', '네레아']].forEach(([f, n], i) => {
    const x = 1256 + (i % 3) * 192, y = 290 + Math.floor(i / 3) * 224;
    tile(f, x, y, 184, 176);
    text(x, y + 180, n, { f: 'M', s: 26, w: 184, lh: 130 });
  });
  cover('boss_orcanos.jpg', 1256, 738, 568, 180);
  text(1256, 924, '오르카노스', { f: 'M', s: 26, w: 568, lh: 130 });
  scaleFoot('주인공 1 + 만나는 인물 5 + 싸우는 상대 7 = 13');
});

// 내려가는 길 (전체 지도)
add('부 수심', () => section(2, [['전체 지도와 빛의 색', '내려가는 길'], ['0m 등대 항구', '전환 0m'], ['-150m 유리 회랑', '전환 -150m'], ['-350m 발광 안개 온실', '전환 -350m'], ['-420m 해파리 협곡', '전환 -420m'], ['-580m 단조소 · 대성당', '전환 -580m'], ['-850m 고래 낙하 영묘', '전환 -850m'], ['-1,200m 침묵의 해구', '전환 -1200m']], 'banner_1200_trench.jpg'));
add('내려가는 길', () => {
  gauge(null, C.ink);
  head('수심별 내용 · 내려가는 길', '이동 능력 네 개가 열쇠다. 여섯 층은 해금 순서대로 이어진다', C.ink);
  const H = [[240, '수심'], [360, '구역'], [950, '방'], [1220, '보스'], [1540, '얻는 것']];
  H.forEach(([x, h]) => text(x, 244, h, { s: 20, c: C.sub, w: 200, lh: 130 }));
  text(1724, 244, '장', { s: 20, c: C.sub, w: 100, al: 'r', lh: 130 });
  line(240, 276, 1824, 276, C.ink, 1.5);
  const R = [
    ['①', '0m', '등대 항구', 2, 'z00_harbor_far_band.jpg', [], '없음', '작살 세검\n(오르페가 줌)', span('전환 0m', '4버튼')],
    ['②', '-150m', '유리 회랑', 6, 'z01_corridor_far_band.jpg', ['th_cut_nautilarch_f1.png'], '노틸라크', '조류 대시', span('전환 -150m', '노틸라크')],
    ['③', '-350m', '발광 안개 온실', 4, 'banner_350_greenhouse.jpg', ['th_cut_coralia.png'], '코랄리아 1차', '산호 쌍단검', span('전환 -350m', '무기 5종')],
    ['④', '-420m', '해파리 협곡', 4, 'banner_420_canyon.jpg', ['th_boss_pelagia.jpg'], '펠라기아', '해파리 활공', span('전환 -420m', '보스 수업')],
    ['⑤⑥', '-580m', '단조소 · 대성당', 8, 'banner_580_forge_cathedral.jpg', ['th_boss_aurel.jpg', 'th_emblem_17.png'], '아우렐\n제17호(히든)', '수압 도끼,\n부력 도약', span('전환 -580m', '제17호')],
    ['⑦', '-850m', '고래 낙하 영묘', 4, 'banner_850_mausoleum.jpg', ['th_boss_nerea.jpg'], '네레아', '고래 음파,\n심해종 망치', span('전환 -850m', '세 봉인')],
    ['⑧⑨⑩', '-1,200m', '침묵의 잠수 해구', 4, 'banner_1200_trench.jpg', ['th_cut_coralia.png', 'th_boss_orcanos.jpg'], '코랄리아 2차\n오르카노스', '공명 음차\n→ 엔딩 3갈래', span('전환 -1200m', '왜 엔딩')],
  ];
  R.forEach(([step, d, n, c, f, th, boss, get, page], i) => {
    const y = 286 + i * 83;
    text(240, y + 22, d, { f: 'M', s: 24, c: ZONE[d], w: 120, lh: 130 });
    cover(f, 360, y, 300, 73);
    text(680, y + 8, n, { f: 'M', s: 25, w: 260, lh: 130 });
    text(680, y + 42, '이야기 ' + step, { s: 18, c: C.sub, w: 260, lh: 130 });
    for (let k = 0; k < c; k++) rect(950 + k * 26, y + 27, 20, 22, ZONE[d]);
    text(1162, y + 22, String(c), { f: 'M', s: 24, w: 40, al: 'r', lh: 130 });
    th.forEach((t, k) => tile(t, 1220 + k * 62, y, th.length > 1 ? 58 : 73, 73));
    const bx = th.length > 1 ? 1350 : th.length ? 1306 : 1220;
    text(bx, y + (boss.includes('\n') ? 8 : 22), boss, { s: 21, w: 1530 - bx, lh: 135 });
    text(1540, y + (get.includes('\n') ? 8 : 22), get, { s: 21, w: 190, lh: 135 });
    text(1724, y + 22, page, { s: 22, c: C.sub, w: 100, al: 'r', lh: 130 });
    line(240, y + 78, 1824, y + 78, C.faint, 1);
  });
  text(240, 874, '네모 하나가 방 하나, 모두 32방. 단조소를 먼저 지나 도끼를 받은 뒤 대성당의 아우렐과 싸운다.', { s: 22, c: C.sub, w: 1584, lh: 140 });
  intent('32방 모두 능력 해금 순서를 어기지 않는 길이 하나 이상 있다. (BFS 소프트락 검사 32/32 통과)', C.ink, 240, 1584, 916);
  foot('수심별 내용 · 4');
});

// 5 구역별 색
add('구역별 색', () => {
  gauge(null, C.ink);
  head('수심별 내용 · 빛의 색', '층마다 빛의 색이 다르다. 내려갈수록 빛이 줄어든다', C.ink);
  const Z = [
    ['0m', '등대 항구', '07131E', ['F2BD54', '54E8D0'], '호박 등대빛 · 플랑크톤', '수면 바로 아래 파문,\n등대 회전광'],
    ['-150m', '유리 회랑', '081826', ['54E8D0', 'EAF4F7'], '발광 옥색 · 빛기둥', '깨진 돔 사이\n사선 빛줄기'],
    ['-350m', '온실', '0A1A24', ['FF6B5A', '90F0D6'], '적산호 · 진주 안개', '발광 포자, 적산호 군락,\n안개 베일'],
    ['-580m', '단조소 · 대성당', '0E1420', ['FF8448', 'F2BD54'], '열수 주황 · 성당 황동', '열수 상승기류,\n염수 폭포'],
    ['-850m', '영묘', '0B1222', ['A898E8', 'E6ECEE'], '영묘 보라 · 상아뼈', '고래 늑골 아치,\n마린 스노우'],
    ['-1,200m', '해구', '040A12', ['F4FCFD', 'FF6B5A'], '순백 공명빛 · 사슬·침식', '빛 없는 해구, 거대 사슬,\n심장 박동 파문'],
  ];
  const PIC = ['z00_harbor_far_band.jpg', 'z01_corridor_far_band.jpg', 'banner_350_greenhouse.jpg', 'banner_580_forge_cathedral.jpg', 'banner_850_mausoleum.jpg', 'banner_1200_trench.jpg'];
  Z.forEach(([d, n, base, pts, ptn, env], i) => {
    const x = 240 + i * 266, w = 240;
    rect(x, 260, w, 200, ZONE[d]);
    text(x + 20, 278, d, { f: 'M', s: 30, c: C.ivory, w: w - 40, lh: 120 });
    pts.forEach((p, j) => { oval(x + 44 + j * 58, 416, 20, p); });
    cover(PIC[i], x, 460, w, 170);
    text(x, 650, n, { f: 'M', s: 26, w, lh: 130 });
    text(x, 692, ptn, { s: 20, c: C.sub, w, lh: 140 });
    text(x, 740, env, { s: 21, w, lh: 145 });
  });
  intent('플레이어가 지도 없이도 색만 보고 지금 깊이를 알게 한다.', C.ink);
  foot('수심별 내용 · 5');
});

// 6 전환 0m
add('전환 0m', () => transition({ far: 'z00_harbor_far_band.jpg', mid: 'z00_harbor_mid_band.png', step: '① 깨어남', name: '등대 항구', depth: '0m', ac: C.a1 }));

// 7 제0호
add('제0호 순례자', () => {
  gauge('0m', C.a1);
  figure('cut_pilgrim.png', 240, 150, 600, 740, '도판 7 · 제0호 순례자 (7-4 2.0 원안 · 아트 누끼)');
  text(920, 100, '① 깨어남 · 등장', { f: 'M', s: 22, c: C.a1, w: 900, lh: 120 });
  text(920, 140, '제0호 순례자', { f: 'GB', s: 80, w: 900, lh: 120 });
  text(920, 252, '말하지 않는 주인공.\n몸짓과 꼬리의 방울 소리가 말을 대신한다', { f: 'GB', s: 34, c: C.sub, w: 900, lh: 140 });
  dossier(920, 380, 904, [
    ['종족', '골각족. 기억을 잃은 \'제0호 합창 잠수부\''],
    ['과거', '고래의 고통에 귀 기울여 \'제4화음(첫 숨결)\'을 받았다.\n그 대가로 목소리를 잃었다'],
    ['지금', '제4화음을 지닌 유일한 잠수부. 몸짓과 방울 소리로 대답한다'],
    ['만나는 곳', '0m 등대 항구에서 깨어난다'],
    ['남기는 것', '심장 앞의 선택. 진엔딩에서는 방울을 어린 고래에게\n건네고 살아남아 증언한다'],
  ], C.a1, 850);
  intent('탄막 속에서도 바로 찾도록 실루엣을\n하얀 둥근 머리·머플러·무기로 줄였다. 등불은 들지 않는다.\n시야·음파 표시는 가슴의 빛과 눈빛이 맡는다.', C.a1, 920, 904, 880);
  foot('0m · 7');
});

// 8 세레나 · 오르페
add('세레나 오르페', () => {
  gauge('0m', C.a1);
  head('① 깨어남 · 등장', '항구에서 먼저 만나는 두 사람. 둘 다 그날의 빚을 지고 있다', C.a1);
  const P = [
    ['cut_serena.png', '세레나', '바다천사 · 클리오네', [['과거', '300년 전 배신을 기록하고도 침묵했다'], ['지금', '유리 서고에서 코덱스를 해독하고, 제4화음을 알아본다'], ['남기는 것', '진엔딩에서 서고를 나와 광장에 진실 비석을 세운다']]],
    ['cut_orphe.png', '오르페', '투구게족', [['과거', '회랑 원정에서 동료를 잃고 혼자 돌아왔다'], ['지금', '항구에서 순례자를 처음 무장시킨다'], ['남기는 것', '작살 세검. 나중에 카일과 화해한다']]],
  ];
  P.forEach(([f, n, sp, v], i) => {
    const x = 240 + i * 814;
    figure(f, x, 226, 770, 420);
    text(x, 660, n, { f: 'GB', s: 46, w: 300, lh: 120 });
    text(x + 200, 676, sp, { f: 'M', s: 22, c: C.a1, w: 500, lh: 120 });
    miniRows(x, 736, 770, v);
  });
  intent('NPC도 상점 기능만 하지 않게, 사람마다 과거의 죄와 지금의 역할을 짝지었다.', C.a1);
  foot('0m · 8');
});

// 9 100% 수중 규칙
add('수중 규칙', () => {
  gauge('0m', C.a1);
  head('① 깨어남 · 세계 규칙', '공기 한 모금 없는 세계. 말 한 줄까지 물속에 맞췄다', C.a1);
  text(240, 290, '바꾼 것', { s: 20, c: C.sub, w: 400, lh: 130 });
  line(240, 326, 900, 326, C.ink, 1.5);
  [['유리 돔', '온실'], ['비', '고염도 염수 폭포'], ['등불', '발광 플랑크톤'], ['항구', '수면 바로 아래에 잠겨 있다']].forEach(([a, b], i) => {
    const y = 346 + i * 74;
    text(240, y, a, { s: 26, c: C.sub, w: 200, lh: 140 });
    text(440, y, '→', { s: 26, c: C.a1, w: 40, lh: 140 });
    text(500, y, b, { f: 'M', s: 26, w: 400, lh: 140 });
    line(240, y + 58, 900, y + 58, C.faint, 1);
  });
  text(1000, 290, '고친 대사', { s: 20, c: C.sub, w: 400, lh: 130 });
  line(1000, 326, 1824, 326, C.ink, 1.5);
  [['카일', '"일단 앉아서 물이나 한 모금 마셔."', '"일단 앉아. 따뜻한 물살이나 좀 쐬고 가."'],
   ['코넬', '"두루마리 다 젖었잖아"', '"해도에 소금꽃이 다 폈잖아"']].forEach(([who, a, b], i) => {
    const y = 350 + i * 200;
    text(1000, y, who, { f: 'M', s: 24, c: C.a1, w: 120, lh: 140 });
    text(1130, y, '전  ' + a, { s: 24, c: C.sub, w: 694, lh: 140 });
    text(1130, y + 50, '후  ' + b, { f: 'GB', s: 30, w: 694, lh: 140 });
    line(1000, y + 140, 1824, y + 140, C.faint, 1);
  });
  intent('세계 규칙을 대사 한 줄까지 지켜야 낯선 세계를 믿게 된다.', C.a1);
  foot('0m · 9');
});

// 10 4버튼과 공명 조율
add('4버튼', () => {
  gauge('0m', C.a1);
  head('① 깨어남 · 첫 무기를 쥐면', '버튼은 네 개. 음표탄만 받아칠 수 있다', C.a1);
  [['Space / Z', '점프 · 활공'], ['X / J', '무기. 0.65초 모으기'], ['C / K', '공명. 누르고 있으면 회복, 탭하면 주문'], ['Shift / L', '대시']].forEach(([k, v], i) => {
    const y = 296 + i * 96;
    rect(240, y, 170, 60, null, { s: C.ink, sw: 1.5 });
    text(240, y + 14, k, { f: 'M', s: 24, w: 170, al: 'c', lh: 130 });
    text(440, y + 12, v, { s: 26, w: 520, lh: 140 });
  });
  // 패링 판정 띠
  const x0 = 1040, x1 = 1800, y = 420;
  text(x0, 290, '패링 (X로 음표탄만 받아친다)', { f: 'M', s: 26, w: 760, lh: 130 });
  line(x0, y, x1, y, C.ink, 1.5);
  const px = s => x0 + (x1 - x0) * s / 0.6;
  rect(px(0), y - 22, px(0.15) - px(0), 44, C.a1);
  text(px(0), y + 34, '판정 0.15초 · 72px', { f: 'M', s: 22, c: C.a1, w: 300, lh: 130 });
  rect(px(0.15), y - 8, px(0.5) - px(0.15), 16, C.faint);
  text(px(0.17), y + 34, '헛치면 0.35초 동안 못 받아침', { s: 22, c: C.sub, w: 420, lh: 130 });
  [['성공하면', '피해 40 · 여력 +20 · 0.25초 무적'], ['공중 ↓+X', '음표를 밟고 튀어 오른다'], ['무기 5종', '모두 같은 판정']].forEach(([k, v], i) => {
    const yy = 540 + i * 62;
    text(x0, yy, k, { s: 22, c: C.sub, w: 160, lh: 140 });
    text(x0 + 170, yy, v, { s: 25, w: 600, lh: 140 });
  });
  text(240, 712, '오르카노스 2페이즈까지는 패링 없이 대시만으로도 이길 수 있어야 한다.', { s: 24, c: C.sub, w: 1584, lh: 140 });
  intent('받아칠 수 있는 것을 \'둥근 음표탄\' 하나로 좁혀, 무엇을 피하고 무엇을 칠지 헷갈리지 않게 했다.', C.a1);
  foot('0m · 10');
});

// 11 전환 -150m
add('전환 -150m', () => transition({ far: 'z01_corridor_far_band.jpg', mid: 'z01_corridor_mid_band.png', step: '② 첫 보스', name: '균열된 유리 회랑', depth: '-150m', ac: C.a2 }));

// 12 코넬 · 카일
add('코넬 카일', () => {
  gauge('-150m', C.a2);
  head('② 첫 보스 · 등장', '지도 상인과 기술자. 한 사람은 비밀을 숨기고 있다', C.a2);
  const P = [
    ['cut_cornel.png', '코넬', '소라게족', [['과거', '하층 배관 청소부 출신'], ['지금', '지도 상인. 재화로 \'소금 수정\'을 받는다'], ['남기는 것', '지도. 대성당 가는 길 안내도 맡는다']]],
    ['cut_kyle.png', '카일', '골각족 · 주인공의 동족', [['과거', '300년 전 일을 하나도 기억하지 못한다고 말한다'], ['지금', '꼬리에 금 간 방울을 단 기술자'], ['남기는 것', '비밀 하나. -420m에서 밝혀진다']]],
  ];
  P.forEach(([f, n, sp, v], i) => {
    const x = 240 + i * 814;
    figure(f, x, 226, 770, 420);
    text(x, 660, n, { f: 'GB', s: 46, w: 300, lh: 120 });
    text(x + 160, 676, sp, { f: 'M', s: 22, c: C.a2, w: 560, lh: 120 });
    miniRows(x, 736, 770, v);
  });
  intent('카일의 비밀은 여기서 밝히지 않는다. -420m 펠라기아전 한가운데에서 터뜨린다.', C.a2);
  foot('-150m · 12');
});

// 13 보스 공통 규칙
add('보스 공통 규칙', () => {
  gauge('-150m', C.a2);
  head('② 첫 보스 · 약속', '모든 보스는 같은 순서로 예고한다. 바뀌는 것은 빛과 소리뿐이다', C.a2);
  // 시간 띠 (7-3 '보스 공통 예고 타임라인'을 큰 글씨로 다시 그림)
  const y = 330, S = [[240, 420, '자세', '3D5A6C', C.ivory, '몸이 조금씩 떨린다'], [660, 300, '0.3초', 'E8B04A', C.ink, '흰 십자 반짝임 + 소리'], [960, 260, '공격', C.a3, C.ivory, ''], [1220, 604, '빈틈', C.a2, C.ivory, '옥색 물거품이 뜨면 지금 때린다']];
  line(240, 300, 960, 300, C.ink, 2); line(240, 288, 240, 312, C.ink, 2); line(960, 288, 960, 312, C.ink, 2);
  text(240, 252, '예고 전체 0.6초 이상', { f: 'M', s: 26, w: 720, al: 'c', lh: 130 });
  S.forEach(([x, w, k, col, tc, v]) => {
    rect(x, y, w, 84, col, { s: C.ink, sw: 1.5 });
    text(x, y + 22, k, { f: 'M', s: 30, c: tc, w, al: 'c', lh: 130 });
    if (v) text(x, y + 98, v, { s: 24, w: w, al: 'c', lh: 130 });
  });
  // 두 가지 신호
  const sign = (yy, shape, k, v) => {
    rect(240, yy, 120, 120, C.win);
    if (shape === 'star') E.push({ k: 's4', cx: 300, cy: yy + 60, r: 48, f: 'FFFFFF' });
    else { oval(300, yy + 60, 46, null, { s: '90F0D6', sw: 5 }); oval(300, yy + 60, 30, null, { s: '90F0D6', sw: 2.5 }); oval(300, yy + 60, 14, 'FFFFFF'); }
    text(390, yy + 18, k, { f: 'M', s: 28, w: 520, lh: 130 });
    text(390, yy + 62, v, { s: 24, w: 520, lh: 140 });
  };
  sign(500, 'star', '뾰족한 흰 십자 = 피해', '반짝이는 소리는 보스마다 다르다');
  sign(644, 'ring', '둥글게 오므라드는 고리 = 받아쳐', '음표탄만. 고리가 알맹이에 닿는 순간 X');
  // 보스별 값
  const X = [980, 1220, 1400], W = [230, 170, 424];
  ['보스', '예고', '반짝임 모양'].forEach((h, i) => text(X[i], 496, h, { s: 24, c: C.sub, w: W[i], lh: 130 }));
  line(980, 536, 1824, 536, C.ink, 1.5);
  [['노틸라크', '0.8~1.0초', '황동 고리 잠김 + 흰 십자'], ['코랄리아 1차', '0.6~0.7초', '흰 십자만'], ['펠라기아', '0.6초 이상', '진주 테 + 흰 십자']].forEach((r, i) => {
    const yy = 552 + i * 58;
    r.forEach((t, j) => text(X[j], yy, t, { f: j ? 'R' : 'M', s: 25, w: W[j], lh: 140 }));
    line(980, yy + 46, 1824, yy + 46, C.faint, 1);
  });
  text(980, 738, '맞아도 경직 없이 흰 번쩍임만 보인다.', { s: 24, w: 844, lh: 140 });
  text(240, 800, '소리를 꺼도 읽힌다. 화면 흔들림을 0%로 두면 흔들림은 0이다.', { s: 24, w: 1000, lh: 140 });
  text(240, 846, '도판 13 · 보스 공통 예고 타임라인 (7-3 수치를 다시 그림)', { s: 20, c: C.sub, w: 1000, lh: 120 });
  intent('좋은 것은 둥글게, 나쁜 것은 뾰족하게. 어떤 보스도 이 약속을 깨지 않는다.', C.a2);
  foot('-150m · 13');
});

// 14 노틸라크
add('노틸라크', () => {
  gauge('-150m', C.a2);
  text(240, 100, '② 첫 보스 · 등장', { f: 'M', s: 22, c: C.a2, w: 900, lh: 120 });
  text(240, 140, '노틸라크', { f: 'GB', s: 80, w: 900, lh: 120 });
  text(240, 252, '첫 보스는 첫 선생님이자\n첫 희생자다', { f: 'GB', s: 34, c: C.sub, w: 860, lh: 140 });
  dossier(240, 380, 860, [
    ['종족', '앵무조개 거수'],
    ['과거', '그날 이후 산 채로 수문으로 개조되었다'],
    ['지금', '사슬에 묶여 갑옷에 갇힌 짐승. 첫 관문 보스'],
    ['만나는 곳', '-150m 균열된 유리 회랑'],
    ['남기는 것', '조류 대시. 막혀 있던 길이 열린다'],
  ], C.a2, 860);
  figure('cut_nautilarch_f1.png', 1224, 150, 600, 740, '도판 14 · 노틸라크 (보스 시트 첫 프레임)');
  intent('보스를 쓰러뜨릴 적보다\n구해야 할 피해자로 설계했다.', C.a2, 240, 860);
  foot('-150m · 14');
});

// 15 전환 -350m
add('전환 -350m', () => transition({ far: 'banner_350_greenhouse.jpg', step: '③ 라이벌', name: '발광 안개 온실', depth: '-350m', ac: C.a3 }));

// 16 온실 8방
add('온실 연결도', () => {
  gauge('-350m', C.a3);
  head('③ 라이벌 · 설계 예시', '온실 네 방과 협곡 네 방이 보스전 하나로 이어진다', C.a3);
  const NW = 260, NH = 96, cx = c => 240 + c * 331, ry = r => 262 + r * 144;
  const N = { a: [0, 0, '1-3 쉼터', '유리 회랑', 'out'], h: [2, 0, '1-2 봉인문 허브', '유리 회랑', 'out'], b: [0, 1, '4-1 온실 관문', '대시로 연다'], c: [1, 1, '4-2 해초 수관', '비밀 구역'], d: [0, 2, '4-3 온실 쉼터', '벤치 · 막다른 방', 'bench'], e: [1, 2, '4-4 코랄리아 아레나', '산호 쌍단검', 'boss'], f: [2, 2, '5-1 안개 협곡', '지름길 레버'], g: [3, 2, '5-2 펠라기아 연구관', '벤치 · 닻 대검', 'bench'], i: [2, 3, '5-3 봉인 전실', '보스 직전 정비'], j: [3, 3, '5-4 펠라기아 아레나', '해파리 활공', 'boss'], k: [4, 3, '8-1 성당 회랑', '소금비 대성당', 'out'] };
  const V = (p, q, c = C.ink, w = 3, dash) => line(cx(N[p][0]) + NW / 2, ry(N[p][1]) + NH, cx(N[q][0]) + NW / 2, ry(N[q][1]), c, w, dash);
  const Hh = (p, q, c = C.ink, t) => { const y = ry(N[p][1]) + NH / 2; line(cx(N[p][0]) + NW, y, cx(N[q][0]), y, c, 5); if (t) text(cx(N[p][0]) + NW, y - 66, t, { f: 'M', s: 22, c, w: 71, al: 'c', lh: 125 }); };
  V('a', 'b'); V('b', 'd'); V('c', 'e'); V('f', 'i'); V('h', 'f', C.a2, 4, true);
  Hh('b', 'c', C.a1, '조류\n대시'); Hh('e', 'f', C.a3, '격파\n뒤'); Hh('f', 'g'); Hh('i', 'j'); Hh('j', 'k', C.a3, '격파\n뒤');
  Object.values(N).forEach(([c, r, k, v, kind]) => {
    const x = cx(c), y = ry(r), col = kind === 'boss' ? C.a3 : kind === 'bench' ? C.a2 : kind === 'out' ? C.faint : C.ink;
    rect(x, y, NW, NH, kind === 'out' ? C.paper : C.hi, { s: col, sw: kind === 'out' ? 2 : 4 });
    text(x + 14, y + 12, k, { f: 'M', s: 24, c: kind === 'out' ? C.sub : C.ink, w: NW - 24, lh: 130 });
    text(x + 14, y + 50, v, { s: 24, c: C.sub, w: NW - 24, lh: 130 });
  });
  // 읽는 법
  const lx = cx(3) + 24;
  text(lx, 258, '읽는 법', { f: 'M', s: 24, w: 300, lh: 130 });
  [[C.a1, '조류 대시가 있어야 지나간다'], [C.a3, '보스를 이기면 열린다 (붉은 테 = 보스방)'], [C.a2, '레버로 여는 지름길 (옥색 테 = 벤치)']].forEach(([c, t], i) => { line(lx, 320 + i * 44, lx + 50, 320 + i * 44, c, 5, i === 2); text(lx + 70, 302 + i * 44, t, { s: 24, w: 497, lh: 140 }); });
  text(lx, 436, '4번대 = -350m 온실, 5번대 = -420m 협곡', { s: 24, c: C.sub, w: 567, lh: 140 });
  text(240, 812, '산호 쌍단검은 코랄리아를 이겨야 얻는다.\n닻 대검은 5-2 연구관에 숨어 있다.', { s: 24, w: 600, lh: 140 });
  text(1224, 856, '도판 16 · 온실·협곡 8방 연결도 (7-2)', { s: 20, c: C.sub, w: 600, al: 'r', lh: 120 });
  intent('보스전을 길목에 놓아 이야기 순서를 지키고, 지름길 레버로 돌아가는 시간을 줄였다.', C.a3);
  foot('-350m · 16');
});

add('온실 배치', () => {
  gauge('-350m', C.a3);
  head('③ 라이벌 · 설계 예시', '한 구역을 두 층으로 나눠, 같은 물건을 다시 쓰지 않았다', C.a3);
  // 방 여덟 개: [이름, 폭, 발판[x,y,w], 출구[x,y,w,h], 바닥[x,w], 보스[x,y], 제단[x,y]] (7-2 배치 도식을 잰 값)
  const ROOM = [
    ['4-1 온실 관문', 580, [[136, 60, 66], [100, 100, 66], [173, 144, 65], [100, 188, 66], [342, 188, 73]], [[140, 31, 58, 15], [564, 155, 16, 80], [244, 236, 43, 21]], [[0, 244], [288, 292]]],
    ['4-2 해초 수관', 580, [[398, 140, 74], [269, 164, 74], [132, 192, 74]], [[0, 155, 15, 80], [430, 236, 43, 21]], [[0, 429], [473, 107]]],
    ['4-3 온실 쉼터', 516, [[225, 60, 66], [189, 100, 65], [261, 144, 66], [189, 188, 65], [314, 190, 65]], [[229, 31, 57, 15]], [[0, 516]]],
    ['4-4 코랄리아 아레나', 516, [[225, 60, 66], [189, 100, 65], [261, 144, 66], [104, 188, 66], [189, 188, 65], [338, 188, 65]], [[229, 31, 57, 15], [500, 155, 16, 80]], [[0, 516]], [366, 200], [435, 219]],
    ['5-1 안개 협곡', 580, [[177, 60, 65], [140, 100, 66], [209, 144, 65], [271, 164, 70], [80, 188, 66], [384, 188, 70], [151, 192, 69]], [[181, 31, 57, 15], [0, 155, 15, 80], [564, 155, 16, 80], [349, 236, 43, 21]], [[0, 349], [393, 187]]],
    ['5-2 펠라기아 연구관', 516, [[233, 188, 66]], [[0, 155, 15, 80]], [[0, 516]], null, [346, 219]],
    ['5-3 봉인 전실', 516, [[153, 60, 65], [116, 100, 66], [189, 144, 65], [116, 188, 66], [201, 190, 65]], [[157, 31, 57, 15], [309, 236, 43, 21]], [[0, 308], [352, 164]]],
    ['5-4 펠라기아 아레나', 516, [[225, 60, 66], [189, 100, 65], [261, 144, 66], [88, 188, 66], [189, 188, 65], [354, 188, 65]], [[229, 31, 57, 15], [500, 155, 16, 80]], [[0, 516]], [334, 152]],
  ];
  const k = 372 / 580;
  ROOM.forEach(([n, rw, plat, door, fl, boss, altar], i) => {
    const x = 240 + (i % 4) * 404, y = 296 + Math.floor(i / 4) * 246, R2 = v => Math.round(v * k * 10) / 10;
    text(x, y - 38, n, { f: 'M', s: 24, w: 372, lh: 130 });
    rect(x, y, R2(rw), R2(292), C.hi, { s: C.ink, sw: 1.5 });
    fl.forEach(([a, w]) => rect(x + R2(a), y + R2(235), R2(w), R2(57), 'A9A493'));
    plat.forEach(([a, b, w]) => rect(x + R2(a), y + R2(b), R2(w), 7, C.a2));
    door.forEach(([a, b, w, h]) => rect(x + R2(a), y + R2(b), Math.max(10, R2(w)), Math.max(10, R2(h)), C.a1));
    if (boss) rect(x + R2(boss[0]), y + R2(boss[1]), 22, 22, C.a3);
    if (altar) oval(x + R2(altar[0]), y + R2(altar[1]), 9, C.ink);
  });
  // 읽는 법
  let lx = 240;
  [['발판', C.a2, 'r'], ['출구', C.a1, 'r'], ['보스 자리', C.a3, 'r'], ['숨은 무기·보상 제단', C.ink, 'o']].forEach(([t, c, sh]) => { if (sh === 'r') rect(lx, 755, 26, 14, c); else oval(lx + 13, 762, 9, c); text(lx + 38, 745, t, { s: 24, w: 260, lh: 140 }); lx += 90 + t.length * 24; });
  text(1224, 752, '도판 17 · 8방 배치 도식 (7-2)', { s: 20, c: C.sub, w: 600, al: 'r', lh: 120 });
  text(240, 800, '-350m 발광 안개 온실 4방 + -420m 안개 해파리 협곡 4방.\n구역 고유 소품은 9종이다 (온실 4 + 협곡 5). 두 층이 같은 소품을 나눠 쓰지 않는다.', { s: 24, w: 1584, lh: 145 });
  intent('색만 바꾼 재사용을 금지했다. 구역마다 고유한 물건과 환경 압박을 둔다.', C.a3);
  foot('-350m · 17');
});

// 17 코랄리아
add('코랄리아', () => {
  gauge('-350m', C.a3);
  figure('cut_coralia.png', 240, 150, 600, 740, '도판 17 · 코랄리아 (7-4 2.0 원안 · 아트 누끼)');
  text(920, 100, '③ 라이벌 · 등장', { f: 'M', s: 22, c: C.a3, w: 900, lh: 120 });
  text(920, 140, '코랄리아', { f: 'GB', s: 80, w: 900, lh: 120 });
  text(920, 252, '끝까지 맞서는 라이벌.\n목적은 고래를 편히 죽게 하는 것', { f: 'GB', s: 34, c: C.sub, w: 900, lh: 140 });
  const y = dossier(920, 380, 904, [
    ['종족', '적산호·진주 폴립'],
    ['과거', '고래가 고통 속에서 떼어 낸 면역체로 생겨났다'],
    ['지금', '침식이 번지는 시한부. 순례자를 고래를 다시 묶으러 온\n평의회 잠수부로 오해한다'],
    ['만나는 곳', '-350m 온실에서 1차, -1,200m 심장문에서 최종 결전'],
    ['남기는 것', '1차 뒤 산호 쌍단검,\n최종전 뒤 자기 뿔을 꺾어 만든 공명 음차'],
  ], C.a3);
  rect(920, y + 6, 4, 44, C.a3);
  text(944, y + 8, '"고래를 다시 묶을 손이라면, 여기서 꺾어 두겠습니다."', { f: 'GB', s: 28, c: C.ink, w: 880, lh: 140 });
  intent('라이벌을 아군으로 돌리지 않았다.\n목적이 정반대인 채로 끝까지 맞서고, 마지막에 열쇠를 건넨다.', C.a3, 920, 904);
  foot('-350m · 17');
});

// 18 무기 5종
add('무기 5종', () => {
  gauge('-350m', C.a3);
  head('③ 라이벌 · 손에 쥐는 것', '가벼운 무기의 모으기는 자리 잡기, 무거운 무기의 모으기는 한 방', C.a3);
  const X = [240, 560, 680, 1080], W = [300, 110, 380, 744];
  ['무기', '구분', '어디서 얻나', '모으기 (X를 0.65초)'].forEach((h, i) => text(X[i], 262, h, { s: 20, c: C.sub, w: W[i], lh: 130 }));
  line(240, 296, 1824, 296, C.ink, 1.5);
  const R = [
    ['작살 세검', '핵심', '오르페가 줌 (0m)', '조류 끌기', '작살이 260px 날아가 꽂히면 끌려가 찌른다'],
    ['산호 쌍단검', '핵심', '코랄리아 1차전 보상', '가시꽃', 'X자로 적을 뚫고 지나가면 0.4초 뒤 산호꽃'],
    ['수압 도끼', '핵심', '브론이 줌 (-580m)', '열수 균열', '바닥 200px, 맞은 적은 4초 동안 받는 피해 +15%'],
    ['선박 닻 대검', '히든', 'z05_02 숨은 제단', '닻 소용돌이', '반경 120px 두 바퀴, 보통 탄을 지운다'],
    ['심해종 망치', '히든', '네레아 보상', '메아리 종', '0.5초 뒤 반경 140px 메아리'],
  ];
  R.forEach((r, i) => {
    const y = 316 + i * 96;
    text(X[0], y, r[0], { f: 'GB', s: 32, w: W[0], lh: 130 });
    text(X[1], y + 6, r[1], { s: 23, c: r[1] === '히든' ? C.a3 : C.sub, w: W[1], lh: 130, f: r[1] === '히든' ? 'M' : 'R' });
    text(X[2], y + 6, r[2], { s: 23, w: W[2], lh: 130 });
    text(X[3], y, r[3], { f: 'M', s: 24, w: W[3], lh: 130 });
    text(X[3], y + 36, r[4], { s: 22, c: C.sub, w: W[3], lh: 130 });
    line(240, y + 80, 1824, y + 80, C.faint, 1);
  });
  text(240, 806, '무기는 벤치에서만 바꾼다.', { f: 'M', s: 24, w: 1000, lh: 140 });
  intent('무기마다 모으기 동작의 역할을 다르게 줘서 같은 보스도 다르게 풀게 했다.', C.a3);
  foot('-350m · 18');
});

// 보스 큰 그림 장: 정사각 그림 + 도감
function bossPage(o) {
  gauge(o.depth, o.ac);
  const imgLeft = o.side === 'l';
  const ix = imgLeft ? 240 : 1084, tx = imgLeft ? 1040 : 240;
  framed(o.file, ix, 150, 740);
  text(ix, 904, o.cap, { s: 20, c: C.sub, w: 740, lh: 120 });
  text(tx, 100, o.label, { f: 'M', s: 22, c: o.ac, w: 780, lh: 120 });
  text(tx, 140, o.name, { f: 'GB', s: 80, w: 780, lh: 120 });
  text(tx, 252, o.sub, { f: 'GB', s: 34, c: C.sub, w: 784, lh: 140 });
  const ql = o.quote ? o.quote.split('\n').length : 0;
  const y = dossier(tx, 380, 784, o.rows, o.ac, ql ? 850 - ql * 40 : 864);
  if (o.quote) { rect(tx, y + 8, 4, ql * 39, o.ac); text(tx + 24, y + 8, o.quote, { f: 'GB', s: 27, w: 760, lh: 145 }); }
  // 설계 의도는 글 쪽 칸 아래에 둔다
  line(tx, 900, tx + 784, 900, C.faint, 1.5);
  text(tx, 924, '설계 의도', { f: 'M', s: 24, c: o.ac, w: 180, lh: 150 });
  text(tx + 160, 924, o.intent, { s: 23, w: 624, lh: 150 });
  foot(o.foot);
}

// 전환 -420m
add('전환 -420m', () => transition({ far: 'banner_420_canyon.jpg', step: '④ 첫 봉인', name: '안개 해파리 협곡', depth: '-420m', ac: C.a3 }));

// 19 펠라기아
add('펠라기아', () => bossPage({
  depth: '-420m', ac: C.a3, side: 'r', file: 'boss_pelagia.jpg', cap: '도판 19 · 보스 ③ 펠라기아 (7-7 교체본)',
  label: '④ 첫 봉인 · 등장', name: '펠라기아', sub: '봉인 1 · 자장가를 지키는\n다정한 적',
  rows: [['종족', '홍해파리족'], ['과거', '배신을 알면서 봉인(자장가)을\n받아들였다'], ['지금', '봉인 1을 지킨다. 아주 느린 음표로\n\'기다리기\'를 가르친다'], ['만나는 곳', '-420m 안개 해파리 협곡'], ['남기는 것', '해파리 활공. 카일을 용서하고 떠난다']],
  intent: '재우려 드는 적이라, 싸움의 리듬도\n서두르지 않고 기다리는 쪽에 맞췄다.', foot: '-420m · 19',
}));

// 20 카일의 고백
add('카일의 고백', () => {
  gauge('-420m', C.a3);
  head('④ 첫 봉인 · 반전', '보스전 한가운데에서 카일이 밸브를 거꾸로 돌린다', C.a3);
  text(240, 300, '300년 전, 어린 동족을 살리려고\n스승 펠라기아의 봉인 밸브를\n잠근 사람이 카일이다.\n\n기억상실은 연기였다.\n펠라기아전 2페이즈에 난입한다.', { s: 26, w: 560, lh: 160 });
  text(240, 760, '그 뒤 항구로 돌아가 발전기를 고친다.\n오르페와 화해한다.', { s: 23, c: C.sub, w: 600, lh: 150 });
  const Q = [['카일', '"나, 기억 잃은 적 없어!"'], ['카일', '"스승님 봉인 밸브, 내가 잠갔어."'], ['카일', '"이번엔 거꾸로 돌릴게요, 스승님."'], ['펠라기아', '"무서웠지, 카일. …이제 너도 살아라."']];
  rect(900, 290, 1.5, 560, C.ink);
  Q.forEach(([w, q], i) => {
    const y = 300 + i * 136, last = i === Q.length - 1;
    text(940, y, w, { f: 'M', s: 22, c: last ? C.a3 : C.sub, w: 300, lh: 130 });
    text(940, y + 36, q, { f: 'GB', s: last ? 42 : 38, w: 884, lh: 130, c: last ? C.a3 : C.ink });
  });
  intent('보스전 한가운데에 고백을 넣어, 싸움이 곧 이야기가 되게 했다.', C.a3);
  foot('-420m · 20');
});

// 새 21 왜: 고백을 보스전 한가운데에
add('왜 카일', () => why({
  depth: '-420m', ac: C.a3, label: '④ 첫 봉인',
  q: '왜 고백을\n보스전 한가운데에\n넣었나',
  a: '싸움이 멈추는 3초를\n이야기에 내주었다',
  reasons: [
    ['-150m부터 깔아 둔 거짓말', '카일은 처음 만날 때부터 300년 전 일을\n기억하지 못한다고 말한다. ' + pg('코넬 카일') + '장에서는 비밀을 밝히지 않는다.'],
    ['2페이즈로 바뀌는 약 3초', '탄환이 모두 물거품으로 사라지고 서로 다치지 않는\n약 3초 동안, 카일이 밸브를 거꾸로 돌린다.'],
    ['고백 뒤에도 사람이 바뀐다', '펠라기아의 용서를 받은 카일은 항구로 돌아가\n발전기를 고치고, 오르페와 화해한다.'],
  ],
  src: 'PELAGOS 2.0 스토리 인계서 §2 인물 · §3 이야기 순서 · 스킬·전투 설계 인계서 1차 (페이즈 전환)',
  foot: '-420m · 0',
}));

// 21 공명 주문 3종
add('공명 주문', () => {
  gauge('-420m', C.a3);
  head('④ 첫 봉인 · 되찾은 노래', '봉인을 하나 풀 때마다 주문이 그 노래를 닮아 간다', C.a3);
  const R = [
    ['자장가', '봉인 1 · 펠라기아', '조류 파동', 'C', '일반 적을 졸게 한다. 졸음 방울은 펠라기아의 것과 같은 그림', '진주', 'D9E4E1'],
    ['찬가', '봉인 2 · 아우렐', '고래 간헐천', '↑ + C', '파이프오르간처럼 세 줄기로 솟는다', '황동', 'B8892E'],
    ['만가', '봉인 3 · 네레아', '심연 강타', '공중 ↓ + C', '반경이 커지고 적을 끌어당긴다', '보라', '6E5BB0'],
  ];
  line(240, 296, 1824, 296, C.ink, 1.5);
  R.forEach(([song, who, spell, key, eff, cn, col], i) => {
    const y = 320 + i * 180;
    rect(240, y + 6, 56, 56, col, { s: C.ink, sw: 1 });
    text(240, y + 74, cn, { s: 19, c: C.sub, w: 80, lh: 120 });
    text(340, y, song, { f: 'GB', s: 48, w: 260, lh: 120 });
    text(340, y + 70, who, { s: 21, c: C.sub, w: 300, lh: 130 });
    text(680, y + 4, spell, { f: 'M', s: 28, w: 300, lh: 130 });
    text(680, y + 50, key, { s: 23, c: C.a3, w: 300, lh: 130 });
    text(1000, y + 8, eff, { s: 25, w: 824, lh: 150 });
    line(240, y + 150, 1824, y + 150, C.faint, 1);
  });
  intent('이야기(노래를 되찾는 것)와 성장(주문이 자람)을 한 줄로 묶었다. 노래를 물려받았다는 것이 말없이 보인다.', C.a3);
  foot('-420m · 21');
});

// 22 보스마다 수업 하나
add('보스 수업', () => {
  gauge('-420m', C.a3);
  head('④ 첫 봉인 · 지금까지의 세 보스', '보스 하나가 기술 하나를 가르친다', C.a3);
  const B = [['첫 수업', '노틸라크', '-150m', '사슬에 묶여 갑옷에 갇힌 짐승.\n첫 선생님.', 520, '1~3'], ['한 번 치기', '코랄리아 1차', '-350m', '패링을 처음 쓰게 한다.', 640, '3~5'], ['기다리기', '펠라기아', '-420m', '아주 느린 음표로\n기다리는 법을 가르친다.', 720, '3~5']];
  B.forEach(([lesson, n, d, v, hp, die], i) => {
    const x = 240 + i * 540;
    if (i) line(x - 30, 290, x - 30, 840, C.faint, 1);
    text(x, 292, d + ' · ' + n, { f: 'M', s: 24, c: C.sub, w: 480, lh: 130 });
    text(x, 340, lesson, { f: 'GB', s: 66, w: 480, lh: 120 });
    text(x, 450, v, { s: 25, w: 480, lh: 150 });
    // 체력 막대 (720 = 전체 폭)
    text(x, 620, '체력 ' + hp, { s: 22, c: C.sub, w: 300, lh: 130 });
    rect(x, 656, 460, 2, C.faint);
    rect(x, 650, Math.round(460 * hp / 720), 14, C.a3);
    text(x, 700, '처음 만난 사람의 쓰러짐 목표 ' + die + '번', { s: 22, c: C.sub, w: 480, lh: 130 });
  });
  intent('새 기술은 보스 하나에서 하나씩만 가르친다. 체력은 조금씩만 올린다.', C.a3);
  foot('-420m · 22');
});

// 23 전환 -580m
add('전환 -580m', () => transition({ far: 'banner_580_forge_cathedral.jpg', step: '⑤⑥ 사슬을 만든 자와 묶은 자', name: '열수 단조소 · 소금비 대성당', depth: '-580m', ac: C.a4 }));

// 24 브론
add('브론', () => {
  gauge('-580m', C.a4);
  figure('cut_bron.png', 240, 150, 600, 740, '도판 24 · 브론 (7-4 2.0 원안을 아트가 다시 그림)');
  text(920, 100, '⑤ 열수 단조소 · 등장', { f: 'M', s: 22, c: C.a4, w: 900, lh: 120 });
  text(920, 140, '브론', { f: 'GB', s: 80, w: 900, lh: 120 });
  text(920, 252, '사슬을 만든 대장장이가\n이번엔 사슬을 끊을 도끼를 건넨다', { f: 'GB', s: 34, c: C.sub, w: 900, lh: 140 });
  dossier(920, 380, 904, [
    ['종족', '비늘발고둥'],
    ['과거', '강요받아 고래를 묶는 사슬을 만들었다'],
    ['지금', '단조소에서 무기를 강화해 준다'],
    ['만나는 곳', '-580m 열수 단조소'],
    ['남기는 것', '수압 도끼. 단조소에서 도끼를 받은 뒤\n대성당의 아우렐과 싸운다'],
  ], C.a4, 860);
  intent('사슬을 만든 손에게 사슬을 끊을 도구를 맡겼다.\n한 사람 안에 죄와 속죄를 함께 둔다.', C.a4, 920, 904);
  foot('-580m · 24');
});

// 25 아우렐
add('아우렐', () => bossPage({
  depth: '-580m', ac: C.a4, side: 'r', file: 'boss_aurel.jpg', cap: '도판 25 · 보스 ④ 아우렐 (7-7 교체본, 덱용 톤 조정)',
  label: '⑥ 소금비 대성당 · 등장', name: '아우렐', sub: '봉인 2 · 찬가.\n결박을 주도하고 홀로 죄를 짊어졌다',
  rows: [['종족', '유리해면족'], ['과거', '평의회 의장. 고래를 사슬로 묶고\n노래를 셋으로 찢었다'], ['지금', '봉인 2를 지키며 홀로 죄를 짊어진다'], ['만나는 곳', '-580m 소금비 대성당'], ['남기는 것', '부력 도약']],
  quote: '"4만의 내일은 누가 책임지나."',
  intent: '가장 큰 죄를 지은 사람에게 가장 무거운\n질문을 맡겼다. 진엔딩이 이 질문에 답한다.', foot: '-580m · 25',
}));

// 새 27 왜: 악당을 두지 않았다
add('왜 악당 없음', () => why({
  depth: '-580m', ac: C.a4, label: '⑥ 소금비 대성당',
  q: '왜 악당을\n두지 않았나',
  a: '그날 누구라도 같은 선택을\n했을 수 있게 만들었다',
  reasons: [
    ['72시간, 4만 명', '고래가 식어 72시간 안에 4만 명이 얼어 죽을 상황이었다.\n아우렐은 그들을 살리려고 결박을 골랐다.'],
    ['찬성 · 주도 · 반대', '봉인을 지키는 세 사람은 그날 입장이 갈렸다.\n반대한 네레아조차 스스로 영묘를 잠갔다.'],
    ['질문은 엔딩까지 간다', '"4만의 내일은 누가 책임지나." 엔딩 셋이 각자 이 질문에\n답한다. 진엔딩의 답은 어린 고래와 주민이 온기를 함께\n나누는 것이다.'],
  ],
  src: 'PELAGOS 2.0 스토리 인계서 §1 비극의 원인 · §2 인물 · §6-2 4만 명의 내일',
  foot: '-580m · 0',
}));

// 26 제17호 (원화 전까지 상징 문양)
add('제17호', () => bossPage({
  // 원화가 오면 그림/emblem_17.png만 바꾼다 (정사각, 900px 이상)
  depth: '-580m', ac: C.a4, side: 'r', file: 'emblem_17.png', cap: '도판 26 · 제17호 상징 문양 (원화 제작 전)',
  label: '⑥ 소금비 대성당 · 히든', name: '제17호', sub: '제4화음을 받지 못한 옛 전우.\n남은 것은 인식표 하나',
  rows: [['종족', '골각족'], ['과거', '제0호와 같은 잠수부대.\n제4화음을 받지 못했다'], ['지금', '깨어났지만 침식되었다.\n약점은 \'심연 강타\' 주문'], ['만나는 곳', '-580m 대성당 배수관 (히든)'], ['남기는 것', '인식표']],
  intent: '주인공이 될 수도 있었던 사람을 히든 보스로\n두었다. 찾아낸 사람만 그 무게를 안다.', foot: '-580m · 26',
}));

// 27 전환 -850m
add('전환 -850m', () => transition({ far: 'banner_850_mausoleum.jpg', step: '⑦ 반대한 사람', name: '고래 낙하 영묘', depth: '-850m', ac: C.a5 }));

// 28 네레아
add('네레아', () => bossPage({
  depth: '-850m', ac: C.a5, side: 'l', file: 'boss_nerea.jpg', cap: '도판 28 · 보스 ⑤ 네레아 (7-7 교체본)',
  label: '⑦ 고래 낙하 영묘 · 등장', name: '네레아', sub: '봉인 3 · 만가.\n유일하게 결박에 반대했다',
  rows: [['종족', '골각족 장례사제'], ['과거', '결박에 반대했고, 만가가 퍼지지 않도록\n스스로 영묘를 잠갔다'], ['지금', '봉인 3을 지키는 묘지의 등대지기'], ['만나는 곳', '-850m 고래 낙하 영묘'], ['남기는 것', '고래 음파, 심해종 망치']],
  quote: '"죽음을 막으면 탄생도 막힌다.\n우리는 그날 둘을 함께 묶었다."',
  intent: '반대한 사람조차 문을 잠그는 쪽을 골랐다.\n그날의 선택에서 깨끗한 사람은 없다.', foot: '-850m · 28',
}));

// 29 세 봉인 나란히
add('세 봉인', () => {
  gauge('-850m', C.a5);
  head('⑦ 고래 낙하 영묘 · 세 봉인을 나란히', '세 노래를 지키는 세 사람. 모두 그날을 다르게 기억한다', C.a5);
  const S3 = [['boss_pelagia.jpg', '찬성', '펠라기아 · 자장가', '배신을 알면서\n봉인을 받아들였다'], ['boss_aurel.jpg', '주도', '아우렐 · 찬가', '결박을 주도하고\n홀로 죄를 짊어졌다'], ['boss_nerea.jpg', '반대', '네레아 · 만가', '결박에 반대하고\n스스로 영묘를 잠갔다']];
  S3.forEach(([f, k, n, v], i) => {
    const x = 240 + i * 552;
    text(x, 250, k, { f: 'GB', s: 50, c: i === 2 ? C.a5 : C.ink, w: 300, lh: 120 });
    framed(f, x, 326, 420);
    text(x, 762, n, { f: 'M', s: 26, w: 480, lh: 130 });
    text(x, 804, v, { s: 24, c: C.sub, w: 480, lh: 145 });
  });
  intent('셋을 찬성·주도·반대로 나눠, 같은 사건을 세 입장에서 보게 했다.', C.a5);
  foot('-850m · 29');
});

// 30 전환 -1,200m
add('전환 -1200m', () => transition({ far: 'banner_1200_trench.jpg', step: '⑧⑨⑩ 심장', name: '침묵의 잠수 해구', depth: '-1,200m', ac: C.ink }));

// 31 침묵의 합창 (원화 전까지 상징 문양)
add('침묵의 합창', () => {
  gauge('-1,200m', C.ink);
  head('⑧ 거짓 벽 너머 · 등장', '거짓 벽 너머에 잠수부대의 무덤이 있다. 찾은 사람만 진실을 안다', C.ink);
  framed('emblem_chorus.png', 240, 272, 570); // 원화가 오면 그림/emblem_chorus.png만 바꾼다
  text(240, 856, '도판 31 · 침묵의 합창 상징 문양 (원화 제작 전)', { s: 20, c: C.sub, w: 600, lh: 120 });
  text(880, 268, '침묵의 합창', { f: 'GB', s: 60, w: 600, lh: 120 });
  text(880, 346, '전멸한 잠수부대 동료들의 원념', { f: 'GB', s: 30, c: C.sub, w: 900, lh: 130 });
  dossier(880, 404, 944, [['종족', '잠수부들의 원념'],
    ['과거', '300년 전 해구에서 전멸한 잠수부대. 제0호, 제17호와 같은 부대'],
    ['지금', '해구 거짓 벽 너머 무덤에 잠들어 있다. 찾는 것은 선택이다'],
    ['만나는 곳', '오르카노스전 3페이즈 (엔딩 C를 고른 경우)'],
    ['남기는 것', '진실 각성. 코랄리아가 공명 음차를 건네고,\n세 번째 엔딩이 열린다']], C.ink, 862);
  intent('진실 각성은 선택이다. 찾은 사람만 세 번째 길을 본다.', C.ink);
  foot('-1,200m · 31');
});

// 32 오르카노스
add('오르카노스', () => bossPage({
  depth: '-1,200m', ac: C.ink, side: 'r', file: 'boss_orcanos.jpg', cap: '도판 32 · 보스 ⑥ 오르카노스 (7-7 교체본)',
  label: '⑨⑩ 심장문과 심장 성소 · 등장', name: '오르카노스', sub: '최종 보스.\n이 도시를 300년 데워 온 고래',
  rows: [['종족', '늙은 발광 고래'], ['과거', '노래가 자장가·찬가·만가로 찢겨 봉인됐다.\n제0호에게 제4화음(첫 숨결)을 주었다'], ['지금', '사슬에 묶인 채 식어 가며 300년째 앓는다'], ['만나는 곳', '-1,200m 심장 성소. 바로 앞 심장문에서\n코랄리아와 최종 결전'], ['남기는 것', '심장 앞의 선택. 엔딩 A·B·C로 갈린다']],
  intent: '최종 보스는 300년을 앓은 피해자다.\n마지막 싸움의 목표도 그를 달래는 데 있다.', foot: '-1,200m · 32',
}));

// 33 최종전 구조
add('최종전 구조', () => {
  gauge('-1,200m', C.ink);
  head('⑩ 심장 성소 · 최종전', '마지막 싸움에서는 부수지 않고 달랜다', C.ink);
  const box = (x, y, w, t, o = {}) => { rect(x, y, w, 96, o.fill || null, { s: o.stroke || C.ink, sw: 1.5 }); text(x, y + 28, t, { f: 'M', s: 25, w, al: 'c', lh: 130, c: o.c || C.ink }); };
  box(240, 420, 260, '1페이즈');
  line(500, 468, 560, 468);
  box(560, 420, 260, '2페이즈');
  line(820, 468, 880, 468);
  box(880, 420, 300, '심장 앞의 선택', { fill: C.win, stroke: C.win, c: C.ivory });
  // 갈림
  line(1180, 468, 1240, 468);
  line(1240, 330, 1240, 610);
  [[330, 'A 영원한 온실 → 바로 엔딩'], [468, 'B 정직한 겨울 → 바로 엔딩']].forEach(([y, t]) => { line(1240, y, 1290, y); text(1306, y - 18, t, { s: 25, w: 520, lh: 140 }); });
  line(1240, 610, 1290, 610, C.a5, 3);
  rect(1290, 562, 534, 96, 'E7E2D6');
  rect(1290, 562, 8, 96, C.a5);
  text(1320, 576, 'C 새벽의 첫 숨결 → 3페이즈 \'침묵의 합창\'\n공명 음차로 패링해 원념을 달랜다', { s: 23, w: 500, lh: 145 });
  text(240, 700, '3페이즈에서는 주문 피해가 0이다 (회복은 된다).\n2페이즈까지는 패링 없이 대시만으로도 이길 수 있어야 한다.', { s: 25, w: 1000, lh: 155 });
  intent('마지막 페이즈에서 공격 수단을 빼앗아, 그동안 배운 패링만으로 끝내게 했다.', C.ink);
  foot('-1,200m · 33');
});

// 34 엔딩 3갈래
add('엔딩 3갈래', () => {
  gauge('-1,200m', C.ink);
  head('⑩ 심장 성소 · 엔딩', '심장 앞에서 고른다. 세 번째 길만 싸움이 하나 더 남는다', C.ink);
  text(240, 520, '심장 앞의\n선택', { f: 'GB', s: 48, w: 300, lh: 130 });
  line(470, 580, 560, 580);
  line(560, 360, 560, 790);
  const E3 = [
    [360, 'A', '영원한 온실', '조건 없음', '제0호의 제4화음을 새 사슬이자 동력으로 바친다.\n4만 명은 살지만 고래의 고통은 영원하다.', false],
    [580, 'B', '정직한 겨울', '조건 없음', '고래의 숨을 끊는다. 온실은 꺼지고,\n사체가 100년간 바다를 되살린다.', false],
    [790, 'C', '새벽의 첫 숨결', '진실 각성 + 공명 음차', '동료의 원념을 달랜다. 늙은 고래가 눈을 감으며\n어린 고래에게 노래를 물려준다.', true],
  ];
  E3.forEach(([y, k, n, cond, v, hi]) => {
    line(560, y, 620, y, hi ? C.a5 : C.ink, hi ? 3 : 1.5);
    if (hi) { rect(620, y - 86, 1204, 172, 'E7E2D6'); rect(620, y - 86, 8, 172, C.a5); }
    text(660, y - 66, k, { f: 'GB', s: 60, c: hi ? C.a5 : C.ink, w: 80, lh: 110 });
    text(760, y - 64, n, { f: 'GB', s: 38, w: 420, lh: 120 });
    text(760, y - 6, cond, { s: 21, c: hi ? C.a5 : C.sub, w: 420, lh: 130, f: hi ? 'M' : 'R' });
    text(1200, y - 50, v, { s: 24, w: 610, lh: 150 });
  });
  intent('A와 B에도 각자 \'옳은 대가\'가 있다. 정답 대신 무엇을 잃을지를 고르게 했다.', C.ink);
  foot('-1,200m · 34');
});

// 35 진엔딩 연출
add('진엔딩', () => {
  gauge('-1,200m', C.a5);
  head('⑩ 엔딩 C · 연출', '방울은 빼앗기지 않는다. 제0호가 스스로 건넨다', C.a5);
  const S = ['방울이 마지막으로 한 번 울린다', '제0호가 꼬리의 끈을 풀어 방울을 어린 고래에게\n건네고, 살아남아 증언한다', '어린 고래는 사슬 없이 스스로 온기를 나눈다', '전보다 약한 온기라, 주민들도 열수 배관과\n발광 배양으로 함께 버틴다', '세레나가 광장에 진실 비석을 세운다'];
  line(260, 300, 260, 830, C.ink, 1.5);
  let y = 290;
  S.forEach((t, i) => {
    rect(252, y + 10, 18, 18, i === 1 ? C.a5 : C.paper, { s: i === 1 ? C.a5 : C.ink, sw: 1.5 });
    y = text(300, y, t, { s: 26, w: 760, lh: 150, f: i === 1 ? 'M' : 'R' }) + 44;
  });
  rect(1160, 300, 664, 520, C.win);
  text(1200, 336, '-850m 영묘 비석에 미리 새겨 둔 복선', { f: 'M', s: 25, c: 'F2BD54', w: 600, lh: 140 });
  text(1200, 430, '"거인의 노래 아래,\n아직 이름 없는\n작은 박동이 하나 더\n있었다."', { f: 'GB', s: 46, c: C.ivory, w: 600, lh: 145 });
  intent('진엔딩도 공짜 행복이 아니다. 아우렐이 던진 질문("4만의 내일은 누가")에 답하는 결말로 닫았다.', C.a5);
  foot('-1,200m · 35');
});

// 새 38 왜: 엔딩 둘이 대가를 치른다
add('왜 엔딩', () => why({
  depth: '-1,200m', ac: C.a5, label: '⑩ 엔딩',
  q: '왜 엔딩 둘이\n대가를 치르게\n했나',
  a: '플레이어를 300년 전\n아우렐의 자리에 세웠다',
  reasons: [
    ['A와 B는 조건 없이 고른다', 'A는 4만 명을 살리고 고래의 고통을 남긴다.\nB는 고래를 쉬게 하고 온실을 끈다.\n어느 쪽이든 무엇을 잃을지를 고른다.'],
    ['C는 찾은 사람에게만 열린다', '해구 거짓 벽 너머의 무덤을 찾아 진실을 각성하고,\n코랄리아에게 공명 음차를 받아야 한다.'],
    ['침묵하던 사람들이 말하며 끝난다', '처음 설정에서 주인공은 마지막에 소멸했다. 2.0에서는\n살아남아 증언하고, 세레나는 서고를 나와 광장에\n진실 비석을 세운다.'],
  ],
  src: 'PELAGOS 2.0 스토리 인계서 §1 바뀐 점 (진엔딩) · §3 엔딩 표 · §6-2 세레나의 외출',
  foot: '-1,200m · 0',
}));

// 새 39 원인과 결과
add('부 정리', () => section(3, [['원인과 결과', '원인과 결과'], ['인물 관계도', '인물 관계도'], ['열세 명의 종족', '13인'], ['기대 효과', '기대 효과']], 'banner_850_mausoleum.jpg'));
add('원인과 결과', () => {
  gauge(null, C.a4);
  head('이야기 정리 · 원인과 결과', '300년 전의 일곱 가지 일이 지금의 만남이 된다', C.a4);
  const X = [240, 870, 1270, 1684], W = [580, 340, 400, 140];
  ['그날과 그 뒤', '지금 남은 것', '플레이어가 하는 일', '장'].forEach((h, i) => text(X[i], 262, h, { s: 20, c: C.sub, w: W[i], lh: 130, al: i === 3 ? 'r' : 'l' }));
  line(240, 296, 1824, 296, C.ink, 1.5);
  const R = [
    ['아우렐이 고래를 사슬로 묶었다', '300년째 앓는 오르카노스', '심장 앞에서 엔딩을 고른다', span('오르카노스', '왜 엔딩')],
    ['노래를 자장가·찬가·만가로 찢었다', '봉인을 지키는 세 보스', '봉인을 풀고 이동 능력을 얻는다', [pg('펠라기아'), pg('아우렐'), pg('네레아')].join('·')],
    ['카일이 스승의 봉인 밸브를 잠갔다', '기억을 잃은 척하는 카일', '펠라기아전에서 고백을 듣는다', span('카일의 고백', '왜 카일')],
    ['노틸라크가 산 채로 수문이 되었다', '회랑을 막은 첫 보스', '조류 대시로 길을 연다', String(pg('노틸라크'))],
    ['고래가 고통 속에서 면역체를 떼어 냈다', '시한부 라이벌 코랄리아', '두 번 맞서고 공명 음차를 받는다', pg('코랄리아') + '·' + pg('오르카노스')],
    ['잠수부대가 해구에서 전멸했다', '침묵의 합창, 제17호', '무덤을 찾아 진실을 각성한다', pg('제17호') + '·' + pg('침묵의 합창')],
    ['세레나가 배신을 기록하고 침묵했다', '서고에 머무는 기록자', '진엔딩에서 비석을 세운다', pg('세레나 오르페') + '·' + pg('진엔딩')],
  ];
  R.forEach((r, ri) => {
    const y = 316 + ri * 74;
    r.forEach((t, i) => text(X[i], y, t, { s: 24, w: W[i], lh: 140, f: i === 0 ? 'M' : 'R', al: i === 3 ? 'r' : 'l', c: i === 3 ? C.sub : C.ink }));
    text(X[1] - 48, y, '→', { s: 24, c: C.a4, w: 44, lh: 140 });
    text(X[2] - 48, y, '→', { s: 24, c: C.a4, w: 44, lh: 140 });
    line(240, y + 58, 1824, y + 58, C.faint, 1);
  });
  intent('지금 만나는 인물과 보스는 모두 그날의 일 하나에서 나왔다.\n그래서 장면마다 300년 전이 다시 보인다.', C.a4);
  foot('이야기 정리 · 0');
});

// 36 인물 관계도
add('인물 관계도', () => {
  gauge(null, C.a4);
  head('이야기 정리 · 인물 관계', '모두가 같은 고래에 빚을 졌다', C.a4);
  // 선은 가로·세로로만 긋는다. 줄마다 짧은 가지 → 기둥선 → 원 순서로 모인다.
  const cy = 532, O = { x: 820, r: 96 }, Z = { x: 1200, r: 80 };
  // 이름 옆 작은 인물 그림: 누끼는 종이 위에 바로, 배경까지 그린 보스 그림과 상징 문양은 얇은 테두리 액자로
  // 이 장에서만 쓰는 작은 사본(th_*)을 넣어 파일 크기를 줄인다
  const thumb = (f, x, y, s) => (f.startsWith('cut_') ? figure('th_' + f, x, y, s, s) : framed('th_' + f, x, y, s));
  text(240, 252, '300년 전에 진 빚', { f: 'M', s: 20, c: C.sub, w: 400, lh: 130 });
  text(1424, 252, '지금 갚는 것', { f: 'M', s: 20, c: C.a4, w: 400, lh: 130 });
  // 왼쪽: 300년 전 (먹 선)
  const L = [['boss_aurel.jpg', '아우렐', '사슬로 묶고\n노래를 셋으로 찢음'], ['cut_bron.png', '브론', '강요받아 사슬을 만듦'], ['boss_pelagia.jpg', '펠라기아', '배신을 알면서\n자장가 봉인을 받아들임'], ['boss_nerea.jpg', '네레아', '결박에 반대,\n만가를 스스로 잠금'], ['cut_serena.png', '세레나', '배신을 기록하고 침묵']];
  const lx = 640;
  L.forEach(([f, n, v], i) => {
    const y = 300 + i * 108, m = y + 16;
    thumb(f, 240, y - 4, 88);
    text(346, y, n, { f: 'M', s: 25, w: 230, lh: 130 });
    text(346, y + 38, v, { s: 19, c: C.sub, w: 230, lh: 130 });
    line(584, m, lx, m, C.ink, 1.5);
  });
  line(lx, 316, lx, 748, C.ink, 1.5);
  line(lx, cy, O.x - O.r, cy, C.ink, 1.5);
  // 오른쪽: 지금 (포인트색 선)
  const R = [['cut_orphe.png', '오르페', '작살 세검을 건넴 · 카일과 화해'], ['cut_cornel.png', '코넬', '지도를 건넴'], ['cut_bron.png', '브론', '수압 도끼를 건넴'], ['boss_nerea.jpg', '네레아', '고래 음파 · 망치를 건넴'], ['cut_serena.png', '세레나', '제4화음을 알아봄 · 진엔딩 안내'], ['emblem_chorus.png', '침묵의 합창', '같은 잠수부대의 동료들'], ['emblem_17.png', '제17호', '같은 잠수부대의 옛 전우']];
  const rx = 1344;
  R.forEach(([f, n, v], i) => {
    const y = 300 + i * 72, m = y + 16;
    thumb(f, 1418, y - 2, 62);
    text(1496, y - 4, n, { f: 'M', s: 24, w: 328, lh: 125 });
    text(1496, y + 28, v, { s: 19, c: C.sub, w: 324, lh: 130 });
    line(rx, m, 1404, m, C.a4, 2);
  });
  line(rx, 316, rx, 748, C.a4, 2); // 일곱 줄: 316~748
  line(Z.x + Z.r, cy, rx, cy, C.a4, 2);
  // 가운데: 고래 → 제0호
  line(O.x + O.r, cy, Z.x - Z.r, cy, C.ink, 1.5);
  text(O.x + O.r, cy - 40, '제4화음(첫 숨결)을 줌', { s: 18, c: C.sub, w: Z.x - Z.r - O.x - O.r, al: 'c', lh: 130 });
  // 두 원 안: 위에 그림, 아래에 이름 (오르카노스는 둥글게 자른 보스 그림, 제0호는 누끼)
  oval(O.x, cy, O.r, C.win);
  E.push({ k: 'i', file: 'th_boss_orcanos.jpg', x: O.x - 50, y: cy - 80, w: 100, h: 100, round: true });
  text(O.x - O.r, cy + 28, '오르카노스', { f: 'M', s: 25, c: C.ivory, w: O.r * 2, al: 'c', lh: 130 });
  oval(Z.x, cy, Z.r, C.stage, { s: C.a4, sw: 4 });
  stand('th_cut_pilgrim.png', Z.x - 45, cy - 66, 90, 82);
  text(Z.x - Z.r, cy + 20, '제0호', { f: 'M', s: 25, c: C.ivory, w: Z.r * 2, al: 'c', lh: 130 });
  // 위·아래 가운데: 두 원에 모두 이어지는 두 사람 (왼쪽 반은 300년 전, 오른쪽 반은 지금)
  const bridge = (y, up, f, name, past, now, nw) => {
    // 그림(48) + 10px + 이름을 한 덩어리로 가운데(1010)에 놓고, 덩어리 양옆 24px만 비운다
    const g = 58 + nw, half = g / 2 + 24, gx = 1010 - g / 2;
    const oy = up ? cy - O.r : cy + O.r, zy = up ? cy - Z.r : cy + Z.r;
    line(O.x, oy, O.x, y, C.ink, 1.5);
    // 이름 양옆 24px만 비우고 선을 잇는다
    line(O.x, y, 1010 - half, y, C.ink, 1.5);
    line(1010 + half, y, Z.x, y, C.a4, 2);
    line(Z.x, y, Z.x, zy, C.a4, 2);
    figure('th_' + f, gx, y - 24, 48, 48);
    text(gx + 58, y - 16, name, { f: 'M', s: 25, w: nw + 20, lh: 130 });
    text(O.x, y + 26, past, { s: 19, c: C.sub, w: Z.x - O.x, al: 'c', lh: 135 });
    text(O.x, y + 52, now, { s: 19, c: C.a4, w: Z.x - O.x, al: 'c', lh: 135 });
  };
  bridge(316, true, 'cut_kyle.png', '카일', '스승 펠라기아의 밸브를 잠금', '고백하고 오르페와 화해', 52);
  bridge(748, false, 'cut_coralia.png', '코랄리아', '고래가 고통 속에서 떼어 낸 면역체', '두 번 맞서고 공명 음차를 건넴', 102);
  intent('모든 관계가 고래 한 마리로 모인다. 300년 전의 빚을 지금 무엇으로 갚는지가 이야기의 뼈대다.', C.a4);
  foot('이야기 정리 · 36');
});

// 37 13인 한눈에
add('13인', () => {
  gauge(null, C.a4);
  head('이야기 정리 · 등장인물', '열세 명, 모두 심해 생물이다', C.a4);
  const P = [
    ['cut_pilgrim.png', '제0호', '골각족'], ['cut_serena.png', '세레나', '바다천사·클리오네'], ['cut_orphe.png', '오르페', '투구게족'], ['cut_cornel.png', '코넬', '소라게족'], ['cut_kyle.png', '카일', '골각족'], ['cut_nautilarch_f1.png', '노틸라크', '앵무조개 거수'], ['cut_coralia.png', '코랄리아', '적산호·진주 폴립'],
    ['boss_pelagia.jpg', '펠라기아', '홍해파리족'], ['cut_bron.png', '브론', '비늘발고둥'], ['boss_aurel.jpg', '아우렐', '유리해면족'], ['emblem_17.png', '제17호', '골각족 (히든)'], ['boss_nerea.jpg', '네레아', '골각족 장례사제'], ['boss_orcanos.jpg', '오르카노스', '늙은 발광 고래'], ['emblem_chorus.png', '침묵의 합창', '잠수부들의 원념'],
  ];
  P.forEach(([f, n, sp], i) => {
    const r = i < 7 ? 0 : 1, c = r ? i - 7 : i;
    const x = 240 + c * 226, y = 270 + r * 318, s = 200;
    // 이 크기에서는 작은 사본(th_*)으로 충분하다. 큰 그림을 두 번 넣지 않아 파일이 가벼워진다
    if (f.startsWith('cut_')) figure('th_' + f, x, y, s, s); else framed('th_' + f, x, y, s);
    const ny = text(x, y + s + 10, n, { f: 'M', s: 22, w: s + 20, lh: 125 });
    text(x, ny + 2, sp, { s: 18, c: C.sub, w: s + 20, lh: 125 });
  });
  intent('인간을 빼고 모두 심해 생물 계통으로 바꿔, 종족만 봐도 세계가 보이게 했다.\n침묵의 합창은 오르카노스전 3페이즈라서 오르카노스와 묶어 한 명으로 센다.', C.a4);
  foot('이야기 정리 · 37');
});

// 새 42 기대 효과
add('기대 효과', () => {
  gauge(null, C.a4);
  head('이야기 정리 · 기대 효과', '수심은 진행도가, 보스는 이야기가, 엔딩은 대답이 된다', C.a4);
  const K = [
    ['수심', '여섯 층마다 빛의 색이 다르다.\n지도 없이도 색과 수심선으로\n지금 깊이를 안다.', '"지금 몇 m쯤에 있나요?"'],
    ['보스', '보스 일곱이 모두\n그날의 당사자이거나 피해자다.\n싸울 이유가 이야기에서 나온다.', '"방금 이긴 보스는\n300년 전 무엇을 했나요?"'],
    ['엔딩', '세 엔딩이 아우렐의 질문\n"4만의 내일은 누가 책임지나"에\n각자 다른 답을 낸다.', '"그 엔딩을 왜 골랐나요?"'],
  ];
  K.forEach(([k, v, q], i) => {
    const x = 240 + i * 540;
    if (i) line(x - 30, 280, x - 30, 840, C.faint, 1);
    text(x, 280, k, { f: 'GB', s: 72, w: 480, lh: 120 });
    text(x, 396, v, { s: 25, w: 480, lh: 155 });
    text(x, 640, '플레이 테스트에서 물을 것', { s: 20, c: C.sub, w: 480, lh: 130 });
    text(x, 680, q, { f: 'GB', s: 30, c: C.a4, w: 480, lh: 140 });
  });
  intent('아직 실기 플레이 테스트 전이라 이 효과는 기대치다.\n테스트에서 세 질문에 답할 수 있으면 설계대로 된 것이다.', C.a4);
  foot('이야기 정리 · 0');
});

// 38 화풍 기준
add('부 제작', () => section(4, [['화풍 기준', '화풍 기준'], ['9개 파트 분업', '9파트'], ['16일 기록', '16일']], 'banner_350_greenhouse.jpg'));
add('화풍 기준', () => {
  gauge(null, C.ink);
  head('제작 방법 · 화풍', '기준 그림 한 장을 정하고, 모든 파트가 그 한 장과 비교했다', C.ink);
  const b = img('cast_row.jpg', 240, 270, 1584, 394);
  text(240, b.y + b.h + 12, '도판 38 · 등장인물 7인 체급 시트 (7-4 2.0 원안) 중 인물 줄', { s: 20, c: C.sub, w: 1000, lh: 120 });
  row(730, [[240, 160, '화풍', { s: 20, c: C.sub }], [400, 1424, '2D 다크 심해 잉크·셀. 2.0~2.3등신, 일정한 손그림 잉크 외곽선(#040A10), 2~3단 평면 셀 음영. 화면 1280×720 기준']]);
  row(790, [[240, 160, '금지', { s: 20, c: C.sub }], [400, 1424, '도트 혼용, 에어브러시 그라데이션, 주인공의 왼손 등불, 육상 일상 소품, 공중에 뜬 발판']]);
  intent('외형이 바뀌면 기준 그림부터 바꾸고, 모든 파트가 그 한 장과 1:1로 비교하게 했다.', C.ink);
  foot('제작 방법 · 38');
});

// 39 9파트
add('9파트', () => {
  gauge(null, C.ink);
  head('제작 방법 · 작업 구조', '한 사람의 디렉터와 아홉 개의 AI 작업 파트', C.ink);
  rect(240, 270, 1584, 76, C.win);
  text(280, 290, '디렉터 (사람) · 모든 그림을 직접 보고 승인한다', { f: 'M', s: 26, c: C.ivory, w: 1500, lh: 130 });
  const G = [['Claude', '만드는 쪽', ['1-B 메인 기획', '2 전투·코어', '3 월드·맵·UI', '6 스토리·서사', '7 스킬·전투기획', '8 PPT·발표자료']], ['Antigravity', '지휘하고 검수하는 쪽', ['1 총괄·PM', '4 아트·에셋', '5 검수·QA']]];
  G.forEach(([n, role, parts], gi) => {
    const x = 240 + gi * 820;
    text(x, 380, n, { f: 'GB', s: 44, w: 400, lh: 120 });
    text(x, 440, role, { s: 22, c: C.sub, w: 400, lh: 130 });
    line(x, 482, x + 760, 482, C.ink, 1.5);
    parts.forEach((p, i) => text(x + (i % 2) * 380, 500 + Math.floor(i / 2) * 52, p, { s: 25, w: 360, lh: 140 }));
  });
  text(240, 690, '파트끼리는 채팅 대신 지시서와 커밋으로 넘긴다. 만드는 쪽과 검수하는 쪽을 나눠 교차 검증한다.', { s: 24, w: 1584, lh: 150 });
  text(240, 760, '품질 게이트 6개', { s: 20, c: C.sub, w: 300, lh: 130 });
  ['G-1 렌더링', 'G-2 화풍·누끼', 'G-3 애니메이션·접지', 'G-4 실기 캡처 육안', 'G-5 자동 테스트', 'G-6 기준 시안 1:1'].forEach((g, i) => text(240 + i * 264, 800, g, { f: 'M', s: 22, w: 250, lh: 130 }));
  intent('만드는 AI와 검수하는 AI를 나눠, 한쪽이 놓친 것을 다른 쪽이 잡게 했다.', C.ink);
  foot('제작 방법 · 39');
});

// 40 16일 (옛 설정 낱말은 이 장에서만 쓴다)
add('16일', () => {
  gauge(null, C.ink);
  head('제작 방법 · 기록', '16일 동안 방향을 네 번 바꿨다. 바꿀 때마다 기준 문서부터 고쳤다', C.ink);
  const T = [['12-01', '시작', '그레이박스와 첫 서사'], ['12-03', '전환 1', '고딕 픽셀 화풍'], ['12-05', '전환 2', 'PELAGOS로 세계관 리부트\n(처음 계획은\n13구역 · 보스 12)'], ['12-13', '전환 3', '2.0 스토리 전환,\n2D 잉크·셀 전면 전환'], ['12-16', '전환 4', '도트 시절 산출물\n전량 삭제']];
  const y = 440;
  line(240, y, 1824, y, C.ink, 1.5);
  T.forEach(([d, k, v], i) => {
    const x = 240 + i * 336;
    rect(x, y - 10, 4, 20, i === 4 ? C.a3 : C.ink);
    text(x, 300, d, { f: 'GB', s: 48, w: 320, lh: 120 });
    text(x, 372, k, { f: 'M', s: 22, c: i ? C.a3 : C.sub, w: 300, lh: 130 });
    text(x, 470, v, { s: 24, w: 320, lh: 150 });
  });
  text(240, 680, '2026-12-01 첫 커밋부터 main 기준 커밋 185개 (2026-12-17 기준).', { s: 24, c: C.sub, w: 1584, lh: 150 });
  text(240, 726, '도트 시절 그림은 이 문서에 넣지 않고 글로만 남긴다.', { s: 24, c: C.sub, w: 1584, lh: 150 });
  intent('방향이 바뀌면 그림보다 기준 문서를 먼저 고쳐, 아홉 파트가 같은 문서를 보고 움직이게 했다.', C.ink);
  foot('제작 방법 · 40');
});

// 41 크레딧
add('크레딧', () => {
  gauge('0m', C.a1);
  text(240, 200, '크레딧', { f: 'GB', s: 60, w: 600, lh: 120 });
  // 이름·연락처는 디렉터가 정해 준 뒤에만 채운다. 비어 있으면 줄 자체를 그리지 않는다
  const CREDIT = { name: '', contact: '' };
  const R = [['기획 · 디렉션', CREDIT.name], ['연락처', CREDIT.contact], ['프로젝트 저장소', 'github.com/ts4187/PELAGOS'], ['웹 플레이', 'ts4187.github.io/PELAGOS/'], ['제작 도구', 'Godot 4, Claude, Antigravity'], ['글꼴', '고운바탕 (SIL OFL), Pretendard (SIL OFL)'], ['그림', 'PELAGOS 프로젝트에서 직접 만든 2D 잉크·셀 그림만 썼다']].filter(r => r[1]);
  line(240, 330, 1400, 330, C.ink, 1.5);
  R.forEach(([k, v], i) => {
    const y = 352 + i * 84;
    text(240, y, k, { s: 22, c: C.sub, w: 260, lh: 140 });
    text(520, y - 2, v, { s: 27, w: 880, lh: 140 });
    line(240, y + 62, 1400, y + 62, C.faint, 1);
  });
  text(240, 820, '-1,200m까지 내려갔다가, 다시 0m로.', { f: 'GB', s: 30, c: C.sub, w: 1000, lh: 140 });
  foot('끝 · 41');
});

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
    if (e.k === 'r') s.addShape(pptx.ShapeType.rect, { x: IN(e.x), y: IN(e.y), w: IN(e.w), h: IN(e.h), fill: e.f ? { color: e.f } : { type: 'none' }, line: e.s ? { color: e.s, width: (e.sw || 1) * 0.5 } : { type: 'none' } });
    else if (e.k === 'o') s.addShape(pptx.ShapeType.ellipse, { x: IN(e.cx - e.r), y: IN(e.cy - e.r), w: IN(2 * e.r), h: IN(2 * e.r), fill: e.f ? { color: e.f } : { type: 'none' }, line: e.s ? { color: e.s, width: (e.sw || 1) * 0.5 } : { type: 'none' } });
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
fs.mkdirSync(SVG_OUT, { recursive: true });
const pptx = new PptxGenJS();
pptx.layout = 'LAYOUT_WIDE';
pptx.title = 'PELAGOS 게임 기획 포트폴리오';
const allText = [], layout = [];
SLIDES.forEach((sl, i) => {
  E = [];
  sl.fn();
  // 장을 끼워 넣어도 번호가 어긋나지 않게, 꼬리말 끝 숫자와 '도판 N'을 실제 장 번호로 바꾼다
  E.forEach(e => {
    if (e.k !== 't') return;
    if (e.foot) e.t = e.t.replace(/\d+$/, String(i));
    e.t = e.t.replace(/도판 \d+(?!-)/, '도판 ' + i).replace(/도판 \d+-/, '도판 ' + i + '-');
  });
  fs.writeFileSync(path.join(SVG_OUT, `s${String(i).padStart(2, '0')}.svg`), toSVG(E));
  toPptx(pptx, E, sl.name);
  layout.push(E.filter(e => e.k === 't'));
  allText.push(`## ${i} ${sl.name}\n` + E.filter(e => e.k === 't').map(e => e.t).join('\n'));
});
fs.writeFileSync(path.join(SVG_OUT, '글_배치.json'), JSON.stringify(layout)); // 폭_검사.py가 읽는다
fs.writeFileSync(path.join(SVG_OUT, '전체_글.txt'), allText.join('\n\n'));
pptx.writeFile({ fileName: PPTX_OUT }).then(f => console.log('장 수', SLIDES.length, '→', path.basename(f)));
