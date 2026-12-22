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
  if (STORY[CUR]) { // 수심별 내용: 장마다 이야기가 어디까지 왔는지 한 줄로 이어 준다
    rect(944, 91, 4, 28, ac);
    text(960, 92, STORY[CUR], { s: 22, w: 864, lh: 120 });
  }
  return text(x, 132, title, { f: 'GB', s: 50, w, lh: 130 });
}
// 설계 의도. 좁은 칸에서 세 줄이 필요하면 top을 올려 쪽 표시(y=1010)와 12px 넘게 띄운다
function intent(body, ac, x = 240, w = 1584, top = 900, label = '설계 의도') {
  const three = body.split('\n').length > 2, s = three ? 23 : 26;
  line(x, top, x + w, top, C.faint, 1.5);
  text(x, top + (three ? 18 : 24), label, { f: 'M', s: 24, c: ac, w: 160, lh: three ? 135 : 150 });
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
// 표지를 1쪽으로 센다. PowerPoint·드라이브 미리보기의 장 번호와 같게 맞춘다
function pg(name) { const i = SLIDES.findIndex(q => q.name === name); if (i < 0) throw new Error('없는 장: ' + name); return i + 1; }
const span = (a, b) => pg(a) + '–' + pg(b);
// 표 한 줄: cols = [[x, w, 글, 선택사항]]
function row(y, cols, o = {}) {
  cols.forEach(([x, w, t, oo]) => text(x, y, t, { s: 24, w, lh: 145, ...o, ...(oo || {}) }));
}
// 인물 도감 줄 (라벨 | 내용)
// bottom을 주면 줄 사이를 고르게 벌려 그 높이까지 채운다 (설계 의도 위쪽 빈 곳을 줄인다)
function dossier(x, y, w, items, ac, bottom) {
  line(x, y, x + w, y, C.ink, 1.5);
  const natural = y + 18 + items.reduce((a, [, v]) => a + v.split('\n').length * 37.7 + 26, 0) - 4;
  const e = bottom ? Math.max(0, Math.min(34, (bottom - natural) / items.length)) : 0;
  let yy = y + 18;
  items.forEach(([k, v], i) => {
    yy += e / 2;
    text(x, yy + 2, k, { s: 22, c: C.sub, w: 140, lh: 150 });
    const ny = text(x + 150, yy, v, { s: 26, w: w - 150, lh: 145 });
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
    const yy = y + i * 50;
    text(x, yy + 2, k, { s: 22, c: C.sub, w: 110, lh: 140 });
    text(x + 120, yy, v, { s: 25, w: w - 120, lh: 140 });
  });
}
// 막 전환 장: 위쪽 0~720 띠 그림 + 아래 이름과 수심 + 가로 수심선
function transition(o) {
  img(o.far, 0, 0, 1920, 720); if (o.mid) img(o.mid, 0, 0, 1920, 720);
  text(240, 770, o.step, { f: 'M', s: 26, c: o.ac, w: 900, lh: 130 });
  text(240, 812, o.name, { f: 'GB', s: 80, w: 1200, lh: 120 });
  text(1224, 770, o.depth, { f: 'GB', s: 120, w: 600, al: 'r', lh: 110 });
  if (STORY[CUR]) text(240, 926, STORY[CUR], { s: 26, c: C.sub, w: 1584, lh: 120 });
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
// 가안 그림 한 칸: 얇은 잉크 테두리 안에 그림을 꽉 채운다 (칸 비율은 그림 비율에 맞춰 준다)
function panel(file, x, y, w, h) {
  rect(x, y, w, h, C.stage, { s: C.ink, sw: 1.5 });
  cover(file, x + 2, y + 2, w - 4, h - 4);
}
// 그림 출처 한 줄 (오른쪽 아래, 설계 의도 줄 바로 위)
function source(t, y = 864) { text(824, y, t, { s: 19, c: C.sub, w: 1000, al: 'r', lh: 120 }); }
const BL = '그림: 블렌더 가안 (아트 파트에 넘길 시안)';

// ── 정렬 기준 (모든 본문 장) ─────────────────────────────
// 왼쪽 x=240, 오른쪽 x=1824 · 소제목 y=90 · 제목 y=132 · 본문 250~880
// 아래 설명줄 y=900 · 쪽번호 y=1014 · 인물 장은 그림 왼쪽, 글 오른쪽
// 예외: 표지, 목차, 부 표지, 구역 전환, 크레딧

// ── 장 정의 ──────────────────────────────────────────────────
const SLIDES = [];
const add = (name, fn) => SLIDES.push({ name, fn });
let CUR = '';
// 수심별 내용의 이야기 줄. 앞에서부터 이어 읽으면 줄거리 전체가 된다 (스토리 인계서 §3 순서)
const STORY = {
  '내려가는 길': '제0호는 열쇠를 하나씩 얻으며 -1,200m 심장까지 내려간다',
  '전환 0m': '300년 뒤 등대 항구. 고래의 온기로 사는 도시지만 항구는 춥다. 기억을 잃은 잠수부 제0호가 깨어난다.',
  '제0호 순례자': '첫 숨결을 받은 대가로 목소리를 잃었다. 방울로 대답한다',
  '세레나 오르페': '세레나가 제4화음을 알아보고, 오르페가 작살 세검을 준다',
  '4버튼': '작살 세검을 쥔 제0호가 항구에서 싸우는 법을 익힌다',
  '패링': '아래의 보스들은 둥근 음표를 쏜다. 그것만은 되받아친다',
  '전환 -150m': '첫 구역으로 내려간다. 무너진 유리 회랑의 길을, 산 채로 수문이 된 노틸라크가 막고 있다.',
  '코넬 카일': '지도 상인 코넬과 동족 카일을 만난다. 카일은 기억이 없다고 한다',
  '노틸라크': '회랑 끝 수문 앞, 사슬에 묶인 노틸라크가 길을 막는다',
  '보스 공통 규칙': '노틸라크도 치기 전에 꼭 자세를 잡는다. 모든 보스가 지키는 약속이다',
  '예고 4컷': '제0호는 그 네 박자를 읽고, 빈틈이 오면 친다',
  '노틸라크 패턴': '빈 갑옷에서 작은 앵무조개가 빠져나가고, 수문이 열린다',
  '전환 -350m': '조류 대시로 물살을 뚫고 온실에 닿는다. 유리벽 안쪽의 원로들은 따뜻하고 친절하다. 코랄리아가 막아선다.',
  '온실 연결도': '온실 네 방을 지나면 결투장에서 코랄리아가 기다린다',
  '코랄리아': '코랄리아는 제0호를 고래를 다시 묶으러 온 잠수부로 오해한다',
  '코랄리아 패턴': '음표를 받아치자 코랄리아가 고개를 갸웃한다. 사라진 노래다',
  '무기 5종': '코랄리아는 물러나고, 제0호는 산호 쌍단검을 얻는다',
  '무기 모으기': '무기는 여정에서 하나씩 얻는다. 오르페의 작살, 코랄리아전의 쌍단검',
  '전환 -420m': '온실 아래층 협곡. 찢긴 노래의 첫 조각 \'자장가\'를 펠라기아가 봉인으로 지키고 있다.',
  '펠라기아': '배신을 알면서 봉인을 받아들인 해파리. 제0호가 풀어 주러 왔다',
  '펠라기아 패턴': '싸움이 2페이즈로 넘어가는 순간, 카일이 뛰어든다',
  '카일의 고백': '카일이 밸브를 거꾸로 돌리고, 펠라기아는 그를 용서하고 떠난다',
  '공명 주문': '첫 봉인이 풀려 자장가가 돌아온다. 해파리 활공도 얻는다',
  '전환 -580m': '더 깊은 곳. 고래를 묶은 사슬을 만든 대장장이와, 장부를 믿고 그 사슬을 채운 의장이 기다린다.',
  '브론': '브론은 사슬을 주문한 쪽이 원로회였다고 말하고, 도끼를 건넨다',
  '아우렐': '쓰러진 아우렐이 말한다. \'72시간\'은 원로들이 내민 숫자였다',
  '제17호': '대성당 배수관 깊은 곳에서, 옛 전우 하나가 깨어나 있다',
  '전환 -850m': '부력 도약으로 더 내려간다. 결박에 유일하게 반대한 네레아가, 먼저 버려진 고래들의 영묘를 잠갔다.',
  '네레아': '뼈마다 구멍이 있다. 여기 묻힌 고래들은 늙어 죽지 않았다',
  '전환 -1200m': '가장 깊은 해구. 300년 전 잠수부대가 쓰러진 곳 아래에서 고래의 심장이 아직 뛴다.',
  '침묵의 합창': '거짓 벽 너머 무덤에, 장부가 틀렸다는 실측 기록이 있다 (선택)',
  '오르카노스': '심장문에서 코랄리아와 다시 맞선 뒤, 묶인 고래 앞에 선다',
  '최종전 구조': '고래를 달래고 나면, 원로장이 다시 한번 희생을 부탁한다',
  '엔딩 3갈래': '버려졌던 아이가 원로장의 요구에 답한다',
  '진엔딩': '제0호가 방울을 건네고, 어린 고래가 처음으로 소리를 낸다',
};
// 층마다 대표 색: 각 층의 빛 색을 아이보리 바탕에서 보이게 낮춘 값
const ZONE = { '0m': 'B8862F', '-150m': '2F9C8C', '-350m': 'C9554A', '-420m': '3D62A6', '-580m': 'B85C26', '-850m': '6E5FB0', '-1,200m': '1C2A3A' };

// 부 표지: 다섯 부분 중 어디로 넘어가는지 보여 준다. 첫 항목이 바로 다음 장이다
function section(cur, list, pic) {
  gauge(null, C.a1);
  const PARTS = ['게임 소개', '이야기', '게임 규모', '수심별 내용'];
  PARTS.forEach((n, i) => {
    const x = 240 + i * 404, on = i === cur;
    rect(x, 96, 380, on ? 6 : 1.5, on ? C.a1 : C.faint);
    text(x, 116, n, { f: on ? 'M' : 'R', s: 26, c: on ? C.ink : C.gauge, w: 380, lh: 130 });
  });
  const name = PARTS[cur];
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
  text(240, 744, '기획 · 디렉션  김택승', { f: 'M', s: 28, w: 560, lh: 130 });
  text(240, 790, '개발 중 · 2026년 12월 기준', { s: 24, c: C.sub, w: 560, lh: 130 });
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

  part(240, 236, 380, '게임 소개', '부 소개', '갈라진 길');
  [['한 줄 소개', '한 줄 소개'], ['기획 의도', '기획 의도'], ['핵심 재미', '핵심 재미'], ['한 바퀴 (코어 루프)', '코어 루프'], ['프롤로그', '프롤로그'], ['등장인물 17명', '규모 인물'], ['인물 관계도', '인물 관계도'], ['악당 원로회', '악당 원로회'], ['같은 세대, 갈라진 길', '갈라진 길']]
    .forEach(([k, n], i) => item(240, 298 + i * 41, 380, k, '', one(n)));
  part(240, 684, 380, '이야기', '부 이야기', '반전 구조');
  [['줄거리 한눈에', '줄거리'], ['1막 깨어남', '1막'], ['2막 온실과 첫 봉인', '2막'], ['3막 장부를 쥔 자들', '3막'], ['4막 진실과 선택', '4막'], ['알게 되는 순서', '반전 구조']]
    .forEach(([k, n], i) => item(240, 746 + i * 41, 380, k, '', one(n)));

  part(650, 236, 330, '게임 규모', '부 규모', '규모 엔딩');
  [['방 32개 (지도)', '규모 방'], ['보스 6 + 히든 1', '규모 보스'], ['이동 능력 4종', '규모 이동'], ['막힌 길과 열린 길', '막힌 길'], ['무기 5종', '규모 무기'], ['밸런스 수치 (2장)', '밸런스 주인공'], ['엔딩 3갈래', '규모 엔딩']]
    .forEach(([k, n], i) => item(650, 300 + i * 42, 330, k, '', one(n)));

  part(1010, 236, 520, '수심별 내용', '부 수심', '원인과 결과');
  item(1010, 304, 520, '전체 지도와 빛의 색', '', span('내려가는 길', '구역별 색'));
  [['0m 등대 항구', '주인공 · 세레나 · 오르페 · 전투', 'z00_harbor_far_band.jpg', '전환 0m', '패링'],
    ['-150m 유리 회랑', '코넬 · 카일 · 노틸라크 · 보스 규칙', 'z01_corridor_far_band.jpg', '전환 -150m', '노틸라크 패턴'],
    ['-350m 발광 안개 온실', '온실 지도 · 코랄리아 · 무기', 'banner_350_greenhouse.jpg', '전환 -350m', '무기 모으기'],
    ['-420m 해파리 협곡', '펠라기아 · 카일 고백 · 주문', 'banner_420_canyon.jpg', '전환 -420m', '공명 주문'],
    ['-580m 단조소 · 대성당', '브론 · 아우렐 · 제17호', 'banner_580_forge_cathedral.jpg', '전환 -580m', '제17호'],
    ['-850m 고래 낙하 영묘', '네레아', 'banner_850_mausoleum.jpg', '전환 -850m', '네레아'],
    ['-1,200m 침묵의 해구', '오르카노스 · 최종전 · 엔딩', 'banner_1200_trench.jpg', '전환 -1200m', '진엔딩']]
    .forEach(([k, v, f, a, b], i) => {
      const y = 356 + i * 80;
      cover(f, 1010, y, 100, 68);
      text(1124, y + 2, k, { f: 'M', s: 22, w: 320, lh: 130 });
      text(1124, y + 36, v, { s: 18, c: C.sub, w: 320, lh: 130 });
      text(1450, y + 20, span(a, b), { s: 20, c: C.sub, w: 80, al: 'r', lh: 130 });
      line(1010, y + 77, 1530, y + 77, C.faint, 1);
    });
  item(1010, 930, 520, '마무리: 원인과 결과', '', one('원인과 결과'));

  part(1560, 236, 264, '크레딧', '크레딧');
  foot('목차 · 1');
});

// 한 줄 소개
add('부 소개', () => section(0, [['한 줄 소개', '한 줄 소개'], ['기획 의도', '기획 의도'], ['핵심 재미', '핵심 재미'], ['한 바퀴', '코어 루프'], ['프롤로그', '프롤로그'], ['등장인물 17명', '규모 인물'], ['인물 관계도', '인물 관계도'], ['악당 원로회', '악당 원로회'], ['같은 세대, 갈라진 길', '갈라진 길']], 'z00_harbor_far_band.jpg'));
add('한 줄 소개', () => {
  gauge(null, C.a1);
  head('게임 소개 · 한 줄 소개', '식어 가는 고래의 체온으로 사는 도시. 남은 온기는 5년 치다.\n버려졌던 어린 잠수부가 원로회에 맞서 고래의 마지막을 정한다', C.a1);
  const RY = [300, 504, 634, 764]; // 첫 줄(장르)은 메트로배니아 풀이가 들어가 더 높다
  [['장르', '심해 메트로배니아 + 탄막 보스전'], ['엔진', 'Godot 4.3+'], ['출시 목표', 'Steam (Windows, macOS, Steam Deck)'], ['개발 상태', '개발 중 (2026년 12월 기준)']].forEach(([k, v], i) => {
    const y = RY[i];
    line(240, y, 1180, y, i ? C.faint : C.ink, 1.5);
    text(240, y + 22, k, { s: 24, c: C.sub, w: 200, lh: 130 });
    text(240, y + 62, v, { f: 'GB', s: 40, w: 940, lh: 130 });
  });
  text(240, 414, '메트로배니아: 하나로 이어진 넓은 지도를 오가며, 새 이동 능력을\n얻을 때마다 막혀 있던 길이 열려 더 깊이 들어가는 탐험 게임', { s: 22, c: C.sub, w: 940, lh: 140 });
  cover('boss_orcanos.jpg', 1264, 300, 560, 560);
  intent('처음 계획보다 구역과 보스를 절반 아래로 줄였다.\n넓히기보다 32방 안에 이야기를 촘촘히 넣는 쪽을 골랐다.', C.a1);
  foot('게임 소개 · 1');
});

// 기획 의도: 메시지 한 줄 → 현실(국민연금)과 같은 구조 → 5년 계산
add('기획 의도', () => {
  gauge(null, C.a1);
  head('게임 소개 · 기획 의도', '미래 세대에게 희생을 강요하지 마라', C.a1);
  text(240, 210, '앞세대가 몫보다 많이 꺼내 쓰면 다음 세대가 부담을 진다. 국민연금을 둘러싼 이 고민을 고래의 온기로 옮겼다.', { s: 25, w: 1584, lh: 140 });
  const X = [240, 640], W = [380, 520];
  ['현실 · 국민연금', '게임 · 고래의 온기'].forEach((h, i) => text(X[i], 280, h, { f: 'M', s: 22, c: C.a1, w: W[i], lh: 130 }));
  line(240, 318, 1160, 318, C.ink, 1.5);
  [['연금 기금', '고래에게 남은 온기 1만'],
    ['버틸 만큼만 쓰기', '고래가 스스로 나눠 주던 온기, 해마다 500.\n쓴 만큼 다시 찼다'],
    ['몫보다 많이 꺼내기', '사슬로 짜내는 온기, 해마다 2,000.\n묶인 뒤로는 다시 차지 않는다'],
    ['몫을 정하는 사람들', '평의회 원로회 셋. 남은 수명이 5년쯤이다'],
    ['나중에 부담을 질 세대', '제0호, 카일, 태어나지 못한 어린 고래']]
    .forEach(([a, b], i) => {
      const y = 318 + i * 88;
      text(X[0], y + 27, a, { s: 25, w: W[0], lh: 140 });
      text(X[1], y + (b.includes('\n') ? 10 : 27), b, { f: 'M', s: 24, w: W[1], lh: 140 });
      line(240, y + 88, 1160, y + 88, C.faint, 1);
    });
  // 5년 계산: 해마다 2천씩 줄어드는 막대 여섯
  text(1224, 280, '남은 온기 1만 ÷ 해마다 2천 = 5년', { f: 'M', s: 26, c: C.a3, w: 600, lh: 130 });
  const base = 690;
  line(1224, base, 1824, base, C.ink, 1.5);
  [10000, 8000, 6000, 4000, 2000, 0].forEach((v, i) => {
    const x = 1224 + i * 102, h = v * 0.029;
    if (h) rect(x, base - h, 84, h, i ? C.faint : C.a1);
    text(x - 8, base - h - 34, v ? v.toLocaleString('en-US') : '0', { f: 'M', s: 21, c: v ? C.ink : C.a3, w: 100, al: 'c', lh: 130 });
    text(x - 8, base + 10, i ? i + '년 뒤' : '지금', { s: 20, c: i === 5 ? C.a3 : C.sub, w: 100, al: 'c', lh: 130 });
  });
  rect(240, 784, 1584, 74, C.win);
  text(268, 800, '"그다음? 그건 그때 사는 아이들이 정할 일이지."', { f: 'GB', s: 32, c: C.ivory, w: 1100, lh: 130 });
  text(1396, 806, '헥사 원로장 (가칭)', { s: 22, c: C.ivorySub, w: 400, al: 'r', lh: 130 });
  text(240, 866, '현실 자료: 국민연금 기금 소진 전망은 개정 전 2056년, 개정 뒤 2064년(수익률 4.5%)~2071년(5.5%). 가정에 따라 달라진다. (출처: 더팩트 2025.3.20 · 한국세정신문 2026.10.1)', { s: 18, c: C.sub, w: 1584, lh: 130 });
  intent('비유하는 것은 \'몫을 정하는 구조\'다. 연금을 받는 어르신을 욕심 많은 사람으로 그리지 않는다.\n답은 진엔딩에 두었다. 고래가 나눠 주는 만큼만 쓰고, 모자란 몫은 모두가 나눠 진다.', C.a1);
  foot('게임 소개 · 1');
});

// 핵심 재미 셋
add('핵심 재미', () => {
  gauge(null, C.a1);
  head('게임 소개 · 핵심 재미', '', C.a1);
  const cols = [
    ['길을 찾는다', '내려가는 순서는 정해져 있다.\n이동 능력이 막힌 길을 열고,\n돌아가면 히든 보스·무기가 있다.'],
    ['노래를 받아친다', '버튼은 점프·무기·공명·대시 넷.\n보스의 둥근 음표탄을 때맞춰\n무기로 치면 보스에게 돌아간다.\n이 받아치기가 \'공명 조율\'이다.'],
    ['마지막을 고른다', '자기들이 사는 5년만 챙기는\n원로회. 심장 앞에서 그 요구에\n답하고, 엔딩 세 갈래 중\n하나를 고른다.'],
  ];
  const PIC = ['ability_current_dash.png', 'boss_pelagia.jpg', 'ending_c.png'];
  cols.forEach(([k, v], i) => {
    const x = 240 + i * 540;
    rect(x, 250, 480, 290, C.stage);
    img(PIC[i], x + 6, 256, 468, 278);
    text(x, 566, String(i + 1), { f: 'GB', s: 52, c: C.faint, w: 60, lh: 110 });
    text(x + 62, 572, k, { f: 'GB', s: 44, w: 418, lh: 110 });
    rect(x, 644, 60, 4, C.a1);
    text(x, 668, v, { s: 27, w: 480, lh: 150 });
  });
  intent('세 재미가 모두 \'고래의 노래\' 하나로 묶인다. 길을 여는 능력도, 받아치는 음표탄도, 마지막 선택도 그 노래에서 나온다.', C.a1);
  foot('게임 소개 · 2');
});

// 한 바퀴(코어 루프): 막힘 → 보스 → 능력 → 열림을 그림 다섯 장으로
add('코어 루프', () => {
  gauge(null, C.a1);
  head('게임 소개 · 한 바퀴', '내려가다 막히면, 보스가 열쇠를 준다. 이 한 바퀴가 네 번 돈다', C.a1);
  const S = [
    ['bl_move_glide_before.jpg', '내려간다', '새 구역에 들어서면\n가는 길이 끊겨 있다'],
    ['bl_tell_2_flash.jpg', '보스와 싸운다', '0.3초 반짝임을 읽고\n음표탄을 받아친다'],
    ['ability_jelly_glide.png', '능력을 얻는다', '보스가 쓰던 힘이\n이동 능력이 된다'],
    ['bl_move_glide_after.jpg', '길이 열린다', '끊긴 길을 건너\n더 깊이 내려간다'],
  ];
  const w = 342, h = 192, gap = 72;
  S.forEach(([f, k, v], i) => {
    const x = 240 + i * (w + gap);
    if (f.startsWith('ability_')) { rect(x, 280, w, h, C.stage, { s: C.ink, sw: 1.5 }); img(f, x + 4, 284, w - 8, h - 8); } else panel(f, x, 280, w, h);
    text(x, 250 - 6, String(i + 1), { f: 'GB', s: 26, c: C.a1, w: 40, lh: 110 });
    text(x, 492, k, { f: 'GB', s: 38, w, lh: 120 });
    text(x, 548, v, { s: 24, c: C.sub, w, lh: 145 });
    if (i < 3) { line(x + w + 12, 376, x + w + gap - 14, 376, C.ink, 2); tri(x + w + gap - 10, 376, 0, 16); }
  });
  // 돌아오는 선: 4에서 1로
  const xr = 240 + 3 * (w + gap) + w / 2, xl = 240 + w / 2, yb = 690;
  line(xr, 640, xr, yb, C.a1, 3); line(xr, yb, xl, yb, C.a1, 3); line(xl, yb, xl, 652, C.a1, 3); tri(xl, 644, -Math.PI / 2, 18, C.a1);
  rect(xl + 300, yb - 26, 820, 52, C.paper);
  text(xl + 300, yb - 18, '다음 구역에서 다시 1로. 이동 능력 4종이라 네 바퀴를 돈다', { f: 'M', s: 26, c: C.a1, w: 820, al: 'c', lh: 130 });
  text(240, 760, '탐험(1·4), 전투(2), 성장(3)이 한 바퀴 안에 다 들어 있다. 보스 하나를 이기면 이야기도 한 걸음 나아간다.', { s: 25, w: 1584, lh: 145 });
  source('1·2·4: ' + BL.replace('그림: ', '') + ' · 3: 실제 능력 그림', 820);
  intent('막힌 길을 먼저 보여 주고 열쇠는 보스에게서 받게 했다. 같은 고리를 돌아도 매번 새 구역과 새 이야기가 열린다.', C.a1);
  foot('게임 소개 · 2');
});

// 프롤로그
add('프롤로그', () => {
  gauge(null, C.sub);
  head('게임 소개 · 프롤로그', '300년 전, 부풀린 장부가 마지막 고래를 묶었다', C.ink);
  const steps = [
    ['아주 오래전', '고래는 여러 마리였다.\n고래들이 나눠 주는\n온기로 유리 도시\n펠라고스가 시작됐다.'],
    ['그 뒤 수백 년', '원로회가 온기관을 꽂아\n몫보다 많이 꺼냈다.\n고래가 죽으면 다음\n고래로 옮겨 갔다.'],
    ['300년 전', '마지막 고래\n오르카노스만 남았다.\n도시 전체의 몫이 몰려\n온기가 줄어들었다.'],
    ['대동결의 밤', '원로회의 부풀린 장부를\n의장 아우렐이 믿었다.\n고래를 사슬로 묶고\n노래를 셋으로 찢었다.'],
    ['같은 밤', '묶인 고래가 폭주했다.\n재우러 내려간 어린\n합창 잠수부대가 거의\n전멸했다.'],
    ['지금', '남은 온기는 5년 치.\n해구에 버려졌던\n제0호가 300년 만에\n깨어난다.'],
  ];
  const PIC = ['z01_corridor_far_band.jpg', 'banner_850_mausoleum.jpg', 'boss_orcanos.jpg', 'boss_aurel.jpg', 'banner_1200_trench.jpg', 'cut_pilgrim.png'];
  const y = 520;
  line(240, y, 1824, y, C.ink, 1.5);
  steps.forEach(([k, v], i) => {
    const x = 240 + i * 268;
    const last = i === steps.length - 1;
    if (PIC[i].startsWith('cut_')) figure(PIC[i], x, 236, 244, 200); else cover(PIC[i], x, 236, 244, 200);
    rect(x, y - 10, last ? 6 : 1.5, 20, last ? C.a3 : C.ink);
    text(x, y - 60, k, { f: 'M', s: 26, c: last ? C.a3 : C.sub, w: 244, lh: 130 });
    text(x, y + 26, v, { s: 22, w: 266, lh: 150, f: last ? 'M' : 'R' });
  });
  // 물음 넷: 4만 명은 누구인가, 72시간은 사실인가, 노래는 무엇인가, 왜 찢었나
  const QA = [
    ['4만 주민', '사람은 나오지 않는다. 주 종족 골각족을 비롯해 투구게족·소라게족 같은 심해 생물 종족이 산다.'],
    ['장부의 72시간', '"72시간 안에 4만 명이 얼어 죽는다." 고래가 식어 간 것은 사실이고, 기한과 \'다른 길은 없다\'는 말은 핑계다.'],
    ['고래의 노래', '고래의 삶을 이끄는 네 화음. 자장가(잠)·찬가(빛)·만가(죽음)·첫 숨결(탄생).'],
    ['왜 찢었나', '셋을 찢어 가두면 고래는 잠들지도 죽지도 못한 채 온기를 계속 낸다. 남은 첫 숨결(제4화음)은 제0호에게 갔다.'],
  ];
  QA.forEach(([k, v], i) => {
    const yy = 700 + i * 46;
    text(240, yy, k, { f: 'M', s: 22, c: C.sub, w: 180, lh: 140 });
    text(430, yy - 1, v, { s: 23, w: 1394, lh: 140 });
  });
  intent('72시간을 반은 사실, 반은 핑계로 두었다. 원로회의 말이 그럴듯하게 들려야 플레이어도 한 번은 믿는다.', C.ink);
  foot('게임 소개 · 3');
});

// 게임 규모: 숫자 하나에 장 하나
function scaleHead(sub, title) {
  gauge(null, C.a1);
  head('게임 규모 · ' + sub, title, C.a1);
}
function scaleFoot(t) {
  intent(t, C.a1, 240, 1584, 900, '정리');
  foot('게임 규모 · 1');
}
// 먹색 바탕 위에 그림 한 장 (누끼는 발끝을 아래에, 배경 있는 그림은 가운데)
function tile(file, x, y, w, h) {
  rect(x, y, w, h, C.stage);
  if (file.includes('cut_')) stand(file, x + 4, y + 4, w - 8, h - 4); else img(file, x + 3, y + 3, w - 6, h - 6);
}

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

// 악당: 원로회 셋이 무엇을 하고 무슨 말을 하는지
add('악당 원로회', () => {
  gauge(null, C.a1);
  head('게임 소개 · 악당', '악당은 원로회 셋. 우리가 사는 5년이면 충분하다고 한다', C.a1);
  const P = [
    ['share', '헥사 원로장', '(가칭)', '온기의 몫을 정한다', '다정한 어른의 말투로\n제0호에게 희생을 부탁한다'],
    ['ledger', '장부 원로', '', '숫자를 적는다', '300년 전 장부에\n\'72시간\'을 써 넣었다'],
    ['pipe', '배관 원로', '', '온기를 보낼 곳을 정한다', '항구로 갈 온기를\n원로들의 온실로 돌렸다'],
  ];
  P.forEach(([m, n, tag, role, did], i) => {
    const x = 240 + i * 312, w = 288;
    elderMark(m, x, 236, w, 250);
    rect(x - 3, 233, w + 6, 256, null, { s: C.a3, sw: 4 });
    text(x, 506, n, { f: 'GB', s: 38, w: 210, lh: 125 });
    if (tag) text(x + 204, 518, tag, { s: 21, c: C.sub, w: 84, lh: 130 });
    text(x, 562, role, { f: 'M', s: 25, c: C.a3, w, lh: 130 });
    text(x, 604, did, { s: 24, w: 300, lh: 140 });
  });
  text(240, 692, '셋 모두 아주 오래 사는 유리해면족이라 300년 전 그 사람들이 지금도 같은 자리에 있다.\n그림은 상징 문양 (원화 제작 전)', { s: 21, c: C.sub, w: 912, lh: 140 });
  rect(1200, 233, 624, 512, C.win);
  text(1236, 262, '헥사 원로장이 심장 앞에서 하는 말', { f: 'M', s: 23, c: 'F2BD54', w: 552, lh: 130 });
  ['"남은 온기는 5년 치.\n우리가 사는 동안은 충분하다."', '"그다음? 그건 그때 사는\n아이들이 정할 일이지."', '"그래, 다른 길은 있었다.\n우리 온실이 식는 길이었지."'].forEach((q, i) => {
    text(1236, 318 + i * 116, q, { f: 'GB', s: 34, c: C.ivory, w: 560, lh: 120 });
  });
  text(1236, 676, '셋째 말은 해구 무덤의 실측 기록을 찾은 사람만 듣는다', { s: 21, c: C.ivorySub, w: 560, lh: 130 });
  line(240, 772, 1824, 772, C.faint, 1);
  [['평의회와 다르다', '아우렐(의장)·펠라기아·네레아는 결정을 실행한 평의회 사제다. 원로회는 그 뒤에서 몫을 정하고 장부를 쥔다.'],
    ['아직 문서 단계', '원로회가 나오는 3.0 이야기는 2026년 12월 22일 문서로 확정했다. 게임에는 아직 들어가지 않았다.']].forEach(([k, v], i) => {
    text(240, 788 + i * 46, k, { f: 'M', s: 22, c: C.sub, w: 200, lh: 140 });
    text(450, 787 + i * 46, v, { s: 23, w: 1374, lh: 140 });
  });
  intent('원로회와는 싸우지 않는다. 엔딩을 고르기 직전 대화로 맞선다.\n칼로 이기는 대신, 그 요구에 어떻게 답할지를 고르게 했다.', C.a1);
  foot('게임 소개 · 0');
});

// 같은 늙은 세대, 갈라진 길: 세대 싸움으로 읽히지 않게
add('갈라진 길', () => {
  gauge(null, C.a1);
  head('게임 소개 · 악당을 가르는 기준', '같은 늙은 세대, 갈라진 길. 기준은 \'몫을 정하는 자리\'다', C.a1);
  text(240, 226, '원로회', { f: 'M', s: 26, c: C.a3, w: 500, lh: 130 });
  text(900, 226, '다른 길을 간 어른', { f: 'M', s: 26, c: C.a2, w: 700, lh: 130 });
  line(240, 268, 824, 268, C.a3, 3); line(900, 268, 1824, 268, C.a2, 3);
  [['share', '따뜻한 온실에 앉아\n몫을 정한다', 'cut_orphe.png', '오르페', '추운 항구에 남아 발광 플랑크톤을 기른다.\n제0호에게 작살 세검을 건넨다'],
    ['ledger', '"다른 길은 없다"고\n말한다', 'boss_nerea.jpg', '네레아', '고래를 묶는 일에 유일하게 반대했다.\n다음 길을 여는 고래 음파를 건넨다'],
    ['pipe', '남에게 사슬을\n만들게 한다', 'cut_bron.png', '브론', '강요받아 사슬을 만들었지만,\n그 사슬을 끊을 도끼를 300년 동안 벼렸다']].forEach(([m, a, f, n, b], i) => {
    const y = 288 + i * 166;
    elderMark(m, 240, y, 150, 146);
    text(420, y + 34, a, { s: 28, w: 404, lh: 140 });
    line(824, y + 73, 872, y + 73, C.sub, 2); tri(884, y + 73, 0, 18, C.sub);
    if (f.startsWith('cut_')) figure(f, 900, y, 210, 146); else { rect(900, y, 210, 146, C.stage); cover(f, 900, y, 210, 146); }
    text(1144, y + 8, n, { f: 'GB', s: 38, w: 400, lh: 120 });
    text(1144, y + 64, b, { s: 25, w: 680, lh: 140 });
    line(240, y + 156, 1824, y + 156, C.faint, 1);
  });
  rect(240, 806, 4, 48, C.a2);
  text(264, 808, '"늙었다고 다 그 온실에 앉아 있는 건 아니야."', { f: 'GB', s: 32, w: 1000, lh: 130 });
  text(872, 818, '오르페', { s: 23, c: C.sub, w: 300, lh: 130 });
  text(1424, 818, '왼쪽 문양: 원화 제작 전', { s: 19, c: C.sub, w: 400, al: 'r', lh: 130 });
  intent('늙은 세대 전체가 악당으로 읽히지 않게, 주인공을 돕는 어른 셋을 나란히 세웠다.\n속은 의장 아우렐도 원로들과 같은 종족이다.', C.a1);
  foot('게임 소개 · 0');
});

// ── 이야기 (줄거리를 처음부터 끝까지 이어서 보여 준다. 스토리 인계서 §3 순서) ──
add('부 이야기', () => section(1, [['줄거리 한눈에', '줄거리'], ['1막 깨어남', '1막'], ['2막 따뜻한 온실과 첫 봉인', '2막'], ['3막 장부를 쥔 자들', '3막'], ['4막 진실과 선택', '4막'], ['플레이어가 알게 되는 순서', '반전 구조']], 'banner_850_mausoleum.jpg'));
add('줄거리', () => {
  gauge(null, C.a1);
  head('이야기 · 줄거리 한눈에', '세 봉인을 풀며 내려간 잠수부가, 고래를 짜낸 원로회의 요구에 답한다', C.a1);
  const A = [['1막 깨어남', C.a1, 2], ['2막 온실과\n첫 봉인', C.a3, 2], ['3막 장부를\n쥔 자들', C.a4, 3], ['4막 진실과\n선택', C.a5, 3]];
  const S = [
    ['0m', '등대 항구', '추운 항구에서 제0호가 깨어난다. 세레나가 제4화음을 알아보고, 오르페가 작살 세검을 준다'],
    ['-150m', '균열된 유리 회랑', '코넬과 동족 카일을 만난다. 노틸라크를 풀어 주고 조류 대시를 얻는다'],
    ['-350m', '발광 안개 온실', '따뜻한 원로들이 다정하게 맞는다. 코랄리아가 오해해 막아선다. 산호 쌍단검을 얻는다'],
    ['-420m', '안개 해파리 협곡', '첫 봉인 펠라기아를 풀어 준다. 싸움 중 카일이 고백하고 항구로 돌아간다'],
    ['-580m', '열수 단조소', '브론이 사슬을 주문한 쪽은 원로회였다고 말하고, 그 사슬을 끊을 수압 도끼를 건넨다'],
    ['-580m', '소금비 대성당', '원로회의 장부를 믿고 고래를 묶은 아우렐을 풀어 준다. 배수관에 제17호가 있다(히든)'],
    ['-850m', '고래 낙하 영묘', '네레아를 풀어 주고 고래 음파를 얻는다. 뼈의 구멍은 원로회가 먼저 짜내고 버린 흔적이다'],
    ['-1,200m', '거짓 벽 너머 (선택)', '잠수부대 무덤의 실측 기록이 장부와 다르다. 제0호는 자신도 그 부대였음을 안다'],
    ['-1,200m', '심장문', '코랄리아와 최종 결전. 진실을 안 채 이기면 공명 음차를 받는다'],
    ['-1,200m', '심장 성소', '오르카노스와 싸운 뒤, 헥사 원로장(가칭)의 요구에 답하며 엔딩 A·B·C 가운데 하나를 고른다'],
  ];
  const y0 = 250, rh = 60;
  line(240, y0, 1824, y0, C.ink, 1.5);
  let k = 0;
  A.forEach(([n, col, cnt]) => {
    const top = y0 + 8 + k * rh, h = cnt * rh - 16;
    rect(240, top, 6, h, col);
    text(262, top + (h - n.split('\n').length * 31) / 2, n, { f: 'M', s: 23, c: col, w: 150, lh: 135 });
    for (let j = 0; j < cnt; j++, k++) {
      const [d, place, ev] = S[k], y = y0 + 16 + k * rh;
      text(430, y, String(k + 1), { f: 'GB', s: 24, c: C.sub, w: 40, lh: 120 });
      text(476, y, d, { f: 'M', s: 22, c: ZONE[d] || C.ink, w: 110, lh: 125 });
      text(596, y, place, { f: 'M', s: 22, w: 260, lh: 125 });
      text(866, y, ev, { s: 22, w: 958, lh: 125 });
      line(430, y0 + (k + 1) * rh, 1824, y0 + (k + 1) * rh, j === cnt - 1 ? C.ink : C.faint, j === cnt - 1 ? 1.5 : 1);
    }
  });
  intent('수심이 곧 이야기의 진행이다. 내려갈수록 원로회의 장부가 틀렸다는 단서가 쌓이고, 맨 아래에서 원로장을 만난다.\n이 이야기(3.0)는 문서로 확정한 단계이고, 게임에는 아직 들어가지 않았다.', C.a1, 240, 1584, 900, '정리');
  foot('이야기 · 1');
});
// 막 하나: 장면 그림 3칸 + 일어나는 일 + 이 막이 끝나면 아는 것 / 아직 모르는 것
function storyAct(o) {
  gauge(o.depth, o.ac);
  head('이야기 · ' + o.act, o.title, o.ac);
  o.pics.forEach(([f, cap], i) => {
    const x = 240 + i * 538, w = 510, h = 270;
    if (f.startsWith('cut_')) figure(f, x, 246, w, h);
    else if (f.startsWith('bl_')) panel(f, x, 246, w, h);
    else { rect(x, 246, w, h, C.stage); cover(f, x, 246, w, h); }
    text(x, 526, cap, { s: 20, c: C.sub, w, lh: 125 });
  });
  let y = 578;
  o.beats.forEach((b, i) => {
    text(240, y, String(i + 1), { f: 'GB', s: 26, c: o.ac, w: 36, lh: 120 });
    y = text(284, y, b, { s: 22, w: 900, lh: 140 }) + 10;
  });
  line(1230, 578, 1230, 872, C.faint, 1.5);
  text(1260, 578, '이 막이 끝나면 아는 것', { f: 'M', s: 21, c: C.sub, w: 564, lh: 130 });
  const ny = text(1260, 612, o.know, { s: 23, w: 564, lh: 140 });
  text(1260, ny + 22, '아직 모르는 것', { f: 'M', s: 21, c: C.a3, w: 564, lh: 130 });
  text(1260, ny + 56, o.unknown, { s: 23, c: C.a3, w: 564, lh: 140 });
  intent(o.intent, o.ac);
  foot('이야기 · 1');
}
add('1막', () => storyAct({
  act: '1막 깨어남 (0m ~ -150m)', depth: '0m', ac: C.a1,
  title: '기억도 목소리도 없이 깨어난 잠수부가, 첫 희생자를 풀어 준다',
  pics: [['z00_harbor_far_band.jpg', '0m 등대 항구. 300년 뒤 제0호가 깨어난다'], ['cut_serena.png', '세레나가 가슴의 빛을 제4화음이라 알아본다'], ['cut_nautilarch_f1.png', '노틸라크: 산 채로 수문이 된 짐승']],
  beats: [
    '300년 뒤 추운 등대 항구. 제0호가 기억도 목소리도 없이 깨어난다.',
    '서고의 세레나가 제0호 가슴의 빛을 제4화음이라 알아보고,\n오르페가 작살 세검을 쥐여 준다.',
    '-150m 회랑에서 지도 상인 코넬과 동족 카일을 만난다.\n카일은 300년 전 일을 기억하지 못한다고 말한다.',
    '수문에 묶인 노틸라크를 쓰러뜨리자 빈 갑옷에서 작은 앵무조개가\n빠져나간다. 조류 대시를 얻어 더 깊이 내려간다.',
  ],
  know: '도시는 늙은 고래의 온기로 사는데, 항구는 춥다.\n제0호에게는 남에게 없는 화음이 있다.',
  unknown: '제0호가 누구였는지.\n카일이 거짓말을 하고 있다는 것.',
  intent: '첫 보스부터 "쓰러뜨린 적이 사실은 피해자"라는 이 게임의 읽는 법을 보여 준다.',
}));
add('2막', () => storyAct({
  act: '2막 따뜻한 온실과 첫 봉인 (-350m ~ -420m)', depth: '-350m', ac: C.a3,
  title: '온실의 원로들은 친절하다. 첫 봉인 앞에서 카일이 고백한다',
  pics: [['cut_coralia.png', '코랄리아: 제0호를 평의회 잠수부로 오해한다'], ['boss_pelagia.jpg', '펠라기아: 첫 봉인, 자장가를 품었다'], ['cut_kyle.png', '카일: "스승님 봉인 밸브, 내가 잠갔어."']],
  beats: [
    '-350m 온실. 유리벽 안쪽의 원로들이 제0호를 다정하게 맞는다.\n"어린 잠수부가 돌아왔구나. 추웠지? 이리 와 쬐렴."',
    '원로회를 감시하던 코랄리아가 제0호를 고래를 다시 묶을 잠수부로\n오해한다. 싸운 뒤 물러나고 산호 쌍단검이 남는다.',
    '-420m 협곡. 자장가를 품은 펠라기아는 배신을 알면서도\n봉인을 받아들인 수호자다.',
    '싸움 중 카일이 뛰어들어 밸브를 거꾸로 돌리며 고백한다.\n펠라기아는 그를 용서하고 떠나고, 해파리 활공이 열린다.',
  ],
  know: '봉인은 고래의 노래를 찢어 가둔 것이다.\n봉인을 풀면 노래가 하나씩 돌아온다.',
  unknown: '온실만 따뜻한 이유.\n누가, 왜 노래를 찢었는지.',
  intent: '악당을 처음에는 가장 친절한 어른으로 보여 준다. 추운 항구를 지나온 플레이어가 온실의 온기를 고맙게 느끼게 했다.',
}));
add('3막', () => storyAct({
  act: '3막 장부를 쥔 자들 (-580m ~ -850m)', depth: '-580m', ac: C.a4,
  title: '장부를 쥔 자들. 만나는 사람마다 원로회를 가리킨다',
  pics: [['cut_bron.png', '브론: 강요받아 사슬을 만든 대장장이'], ['boss_aurel.jpg', '아우렐: 장부를 믿고 고래를 묶은 의장'], ['boss_nerea.jpg', '네레아: 유일하게 결박에 반대한 사제']],
  beats: [
    '-580m 단조소. 브론이 사슬을 끊을 수압 도끼를 건넨다.\n"사슬을 주문한 건 원로들이었지. 벼린 건 나고."',
    '대성당에서 아우렐을 풀어 준다.\n"72시간… 원로들이 내민 장부를 의심하지 않았다."',
    '대성당 배수관에서 옛 전우 제17호를 만난다(히든).\n그가 남긴 인식표가 제0호의 정체를 가리킨다.',
    '-850m 영묘. 네레아를 풀어 주고 고래 음파를 얻는다. 고래 뼈마다\n온기관 구멍이 있다. 비석은 "작은 박동이 하나 더 있었다"고 전한다.',
  ],
  know: '\'72시간\'은 원로들이 내민 숫자다. 영묘의 고래들은\n원로회가 짜내고 버렸다. 어린 고래가 잠들어 있다.',
  unknown: '다른 길이 있었다는 증거.\n제0호 자신도 그날의 일부였다는 것.',
  intent: '사슬을 만든 사람, 묶은 사람, 반대한 사람의 말이 한곳으로 모이게 했다.\n아우렐은 속았지만, 고래를 묶은 책임은 그대로 남는다.',
}));
add('4막', () => storyAct({
  act: '4막 진실과 선택 (-1,200m)', depth: '-1,200m', ac: C.a5,
  title: '버려졌던 아이가 원로장의 요구에 답한다',
  pics: [['emblem_chorus.png', '해구 무덤: 함께 쓰러진 동료들 (상징 문양)'], ['boss_orcanos.jpg', '오르카노스: 묶인 채 300년을 앓은 고래'], ['ending_c.png', '엔딩 C: 노래가 어린 고래에게 간다']],
  beats: [
    '-1,200m 해구. 음파로 거짓 벽을 열면 잠수부대 무덤이 나온다(선택).\n실측 기록은 다른 길이 있었다고 말한다. 제0호도 그 부대였다.',
    '심장문에서 코랄리아와 최종 결전. 진실을 안 채 이기면\n그녀가 뿔을 꺾어 만든 공명 음차를 건넨다.',
    '심장 앞에서 헥사 원로장(가칭)이 말한다.\n"애썼다, 아이야. 이제 네 노래만 남겨 주면 된다."',
    '선택. A는 희생이 다음 세대로 넘어간다. B는 짜내기가 끝나지만 어린\n고래가 깨어나지 못한다. C는 진실과 음차가 있어야 열린다.',
  ],
  know: '원로들에게는 5년이면 충분하다.\n그 뒤의 값은 다음 세대가 치른다.',
  unknown: '없다. 이제 고르는 일만 남았다.',
  intent: '진실을 찾은 사람만 세 번째 길을 고른다.\n"4만의 내일은 누가 책임지나"라는 아우렐의 질문에, 진엔딩은 "모두가 나눠서"로 답한다.',
}));
add('반전 구조', () => {
  gauge(null, C.a1);
  head('이야기 · 플레이어가 알게 되는 순서', '막마다 믿고 있던 것이 하나씩 뒤집힌다', C.a1);
  const X = [240, 360, 860, 1620], W = [110, 470, 730, 204];
  ['막', '처음엔 이렇게 믿는다', '실제로는', '드러나는 장'].forEach((h, i) => text(X[i], 246, h, { s: 21, c: C.sub, w: W[i], lh: 130, al: i === 3 ? 'r' : 'l' }));
  line(240, 280, 1824, 280, C.ink, 1.5);
  const T = [
    ['1막', '노틸라크는 길을 막는 괴물이다', '산 채로 수문이 된 피해자다', '노틸라크 패턴', C.a1],
    ['2막', '카일은 기억을 잃은 동족이다', '스승의 밸브를 잠갔고, 그 일을 숨겼다', '카일의 고백', C.a3],
    ['2막', '코랄리아는 길을 막는 적이다', '고래를 편히 보내려는 면역체다. 제0호를 오해했다', '코랄리아', C.a3],
    ['3막', '고래를 묶은 아우렐이 악당이다', '원로회의 장부를 믿고 죄를 혼자 뒤집어쓴 사람이다', '아우렐', C.a4],
    ['3막', '영묘의 고래들은 늙어 죽었다', '원로회가 먼저 짜내고 버렸다', '네레아', C.a4],
    ['4막', '72시간 안에 다른 길은 없었다', '있었다. 원로들의 온실이 식는 길이었다', '침묵의 합창', C.a5],
    ['4막', '온실의 원로들은 친절한 어른이다', '자기들이 사는 5년만 따뜻하면 된다는 사람들이다', '최종전 구조', C.a5],
  ];
  T.forEach(([a, b, c, ref, col], i) => {
    const y = 288 + i * 84;
    text(X[0], y + 24, a, { f: 'M', s: 24, c: col, w: W[0], lh: 130 });
    text(X[1], y + 24, b, { s: 24, w: W[1], lh: 140 });
    text(X[2] - 46, y + 24, '→', { s: 24, c: col, w: 40, lh: 130 });
    text(X[2], y + 24, c, { f: 'M', s: 24, w: W[2], lh: 140 });
    text(X[3], y + 24, pg(ref) + '장', { s: 22, c: C.sub, w: W[3], al: 'r', lh: 130 });
    line(240, y + 84, 1824, y + 84, C.faint, 1);
  });
  intent('정보를 한꺼번에 주지 않고 막마다 뒤집었다. 원로회가 악당이라는 것은 누구나 알게 된다.\n다른 길이 있었다는 증거는 8단계 무덤을 찾아낸 사람만 보고, 그 사람에게만 엔딩 C가 열린다.', C.a1);
  foot('이야기 · 1');
});

add('부 규모', () => section(2, [['방 32개', '규모 방'], ['보스 6 + 히든 1', '규모 보스'], ['이동 능력 4종', '규모 이동'], ['막힌 길과 열린 길', '막힌 길'], ['무기 5종', '규모 무기'], ['밸런스 수치', '밸런스 주인공'], ['엔딩 3갈래', '규모 엔딩']], 'banner_580_forge_cathedral.jpg'));
add('규모 방', () => {
  scaleHead('방', '32방 지도. 관문 넷이 있고, 이동 능력 넷이 하나씩 연다');
  // 방 하나 = 칸 하나. 종류: b 보스방, h 숨은 것, g 이동 능력 관문, 나머지 보통 방 (월드 2.0 흐름도 기준, 지나가는 순서대로)
  const R = [
    ['0m', '등대 항구', [['z00_01', '깨어남'], ['z00_02', '항구 마을']]],
    ['-150m', '유리 회랑', [['z01_01', '입구'], ['z01_02', '허브 · 봉인문'], ['z01_03', '쉼터 · 벤치'], ['z01_04', '회랑'], ['z01_05', '노틸라크', 'b'], ['z01_06', '허브 지름길']]],
    ['-350m', '발광 안개 온실', [['z04_01', '대시 관문', 'g'], ['z04_02', '해초 수관'], ['z04_03', '쉼터 · 벤치'], ['z04_04', '코랄리아 1차', 'b']]],
    ['-420m', '해파리 협곡', [['z05_01', '지름길 레버'], ['z05_02', '닻 대검', 'h'], ['z05_03', '봉인 전실'], ['z05_04', '펠라기아', 'b']]],
    ['-580m', '단조소 · 대성당', [['z11_01', '열수 수직로'], ['z11_02', '브론 · 도끼'], ['z11_03', '허브 지름길'], ['z08_01', '활공 관문', 'g'], ['z08_02', '제17호', 'h'], ['z08_03', '대성당'], ['z08_04', '아우렐', 'b'], ['z11_04', '하층 갱도']]],
    ['-850m', '고래 낙하 영묘', [['z09_01', '도약 관문', 'g'], ['z09_02', '쉼터 · 벤치'], ['z09_03', '복선 비석'], ['z09_04', '네레아', 'b']]],
    ['-1,200m', '침묵의 해구', [['z13_01', '심연 계단'], ['z13_02', '거짓 벽 · 음파', 'g'], ['z13_03', '코랄리아 2차', 'b'], ['z13_04', '오르카노스', 'b']]],
  ];
  const X0 = 520, BW = 150, BH = 66, GX = 12, STEP = 88;
  R.forEach(([d, n, rooms], i) => {
    const y = 246 + i * STEP, col = ZONE[d];
    text(240, y + 4, d, { f: 'M', s: 26, c: col, w: 260, lh: 120 });
    text(240, y + 38, n + ' · ' + rooms.length, { s: 20, c: C.sub, w: 270, lh: 120 });
    rooms.forEach(([id, t, k], j) => {
      const x = X0 + j * (BW + GX);
      if (j) line(x - GX, y + BH / 2, x, y + BH / 2, C.ink, 1.5);
      if (k === 'b') rect(x, y, BW, BH, col);
      else rect(x, y, BW, BH, C.paper, { s: k === 'g' ? C.a1 : col, sw: k === 'g' ? 4 : 1.5 });
      if (k === 'h') [[x, y, x + BW, y], [x, y + BH, x + BW, y + BH], [x, y, x, y + BH], [x + BW, y, x + BW, y + BH]].forEach(p => line(...p, C.paper, 3, true));
      const tc = k === 'b' ? C.ivory : k === 'g' ? C.a1 : C.ink;
      text(x + 10, y + 6, id, { s: 16, c: k === 'b' ? C.ivory : C.sub, w: BW - 16, lh: 120 });
      text(x + 10, y + 30, t, { f: k ? 'M' : 'R', s: 21, c: tc, w: BW - 14, lh: 125 });
    });
    if (i < R.length - 1) line(X0 + BW / 2, y + BH, X0 + BW / 2, y + STEP, C.faint, 1.5); // 아래 구간으로
  });
  // 읽는 법
  const ly = 864;
  rect(240, ly, 40, 26, ZONE['-150m']); text(292, ly, '보스방', { s: 21, w: 120, lh: 125 });
  rect(420, ly, 40, 26, C.paper, { s: C.a1, sw: 4 }); text(472, ly, '이동 능력이 있어야 지나가는 관문', { s: 21, c: C.a1, w: 380, lh: 125 });
  rect(860, ly, 40, 26, C.paper, { s: C.ink, sw: 1.5 }); [[860, ly, 900, ly], [860, ly + 26, 900, ly + 26], [860, ly, 860, ly + 26], [900, ly, 900, ly + 26]].forEach(p => line(...p, C.paper, 3, true));
  text(912, ly, '숨은 무기 · 숨은 보스', { s: 21, w: 300, lh: 125 });
  scaleFoot('2 + 6 + 4 + 4 + 8 + 4 + 4 = 32방. 관문 넷이 이동 능력 넷과 짝을 이룬다.\n협곡은 온실의 아래층이라, 구역으로 세면 항구 + 5구역이다.');
});

add('규모 보스', () => {
  scaleHead('보스', '보스 6 + 히든 1. 내려가며 만나고 마지막은 오르카노스');
  const B = [['-150m', '노틸라크', 'th_cut_nautilarch_f1.png', '조류 대시'], ['-350m', '코랄리아', 'th_cut_coralia.png', '산호 쌍단검'], ['-420m', '펠라기아', 'th_boss_pelagia.jpg', '해파리 활공'], ['-580m', '아우렐', 'th_boss_aurel.jpg', '부력 도약'], ['-580m', '제17호', 'th_emblem_17.png', '히든 보스'], ['-850m', '네레아', 'th_boss_nerea.jpg', '고래 음파\n심해종 망치']];
  B.forEach(([d, n, f, r], i) => {
    const x = 240 + i * 186, y = 250 + i * 34;
    text(x, y, d, { f: 'M', s: 24, c: C.sub, w: 174, lh: 130 });
    tile(f, x, y + 40, 174, 260);
    if (n === '제17호') [[x, y + 40, x + 174, y + 40], [x, y + 300, x + 174, y + 300], [x, y + 40, x, y + 300], [x + 174, y + 40, x + 174, y + 300]].forEach(p => line(...p, C.a1, 3, true));
    text(x, y + 312, n, { f: 'M', s: 29, w: 180, lh: 130 });
    text(x, y + 356, r, { s: 22, c: C.sub, w: 180, lh: 135 });
  });
  text(1370, 250, '-1,200m · 마지막', { f: 'M', s: 26, c: C.a1, w: 454, lh: 130 });
  cover('boss_orcanos.jpg', 1370, 290, 454, 490);
  text(1370, 792, '오르카노스', { f: 'M', s: 36, w: 454, lh: 130 });
  text(1370, 844, '앞에서 코랄리아와 두 번째 대결', { s: 22, c: C.sub, w: 454, lh: 135 });
  scaleFoot('정식 보스 6 + 숨은 보스 1. 아래 글은 이겨서 얻는 것');
});

add('규모 이동', () => {
  scaleHead('이동 능력', '이동 능력 4종. 보스를 이기면 막힌 길이 열린다');
  const A = [['조류 대시', 'th_cut_nautilarch_f1.png', '노틸라크', '-150m'], ['해파리 활공', 'th_boss_pelagia.jpg', '펠라기아', '-420m'], ['부력 도약', 'th_boss_aurel.jpg', '아우렐', '-580m'], ['고래 음파', 'th_boss_nerea.jpg', '네레아', '-850m']];
  A.forEach(([n, f, bn, d], i) => {
    const x = 240 + i * 406, w = 366;
    text(x, 250, `${i + 1}번째 열쇠 · ${d}`, { f: 'M', s: 28, c: C.sub, w, lh: 130 });
    img(['ability_current_dash', 'ability_jelly_glide', 'ability_buoyancy_jump', 'ability_whale_sonar'][i] + '.png', x, 298, w, 380);
    text(x, 694, n, { f: 'GB', s: 44, w, lh: 130 });
    line(x, 766, x + w, 766, C.faint, 1.5);
    tile(f, x, 782, 96, 98);
    text(x + 118, 794, '이 보스에게서', { s: 22, c: C.sub, w: 230, lh: 130 });
    text(x + 118, 830, bn, { f: 'M', s: 30, w: 230, lh: 130 });
    if (i < 3) text(x + w - 6, 462, '→', { s: 36, c: C.sub, w: 52, al: 'c', lh: 130 });
  });
  scaleFoot('순서가 곧 진행 순서다');
});

// 막힌 길과 열린 길: 이동 능력 넷을 전·후 그림 한 쌍씩
add('막힌 길', () => {
  scaleHead('막힌 길과 열린 길', '능력 하나가 관문 하나를 연다. 없을 때와 있을 때를 나란히 놓았다');
  const P = [
    ['조류 대시', '-350m 온실 관문', 'dash', '낮은 틈에서 물살이 뿜어 밀려난다', '대시로 물살을 뚫고 들어간다'],
    ['해파리 활공', '-580m 대성당 입구', 'glide', '넓은 협곡. 점프로는 떨어진다', '해파리 갓을 펴고 건너간다'],
    ['부력 도약', '-850m 갈비뼈 입구', 'jump', '아치가 높아 한 번 뛰면 모자란다', '공중에서 한 번 더 뛴다'],
    ['고래 음파', '-1,200m 거짓 벽', 'sonar', '금 간 바위벽. 그냥 벽처럼 보인다', '무너진 벽 뒤에 잠수부대 무덤'],
  ];
  const w = 362, h = 204;
  P.forEach(([n, where, f, a, b], i) => {
    const x = 240 + (i % 2) * 808, y = 240 + Math.floor(i / 2) * 318;
    text(x, y, n, { f: 'GB', s: 32, w: 300, lh: 120 });
    text(x + 210, y + 10, where, { s: 21, c: C.sub, w: 500, lh: 120 });
    panel(`bl_move_${f}_before.jpg`, x, y + 50, w, h);
    panel(`bl_move_${f}_after.jpg`, x + w + 52, y + 50, w, h);
    tri(x + w + 40, y + 50 + h / 2, 0, 22, C.a1);
    [['없을 때', x, C.ink], ['있을 때', x + w + 52, C.a1]].forEach(([t, xx, c]) => { rect(xx, y + 50, 96, 32, c); text(xx, y + 55, t, { f: 'M', s: 18, c: C.ivory, w: 96, al: 'c', lh: 120 }); });
    text(x, y + h + 62, a, { s: 21, c: C.sub, w: w + 40, lh: 130 });
    text(x + w + 52, y + h + 62, b, { f: 'M', s: 21, c: C.a1, w: w + 40, lh: 130 });
  });
  source(BL, 868);
  scaleFoot('길을 먼저 보여 주고 열쇠는 나중에 준다. 능력이 없으면 보이기만 하고 지나갈 수 없다.');
});

add('규모 무기', () => {
  scaleHead('무기', '무기 5종. 가벼우면 자리 잡기, 무거우면 한 방');
  const P = [['작살 세검', '조류 끌기', 'th_cut_orphe.png', '오르페가 줌'], ['산호 쌍단검', '가시꽃', 'th_cut_coralia.png', '코랄리아 1차전'], ['수압 도끼', '열수 균열', 'th_cut_bron.png', '브론이 줌'], ['선박 닻 대검', '닻 소용돌이', null, '협곡 숨은 제단'], ['심해종 망치', '메아리 종', 'th_boss_nerea.jpg', '네레아 보상']];
  text(240, 250, '핵심 3', { f: 'M', s: 28, w: 300, lh: 130 });
  text(1206, 250, '히든 2', { f: 'M', s: 28, c: C.a1, w: 300, lh: 130 });
  line(1188, 254, 1188, 886, C.a1, 2);
  P.forEach(([n, m, f, src], i) => {
    const x = 240 + i * 314 + (i > 2 ? 24 : 0), w = 278;
    img('weapon_' + ['harpoon_rapier', 'coral_daggers', 'pressure_axe', 'anchor_greatsword', 'bell_hammer'][i] + '.png', x, 298, w, 420);
    text(x, 728, n, { f: 'M', s: 34, w, lh: 130 });
    text(x, 776, '모으기 · ' + m, { s: 24, c: C.sub, w, lh: 130 });
    if (f) tile(f, x, 816, 72, 68);
    else { rect(x, 816, 72, 68, C.stage); text(x, 828, '?', { f: 'GB', s: 32, c: C.ivory, w: 72, al: 'c', lh: 130 }); }
    text(x + 86, 836, src, { s: 22, w: 192, lh: 130 });
  });
  scaleFoot('핵심 3개를 먼저, 히든 2개를 오른쪽에. 무기는 벤치에서만 바꾼다');
});

// 밸런스 기준표: 지금 코드 값과 설계 문서 값을 채우고, 정하지 않은 값은 점선 빈칸으로 남긴다 (디렉터가 적는 칸)
function blank(x, y, w, h) {
  [[x, y, x + w, y], [x, y + h, x + w, y + h], [x, y, x, y + h], [x + w, y, x + w, y + h]].forEach(([a, b, c, d]) => line(a, b, c, d, C.a1, 1.5, 'dash'));
}
function balanceTable(cols, rows, y0, rh, right = 1824) {
  line(240, y0, right, y0, C.ink, 1.5);
  cols.forEach(([h, x, w]) => text(x, y0 + 14, h, { f: 'M', s: 21, c: C.sub, w, lh: 130 }));
  rows.forEach((r, i) => {
    const y = y0 + 58 + i * rh;
    line(240, y - 8, right, y - 8, i ? C.faint : C.ink, i ? 1 : 1.5);
    r.forEach((v, j) => {
      const [, x, w] = cols[j];
      if (v === null) blank(x, y - 2, w - 24, rh - 14);
      else text(x, y + 6, v, { f: j === 0 ? 'M' : 'R', s: j === 0 ? 24 : 22, c: v === '정하지 않음' ? C.a3 : C.ink, w: w - 20, lh: 130 });
    });
  });
}
add('밸런스 주인공', () => {
  scaleHead('밸런스 ① 주인공과 자원', '밸런스 기준표 ①. 주인공이 버티는 힘과, 싸우며 모으는 여력');
  balanceTable(
    [['항목', 240, 300], ['지금 값', 540, 420], ['어디서 온 값', 960, 300], ['확정 값 (디렉터)', 1260, 220]],
    [
      ['최대 체력', '5칸', '지금 코드', null],
      ['한 번 맞으면', '1칸 줄고, 1.05초 무적', '지금 코드', null],
      ['여력 최대치', '100', '지금 코드', null],
      ['여력 얻기', '평타 1타 +12 · 패링 성공 +20', '코드 · 전투 인계서', null],
      ['회복 (C 누르고 있기)', '여력 33으로 체력 1칸, 0.8초', '지금 코드', null],
      ['주문 한 번', '여력 33', '코드 · 전투 인계서', null],
      ['소금 수정 (돈)', '정하지 않음', '어디서 얼마나 얻나', null],
      ['지도 값 (코넬)', '정하지 않음', '대사에 \'80개\'가 나온다', null],
      ['무기 강화 (브론)', '정하지 않음', '단계 · 비용 · 오르는 폭', null],
      ['지면 잃는 것', '정하지 않음', '다시 시작할 곳 · 잃는 것', null],
    ], 236, 62, 1460);
  panel('bl_bal_pilgrim.jpg', 1500, 236, 324, 610);
  scaleFoot('위 여섯 줄은 지금 게임에 들어 있는 값이다. 붉은 글씨 넷은 아직 정하지 않았고, 정하면 점선 칸에 적는다.\n오른쪽 그림: 체력 5칸, 여력 막대, C로 회복하는 제0호 · ' + BL.replace('그림: ', ''));
});
add('밸런스 보스', () => {
  scaleHead('밸런스 ② 보스와 시간', '밸런스 기준표 ②. 보스 체력과, 한 판에 걸리는 시간');
  balanceTable(
    [['보스', 240, 240], ['체력 설계 (2페이즈)', 480, 250], ['지금 코드', 730, 130], ['예고 길이', 860, 190], ['목표 처치 시간', 1050, 205], ['지면 다시 시작', 1255, 205]],
    [
      ['노틸라크', '520 (260)', '520', '0.8~1.0초', null, null],
      ['코랄리아 1차', '640 (320)', '420', '0.6~0.7초', null, null],
      ['펠라기아', '720 (360)', '580', '0.6초 이상', null, null],
      ['아우렐', '정하지 않음', '680', '0.6초 이상', null, null],
      ['제17호 (히든)', '정하지 않음', '없음', '0.6초 이상', null, null],
      ['네레아', '정하지 않음', '760', '0.6초 이상', null, null],
      ['코랄리아 2차', '정하지 않음', '없음', '0.6초 이상', null, null],
      ['오르카노스', '정하지 않음', '1,050', '0.6초 이상', null, null],
    ], 236, 66, 1460);
  panel('bl_bal_boss.jpg', 1500, 236, 324, 588);
  text(240, 836, '기준: 평타만 쉬지 않고 쳐도 초당 86~100이라, 노틸라크(520)는 약 6초면 쓰러진다.\n실제 처치 시간은 예고와 빈틈이 몇 번 돌아오느냐로 정한다. 예고 0.6초 이상은 모든 보스 공통 규칙이다.', { s: 21, c: C.sub, w: 1584, lh: 140 });
  scaleFoot('설계값은 전투 인계서 1차(초반 세 보스)에서 왔다. 나머지 칸은 2차 인계서와 디렉터 결정으로 채운다.\n오른쪽 그림: 보스 체력 막대(금 눈금 = 2페이즈 시작)와 처치 시간 · ' + BL.replace('그림: ', ''));
});

add('규모 엔딩', () => {
  scaleHead('엔딩', '엔딩 3갈래. 심장 앞에서 고른다');
  cover('boss_orcanos.jpg', 240, 250, 560, 630);
  rect(240, 816, 560, 64, C.win);
  text(264, 828, '고래의 심장 앞', { f: 'M', s: 32, c: C.ivory, w: 512, lh: 130 });
  line(800, 565, 850, 565, C.ink, 3);
  line(850, 353, 850, 777, C.ink, 3);
  const Z = [['A', '영원한 온실', '조건 없음', '희생이 다음 세대로\n넘어간다'], ['B', '정직한 겨울', '조건 없음', '짜내기는 끝났지만\n미래에 건넨 것이 없다'], ['C', '새벽의 첫 숨결', '진실 각성 + 공명 음차', '말할 수 없던 미래 세대가\n목소리를 얻는다']];
  Z.forEach(([k, n, c, d], i) => {
    const y = 250 + i * 212, col = k === 'C' ? C.a5 : C.ink;
    line(850, y + 103, 896, y + 103, col, 3);
    img('ending_' + k.toLowerCase() + '.png', 900, y, 380, 206);
    text(1310, y + 16, k, { f: 'GB', s: 76, c: col, w: 80, lh: 120 });
    text(1400, y + 26, n, { f: 'M', s: 40, w: 424, lh: 130 });
    text(1400, y + 84, c, { s: 24, c: col, w: 424, lh: 130 });
    text(1400, y + 122, d, { s: 24, c: C.sub, w: 424, lh: 145 });
  });
  scaleFoot('세 결말을 \'누가 값을 치르는가\'로 나눴다');
});

add('규모 인물', () => {
  gauge(null, C.a1);
  head('게임 소개 · 등장인물', '등장인물 17명. 함께하는 여섯, 원로회 셋, 싸우는 여덟', C.a1);
  // 윗줄은 함께하는 인물, 아랫줄은 적대하는 보스(붉은 테두리). 각 줄 안에서 종족 무리로 묶는다
  const ALLY = [
    ['골각족', [['cut_pilgrim.png', '제0호', '주인공'], ['th_cut_kyle.png', '카일', '기술자']]],
    ['게 무리', [['th_cut_orphe.png', '오르페', '투구게'], ['th_cut_cornel.png', '코넬', '소라게']]],
    ['조개 · 고둥 무리', [['th_cut_bron.png', '브론', '비늘발고둥'], ['th_cut_serena.png', '세레나', '클리오네']]],
  ];
  const BOSS = [
    ['골각족 (보스)', [['th_emblem_17.png', '제17호', '히든 보스'], ['th_boss_nerea.jpg', '네레아', '장례사제'], ['th_emblem_chorus.png', '침묵의 합창', '최종전 3페이즈']]],
    ['조개 (보스)', [['th_cut_nautilarch_f1.png', '노틸라크', '앵무조개']]],
    ['산호 · 해파리 · 해면 (보스)', [['th_cut_coralia.png', '코랄리아', '산호 폴립'], ['th_boss_pelagia.jpg', '펠라기아', '홍해파리'], ['th_boss_aurel.jpg', '아우렐', '유리해면']]],
    ['고래 (보스)', [['th_boss_orcanos.jpg', '오르카노스', '최종 보스']]],
  ];
  // step: 칸 간격, tw: 칸 너비, gap: 무리 사이 (아랫줄은 8칸이라 좁힌다)
  const band = (groups, y, boss, step = 212, tw = 200, gap = 48) => {
    let x = 240;
    groups.forEach(([title, list]) => {
      text(x, y, title, { f: 'M', s: 26, c: boss ? C.a3 : C.ink, w: Math.max(200, list.length * step - (step - tw)), lh: 130 });
      list.forEach(([f, n, note], i) => {
        const tx = x + i * step;
        tile(f, tx, y + 40, tw, 188);
        if (boss) rect(tx, y + 40, tw, 188, null, { s: C.a3, sw: 4 });
        text(tx, y + 236, n, { f: 'M', s: 26, w: tw, lh: 130 });
        text(tx, y + 270, note, { s: 21, c: C.sub, w: tw, lh: 120 });
      });
      x += list.length * step - (step - tw) + gap;
    });
  };
  band(ALLY, 250, false, 160, 150, 34);
  // 맞서지만 싸우지 않는 셋: 원화 전이라 상징 문양
  line(1272, 254, 1272, 548, C.faint, 1.5);
  text(1296, 250, '원로회 (악당 · 싸우지 않음)', { f: 'M', s: 26, c: C.a3, w: 528, lh: 130 });
  [['share', '헥사 원로장', '(가칭) 몫을 정함'], ['ledger', '장부 원로', '숫자를 적음'], ['pipe', '배관 원로', '온기를 돌림']].forEach(([m, n, note], i) => {
    const x = 1298 + i * 178;
    elderMark(m, x, 290, 168, 188);
    rect(x, 290, 168, 188, null, { s: C.a3, sw: 4 });
    text(x, 486, n, { f: 'M', s: 26, w: 176, lh: 130 });
    text(x, 520, note, { s: 21, c: C.sub, w: 176, lh: 120 });
  });
  line(240, 566, 1824, 566, C.a3, 2);
  band(BOSS, 582, true, 186, 176, 36);
  intent('붉은 테두리가 맞서는 쪽이다. 원로회 셋과는 싸우지 않고 대화로 맞선다 (문양은 원화 제작 전).\n모두 심해 생물 종족이고, 주인공과 같은 골각족이 주 종족이다. 침묵의 합창은 오르카노스전 3페이즈에 나온다', C.a1, 240, 1584, 900, '정리');
  foot('게임 소개 · 1');
});

add('인물 관계도', () => {
  gauge(null, C.a1);
  head('게임 소개 · 인물 관계', '', C.a1);
  // 두 중심(제0호·오르카노스)은 원, 나머지는 그림 + 어두운 이름표
  // 같은 종족(골각족)은 한 상자로 묶고, 상자 밖 인물과의 선은 상자 테두리에서 나간다 (수정요청안 12-21 시범)
  const CR = 108, NS = 100;
  const GB = [500, 780, 1280, 1004]; // 골각족 상자 [왼, 위, 오른, 아래]
  const N = {
    Z: ['cut_pilgrim.png', '제0호', 820, 560, 'c'], O: ['boss_orcanos.jpg', '오르카노스', 1640, 560, 'c'],
    ser: ['cut_serena.png', '세레나', 300, 250], cornel: ['cut_cornel.png', '코넬', 300, 430], nau: ['cut_nautilarch_f1.png', '노틸라크', 300, 610], orphe: ['cut_orphe.png', '오르페', 300, 840],
    bron: ['cut_bron.png', '브론', 820, 250],
    aur: ['boss_aurel.jpg', '아우렐', 1220, 250], el: [null, '원로회', 1640, 250], cor: ['cut_coralia.png', '코랄리아', 1220, 420], pel: ['boss_pelagia.jpg', '펠라기아', 1600, 880],
    // 골각족 상자 안 (선 없이 제0호와의 사이를 이름 아래에 적는다)
    s17: ['emblem_17.png', '제17호', 600, 862, 'n', '옛 전우, 지금은 적'], cho: ['emblem_chorus.png', '침묵의 합창', 800, 862, 'n', '함께 쓰러진 동료들'],
    ner: ['boss_nerea.jpg', '네레아', 1000, 862, 'n', '봉인 3 · 결박 반대'], kyle: ['cut_kyle.png', '카일', 1180, 862, 'n', '스승을 가둔 동족'],
    // 상자 테두리 위의 점 (선이 나가는 자리. 그리지 않는다)
    gTop: [null, '', 820, GB[1], 'p'], gNer: [null, '', 1060, GB[1], 'p'], gR: [null, '', GB[2], 880, 'p'], gL: [null, '', GB[0], 880, 'p'],
  };
  const BOSS = new Set(['el', 'O', 'nau', 's17', 'cho', 'aur', 'ner', 'cor', 'pel']); // 맞서는 인물: 붉은 테두리
  const tagW = n => n.length * 23 + 24;
  // 인물이 차지하는 네모 (그림 + 이름표 + 덧말)
  const box = k => { const [, n, x, y, t, sub] = N[k]; if (t === 'p') return [x, y, x, y]; if (t === 'c') return [x - CR, y - CR, x + CR, y + CR]; const hw = Math.max(NS / 2, tagW(n) / 2, sub ? sub.length * 10 : 0); return [x - hw, y - NS / 2, x + hw, y + NS / 2 + 34 + (sub ? 28 : 0)]; };
  // 선분이 인물 네모(또는 원)를 빠져나가는 점
  const exitPt = (k, x0, y0, x1, y1) => {
    const [, , cx, cy, t] = N[k];
    if (t === 'p') return [cx, cy];
    if (t === 'c') { const dx = x1 - x0, dy = y1 - y0, L = Math.hypot(dx, dy); return [cx + dx / L * CR, cy + dy / L * CR]; }
    const [l, tp, r, bt] = box(k); let lo = 0, hi = 1; // x0,y0는 네모 안, 이분법으로 경계를 찾는다
    for (let i = 0; i < 30; i++) { const m = (lo + hi) / 2, x = x0 + (x1 - x0) * m, y = y0 + (y1 - y0) * m; if (x > l - 6 && x < r + 6 && y > tp - 6 && y < bt + 6) lo = m; else hi = m; }
    return [x0 + (x1 - x0) * hi, y0 + (y1 - y0) * hi];
  };
  // [시작, 끝, 글, 화살표(시작→끝이 하는 일)]  화살표 없음 = 서로의 관계
  const ED = [
    ['O', 'Z', '제4화음을 줬다', 1],
    ['ser', 'Z', '제4화음을 알아본다', 1], ['bron', 'Z', '수압 도끼를\n건넨다', 1], ['cornel', 'Z', '지도를 판다', 1],
    ['nau', 'Z', '첫 보스, 첫 선생님', 0], ['orphe', 'Z', '작살 세검을 건넨다', 1],
    ['Z', 'aur', '싸워서 봉인 2를 푼다', 1], ['Z', 'pel', '싸워서 봉인 1을 푼다', 1], ['cor', 'Z', '오해로 맞선다', 1],
    ['aur', 'O', '장부를 믿고\n사슬로 묶었다', 1], ['aur', 'pel', '봉인을 맡겼다', 1], ['pel', 'O', '자장가를 품었다', 1], ['O', 'cor', '몸에서\n떼어 냈다', 1],
    ['aur', 'bron', '사슬을 만들게 했다', 1],
    // 골각족 상자에서 나가는 선: 글 앞에 누가 한 일인지 적는다
    ['Z', 'gTop', '같은 골각족', 0],
    ['gNer', 'O', '네레아: 만가를 품었다', 1],
    ['gR', 'pel', '카일: 스승의\n밸브를 잠갔다', 1], ['orphe', 'gL', '카일과\n원망·화해', 0],
  ];
  // 돌아가는 선 두 개: [점 목록, 글, 글 자리]
  const LOOP = [
    [[[300, 196], [300, 150], [1640, 150], [1640, 194]], '장부가 틀린 걸 알고도 침묵했다', [760, 150]],
    [[[1586, 250], [1276, 250]], '부풀린 장부로 속였다', [1436, 250]],
    [[[1640, 340], [1640, 450]], '해마다 2천씩\n짜낸다', [1732, 392]],
    [[[1600, 334], [1600, 352], [900, 352], [900, 486]], '새 사슬이\n되라고 한다', [1482, 352]],
  ];
  const segs = [];
  const arrowLine = (pts, arrow) => {
    pts.slice(1).forEach((q, i) => { const pp = pts[i]; line(pp[0], pp[1], q[0], q[1], C.ink, 2); segs.push([pp, q]); });
    if (arrow) { const q = pts[pts.length - 1], pp = pts[pts.length - 2]; tri(q[0], q[1], Math.atan2(q[1] - pp[1], q[0] - pp[0]), 18); }
  };
  const vis = ED.map(([u, v, t, ar]) => {
    const [, , x0, y0] = N[u], [, , x1, y1] = N[v];
    const A = exitPt(u, x0, y0, x1, y1), B = exitPt(v, x1, y1, x0, y0);
    arrowLine([A, B], ar);
    return [A, B, t];
  });
  LOOP.forEach(([pts]) => arrowLine(pts, 1));
  // 상자 테두리 위에는 글을 놓지 않는다
  [[[GB[0], GB[1]], [GB[2], GB[1]]], [[GB[2], GB[1]], [GB[2], GB[3]]], [[GB[0], GB[1]], [GB[0], GB[3]]]].forEach(q => segs.push(q));
  // 글 자리 고르기: 인물·다른 글·다른 선과 겹치지 않는 첫 자리
  const lblSize = t => { const L = t.split('\n'); return [Math.max(...L.map(l => l.length)) * 20 + 16, L.length * 29 + 6]; };
  const hitSeg = (r, [[ax, ay], [bx, by]]) => { for (let i = 0; i <= 40; i++) { const x = ax + (bx - ax) * i / 40, y = ay + (by - ay) * i / 40; if (x > r[0] && x < r[2] && y > r[1] && y < r[3]) return true; } return false; };
  const placed = [], obst = Object.keys(N).filter(k => N[k][4] !== 'p').map(box);
  const over = (r, q) => r[0] < q[2] && r[2] > q[0] && r[1] < q[3] && r[3] > q[1];
  const put = ([cx, cy], t, own) => { const [w, h] = lblSize(t); const r = [cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2]; return [r, obst.filter(q => over(r, [q[0] - 8, q[1] - 8, q[2] + 8, q[3] + 8])).length + placed.filter(q => over(r, q)).length * 2 + segs.filter(sg => sg !== own && hitSeg(r, sg)).length]; };
  LOOP.forEach(([, t, c]) => placed.push(put(c, t, null)[0].concat([t])));
  vis.forEach(([A, B, t], i) => {
    const own = segs[i];
    let best = null;
    for (const k of [0.5, 0.42, 0.58, 0.34, 0.66, 0.27, 0.73, 0.2, 0.8]) {
      const [r, bad] = put([A[0] + (B[0] - A[0]) * k, A[1] + (B[1] - A[1]) * k], t, own);
      if (!best || bad < best[1]) best = [r, bad];
      if (!bad) break;
    }
    if (best[1]) console.warn('관계도 글 겹침', t.replace('\n', ' '), best[1]);
    placed.push(best[0].concat([t]));
  });
  placed.forEach(([l, tp, r, bt, t]) => {
    rect(l, tp, r - l, bt - tp, C.paper);
    text(l - 10, tp + 3, t, { f: 'M', s: 21, c: C.ink, w: r - l + 20, al: 'c', lh: 138 });
  });
  rect(GB[0], GB[1], GB[2] - GB[0], GB[3] - GB[1], null, { s: C.ink, sw: 3 });
  rect(GB[0] + 12, GB[1] - 15, 236, 30, C.paper);
  text(GB[0] + 20, GB[1] - 15, '골각족 · 제0호의 동족', { f: 'M', s: 22, c: C.ink, w: 228, lh: 130 });
  Object.entries(N).forEach(([k, [f, n, x, y, t, sub]]) => {
    if (t === 'p') return;
    const g = 'th_' + f;
    if (t === 'c') {
      oval(x, y, CR, C.stage, { s: BOSS.has(k) ? C.a3 : C.ink, sw: BOSS.has(k) ? 6 : 3 });
      stand(g, x - 62, y - 92, 124, 116);
      text(x - 110, y + 34, n, { f: 'M', s: 32, c: C.ivory, w: 220, al: 'c', lh: 130 });
      return;
    }
    if (k === 'el') elderMark('share', x - NS / 2, y - NS / 2, NS, NS);
    else if (f.startsWith('cut_')) figure(g, x - NS / 2, y - NS / 2, NS, NS); else framed(g, x - NS / 2, y - NS / 2, NS);
    if (BOSS.has(k)) rect(x - NS / 2 - 2, y - NS / 2 - 2, NS + 4, NS + 4, null, { s: C.a3, sw: 4 });
    const w = tagW(n);
    rect(x - w / 2, y + NS / 2 + 4, w, 30, C.ink);
    text(x - w / 2, y + NS / 2 + 6, n, { f: 'M', s: 22, c: C.ivory, w, al: 'c', lh: 120 });
    if (sub) text(x - 110, y + NS / 2 + 40, sub, { s: 19, c: C.sub, w: 220, al: 'c', lh: 120 });
  });
  text(824, 94, '화살표는 한쪽이 상대에게 한 일, 없으면 서로의 관계. 붉은 테두리는 맞서는 쪽 (원로회 문양은 원화 제작 전)', { s: 19, c: C.sub, w: 1000, al: 'r', lh: 120 });
  foot('게임 소개 · 0');
});

// 내려가는 길 (전체 지도)
add('부 수심', () => section(3, [['전체 지도와 빛의 색', '내려가는 길'], ['0m 등대 항구', '전환 0m'], ['-150m 유리 회랑', '전환 -150m'], ['-350m 발광 안개 온실', '전환 -350m'], ['-420m 해파리 협곡', '전환 -420m'], ['-580m 단조소 · 대성당', '전환 -580m'], ['-850m 고래 낙하 영묘', '전환 -850m'], ['-1,200m 침묵의 해구', '전환 -1200m'], ['원인과 결과', '원인과 결과']], 'banner_1200_trench.jpg'));
add('내려가는 길', () => {
  gauge(null, C.ink);
  head('수심별 내용 · 내려가는 길', '이동 능력 네 개가 열쇠다. 일곱 구간은 해금 순서대로 이어진다', C.ink);
  const H = [[240, '수심'], [360, '구역'], [950, '방'], [1220, '보스'], [1540, '얻는 것']];
  H.forEach(([x, h]) => text(x, 244, h, { s: 20, c: C.sub, w: 200, lh: 130 }));
  text(1724, 244, '장', { s: 20, c: C.sub, w: 100, al: 'r', lh: 130 });
  line(240, 276, 1824, 276, C.ink, 1.5);
  const R = [
    ['①', '0m', '등대 항구', 2, 'z00_harbor_far_band.jpg', [], '없음', '작살 세검\n(오르페가 줌)', span('전환 0m', '패링')],
    ['②', '-150m', '유리 회랑', 6, 'z01_corridor_far_band.jpg', ['th_cut_nautilarch_f1.png'], '노틸라크', '조류 대시', span('전환 -150m', '노틸라크 패턴')],
    ['③', '-350m', '발광 안개 온실', 4, 'banner_350_greenhouse.jpg', ['th_cut_coralia.png'], '코랄리아 1차', '산호 쌍단검', span('전환 -350m', '무기 모으기')],
    ['④', '-420m', '해파리 협곡', 4, 'banner_420_canyon.jpg', ['th_boss_pelagia.jpg'], '펠라기아', '해파리 활공,\n닻 대검(히든)', span('전환 -420m', '공명 주문')],
    ['⑤⑥', '-580m', '단조소 · 대성당', 8, 'banner_580_forge_cathedral.jpg', ['th_boss_aurel.jpg', 'th_emblem_17.png'], '아우렐\n제17호(히든)', '수압 도끼,\n부력 도약', span('전환 -580m', '제17호')],
    ['⑦', '-850m', '고래 낙하 영묘', 4, 'banner_850_mausoleum.jpg', ['th_boss_nerea.jpg'], '네레아', '고래 음파,\n심해종 망치', span('전환 -850m', '네레아')],
    ['⑧⑨⑩', '-1,200m', '침묵의 잠수 해구', 4, 'banner_1200_trench.jpg', ['th_cut_coralia.png', 'th_boss_orcanos.jpg'], '코랄리아 2차\n오르카노스', '공명 음차\n→ 엔딩 3갈래', span('전환 -1200m', '진엔딩')],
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
  head('수심별 내용 · 빛의 색', '구간마다 빛의 색이 다르다. 내려갈수록 빛이 줄어든다', C.ink);
  const Z = [
    ['0m', '등대 항구', ['F2BD54', '54E8D0'], '호박 등대빛\n플랑크톤', '수면 아래 파문\n등대 회전광', 'z00_harbor_far_band.jpg'],
    ['-150m', '유리 회랑', ['54E8D0', 'EAF4F7'], '발광 옥색\n빛기둥', '깨진 돔 사이\n사선 빛줄기', 'z01_corridor_far_band.jpg'],
    ['-350m', '온실', ['FF6B5A', '90F0D6'], '적산호\n진주 안개', '발광 포자\n적산호 군락', 'banner_350_greenhouse.jpg'],
    ['-420m', '해파리 협곡', ['7FD6E8', 'A9B4F2'], '청보라 안개\n발광 해파리', '절벽 사이 안개\n멀리 해파리 빛점', 'banner_420_canyon.jpg'],
    ['-580m', '단조소 · 대성당', ['FF8448', 'F2BD54'], '열수 주황\n성당 황동', '열수 상승기류\n염수 폭포', 'banner_580_forge_cathedral.jpg'],
    ['-850m', '영묘', ['A898E8', 'E6ECEE'], '영묘 보라\n상아뼈', '고래 늑골 아치\n마린 스노우', 'banner_850_mausoleum.jpg'],
    ['-1,200m', '해구', ['F4FCFD', 'FF6B5A'], '순백 공명빛\n사슬·침식', '빛 없는 해구\n심장 박동 파문', 'banner_1200_trench.jpg'],
  ];
  Z.forEach(([d, n, pts, ptn, env, pic], i) => {
    const x = 240 + i * 229, w = 209;
    rect(x, 260, w, 200, ZONE[d]);
    text(x + 18, 278, d, { f: 'M', s: 30, c: C.ivory, w: w - 30, lh: 120 });
    pts.forEach((p, j) => { oval(x + 40 + j * 54, 416, 20, p); });
    cover(pic, x, 460, w, 170);
    text(x, 648, n, { f: 'M', s: 24, w, lh: 130 });
    text(x, 690, ptn, { s: 21, c: C.sub, w, lh: 140 });
    text(x, 770, env, { s: 21, w, lh: 145 });
  });
  intent('플레이어가 지도 없이도 색만 보고 지금 깊이를 알게 한다.', C.ink);
  foot('수심별 내용 · 5');
});

// 6 전환 0m
add('전환 0m', () => transition({ far: 'z00_harbor_far_band.jpg', mid: 'z00_harbor_mid_band.png', step: '① 깨어남', name: '등대 항구', depth: '0m', ac: C.a1 }));

// 7 제0호
add('제0호 순례자', () => bossPage({
  depth: '0m', ac: C.a1, file: 'cut_pilgrim.png', cap: '도판 7 · 제0호',
  label: '① 깨어남 · 등장', name: '제0호', sub: '말하지 않는 주인공, 미래 세대의 대리인',
  rows: [
    ['종족', '골각족. 기억을 잃은 \'제0호 합창 잠수부\''],
    ['합창 잠수부', '고래는 노래로 몸을 다스린다. 평의회는 여럿이 한목소리로\n노래해 폭주한 고래를 재우는 잠수부대를 만들었다'],
    ['과거', '해구로 보내진 어린 유생. 고래의 고통에 귀 기울인\n단 한 명이라 찢기지 않은 넷째 노래 \'제4화음\'을 받았다.\n그 대가로 목소리를 잃었다'],
    ['지금', '제4화음을 지닌 유일한 잠수부. 몸짓과 방울 소리로 대답한다'],
    ['만나는 곳', '0m 등대 항구에서 깨어난다'],
    ['남기는 것', '심장 앞의 선택. 진엔딩에서는 방울을 어린 고래에게\n건네고 살아남아 증언한다'],
  ],
  intent: '어른들의 결정에 값을 치른 아이가 직접 답하게 했다. 탄막 속에서도 바로 찾게 실루엣을 단순하게 줄였다.', foot: '0m · 7',
}));

// 8 세레나 · 오르페
add('세레나 오르페', () => {
  gauge('0m', C.a1);
  head('① 깨어남 · 등장', '항구에서 먼저 만나는 두 사람. 둘 다 지난 일을 죄책감으로 안고 산다', C.a1);
  const P = [
    ['cut_serena.png', '세레나', '바다천사 · 클리오네', [['과거', '장부가 틀린 걸 알고도 말하지 않았다'], ['지금', '유리 기록판(코덱스)을 풀어 읽고, 제4화음을 알아본다'], ['남기는 것', '진엔딩에서 장부를 광장의 진실 비석에 새긴다']]],
    ['cut_orphe.png', '오르페', '투구게족', [['과거', '회랑 원정에서 산호에 잠긴 동료를 두고 혼자 돌아왔다'], ['지금', '항구에서 제0호를 처음 무장시킨다'], ['남기는 것', '작살 세검. 항구를 떠난 카일을 원망하다 화해한다']]],
  ];
  P.forEach(([f, n, sp, v], i) => {
    const x = 240 + i * 814;
    figure(f, x, 226, 770, 420);
    text(x, 660, n, { f: 'GB', s: 46, w: 300, lh: 120 });
    text(x + 200, 676, sp, { f: 'M', s: 22, c: C.a1, w: 500, lh: 120 });
    miniRows(x, 736, 770, v);
  });
  intent('NPC도 상점 기능만 하지 않게, 사람마다 지난 잘못과 지금의 역할을 짝지었다.', C.a1);
  foot('0m · 8');
});

// 9 100% 수중 규칙

// 10 4버튼과 공명 조율
add('4버튼', () => {
  gauge('0m', C.a1);
  head('① 깨어남 · 첫 무기를 쥐면', '버튼은 네 개. 누르는 길이에 따라 쓰임이 늘어난다', C.a1);
  [['Space / Z', '점프 · 활공'], ['X / J', '무기. 0.65초 모으기'], ['C / K', '공명. 누르고 있으면 회복, 탭하면 주문'], ['Shift / L', '대시']].forEach(([k, v], i) => {
    const y = 296 + i * 96;
    rect(240, y, 170, 60, null, { s: C.ink, sw: 1.5 });
    text(240, y + 14, k, { f: 'M', s: 24, w: 170, al: 'c', lh: 130 });
    text(440, y + 12, v, { s: 26, w: 520, lh: 140 });
  });
  // C 탭 주문 셋 (방향으로 고른다. 자세한 것은 공명 주문 장)
  text(240, 690, `탭 주문은 방향으로 고른다. 모두 여력 33 (${pg('공명 주문')}장)`, { s: 22, c: C.sub, w: 720, lh: 130 });
  [['C', '조류 파동'], ['↑ + C', '고래 간헐천'], ['공중 ↓ + C', '심연 강타']].forEach(([k, v], i) => {
    const yy = 734 + i * 46;
    text(240, yy, k, { f: 'M', s: 24, c: C.a1, w: 170, al: 'c', lh: 130 });
    text(440, yy, v, { s: 25, w: 520, lh: 130 });
  });
  // 버튼마다 그림 한 칸 (2×2)
  const T = [['ability_jelly_glide.png', 'Space · 점프, 길게 누르면 활공'], ['bl_pose_charge.jpg', 'X · 0.65초 모으면 무기마다 다른 기술'], ['bl_pose_resonance.jpg', 'C · 누르고 있으면 회복'], ['ability_current_dash.png', 'Shift · 대시']];
  T.forEach(([f, cap], i) => {
    const x = 1040 + (i % 2) * 404, y = 250 + Math.floor(i / 2) * 318, w = 380, h = 214;
    if (f.startsWith('ability_')) { rect(x, y, w, h, C.stage, { s: C.ink, sw: 1.5 }); img(f, x + 4, y + 4, w - 8, h - 8); } else panel(f, x, y, w, h);
    text(x, y + h + 10, cap, { s: 21, w: w + 10, lh: 130 });
  });
  source('X·C 그림: 블렌더 가안 · Space·Shift 그림: 실제 능력 그림', 868);
  intent('버튼마다 하는 일은 하나씩만 두고, 누르는 길이(탭 · 모으기 · 누르고 있기)로 쓰임을 늘렸다.', C.a1);
  foot('0m · 10');
});

// 패링: 네 가지 결과 (블렌더 가안) + 판정 수치
add('패링', () => {
  gauge('0m', C.a1);
  head('① 깨어남 · 받아치기', '받아치기의 결과는 넷뿐이다. 성공은 둥글게, 실패는 뾰족하게 보인다', C.a1);
  const S = [
    ['자세', '물의 줄 세 가닥이\n칼 앞에 팽팽히 걸린다', '0.15초', '팅… 줄 당기는 소리'],
    ['성공', '줄이 떨리고\n음표가 금빛으로 돌아선다', '0.45초', '띵— 맑은 유리 종'],
    ['깨짐', '너무 빨리 또 휘둘렀다.\n줄이 회색으로 처지고 보상이 없다', '0.30초', '쨍그랑, 탁한 유리'],
    ['피격', '때를 놓쳤다. 둥근 고리 없이\n뾰족한 산호빛만 터진다', '0.40초', '퍽, 먹먹한 저음'],
  ];
  S.forEach(([k, v, t, snd], i) => {
    const x = 240 + i * 404, w = 380, h = 207;
    panel(['bl_parry_1_stance', 'bl_parry_2_success', 'bl_parry_3_break', 'bl_parry_4_hit'][i] + '.jpg', x, 246, w, h);
    text(x, 468, k, { f: 'GB', s: 36, c: i === 1 ? C.a1 : i > 1 ? C.a3 : C.ink, w: 200, lh: 120 });
    text(x + 120, 480, t + ' · ' + snd, { s: 19, c: C.sub, w: 260, lh: 120 });
    text(x, 524, v, { s: 22, w, lh: 145 });
  });
  // 판정 띠 (4버튼 장에서 옮겨 옴)
  const x0 = 240, x1 = 1000, y = 720;
  text(x0, 620, '판정 (X로 음표탄만 받아친다)', { f: 'M', s: 26, w: 760, lh: 130 });
  line(x0, y, x1, y, C.ink, 1.5);
  const px = s => x0 + (x1 - x0) * s / 0.6;
  rect(px(0), y - 22, px(0.15) - px(0), 44, C.a1);
  text(px(0), y + 34, '판정 0.15초 · 72px', { f: 'M', s: 22, c: C.a1, w: 300, lh: 130 });
  rect(px(0.15), y - 8, px(0.5) - px(0.15), 16, C.faint);
  text(px(0.17), y + 34, '헛치면 0.35초 동안 못 받아침', { s: 22, c: C.sub, w: 420, lh: 130 });
  [['성공하면', '피해 40 · 여력 +20 · 0.25초 무적'], ['공중 ↓+X', '음표를 밟고 튀어 오른다'], ['무기 5종', '모두 같은 판정']].forEach(([k, v], i) => {
    const yy = 630 + i * 62;
    text(1100, yy, k, { s: 22, c: C.sub, w: 160, lh: 140 });
    text(1270, yy, v, { s: 25, w: 554, lh: 140 });
  });
  source(BL, 864);
  intent('받아칠 수 있는 것을 \'둥근 음표탄\' 하나로 좁히고 결과도 넷으로 줄였다. 화면만 보고 잘했는지 안다.', C.a1);
  foot('0m · 11');
});

// 11 전환 -150m
add('전환 -150m', () => transition({ far: 'z01_corridor_far_band.jpg', mid: 'z01_corridor_mid_band.png', step: '② 첫 보스', name: '균열된 유리 회랑', depth: '-150m', ac: C.a2 }));

// 12 코넬 · 카일
add('코넬 카일', () => {
  gauge('-150m', C.a2);
  head('② 첫 보스 · 등장', '지도 상인과 기술자. 한 사람은 비밀을 숨기고 있다', C.a2);
  const P = [
    ['cut_cornel.png', '코넬', '소라게족', [['과거', '하층 배관 청소부 출신'], ['지금', '지도 상인. 재화로 \'소금 수정\'을 받는다'], ['남기는 것', '지도. 대성당 가는 길 안내도 맡는다']]],
    ['cut_kyle.png', '카일', '골각족 · 주인공의 동족', [['과거', '300년 전 일을 하나도 기억하지 못한다고 말한다'], ['지금', '꼬리에 금 간 방울. 항구를 떠나 회랑에 머무는 기술자'], ['남기는 것', '비밀 하나. -420m에서 밝혀진다']]],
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
  const X = [980, 1176, 1286, 1450], W = [190, 104, 160, 374];
  ['수치를 정한 보스', '체력', '예고', '반짝임 모양'].forEach((h, i) => text(X[i], 496, h, { s: 24, c: C.sub, w: W[i], lh: 130 }));
  line(980, 536, 1824, 536, C.ink, 1.5);
  [['노틸라크', '520', '0.8~1.0초', '황동 고리 잠김 + 흰 십자'], ['코랄리아 1차', '640', '0.6~0.7초', '흰 십자만'], ['펠라기아', '720', '0.6초 이상', '진주 테 + 흰 십자']].forEach((r, i) => {
    const yy = 552 + i * 58;
    r.forEach((t, j) => text(X[j], yy, t, { f: j ? 'R' : 'M', s: 25, w: W[j], lh: 140 }));
    line(980, yy + 46, 1824, yy + 46, C.faint, 1);
  });
  text(980, 734, '보스는 맞아도 경직 없이 흰 번쩍임만 보인다.', { s: 24, w: 844, lh: 140 });
  text(980, 782, '체력은 설계값이다. 처음 온 사람이 노틸라크에서 1~3번,\n코랄리아·펠라기아에서 3~5번 쓰러지게 실기에서 맞춘다.', { s: 21, c: C.sub, w: 844, lh: 140 });
  text(240, 800, '소리를 꺼도 읽힌다. 화면 흔들림을 0%로 두면 흔들림은 0이다.', { s: 24, w: 720, lh: 140 });
  text(240, 846, '도판 13 · 보스 공통 예고 타임라인', { s: 20, c: C.sub, w: 700, lh: 120 });
  intent('좋은 것은 둥글게, 나쁜 것은 뾰족하게. 어떤 보스도 이 약속을 깨지 않는다.', C.a2);
  foot('-150m · 13');
});

// 14 노틸라크
// 예고 4박자를 그림 넷으로 (블렌더 가안)
add('예고 4컷', () => {
  gauge('-150m', C.a2);
  head('② 첫 보스 · 약속을 그림으로', '예고는 네 박자다. 자세, 0.3초 반짝임, 공격, 빈틈', C.a2);
  const S = [
    ['bl_tell_1_pose.jpg', '1  자세', '3D5A6C', C.ivory, '0.6~1.0초.\n창을 당기고 몸이 떨린다', '거리를 잰다'],
    ['bl_tell_2_flash.jpg', '2  0.3초 반짝임', 'E8B04A', C.ink, '창끝에 흰 십자 + 소리', '피할 준비를 한다'],
    ['bl_tell_3_attack.jpg', '3  공격', C.a3, C.ivory, '창이 물살과 함께 뻗는다', '뛰거나 대시로 피한다'],
    ['bl_tell_4_opening.jpg', '4  빈틈', C.a2, C.ivory, '창이 바닥에 박히고\n옥색 물거품이 뜬다', '지금 때린다'],
  ];
  const w = 372, h = 209, gap = 32;
  S.forEach(([f, k, col, tc, v, act], i) => {
    const x = 240 + i * (w + gap);
    rect(x, 250, w, 52, col, { s: C.ink, sw: 1.5 });
    text(x + 16, 260, k, { f: 'M', s: 26, c: tc, w: w - 20, lh: 120 });
    panel(f, x, 302, w, h);
    if (i < 3) tri(x + w + gap - 4, 302 + h / 2, 0, 20, C.ink);
    text(x, 530, v, { s: 23, w, lh: 145 });
    line(x, 620, x + w, 620, C.faint, 1);
    text(x, 634, '플레이어는', { s: 19, c: C.sub, w, lh: 120 });
    text(x, 662, act, { f: 'M', s: 28, c: i === 3 ? C.a2 : C.ink, w, lh: 125 });
  });
  text(240, 760, `보스마다 바뀌는 것은 반짝임 모양과 소리뿐이다 (보스별 값은 ${pg('보스 공통 규칙')}장).\n보스는 맞아도 경직 없이 흰 번쩍임만 보이고 하던 패턴을 끝까지 한다.`, { s: 24, w: 1584, lh: 150 });
  source(BL + ' · 보스는 노틸라크를 단순하게 줄인 모양', 860);
  intent('처음 보는 패턴도 네 박자만 알면 읽힌다. 보스가 늘어도 새로 배울 규칙은 늘지 않는다.', C.a2);
  foot('-150m · 14');
});

add('노틸라크', () => bossPage({
  depth: '-150m', ac: C.a2, boss: true, file: 'cut_nautilarch_f1.png', cap: '도판 14 · 노틸라크 (보스 시트 첫 프레임)',
  label: '② 첫 보스 · 등장', name: '노틸라크', sub: '첫 선생님이자 첫 희생자다',
  rows: [
    ['종족', '앵무조개 거수'],
    ['과거', '그날 이후 산 채로 수문으로 개조되었다'],
    ['지금', '사슬에 묶여 갑옷에 갇힌 짐승. 첫 관문 보스'],
    ['만나는 곳', '-150m 균열된 유리 회랑'],
    ['가르치는 것', '예고 읽기. 자세 → 반짝임 → 0.3초 뒤 공격'],
    ['남기는 것', '조류 대시. 막혀 있던 길이 열린다'],
  ],
  intent: '보스를 쓰러뜨릴 적보다\n구해야 할 피해자로 설계했다.', foot: '-150m · 14',
}));

add('노틸라크 패턴', () => patterns({
  depth: '-150m', ac: C.a2, label: '② 첫 보스 · 패턴', title: '노틸라크 패턴. 찌르고, 내려찍고, 마지막엔 빈 갑옷만 남는다',
  rows: [
    ['작살 찌르기', '1페이즈부터', '창끝 밸브가 철컥 잠기고\n0.3초 뒤 한 걸음 찌른다', bl('nau_thrust'), ['예고 · 철컥! 반짝', '공격 · 물살 창', '빈틈 1.0초']],
    ['수문 내려찍기', '1페이즈부터', '바닥을 찍어 양옆으로\n낮은 물결을 보낸다', bl('nau_slam'), ['예고 · 머리 위로 치켜듦', '공격 · 물 왕관 + 낮은 물결', '빈틈 1.2초 · 박힌 창은 포고 발판']],
    ['쓰러지는 장면', '마지막 한 대 뒤', '사슬이 갑옷을 끌어가고\n작은 앵무조개가 빠져나온다', [1, 2, 3, 4].map(k => `bl_nau_end_${k}.jpg`), ['① 하얀 번쩍임, 멈춘다', '② 수문 장치가 사슬을 감는다', '③ 벽에 쾅, 바닥 수문이 열린다', '④ 맑은 물살, 조류 대시를 얻는다']],
  ],
  intent: '첫 보스라 패턴을 둘로 줄이고 예고를 가장 길게(0.8~1.0초) 두어, 예고 읽기 하나만 익히게 했다.\n찌르기는 대시로, 양옆 낮은 물결은 점프로 피해 두 이동을 모두 쓴다. 박힌 창은 포고 발판이 된다.\n끝 장면에서 빈 갑옷만 끌려가고 작은 앵무조개가 빠져나와, 싸운 상대가 피해자였음을 보여 준다.', foot: '-150m · 15',
}));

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
  text(240, 812, '산호 쌍단검은 코랄리아를 이겨야 얻는다.\n닻 대검은 5-2 연구관의 숨은 제단에 있다.', { s: 24, w: 600, lh: 140 });
  text(1224, 856, '도판 16 · 온실·협곡 8방 연결도', { s: 20, c: C.sub, w: 600, al: 'r', lh: 120 });
  intent('보스전을 길목에 놓아 이야기 순서를 지키고, 지름길 레버로 돌아가는 시간을 줄였다.\n1번대(회랑) 다음이 바로 4번대인 까닭: 처음 13구역 계획 때 붙인 번호다. 5구역으로 줄이며 빠진 번호가 비었고,\n저장 데이터가 깨지지 않게 남은 번호는 바꾸지 않았다.', C.a3);
  foot('-350m · 16');
});


// 17 코랄리아
add('코랄리아', () => bossPage({
  depth: '-350m', ac: C.a3, boss: true, file: 'cut_coralia.png', cap: '도판 17 · 코랄리아',
  label: '③ 라이벌 · 등장', name: '코랄리아', sub: '고래를 편히 죽게 하려는 라이벌',
  rows: [
    ['종족', '적산호·진주 폴립'],
    ['과거', '고래 몸이 아픔과 싸우려고 만든 면역체가 떨어져 나와\n산호 정령이 됐다. 그래서 고래의 아픔을 몸으로 안다'],
    ['가르치는 것', '받아치기(패링). 첫 음표 하나를 느리게 보낸다'],
    ['지금', '침식이 번지는 시한부. 온실에서 원로회를 감시하다가,\n제0호를 고래를 다시 묶으러 온 잠수부로 오해한다'],
    ['만나는 곳', '-350m 온실에서 1차, -1,200m 심장문에서 최종 결전'],
    ['남기는 것', '1차 뒤 산호 쌍단검. 진실을 안 채 최종전에서 이기면\n자기 뿔을 꺾어 만든 공명 음차'],
  ],
  intent: '라이벌을 아군으로 돌리지 않았다.\n목적이 정반대인 채로 끝까지 맞서고, 마지막에 열쇠를 건넨다.', foot: '-350m · 17',
  quote: '"고래를 다시 묶을 손이라면, 여기서 꺾어 두겠습니다."',
}));

add('코랄리아 패턴', () => patterns({
  depth: '-350m', ac: C.a3, label: '③ 라이벌 · 패턴', title: '코랄리아 패턴. 여러 탄 가운데 음표 하나만 받아치게 가르친다',
  rows: [
    ['진주 찌르기', '1페이즈부터', '창끝이 반짝이고\n길게 한 줄로 찌른다', bl('cor_thrust'), ['예고 · 창끝 반짝', '공격 · 한 줄 찌르기', '빈틈']],
    ['진주 부채', '1페이즈부터 · 패링 수업', '물러나며 진주를 뿌린다.\n가운데 하나만 음표다', bl('cor_fan'), ['예고', '공격 · 가운데만 음표', '빈틈 · 받아친 음표가 돌아간다']],
    ['산호 왈츠', '2페이즈', '찌르고, 돌아서 찌르고,\n내리꽂는다. 쿵, 짝, 짝', bl('cor_waltz'), ['예고', '공격 · 세 번 이어서', '빈틈 · 내리꽂은 뒤']],
  ],
  intent: '패링을 처음 가르치는 보스다. 진주 여럿 가운데 음표를 하나만 섞어, 무엇을 받아칠지 고르는 눈을 기른다.\n찌르기는 한 줄이라 쉽게 피하게 두고, 2페이즈 왈츠는 박자를 셋으로 늘려 리듬을 읽게 한다.\n음표를 받아치면 코랄리아가 고개를 갸웃한다. 사라진 노래를 알아보는 이 순간이 최종전의 복선이다.', foot: '-350m · 18',
}));

// 18 무기 5종
add('무기 5종', () => {
  gauge('-350m', C.a3);
  head('③ 라이벌 · 손에 쥐는 것', '무기 5종. 평타 세기는 비슷하고, 모으기가 하는 일이 다르다', C.a3);
  const X = [240, 350, 640, 800, 1420, 1570], W = [90, 280, 150, 600, 140, 254];
  ['', '무기 · 얻는 곳', '평타 1타 · 초당', '모으기 (X를 0.65초, 걸으며 모은다)', '모으기 피해', '이럴 때 꺼낸다'].forEach((h, i) => { if (h) text(X[i], 232, h, { s: 20, c: C.sub, w: W[i], lh: 130 }); });
  line(240, 266, 1824, 266, C.ink, 1.5);
  const R = [
    ['harpoon_rapier', '작살 세검', '오르페가 줌 · 0m', '92', '조류 끌기', '작살을 260px 날려 꽂고, 옆으로 끌려가 찌른다', '30 + 20', '떨어진 적에게\n단번에 붙을 때'],
    ['coral_daggers', '산호 쌍단검', '코랄리아 1차전 보상', '100', '가시꽃', 'X자로 뚫고 지나가면 0.4초 뒤 산호꽃이 핀다', '16 + 28', '적 등 뒤로\n빠져나갈 때'],
    ['pressure_axe', '수압 도끼', '브론이 줌 · -580m', '86', '열수 균열', '바닥 200px. 맞은 적은 4초 동안 피해를 15% 더 받는다', '40 + 24', '긴 싸움 전에\n피해를 키울 때'],
    ['anchor_greatsword', '선박 닻 대검', '히든 · 협곡의 숨은 제단', '88', '닻 소용돌이', '반경 120px를 두 바퀴 돈다. 보통 탄을 지운다', '38 × 2', '탄에 둘러싸였을 때'],
    ['bell_hammer', '심해종 망치', '히든 · 네레아 보상', '86', '메아리 종', '0.5초 뒤 반경 140px 메아리. 일반 적은 기절한다', '56 + 30', '느려도 큰 한 방이\n필요할 때'],
  ];
  R.forEach(([f, n, src, dps, mn, eff, dmg, when], i) => {
    const y = 278 + i * 118;
    img('weapon_' + f + '.png', 240, y, 90, 104);
    text(X[1], y + 14, n, { f: 'GB', s: 32, w: W[1], lh: 130 });
    text(X[1], y + 62, src, { s: 20, c: i > 2 ? C.a3 : C.sub, w: W[1], lh: 130 });
    // 1타 피해를 크게, 초당 피해를 작게 (전투 인계서 1차 4-1)
    text(X[2], y + 14, ['24', '10×2', '36', '42', '48'][i], { f: 'GB', s: 34, w: W[2], lh: 120 });
    text(X[2], y + 64, '초당 ' + dps, { s: 20, c: C.sub, w: W[2], lh: 130 });
    text(X[3], y + 18, mn, { f: 'M', s: 26, w: W[3], lh: 130 });
    text(X[3], y + 58, eff, { s: 22, c: C.sub, w: W[3], lh: 130 });
    text(X[4], y + 34, dmg, { s: 26, w: W[4], lh: 130 });
    text(X[5], y + (when.includes('\n') ? 22 : 38), when, { f: 'M', s: 23, c: C.a3, w: W[5], lh: 140 });
    line(240, y + 111, 1824, y + 111, C.faint, 1);
  });
  intent('센 무기 하나로 몰리지 않게 초당 피해를 86~100에 모았다.\n모으기는 0.65초를 들이는 대신 붙기·빠지기·피해 키우기·탄 지우기·기절을 하나씩 맡는다.\n무기는 벤치에서만 바꾼다. 수치는 설계값이며 코드 반영 전이다.', C.a3);
  foot('-350m · 18');
});

// 무기 모으기 다섯 가지를 그림으로 (블렌더 가안)
add('무기 모으기', () => {
  gauge('-350m', C.a3);
  head('③ 라이벌 · 모으기를 그림으로', '모으기 다섯 가지. 무기를 바꾸면 싸우는 방법이 바뀐다', C.a3);
  const P = [
    ['harpoon', '작살 세검 · 조류 끌기', '작살을 꽂고 줄을 따라 끌려가 찌른다'],
    ['daggers', '산호 쌍단검 · 가시꽃', 'X자로 뚫고 지나가면 0.4초 뒤 꽃이 핀다'],
    ['axe', '수압 도끼 · 열수 균열', '바닥 균열. 맞은 적은 4초간 피해 +15%'],
    ['anchor', '선박 닻 대검 · 닻 소용돌이', '두 바퀴 돈다. 닿은 보통 탄은 지워진다'],
    ['hammer', '심해종 망치 · 메아리 종', '0.5초 뒤 메아리. 일반 적은 기절한다'],
  ];
  const w = 480, h = 270;
  P.forEach(([f, n, v], i) => {
    const x = 240 + (i % 3) * 552, y = 240 + Math.floor(i / 3) * 360;
    panel(`bl_charge_${f}.jpg`, x, y, w, h);
    text(x, y + h + 10, n, { f: 'M', s: 24, w, lh: 125 });
    text(x, y + h + 42, v, { s: 21, c: C.sub, w, lh: 125 });
  });
  // 여섯째 칸: 읽는 법과 설계 의도
  const x = 240 + 2 * 552, y = 616;
  text(x, y, '모두 X를 0.65초 누르면 나간다.\n걸으면서 모을 수 있고, 평타 세기는\n다섯 무기가 비슷하다.', { s: 23, w, lh: 150 });
  line(x, y + 132, x + w, y + 132, C.faint, 1.5);
  text(x, y + 148, '설계 의도', { f: 'M', s: 22, c: C.a3, w, lh: 130 });
  text(x, y + 182, '모으기가 하는 일을 붙기 · 빠지기 · 피해 키우기 ·\n탄 지우기 · 기절로 나눠, 상황마다 꺼낼\n무기가 따로 있게 했다.', { s: 22, w, lh: 145 });
  source(BL, 1012 - 40);
  foot('-350m · 20');
});


// 보스 패턴 장: 줄마다 패턴 이름 + 블렌더 가안 칸 (3칸 = 예고·공격·빈틈, 4칸 = 쓰러지는 장면)
function patterns(o) {
  gauge(o.depth, o.ac);
  head(o.label, o.title, o.ac);
  o.rows.forEach(([n, ph, v, files, caps], i) => {
    const y = 246 + i * 206;
    text(240, y, n, { f: 'GB', s: 32, w: 290, lh: 120 });
    text(240, y + 48, ph, { f: 'M', s: 20, c: o.ac, w: 290, lh: 120 });
    text(240, y + 80, v, { s: 21, c: C.sub, w: 290, lh: 140 });
    const k = files.length, gap = 16, w = (1824 - 560 - gap * (k - 1)) / k, h = Math.round(w / (k === 4 ? 2.55 : 2.6));
    files.forEach((f, j) => {
      const x = 560 + j * (w + gap);
      panel(f, x, y, w, h);
      text(x, y + h + 8, caps[j], { s: 19, c: C.sub, w, lh: 125 });
    });
    if (i < o.rows.length - 1) line(240, y + 194, 1824, y + 194, C.faint, 1);
  });
  source(o.src || BL, 868);
  intent(o.intent, o.ac);
  foot(o.foot);
}
const bl = n => [1, 2, 3].map(k => `bl_${n}_${k}.jpg`);
// 보스 큰 그림 장: 정사각 그림 + 도감
function bossPage(o) {
  gauge(o.depth, o.ac);
  head(o.label, o.name + ' · ' + o.sub.replace(/\n/g, ' '), o.ac);
  if (o.file.startsWith('cut_')) figure(o.file, 240, 250, 600, 600);
  else framed(o.file, 240, 250, 600);
  if (o.boss) rect(237, 247, 606, 606, null, { s: C.a3, sw: 6 });
  text(240, 862, o.cap, { s: 20, c: C.sub, w: 600, lh: 120 });
  const ql = o.quote ? o.quote.split('\n').length : 0;
  const y = dossier(920, 250, 904, o.rows, o.ac, ql ? 850 - ql * 40 : 870);
  if (o.quote) { rect(920, y + 8, 4, ql * 39, o.ac); text(944, y + 8, o.quote, { f: 'GB', s: 27, w: 880, lh: 145 }); }
  intent(o.intent.replace(/\n/g, ' '), o.ac);
  foot(o.foot);
}

// 전환 -420m
add('전환 -420m', () => transition({ far: 'banner_420_canyon.jpg', step: '④ 첫 봉인', name: '안개 해파리 협곡', depth: '-420m', ac: C.a3 }));

// 19 펠라기아
add('펠라기아', () => bossPage({
  depth: '-420m', ac: C.a3, side: 'r', boss: true, file: 'boss_pelagia.jpg', cap: '도판 19 · 보스 ③ 펠라기아',
  label: '④ 첫 봉인 · 등장', name: '펠라기아', sub: '봉인 1 · 자장가를 지키는\n다정한 적',
  rows: [['종족', '홍해파리족'], ['과거', '배신을 알면서 봉인(자장가)을\n받아들였다'], ['지금', '봉인 1을 지킨다. 아주 느린 음표로\n\'기다리기\'를 가르친다'], ['만나는 곳', '-420m 안개 해파리 협곡'], ['남기는 것', '해파리 활공. 카일을 용서하고 떠난다']],
  intent: '재우려 드는 적이라, 싸움의 리듬도\n서두르지 않고 기다리는 쪽에 맞췄다.', foot: '-420m · 19',
}));

add('펠라기아 패턴', () => patterns({
  depth: '-420m', ac: C.a3, label: '④ 첫 봉인 · 패턴', title: '펠라기아 패턴. 서두르면 맞고, 기다리면 이긴다',
  rows: [
    ['자장가 고리', '1페이즈부터', '가슴의 구슬이 반짝이고\n물방울 8개가 천천히 퍼진다', bl('pel_ring'), ['예고 · 쉬이— 반짝', '공격 · 둥근 물방울 8개', '빈틈 2초 · 졸며 내려앉음']],
    ['자장가 음표', '1페이즈부터 · 기다리기 수업', '느린 음표 하나가 둥실 온다.\n고리가 다 오므라들 때 친다', bl('pel_note'), ['예고 · 구슬을 품음', '공격 · 하나, 둘, 셋…', '받아치면 · 넷! 바로 잠듦']],
    ['큰 자장가', '2페이즈', '고리 3겹이 서로 반대로 돌며\n퍼진다. 겹마다 틈이 다르다', bl('pel_big'), ['예고 · 면사포 전체', '공격 · 3겹, 틈 찾기', '빈틈 2초 · 졸며 내려앉음']],
  ],
  intent: '노틸라크는 읽기, 코랄리아는 받아치기를 가르쳤다. 펠라기아는 느린 음표를 끝까지 기다려 치는 법을 가르친다.\n자장가로 재우려는 수호자라 공격이 느리고 둥글다. 서두르면 맞고 기다리면 이겨, 이야기와 조작이 같은 말을 한다.\n2페이즈에 카일이 뛰어들어 고백하므로, 그 3초 동안은 서로 다치지 않게 패턴 사이를 비워 두었다.', foot: '-420m · 21',
}));

// 20 카일의 고백
add('카일의 고백', () => {
  gauge('-420m', C.a3);
  head('④ 첫 봉인 · 반전', '카일의 고백. 300년 전 스승의 밸브를 잠근 사람이 자신이다', C.a3);
  figure('cut_kyle.png', 240, 250, 560, 500);
  text(240, 772, '"스승님 봉인 밸브, 내가 잠갔어."', { f: 'GB', s: 32, w: 560, lh: 130 });
  text(240, 826, '"무서웠지, 카일. …이제 너도 살아라." 펠라기아', { s: 22, c: C.a3, w: 560, lh: 130 });
  const Q = [
    ['무엇을 고백하나', '"어린 동족부터 얼어 죽는다"는 말에 스승의 봉인 밸브를 잠갔다.\n그 말도 부풀린 장부에서 나왔다. 기억을 잃었다는 건 거짓말이다.'],
    ['왜 그동안 숨겼나', '스승을 자기 손으로 가뒀다는 걸 믿고 싶지 않았다.\n그래서 -150m에서 처음 만날 때도 "기억이 없다"고 말한다.'],
    ['왜 하필 지금인가', '제0호가 펠라기아와 싸우는 지금이 스승을 풀 기회다.\n잠근 밸브를 거꾸로 돌려야 하니 더는 숨길 수 없다.'],
    ['무엇이 달라지나', '고래의 온기가 물기둥으로 솟아 펠라기아에게 닿게 해 준다.\n카일은 항구로 돌아가 발전기를 고치고 오르페와 화해한다.'],
  ];
  Q.forEach(([k, v], i) => {
    const y = 250 + i * 156;
    line(860, y, 1824, y, i ? C.faint : C.ink, i ? 1 : 1.5);
    text(860, y + 20, String(i + 1), { f: 'GB', s: 48, c: C.a3, w: 60, lh: 110 });
    text(940, y + 22, k, { f: 'M', s: 30, w: 884, lh: 130 });
    text(940, y + 72, v, { s: 24, w: 884, lh: 148 });
  });
  intent('갑작스럽지 않게 복선을 먼저 깔았다. 카일 꼬리의 방울은 밸브를 잠근 밤에 금이 가 울리지 않는다.\n고백은 보스전 2페이즈, 서로 다치지 않는 약 3초에 나온다.', C.a3, 240, 1584, 900, '복선');
  foot('-420m · 20');
});

// 새 21 왜: 고백을 보스전 한가운데에

// 21 공명 주문 3종
add('공명 주문', () => {
  gauge('-420m', C.a3);
  head('④ 첫 봉인 · 되찾은 노래', '봉인을 하나 풀 때마다 주문이 그 노래를 닮아 간다', C.a3);
  const R = [
    ['자장가', '봉인 1 · 펠라기아', '조류 파동', 'C', '일반 적을 졸게 한다.\n졸음 방울은 펠라기아의\n것과 같은 그림', '진주', 'D9E4E1', 'th_boss_pelagia.jpg'],
    ['찬가', '봉인 2 · 아우렐', '고래 간헐천', '↑ + C', '파이프오르간처럼 세 줄기로 솟는다', '황동', 'B8892E', 'th_boss_aurel.jpg'],
    ['만가', '봉인 3 · 네레아', '심연 강타', '공중 ↓ + C', '반경이 커지고 적을 끌어당긴다', '보라', '6E5BB0', 'th_boss_nerea.jpg'],
  ];
  // 줄마다: 노래 · 주문 · 기본 그림 → 자란 그림 · 바뀌는 점
  const BASE = ['wave_base', 'geyser_base', 'slam_base'], GROW = ['wave_lullaby', 'geyser_hymn', 'slam_dirge'];
  const BEFORE = ['앞으로 물결을 보낸다', '위로 물기둥 하나', '공중에서 내리꽂는다'];
  text(860, 262, '처음부터', { s: 19, c: C.sub, w: 240, lh: 120 });
  text(1140, 262, '봉인을 풀면', { f: 'M', s: 19, c: C.a3, w: 240, lh: 120 });
  line(240, 296, 1824, 296, C.ink, 1.5);
  R.forEach(([song, who, spell, key, eff, cn, col, boss], i) => {
    const y = 316 + i * 190;
    text(240, y, song, { f: 'GB', s: 44, w: 260, lh: 120 });
    text(240, y + 62, who, { s: 21, c: C.sub, w: 260, lh: 130 });
    rect(240, y + 104, 40, 40, col, { s: C.ink, sw: 1 });
    text(292, y + 112, cn, { s: 19, c: C.sub, w: 100, lh: 120 });
    text(540, y + 4, spell, { f: 'M', s: 28, w: 300, lh: 130 });
    text(540, y + 50, key, { s: 23, c: C.a3, w: 300, lh: 130 });
    text(540, y + 92, BEFORE[i], { s: 21, c: C.sub, w: 300, lh: 130 });
    panel(`bl_spell_${BASE[i]}.jpg`, 860, y, 240, 135);
    tri(1128, y + 68, 0, 18, C.a3);
    panel(`bl_spell_${GROW[i]}.jpg`, 1140, y, 240, 135);
    text(1414, y + 8, eff, { s: 23, w: 410, lh: 150 });
    line(240, y + 170, 1824, y + 170, C.faint, 1);
  });
  source(BL, 868);
  intent('이야기(노래를 되찾는 것)와 성장(주문이 자람)을 한 줄로 묶었다. 노래를 물려받았다는 것이 말없이 보인다.', C.a3);
  foot('-420m · 21');
});

// 22 보스마다 수업 하나

// 23 전환 -580m
add('전환 -580m', () => transition({ far: 'banner_580_forge_cathedral.jpg', step: '⑤⑥ 사슬을 만든 자와 묶은 자', name: '열수 단조소 · 소금비 대성당', depth: '-580m', ac: C.a4 }));

// 24 브론
add('브론', () => bossPage({
  depth: '-580m', ac: C.a4, file: 'cut_bron.png', cap: '도판 24 · 브론',
  label: '⑤ 열수 단조소 · 등장', name: '브론', sub: '사슬을 끊을 도끼를 건네는 대장장이',
  rows: [
    ['종족', '비늘발고둥'],
    ['과거', '원로회의 주문을 강요받아 고래를 묶는 사슬을 만들었다'],
    ['지금', '300년 동안 그 사슬을 끊을 도끼를 벼렸다.\n단조소에서 무기를 강화해 준다'],
    ['만나는 곳', '-580m 열수 단조소'],
    ['남기는 것', '수압 도끼. 단조소에서 도끼를 받은 뒤\n대성당의 아우렐과 싸운다'],
  ],
  quote: '"사슬을 주문한 건 원로들이었지. 벼린 건 나고."',
  intent: '사슬을 만든 손에게 사슬을 끊을 도구를 맡겼다.\n한 사람 안에 죄와 속죄를 함께 둔다.', foot: '-580m · 24',
}));

// 25 아우렐
add('아우렐', () => bossPage({
  depth: '-580m', ac: C.a4, side: 'r', boss: true, file: 'boss_aurel.jpg', cap: '도판 25 · 보스 ④ 아우렐',
  label: '⑥ 소금비 대성당 · 등장', name: '아우렐', sub: '장부를 믿고 고래를 묶었고, 죄를 혼자 뒤집어썼다',
  rows: [['종족', '유리해면족'], ['과거', '평의회 의장. 원로회의 장부를 의심하지 않고\n고래를 사슬로 묶고 노래를 셋으로 찢었다'], ['지금', '봉인 2(찢긴 노래 셋 중 둘째 \'찬가\'를 가둔 봉인)를\n품고, 대성당에서 혼자 죄를 뒤집어쓰고 있다'], ['만나는 곳', '-580m 소금비 대성당'], ['남기는 것', '부력 도약']],
  quote: '"72시간… 원로들이 내민 장부를 의심하지 않았다."\n"사슬을 끊은 뒤, 4만의 내일은 누가 책임지나."',
  intent: '가장 큰 죄인으로 보이던 사람이 속은 사람이었다. 그래도 직접 묶은 책임은 남는다. 그의 질문에는 엔딩이 답한다.', foot: '-580m · 25',
}));

// 새 27 왜: 악당을 두지 않았다

// 26 제17호 (원화 전까지 상징 문양)
add('제17호', () => bossPage({
  // 원화가 오면 그림/emblem_17.png만 바꾼다 (정사각, 900px 이상)
  depth: '-580m', ac: C.a4, side: 'r', boss: true, file: 'emblem_17.png', cap: '도판 26 · 제17호 상징 문양 (원화 제작 전)',
  label: '⑥ 소금비 대성당 · 히든', name: '제17호', sub: '제4화음을 받지 못한 옛 전우.\n남은 것은 인식표 하나',
  rows: [['종족', '골각족 유생'], ['과거', '제0호와 같은 어린 합창 잠수부. 명령대로 고래를\n재우는 데만 매달려 고통에 귀를 닫았다.\n그래서 제4화음을 받지 못했다'], ['지금', '깨어났지만 침식되었다.\n약점은 \'심연 강타\' 주문'], ['찾는 법', '-580m 대성당 둘째 방(8-2)의 배수관 아래.\n지나가는 길에서 벗어나 있어 일부러 찾아야 한다'], ['남기는 것', '인식표. 해구의 잠수부대 무덤도 인식표로 덮여 있어,\n제0호가 같은 부대였음을 깨닫는 복선이 된다']],
  intent: '주인공이 될 수도 있었던 사람을 히든 보스로\n두었다. 찾아낸 사람만 그 무게를 안다.', foot: '-580m · 26',
}));

// 27 전환 -850m
add('전환 -850m', () => transition({ far: 'banner_850_mausoleum.jpg', step: '⑦ 반대한 사람', name: '고래 낙하 영묘', depth: '-850m', ac: C.a5 }));

// 28 네레아
add('네레아', () => bossPage({
  depth: '-850m', ac: C.a5, side: 'l', boss: true, file: 'boss_nerea.jpg', cap: '도판 28 · 보스 ⑤ 네레아',
  label: '⑦ 고래 낙하 영묘 · 등장', name: '네레아', sub: '고래를 묶는 일에 유일하게 반대했다',
  rows: [['종족', '골각족 장례사제. 봉인 3(만가)을 지킨다'], ['낱말 풀이', '만가: 수명이 다한 생명을 바다로 돌려보내는 장례의 노래\n영묘: 죽은 고래가 가라앉아 쌓인 고래 낙하 묘지'], ['과거', '뼈마다 난 온기관 구멍을 보고도 \'늙어서 죽음\'이라고\n적어 왔다. 마지막 고래를 묶을 때에야 반대했다'], ['영묘의 고래', '원로회가 먼저 짜내고 버린 고래들이다'], ['지금', '만가가 새지 않게 영묘를 잠그고, 산 자를 모두 쫓아낸다'], ['만나는 곳', '-850m 고래 낙하 영묘'], ['남기는 것', '고래 음파, 심해종 망치']],
  quote: '"뼈의 구멍을 보아라. 이들은 늙어 죽지 않았다."\n"죽음을 막으면 탄생도 막힌다. 우리는 그날 둘을 함께 묶었다."',
  intent: '반대한 사람에게도 그 전까지 침묵한 잘못을 남겼다. 영묘의 뼈는 원로회가 전에도 같은 일을 했다는 증거가 된다.', foot: '-850m · 28',
}));

// 29 세 봉인 나란히

// 30 전환 -1,200m
add('전환 -1200m', () => transition({ far: 'banner_1200_trench.jpg', step: '⑧⑨⑩ 심장', name: '침묵의 잠수 해구', depth: '-1,200m', ac: C.ink }));

// 31 침묵의 합창 (원화 전까지 상징 문양)
add('침묵의 합창', () => bossPage({
  depth: '-1,200m', ac: C.ink, boss: true, file: 'emblem_chorus.png', cap: '도판 31 · 침묵의 합창 상징 문양 (원화 제작 전)',
  label: '⑧ 거짓 벽 너머 · 등장', name: '침묵의 합창', sub: '해구에서 쓰러진 동료 잠수부들의 원념',
  rows: [['종족', '해구에 버려진 어린 유생들의 원념'],
    ['과거', '300년 전 해구에서 거의 전멸한 잠수부대. 제0호·제17호와\n같은 부대. 온기를 직접 재어 장부가 틀렸다고 알렸지만,\n대답 대신 해구 문이 닫혔다'],
    ['지금', '해구의 숨은 무덤. 고래 음파로 거짓 벽을 열어야 찾는다'],
    ['왜 찾나', '실측 기록과 자기 정체를 안다(진실 각성).\n각성해야 코랄리아가 공명 음차를 건네고, 엔딩 C가 열린다'],
    ['만나는 곳', '엔딩 C를 고르면 오르카노스전 3페이즈에서 원념으로\n맞선다. 부수지 않고 음차로 달래, 동료들을 쉬게 한다']],
  quote: '"나눠 주는 온기 500. 다시 차는 온기 500.\n72시간 뒤에 멈출 조짐 없음." 무덤의 실측 기록',
  intent: '무덤을 찾는 것은 선택이다. 다른 길이 있었다는 증거를 본 사람만 세 번째 길을 고를 수 있다.', foot: '-1,200m · 31',
}));
// 32 오르카노스
add('오르카노스', () => bossPage({
  depth: '-1,200m', ac: C.ink, side: 'r', boss: true, file: 'boss_orcanos.jpg', cap: '도판 32 · 보스 ⑥ 오르카노스',
  label: '⑨⑩ 심장문과 심장 성소 · 등장', name: '오르카노스', sub: '최종 보스.\n이 도시를 300년 데워 온 고래',
  rows: [['종족', '늙은 발광 고래. 여러 고래 가운데 마지막 남은 한 마리'], ['과거', '노래가 자장가·찬가·만가로 찢겨 봉인됐다.\n제0호에게 제4화음(첫 숨결)을 주었다'], ['지금', '늙어 수명이 다했지만, 노래가 찢겨 죽지도 잠들지도\n못한다. 사슬에 묶인 채 300년째 식어 가며 앓는다'], ['어린 고래', '품고 있던 새끼. 어미와 함께 묶여 태어나지 못했다'], ['만나는 곳', '-1,200m 심장 성소. 바로 앞 심장문에서\n코랄리아와 최종 결전'], ['남기는 것', '심장 앞의 선택. 엔딩 A·B·C로 갈린다']],
  intent: '최종 보스는 300년을 앓은 피해자다.\n마지막 싸움의 목표도 그를 달래는 데 있다.', foot: '-1,200m · 32',
}));

// 33 최종전 구조
add('최종전 구조', () => {
  gauge('-1,200m', C.ink);
  head('⑩ 심장 성소 · 최종전', '마지막 싸움에서는 부수지 않고 달랜다', C.ink);
  cover('banner_1200_trench.jpg', 240, 250, 1584, 130);
  const box = (x, y, w, t, o = {}) => { rect(x, y, w, 96, o.fill || null, { s: o.stroke || C.ink, sw: 1.5 }); text(x, y + 28, t, { f: 'M', s: 26, w, al: 'c', lh: 130, c: o.c || C.ink }); };
  const Y = 560;
  box(240, Y - 48, 170, '1페이즈');
  line(410, Y, 446, Y);
  box(446, Y - 48, 170, '2페이즈');
  line(616, Y, 652, Y);
  box(652, Y - 48, 280, '원로장과의 대화', { fill: C.a3, stroke: C.a3, c: C.ivory });
  text(652, Y - 84, '전투 없음', { f: 'M', s: 22, c: C.a3, w: 280, al: 'c', lh: 130 });
  line(932, Y, 968, Y);
  box(968, Y - 48, 236, '심장 앞의 선택', { fill: C.win, stroke: C.win, c: C.ivory });
  line(1204, Y, 1240, Y);
  line(1240, 448, 1240, 690);
  [[448, 'A 영원한 온실 → 바로 엔딩'], [Y, 'B 정직한 겨울 → 바로 엔딩']].forEach(([y, t]) => { line(1240, y, 1290, y); text(1306, y - 18, t, { s: 26, w: 520, lh: 140 }); });
  line(1240, 690, 1290, 690, C.a5, 3);
  rect(1290, 642, 534, 96, 'E7E2D6');
  rect(1290, 642, 8, 96, C.a5);
  text(1320, 654, 'C 새벽의 첫 숨결 → 3페이즈 \'침묵의 합창\'\n공명 음차로 패링해 원념을 달랜다', { s: 24, w: 500, lh: 145 });
  rect(240, 642, 4, 118, C.a3);
  text(264, 640, '"남은 온기는 5년 치. 우리가 사는 동안은 충분하다."', { f: 'GB', s: 30, w: 940, lh: 130 });
  text(264, 684, '헥사 원로장(가칭)의 이 말은 누구나 듣는다. 실측 기록을 찾은 사람 앞에서는\n다른 길이 있었다고 인정하고, 그 뒤에 C가 열린다. 제0호는 방울 한 번으로 답한다.', { s: 23, w: 950, lh: 145 });
  text(240, 794, '3페이즈에서는 주문 피해가 0이다 (회복은 된다). 2페이즈까지는 패링 없이 대시만으로도 이길 수 있게 만든다.', { s: 23, w: 1584, lh: 150 });
  intent('악당을 때려서 끝내지 않고, 그 요구를 듣고 답하게 했다. 마지막 페이즈도 공격 대신 그동안 배운 패링으로 끝낸다.', C.ink);
  foot('-1,200m · 33');
});

// 34 엔딩 3갈래
add('엔딩 3갈래', () => {
  gauge('-1,200m', C.ink);
  head('⑩ 심장 성소 · 엔딩', '엔딩 3갈래. 그 값을 누가 치르는지가 다르다', C.ink);
  text(240, 468, '심장 앞의\n선택', { f: 'GB', s: 38, w: 190, lh: 130 });
  line(420, 520, 456, 520);
  line(456, 326, 456, 752);
  const E3 = [
    [326, 'A', '영원한 온실', '조건 없음', 'ending_a.png', '원로장의 요구대로 제4화음이 새 사슬이 된다. 4만 명은 당장 산다', '잃는 것  고래는 계속 묶여 있고, 어린 고래가 다음 담보가 된다', '값을 치르는 쪽  미래 세대'],
    [539, 'B', '정직한 겨울', '조건 없음', 'ending_b.png', '고래의 숨을 끊는다. 사체가 100년간 바다를 되살린다', '잃는 것  온실이 꺼지고, 어린 고래가 깨어나지 못한다', '값을 치르는 쪽  지금 세대와 어린 고래'],
    [752, 'C', '새벽의 첫 숨결', '진실 각성 + 공명 음차', 'ending_c.png', '원념을 달래고(3페이즈), 어린 고래가 노래를 물려받는다', '남는 일  원로들도 같은 온도에서 살며, 모자란 온기를 함께 메운다', '값을 치르는 쪽  모두가 나눠 진다'],
  ];
  E3.forEach(([y, k, n, cond, pic, v1, v2, v3], i) => {
    const hi = i === 2;
    line(456, y, 492, y, hi ? C.a5 : C.ink, hi ? 3 : 1.5);
    img(pic, 492, y - 100, 340, 200);
    text(864, y - 82, k, { f: 'GB', s: 56, c: hi ? C.a5 : C.ink, w: 60, lh: 110 });
    text(936, y - 78, n, { f: 'GB', s: 36, w: 330, lh: 120 });
    text(1280, y - 66, cond, { f: hi ? 'M' : 'R', s: 21, c: hi ? C.a5 : C.sub, w: 300, lh: 130 });
    text(864, y - 20, v1, { s: 23, w: 750, lh: 140 });
    text(864, y + 16, v2, { s: 23, c: C.sub, w: 750, lh: 140 });
    text(864, y + 56, v3, { f: 'M', s: 26, c: hi ? C.a5 : C.a3, w: 750, lh: 130 });
    if (!hi) { // 여기서 끝: 짧은 선과 마침 막대
      line(1620, y, 1700, y, C.ink, 1.5); rect(1700, y - 22, 6, 44, C.ink);
      text(1718, y - 16, '끝', { s: 24, w: 80, lh: 130 });
    } else { // 계속: 선이 장 밖으로 나간다
      line(1620, y, 1920, y, C.a5, 4);
      text(1630, y - 44, '이야기는 이어진다', { f: 'M', s: 22, c: C.a5, w: 220, lh: 130 });
    }
    if (i < 2) line(492, y + 106, 1824, y + 106, C.faint, 1);
  });
  intent('세 결말을 \'누가 값을 치르는가\'로 나눴다. 아우렐의 질문 "4만의 내일은 누가 책임지나"에\nA는 다음 세대라고 답하고, B는 답하지 못하고, C는 모두가 나눠서라고 답한다.', C.ink);
  foot('-1,200m · 34');
});

// 35 진엔딩 연출
add('진엔딩', () => {
  gauge('-1,200m', C.a5);
  head('⑩ 엔딩 C · 연출', '말할 수 없는 미래 세대에게, 제0호가 목소리를 돌려준다', C.a5);
  const S = [
    ['bl_endc_1_bell.jpg', '방울이 마지막으로 울린다.\n제0호가 꼬리의 끈을 스스로\n풀어 어린 고래에게 건넨다.\n방울은 하나뿐인 목소리였다'],
    ['bl_endc_2_song.jpg', '늙은 고래가 노래를\n물려주고 눈을 감는다.\n어린 고래가 처음으로\n소리를 낸다'],
    ['bl_endc_3_city.jpg', '원로들의 온실 문이 열린다.\n"…춥구나." 이제 모두가 같은\n온도에서 살며, 모자란 온기는\n배관과 발광 배양으로 메운다'],
    ['bl_endc_4_stele.jpg', '세레나가 서고를 나와 장부와\n잠수부대의 실측 기록을\n나란히 진실 비석에 새긴다.\n제0호는 살아남아 증언한다'],
  ];
  const w = 372, h = 209, gap = 32;
  S.forEach(([f, v], i) => {
    const x = 240 + i * (w + gap);
    text(x, 244, String(i + 1), { f: 'GB', s: 30, c: i === 0 ? C.a5 : C.sub, w: 40, lh: 110 });
    panel(f, x, 290, w, h);
    if (i < 3) tri(x + w + gap - 6, 290 + h / 2, 0, 18, C.ink);
    text(x, 516, v, { f: i === 0 ? 'M' : 'R', s: 22, w, lh: 148 });
  });
  rect(240, 680, 520, 176, C.stage);
  img('ending_c.png', 244, 684, 512, 168);
  rect(784, 680, 1040, 176, C.win);
  text(816, 692, '방울을 건네기 바로 앞, 헥사 원로장(가칭)', { s: 20, c: 'F2BD54', w: 980, lh: 140 });
  text(816, 720, '"아직 말도 못 하는 고래다. 누가 불평하겠느냐."', { f: 'GB', s: 30, c: C.ivory, w: 990, lh: 120 });
  text(816, 772, '광장의 진실 비석', { s: 20, c: 'F2BD54', w: 980, lh: 140 });
  text(816, 800, '"우리는 아이들의 몫을 꺼내 썼다. 다시는 떠넘기지 않으려고 장부를 여기 새긴다."', { f: 'M', s: 26, c: C.ivory, w: 1000, lh: 140 });
  source('1~4: ' + BL.replace('그림: ', '') + ' · 왼쪽 아래: 엔딩 C 그림', 864);
  intent('목소리를 잃은 제0호에게 방울은 하나뿐인 목소리였다.\n원로들은 벌하지 않고 같은 온도에서 살게 해, 메시지가 복수로 흐르지 않게 했다.', C.a5);
  foot('-1,200m · 35');
});

// 새 38 왜: 엔딩 둘이 대가를 치른다

// 새 39 원인과 결과
add('원인과 결과', () => {
  gauge(null, C.a4);
  head('수심별 내용 · 마무리', '부풀린 장부 하나가 지금의 싸움을 만들었다', C.a4);
  text(240, 216, '시작: 원로회가 장부를 부풀렸다. "72시간 안에 4만 명이 얼어 죽는다. 다른 길은 없다."', { f: 'M', s: 25, c: C.a4, w: 1584, lh: 130 });
  [['그래서 한 일', 240], ['그 때문에 벌어진 일', 610], ['지금 남은 것', 1120], ['플레이어가 겪는 일', 1490]].forEach(([h, x]) => text(x, 266, h, { s: 20, c: C.sub, w: 334, lh: 130 }));
  line(240, 298, 1824, 298, C.ink, 1.5);
  const G = [
    ['장부를 믿은 아우렐이\n고래를 사슬로 묶었다', [
      ['묶인 고래가 300년째 앓는다', 'th_cut_coralia.png', '면역체 코랄리아', '라이벌과 두 번 맞선다', '코랄리아'],
      ['폭주를 재우러 간 잠수부대가 거의 전멸', 'th_emblem_chorus.png', '침묵의 합창 · 제17호', '무덤을 찾아 진실을 안다', '침묵의 합창'],
      ['브론이 강요받아 사슬을 만들었다', 'th_cut_bron.png', '단조소의 대장장이', '사슬 끊을 도끼를 받는다', '브론'],
    ]],
    ['아우렐이 노래를\n셋으로 찢었다', [
      ['조각을 지킬 세 사람이 필요했다', 'th_boss_pelagia.jpg', '펠라기아 · 아우렐 · 네레아', '봉인을 풀고 능력을 얻는다', '펠라기아'],
      ['카일이 스승의 봉인 밸브를 잠갔다', 'th_cut_kyle.png', '기억 잃은 척하는 카일', '보스전에서 고백을 듣는다', '카일의 고백'],
    ]],
    ['그날 이후', [
      ['노틸라크가 산 채로 수문이 됐다', 'th_cut_nautilarch_f1.png', '회랑을 막은 첫 보스', '조류 대시로 길을 연다', '노틸라크'],
      ['세레나가 틀린 장부를 알고도 침묵했다', 'th_cut_serena.png', '서고의 기록자', '진엔딩에서 비석에 새긴다', '진엔딩'],
    ]],
  ];
  let y = 306;
  G.forEach(([cause, rows], gi) => {
    const top = y, h = rows.length * 81;
    rect(240, top + 6, 6, h - 14, C.a4);
    text(264, top + (h - (cause.includes('\n') ? 75 : 36)) / 2, cause, { f: 'M', s: 25, w: 290, lh: 150 });
    rows.forEach(([ev, pic, now, play, ref]) => {
      text(560, y + 24, '→', { s: 24, c: C.a4, w: 44, lh: 130 });
      text(610, y + 24, ev, { s: 23, w: 440, lh: 130 });
      text(1054, y + 24, '→', { s: 24, c: C.a4, w: 44, lh: 130 });
      if (pic.startsWith('th_cut_')) figure(pic, 1100, y + 10, 62, 62); else framed(pic, 1100, y + 10, 62);
      text(1178, y + 25, now, { f: 'M', s: 21, w: 300, lh: 130 });
      text(1490, y + 12, play, { s: 23, w: 334, lh: 130 });
      text(1490, y + 46, pg(ref) + '장', { s: 18, c: C.sub, w: 334, lh: 120 });
      y += 81;
    });
    if (gi < 2) line(240, y + 1, 1824, y + 1, C.a4, 1);
  });
  intent('지금 만나는 인물과 보스를 그날의 결정까지 거슬러 올라갈 수 있게 했다.', C.a4);
  foot('수심별 내용 · 0');
});


// 36 인물 관계도

// 37 13인 한눈에

// 새 42 기대 효과

// 제작 방법 부(화풍 기준·9파트·19일 기록·디렉터 결정)는 12/22 디렉터 지시로 삭제

// 41 크레딧
add('크레딧', () => {
  gauge('0m', C.a1);
  text(240, 200, '크레딧', { f: 'GB', s: 60, w: 600, lh: 120 });
  // 이름·연락처는 디렉터가 정해 준 뒤에만 채운다. 비어 있으면 줄 자체를 그리지 않는다
  const CREDIT = { name: '김택승', contact: '' };
  const R = [['기획 · 디렉션', CREDIT.name], ['연락처', CREDIT.contact], ['프로젝트 저장소', 'github.com/ts4187/PELAGOS'], ['웹 플레이', 'ts4187.github.io/PELAGOS/'], ['개발 상태', '개발 중. 실제 게임 화면은 아직 넣지 않았고, 3.0 이야기는 문서로만 확정했다'], ['글꼴', '경기천년제목 Bold·Medium (경기도 배포 글꼴)'], ['그림', '프로젝트에서 만든 2D 잉크·셀 그림. 블렌더 가안은 쓴 장마다 밝혔다']].filter(r => r[1]);
  line(240, 330, 1520, 330, C.ink, 1.5);
  R.forEach(([k, v], i) => {
    const y = 352 + i * 70;
    text(240, y, k, { s: 22, c: C.sub, w: 260, lh: 140 });
    text(520, y - 2, v, { s: 27, w: 1000, lh: 140 });
    line(240, y + 54, 1520, y + 54, C.faint, 1);
  });
  text(240, 920, '-1,200m까지 내려갔다가, 다시 0m로.', { f: 'GB', s: 30, c: C.sub, w: 1000, lh: 140 });
  foot('끝 · 41');
});

// ── 장 순서 옮기기 (수정요청안 12-21) ─────────────────────
// 인물 두 장은 게임 소개의 프롤로그 바로 뒤로, 보스 약속 두 장은 노틸라크를 소개한 뒤로 옮긴다
function moveAfter(names, after) {
  const items = names.map(n => SLIDES.splice(SLIDES.findIndex(q => q.name === n), 1)[0]);
  SLIDES.splice(SLIDES.findIndex(q => q.name === after) + 1, 0, ...items);
}
moveAfter(['규모 인물', '인물 관계도'], '프롤로그');
moveAfter(['보스 공통 규칙', '예고 4컷'], '노틸라크');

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
    else if (e.k === 'tri') { const w = e.s * 0.84, h = e.s, cx = e.x - Math.cos(e.ang) * h / 2, cy = e.y - Math.sin(e.ang) * h / 2; s.addShape(pptx.ShapeType.triangle, { x: IN(cx - w / 2), y: IN(cy - h / 2), w: IN(w), h: IN(h), rotate: e.ang * 180 / Math.PI + 90, fill: { color: e.f }, line: { type: 'none' } }); }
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
  CUR = sl.name;
  sl.fn();
  // 장을 끼워 넣어도 번호가 어긋나지 않게, 꼬리말 끝 숫자와 '도판 N'을 실제 장 번호로 바꾼다
  E.forEach(e => {
    if (e.k !== 't') return;
    e.f = e.s >= BIG ? 'B' : 'Md';
    e.lh = e.s >= BIG ? LH_BIG : LH_SMALL; // 12/22 디렉터 지시: 줄 간격은 두 가지만
    e.t = e.t.replace(/[–—]/g, '~'); // 경기천년제목에 없는 줄표는 물결표로
    if (e.foot) e.t = e.t.replace(/\d+$/, String(i + 1));
    e.t = e.t.replace(/도판 \d+(?!-)/, '도판 ' + (i + 1)).replace(/도판 \d+-/, '도판 ' + (i + 1) + '-');
  });
  fs.writeFileSync(path.join(SVG_OUT, `s${String(i).padStart(2, '0')}.svg`), toSVG(E));
  toPptx(pptx, E, sl.name);
  layout.push(E.filter(e => e.k === 't'));
  allText.push(`## ${i} ${sl.name}\n` + E.filter(e => e.k === 't').map(e => e.t).join('\n'));
});
fs.writeFileSync(path.join(SVG_OUT, '글_배치.json'), JSON.stringify(layout)); // 폭_검사.py가 읽는다
fs.writeFileSync(path.join(SVG_OUT, '전체_글.txt'), allText.join('\n\n'));
pptx.writeFile({ fileName: PPTX_OUT }).then(f => console.log('장 수', SLIDES.length, '→', path.basename(f)));
