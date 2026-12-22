// PELAGOS 3.0 스토리 기획서 생성기 (60장)
// 실행: NODE_PATH=<pptxgenjs가 설치된 node_modules> node 덱_생성.cjs <SVG 출력 폴더>
// 기준: 기획/서사 및 세계관/PELAGOS 3.0 스토리 인계서.md. 인용 대사는 인계서 §7과 7-3 확정본에서 글자 그대로 옮긴다.
'use strict';
const D = require('./도구.cjs');
const S = require('./장면.cjs');
const { C, K, add, pg, span, rect, line, oval, poly, tri, text, img, cover, gauge, head, intent, foot, figure, stand, elderMark, curve, arc, whale, chain, drop, note, bell, dome, book, sheet, cold, kid, arrow, pipe, face, ribs } = D;
const DK = 'F2BD54'; // 어두운 칸 위의 강조 글
const ZC = { '0m': 'B8862F', '-150m': '2F9C8C', '-350m': 'C9554A', '-420m': '3D62A6', '-580m': 'B85C26', '-850m': '6E5FB0', '-1,200m': '1C2A3A' };
const ACT = [['1막 깨어남', C.a1], ['2막 온실과 첫 봉인', C.a3], ['3막 장부를 쥔 자들', C.a4], ['4막 진실과 선택', C.a5]];
const PARTS = [['기획 의도와 세계', '부1', '네 화음'], ['300년 전', '부2', '남은 5년'], ['인물 한눈에', '부3', '관계 지금'], ['내려가는 이야기', '부4', '반전'], ['엔딩', '부5', '원인과 결과']];
const MARK = '원로회 문양: 원화 제작 전';

// ── 틀 ──────────────────────────────────────────────────────
// 가로 수심선 (그림 띠를 쓰는 장의 아래쪽)
function ruler(depth, ac, x0 = 240, x1 = 1480, y = 986) {
  const DS = ['0m', '-150m', '-350m', '-580m', '-850m', '-1,200m'];
  line(x0, y, x1, y, C.ink, 1.5);
  DS.forEach((d, i) => {
    const x = x0 + (x1 - x0) * i / 5, on = d === depth;
    rect(x - (on ? 3 : 0.75), y - (on ? 13 : 6), on ? 6 : 1.5, on ? 26 : 12, on ? ac : C.ink);
    text(i === 5 ? x - 130 : x + 10, y + 8, d, { s: on ? 21 : 18, c: on ? ac : C.sub, w: 130, al: i === 5 ? 'r' : 'l' });
  });
  if (depth === '-420m') { const x = x0 + (x1 - x0) * 0.49; rect(x - 3, y - 13, 6, 26, ac); text(x + 10, y + 8, '-420m', { s: 21, c: ac, w: 90 }); }
}
// 부 표지: 위는 그림, 아래는 이름과 차례
function section(i, pic, line1, items) {
  cover(pic, 0, 0, 1920, 520);
  PARTS.forEach(([n], k) => { const x = 240 + k * 321, on = k === i; rect(x, 552, 300, on ? 6 : 1.5, on ? C.a1 : C.faint); text(x, 566, n, { s: 23, c: on ? C.ink : '8B8A83', w: 300 }); });
  text(240, 624, PARTS[i][0], { s: 92, w: 1100 });
  text(240, 744, line1, { s: 28, c: C.sub, w: 1584 });
  const n = Math.ceil(items.length / 2), cw = 1584 / Math.min(items.length, 5) - 20;
  items.forEach(([k, t], j) => { const x = 240 + j * (cw + 25); line(x, 830, x + cw, 830, C.ink, 1.5); text(x, 846, k, { s: 25, w: cw }); text(x, 884, String(pg(t)), { s: 40, c: C.a1, w: cw }); });
  foot((i + 1) + '부 · 0');
}
// 단계 장: 화면 폭 그림 위에 인물이 서 있고, 아래에 사건 셋과 알게 되는 것
function step(o) {
  const H = 430; cover(o.pic, 0, 0, 1920, H); if (o.mid) cover(o.mid, 0, 0, 1920, H);
  (o.who || []).forEach(([f, x, h, boss]) => {
    if (f.startsWith('cut_')) stand(f, x, H - h - 6, h, h);
    else if (['share', 'ledger', 'pipe'].includes(f)) { elderMark(f, x, H - h - 30, h, h); rect(x, H - h - 30, h, h, null, { s: C.a3, sw: 4 }); }
    else { cover(f, x, H - h - 30, h, h); rect(x, H - h - 30, h, h, null, { s: boss ? C.a3 : K.L, sw: 4 }); }
  });
  rect(0, H, 1920, 64, C.win);
  text(240, H + 13, o.quote[0], { s: 23, c: DK, w: 330 }); text(560, H + 8, o.quote[1], { s: 34, c: C.ivory, w: 1264 });
  text(240, 514, o.n + '단계 · ' + o.place, { s: 26, c: o.ac, w: 1000 });
  text(240, 550, o.title, { s: 48, w: 1330 });
  text(1384, 508, o.depth, { s: 88, c: o.ac, w: 440, al: 'r' });
  if ((o.who || []).some(q => q[0] === 'share')) text(1524, H + 18, MARK, { s: 18, c: C.ivorySub, w: 300, al: 'r' });
  const w = 316, h = 178;
  o.beats.forEach(([sc, t], i) => {
    const x = 240 + i * (w + 40), y = 640;
    S[sc](x, y, w, h);
    oval(x + 24, y + 24, 20, o.ac); text(x + 4, y + 7, String(i + 1), { s: 24, c: C.ivory, w: 40, al: 'c' });
    text(x, y + h + 10, t, { s: 24, w: w + 30 });
    if (i < o.beats.length - 1) tri(x + w + 32, y + h / 2, 0, 22, o.ac);
  });
  rect(1328, 640, 6, 262, o.ac);
  text(1356, 638, '이때 알게 되는 것', { s: 23, c: o.ac, w: 468 });
  text(1356, 676, o.know, { s: 31, w: 468 });
  if (o.memo) text(1356, 806, o.memo, { s: 22, c: C.sub, w: 468 });
  ruler(o.depth, o.ac); foot(o.n + '단계 · 0');
}
// 인물 장: 왼쪽 큰 그림, 오른쪽 과거 → 지금 → 결말 그림 셋, 대사, 이어진 사람
function person(o) {
  gauge(o.depth, o.ac);
  head(o.label, o.name + ' · ' + o.sub, o.ac);
  if (o.file.startsWith('cut_')) figure(o.file, 240, 236, 520, 590);
  else { rect(240, 236, 520, 590, C.stage, { s: C.ink, sw: 1.5 }); if (o.file.startsWith('emblem')) img(o.file, 250, 246, 500, 570); else cover(o.file, 242, 238, 516, 586); }
  if (o.boss) rect(237, 233, 526, 596, null, { s: C.a3, sw: 6 });
  text(240, 838, o.species, { s: 23, c: C.sub, w: 540 });
  o.tiles.forEach(([sc, k, t], i) => {
    const x = 800 + i * 350;
    S[sc](x, 236, 324, 230);
    if (i < 2) tri(x + 346, 351, 0, 20, o.ac);
    text(x, 478, k, { s: 30, c: o.ac, w: 324 }); text(x, 520, t, { s: 25, w: 336 });
  });
  const q = o.quote || [], qh = q.length ? 26 + q.length * 42 : 0, qy = 640;
  if (q.length) { rect(800, qy, 1024, qh, C.win); q.forEach((t, i) => text(828, qy + 12 + i * 42, t, { s: 32, c: C.ivory, w: 980 })); }
  const ry = q.length ? qy + qh + (q.length > 1 ? 16 : 28) : 690;
  (o.rel || []).forEach(([f, n, v, b], i) => { const x = 800 + i * 350; face(f, x, ry, 100, b); text(x + 114, ry + 2, n, { s: 26, w: 220 }); text(x + 114, ry + 38, v, { s: 22, c: C.sub, w: 224 }); });
  if ((o.rel || []).some(q => q[0] === 'share')) text(1424, 872, MARK, { s: 18, c: C.sub, w: 400, al: 'r' });
  intent(o.role, o.ac, 900, '맡은 몫');
  foot(o.depth + ' · 0');
}

// ── 여는 장 ─────────────────────────────────────────────────
add('표지', () => {
  cover('title_v2.jpg', 0, 0, 1920, 700);
  text(240, 726, 'PELAGOS 3.0', { s: 104, w: 1000 });
  text(240, 862, '스토리 기획서', { s: 48, w: 600 });
  text(240, 936, '세계관 · 인물 17명 · 0m에서 -1,200m까지 · 엔딩 3갈래', { s: 26, c: C.sub, w: 1000 });
  rect(1240, 752, 6, 176, C.a3);
  text(1270, 744, '남은 온기는 5년.\n원로들은 그걸로\n충분하다고 했다.', { s: 40, w: 560 });
  text(1270, 902, '기획 · 디렉션  김택승', { s: 26, w: 560 });
  text(1270, 942, '2026년 12월 · 문서로 확정한 이야기, 게임에는 아직 없음', { s: 21, c: C.sub, w: 600 });
});
add('목차', () => {
  text(240, 64, '목차', { s: 84, w: 500 });
  const P = [['ending_c.png', [['메시지', '메시지'], ['국민연금 비유', '국민연금'], ['온기로 사는 도시', '도시'], ['종족', '종족'], ['네 화음', '네 화음']]],
    ['banner_850_mausoleum.jpg', [['전체 연표', '연표'], ['먼저 버려진 고래들', '버려진 고래'], ['대동결의 밤', '대동결'], ['72시간의 진실', '72시간'], ['남은 온기 5년', '남은 5년']]],
    ['cast_row.jpg', [['등장인물 17명', '17명'], ['300년 전의 관계', '관계 옛날'], ['지금의 관계', '관계 지금']]],
    ['banner_350_greenhouse.jpg', [['4막 한눈에', '한눈에'], ['1막 깨어남', '단계1'], ['2막 온실과 첫 봉인', '단계3'], ['3막 장부를 쥔 자들', '단계5'], ['4막 진실과 선택', '단계8'], ['믿은 것과 실제', '반전']]],
    ['banner_1200_trench.jpg', [['갈리는 조건', '조건'], ['세 결말 비교', '비교'], ['A · B · C', '엔딩A'], ['방울을 건네는 장면', '방울'], ['원인과 결과', '원인과 결과']]]];
  P.forEach(([f, L], i) => {
    const x = 240 + i * 321, w = 300;
    cover(f, x, 196, w, 150); rect(x, 346, w, 6, C.a1);
    text(x, 364, PARTS[i][0], { s: 32, w }); text(x, 406, span(PARTS[i][1], PARTS[i][2]), { s: 24, c: C.a1, w });
    L.forEach(([k, t], j) => { const y = 456 + j * 42; text(x, y, k, { s: 23, w: 250 }); text(x + 220, y, String(pg(t)), { s: 23, c: C.sub, w: 80, al: 'r' }); line(x, y + 37, x + w, y + 37, C.faint, 1); });
  });
  text(240, 744, '수심으로 찾기', { s: 26, c: C.a1, w: 400 });
  const T = [['0m', '등대 항구', 'z00_harbor_far_band.jpg'], ['-150m', '유리 회랑', 'z01_corridor_far_band.jpg'], ['-350m', '온실', 'banner_350_greenhouse.jpg'], ['-420m', '해파리 협곡', 'banner_420_canyon.jpg'], ['-580m', '단조소', 'banner_580_forge_cathedral.jpg'], ['-580m', '대성당', 'boss_aurel.jpg'], ['-850m', '영묘', 'banner_850_mausoleum.jpg'], ['-1,200m', '해구 무덤', 'emblem_chorus.png'], ['-1,200m', '심장문', 'cut_coralia.png'], ['-1,200m', '심장 성소', 'boss_orcanos.jpg']];
  T.forEach(([d, n, f], i) => { const x = 240 + i * 159.5, w = 148; rect(x, 790, w, 84, C.stage); if (f.startsWith('cut_')) stand(f, x, 792, w, 82); else cover(f, x, 790, w, 84); text(x, 880, d, { s: 21, c: ZC[d], w }); text(x, 910, n, { s: 22, w }); text(x, 942, pg('단계' + (i + 1)) + '장', { s: 20, c: C.sub, w }); });
  text(240, 1006, '부록: 핵심 대사 ' + span('대사 원로회', '대사 모음') + ' · 자주 나올 질문 ' + pg('질문') + ' · 크레딧 ' + pg('크레딧'), { s: 21, c: C.sub, w: 1200 });
  foot('목차 · 0');
});

// ── 1부 기획 의도와 세계 ─────────────────────────────────────
add('부1', () => section(0, 'z00_harbor_far_band.jpg', '무엇을 말하려는 이야기인지, 그 말을 어떤 세계에 담았는지', [['메시지', '메시지'], ['국민연금 비유', '국민연금'], ['온기로 사는 도시', '도시'], ['종족', '종족'], ['네 화음', '네 화음']]));
add('메시지', () => {
  gauge(null, C.a1);
  head('기획 의도 · 메시지', '식어 가는 고래의 체온으로 사는 도시. 버려졌던 아이가 고래의 마지막을 정한다', C.a1);
  rect(240, 226, 1584, 130, C.win); text(240, 250, '미래 세대에게 희생을 강요하지 마라', { s: 66, c: C.ivory, w: 1584, al: 'c' });
  const Q = [['누가 몫을 정하나', '원로회 셋이 장부를\n쥐고 온기를 나눈다', C.a3], ['누가 값을 치르나', '제0호, 잠수부대, 카일,\n태어나지 못한 고래', C.ink], ['왜 항의하지 못하나', '제0호는 목소리를 잃었고\n어린 고래는 말하지 못한다', C.ink], ['그러면 어떻게 하나', '나눠 주는 만큼만 쓰고\n모자란 몫은 나눠 진다', C.a2]];
  const SC = ['원로셋', null, '방울대답', '나눠짐'];
  Q.forEach(([k, v, c], i) => {
    const x = 240 + i * 404, w = 372, h = 300, y = 392;
    if (SC[i]) S[SC[i]](x, y, w, h); else {
      rect(x, y, w, h, C.stage); stand('cut_pilgrim.png', x + 10, y + 14, 170, 140); stand('cut_kyle.png', x + 190, y + 14, 170, 140);
      img('emblem_chorus.png', x + 24, y + 160, 140, 132); whale(x + 276, y + 226, 150, { c: K.W, belly: 'D8D2C2', eye: 'shut', eyec: '15191E' });
    }
    if (i < 3) tri(x + w + 28, y + h / 2, 0, 24, C.a1);
    text(x, y + h + 14, k, { s: 36, c, w: 390 }); text(x, y + h + 64, v, { s: 26, w: 390 });
  });
  intent('이 네 물음이 이야기의 뼈대다. 원로회, 희생된 아이들, 목소리를 잃은 주인공, 진엔딩이 하나씩 답을 맡는다.', C.a1);
  text(1424, 878 - 14, MARK, { s: 18, c: C.sub, w: 400, al: 'r' });
  foot('1부 · 0');
});
// 물통: 가득 찬 정도(k)와 드나드는 양
function tank(x, y, w, h, k, c) { rect(x, y, w, h, 'E4DED1', { s: C.ink, sw: 3 }); rect(x + 3, y + h * (1 - k), w - 6, h * k - 3, c); }
add('국민연금', () => {
  gauge(null, C.a1);
  head('기획 의도 · 현실의 비유', '몫보다 많이 꺼내 쓰면 다음 세대가 빈 통을 받는다', C.a1);
  [['현실', '국민연금', 240], ['게임', '고래의 온기', 1052]].forEach(([a, b, x], i) => {
    rect(x, 236, 772, 474, i ? C.stage : 'E7E2D6'); const ink = i ? C.ivory : C.ink, sub = i ? C.ivorySub : C.sub;
    text(x + 28, 250, a, { s: 24, c: i ? DK : C.a1, w: 200 }); text(x + 28, 280, b, { s: 42, c: ink, w: 500 });
    if (i) { whale(x + 386, 480, 330, { eye: 'shut' }); chain(x + 300, 392, x + 320, 566, K.G, 9); chain(x + 440, 392, x + 430, 566, K.G, 9); text(x + 240, 580, '남은 온기 1만', { s: 28, c: DK, w: 292, al: 'c' }); }
    else { tank(x + 290, 372, 190, 200, 0.62, 'D9A441'); text(x + 240, 580, '연금 기금', { s: 28, c: ink, w: 292, al: 'c' }); }
    // 들어오는 쪽
    arrow(x + 40, 480, x + 190, 480, i ? K.L : C.a2, 6, 22); text(x + 20, 500, i ? '다시 차는 온기\n묶인 뒤 0' : '일하는 세대가\n내는 보험료', { s: 23, c: ink, w: 220 });
    arrow(x + 580, 480, x + 744, 480, C.a3, 16, 40); text(x + 570, 510, i ? '짜내는 온기\n해마다 2,000' : '받는 세대에게\n나가는 연금', { s: 23, c: ink, w: 200 });
    text(x + 28, 648, i ? '몫을 정하는 원로회의 남은 수명도 5년쯤이다' : '나가는 돈이 더 많으면 기금이 줄어든다', { s: 26, c: sub, w: 720 });
  });
  tri(1048, 470, 0, 30, C.a1);
  text(240, 726, '나중에 부담을 질 세대', { s: 24, c: C.a3, w: 400 });
  [['현실', '지금의 청년과 앞으로 태어날 아이들'], ['게임', '제0호, 카일, 태어나지 못한 어린 고래']].forEach(([a, b], i) => text(240 + i * 812, 762, a + ': ' + b, { s: 32, w: 780 }));
  text(240, 822, '현실 자료: 기금 소진 전망은 개정 전 2056년, 개정 뒤 2064년(수익률 4.5%)~2071년(5.5%). 가정에 따라 달라진다.\n출처: 더팩트 2025.3.20 · 한국세정신문 2026.10.1', { s: 20, c: C.sub, w: 1584 });
  intent('비유하는 것은 \'몫을 정하는 구조\'다. 연금을 받는 어르신을 욕심 많은 사람으로 그리지 않는다.', C.a1);
  foot('1부 · 0');
});
add('도시', () => {
  gauge(null, C.a1);
  head('세계 · 유리 도시 펠라고스', '고래의 온기는 온실로 먼저 가고, 항구에는 거의 남지 않는다', C.a1);
  rect(240, 236, 1044, 640, C.stage);
  // 단면: 위에 온실과 항구, 아래에 고래
  text(268, 250, '도시의 단면', { s: 22, c: C.ivorySub, w: 300 });
  dome(560, 520, 420, 200, K.G, true); text(400, 530, '원로들의 온실', { s: 28, c: DK, w: 320, al: 'c' });
  dome(1050, 520, 330, 150, '5C7480'); cold(960, 330, 18); cold(1140, 320, 22); cold(1050, 290, 14); text(890, 530, '등대 항구', { s: 28, c: K.B, w: 320, al: 'c' });
  whale(760, 736, 560, { eye: 'shut' }); text(268, 828, '마지막 고래 오르카노스', { s: 24, c: C.ivorySub, w: 300 });
  [620, 680, 740].forEach(x => { pipe([[x, 656], [x, 590]], K.R, 14); drop(x, 624, 13); }); tri(680, 576, -Math.PI / 2, 28, K.R);
  pipe([[1000, 684], [1000, 590]], '6C7780', 5); tri(1000, 574, -Math.PI / 2, 16, '6C7780');
  text(1330, 236, '이 세계의 규칙', { s: 26, c: C.a1, w: 494 });
  [['유리 돔', '고래의 온기와 빛을\n가두는 심해 온실', 0], ['비', '천장에서 떨어지는\n짠 염수 폭포', 1], ['등불', '빛을 내는 플랑크톤.\n불은 없다', 2], ['숨', '모두 물속에서 산다.\n공기 방은 없다', 3]].forEach(([k, v, i]) => {
    const y = 280 + i * 150; rect(1330, y, 130, 130, C.stage); const cx = 1395, cy = y + 65;
    if (i === 0) dome(cx, cy + 38, 100, 74, K.L); if (i === 1) [-36, -12, 12, 36].forEach((d, j) => { line(cx + d, y + 14, cx + d, y + 74 + (j % 2) * 26, K.B, 6); oval(cx + d, y + 84 + (j % 2) * 26, 6, K.W); });
    if (i === 2) { rect(cx - 24, cy - 30, 48, 66, null, { s: K.L, sw: 4 }); [[-8, -8], [10, 4], [-4, 18], [8, -18]].forEach(([a, b]) => oval(cx + a, cy + b, 5, K.T)); line(cx - 14, cy - 40, cx + 14, cy - 40, K.L, 5); }
    if (i === 3) { kid(cx, cy - 6, 76); }
    text(1482, y + 4, k, { s: 36, w: 340 }); text(1482, y + 54, v, { s: 25, w: 342 });
  });
  intent('사람은 나오지 않는다. 따뜻한 온실과 추운 항구를 한눈에 갈라, 온기의 몫이 고르지 않다는 것을 먼저 보게 한다.', C.a1);
  foot('1부 · 0');
});
add('종족', () => {
  gauge(null, C.a1);
  head('세계 · 종족', '모든 종족은 실제 심해 생물에서 왔다', C.a1);
  const G = [['cut_pilgrim.png', '골각족', '가라앉은 고래에\n모여 사는 생물들', '제0호 · 카일 · 네레아 · 제17호'], ['boss_aurel.jpg', '유리해면족', '유리 성분으로 몸을\n엮고 아주 오래 산다', '아우렐 · 원로회 셋'], ['boss_pelagia.jpg', '홍해파리족', '늙으면 어린 몸으로\n되돌아간다', '펠라기아'], ['cut_orphe.png', '투구게족', '살아 있는 화석이라\n불린다', '오르페'], ['cut_cornel.png', '소라게족', '빈 껍데기를\n집으로 삼는다', '코넬'],
    ['cut_bron.png', '비늘발고둥', '뜨거운 물구멍 곁에서\n쇳빛 비늘을 두른다', '브론'], ['cut_serena.png', '바다천사', '껍데기 없이 날개로\n헤엄치는 조개류', '세레나'], ['cut_nautilarch_f1.png', '앵무조개', '방으로 나뉜 껍데기로\n뜨고 가라앉는다', '노틸라크'], ['cut_coralia.png', '산호·진주 폴립', '작은 몸이 모여\n하나로 산다', '코랄리아'], ['boss_orcanos.jpg', '발광 고래', '죽으면 바다 밑\n생태계를 먹여 살린다', '오르카노스']];
  G.forEach(([f, n, v, w], i) => {
    const x = 240 + (i % 5) * 321, y = 232 + Math.floor(i / 5) * 330;
    rect(x, y, 300, 176, C.stage); if (f.startsWith('cut_')) stand(f, x + 10, y + 6, 280, 168); else cover(f, x, y, 300, 176);
    text(x, y + 182, n, { s: 31, w: 300 }); text(x, y + 220, v, { s: 22, c: C.sub, w: 310 }); text(x, y + 284, w, { s: 21, c: C.a1, w: 316 });
  });
  intent('실제 생물의 특징이 인물의 성격과 일을 정한다. 오래 사는 유리해면이라 원로들은 300년 전 그 자리에 지금도 앉아 있다.', C.a1);
  foot('1부 · 0');
});
add('네 화음', () => {
  gauge(null, C.a1);
  head('세계 · 고래의 노래', '고래의 삶을 이끄는 네 화음. 셋은 찢겨 갇혔고 하나가 남았다', C.a1);
  rect(240, 236, 1584, 640, C.stage);
  whale(470, 556, 400, { eye: 'shut' }); text(290, 670, '오르카노스', { s: 28, c: C.ivorySub, w: 360, al: 'c' });
  [['자장가', '잠', '펠라기아가 가두고 있다', 'boss_pelagia.jpg', K.B, 1], ['찬가', '빛', '아우렐이 가두고 있다', 'boss_aurel.jpg', K.G, 1], ['만가', '죽음', '네레아가 가두고 있다', 'boss_nerea.jpg', K.V, 1], ['첫 숨결', '탄생', '고래가 제0호에게 주었다', 'cut_pilgrim.png', K.W, 0]].forEach(([n, m, v, f, c, cut], i) => {
    const y = 316 + i * 152;
    curve([[660, 540 + i * 10], [760, 556 + (y - 556) * 0.6], [860, y]], c, 6); if (cut) { line(772, 556 + (y - 556) * 0.6 - 26, 796, 556 + (y - 556) * 0.6 + 26, C.stage, 16); }
    note(910, y, 70, c); text(972, y - 48, n, { s: 46, c, w: 260 }); text(972, y + 10, '이끄는 것: ' + m, { s: 25, c: C.ivorySub, w: 300 });
    face(f, 1290, y - 62, 124, !!cut); text(1440, y - 40, v, { s: 29, c: C.ivory, w: 370 }); text(1440, y + 2, cut ? '봉인 ' + (i + 1) : '제4화음. 목소리를 잃은 까닭', { s: 23, c, w: 370 });
    if (i < 3) line(972, y + 76, 1796, y + 76, K.D, 1.5);
  });
  intent('잠과 빛과 죽음을 빼앗긴 고래는 잠들지도 죽지도 못한 채 온기를 계속 낸다. 봉인을 풀 때마다 노래가 한 조각씩 돌아온다.', C.a1);
  foot('1부 · 0');
});

// ── 2부 300년 전 ────────────────────────────────────────────
add('부2', () => section(1, 'banner_850_mausoleum.jpg', '고래가 여러 마리였던 때부터 제0호가 깨어나는 날까지', [['전체 연표', '연표'], ['먼저 버려진 고래들', '버려진 고래'], ['대동결의 밤', '대동결'], ['72시간의 진실', '72시간'], ['남은 온기 5년', '남은 5년']]));
add('연표', () => {
  gauge(null, C.sub);
  head('300년 전 · 전체 연표', '원로회는 고래를 한 마리씩 짜내고 버렸고, 마지막 한 마리를 묶었다', C.ink);
  const T = [['여러고래', '아주 오래전', '고래들이 나눠 준 온기로\n도시가 시작됐다', C.a2], ['온기관', '그 뒤 수백 년', '원로회가 온기관을 꽂아\n몫보다 많이 꺼냈다', C.a3], ['마지막고래', '300년 전', '마지막 한 마리만\n남아 식어 갔다', C.ink],
    ['사슬', '대동결의 밤', '부풀린 장부를 믿고\n고래를 사슬로 묶었다', C.a3], ['잠수부대', '같은 밤', '폭주를 재우러 간 아이들이\n거의 돌아오지 못했다', C.a3], ['남은다섯', '지금', '남은 온기 5년 치.\n제0호가 깨어난다', C.a1]];
  // 위 세 칸 → 아래 세 칸으로 이어지는 길
  T.forEach(([sc, k, v, c], i) => {
    const x = 240 + (i % 3) * 540, y = 236 + Math.floor(i / 3) * 336;
    S[sc](x, y, 504, 214); rect(x, y + 214, 504, 6, c);
    text(x, y + 226, k, { s: 32, c, w: 230 }); text(x + 210, y + 228, v, { s: 24, w: 300 });
    if (i % 3 < 2) tri(x + 534, y + 107, 0, 26, C.ink);
  });
  intent('오래된 욕심이 한 번의 밤으로 터진 구조다. 앞의 고래들은 죽으면 다음 고래가 있어 묶지 않았고, 사슬은 이 밤이 처음이다.', C.ink);
  foot('2부 · 0');
});
add('버려진 고래', () => {
  gauge('-850m', C.a5);
  head('300년 전 · 먼저 버려진 고래들', '영묘에 누운 고래들은 늙어 죽지 않았다', C.a5);
  // 돌고 도는 고리: 꽂는다 → 식는다 → 버린다 → 다음 고래
  const N = [['온기관', '온기관을 꽂는다', 240, 236], ['마지막고래', '고래가 식는다', 700, 236], ['버려진고래', '영묘로 가라앉는다', 700, 552], ['여러고래', '다음 고래로 옮긴다', 240, 552]];
  N.forEach(([sc, t, x, y]) => { S[sc](x, y, 400, 236); text(x, y + 240, t, { s: 30, w: 400, al: 'c' }); });
  arrow(648, 354, 694, 354, C.a3, 6, 24); arrow(1128, 474, 1128, 560, C.a3, 6, 24); arrow(694, 670, 648, 670, C.a3, 6, 24); arrow(216, 560, 216, 474, C.a3, 6, 24);
  rect(1190, 236, 634, 270, 'E7E2D6'); text(1222, 256, '장례 기록', { s: 26, c: C.sub, w: 500 }); text(1222, 310, '\'늙어서 죽음\'', { s: 60, w: 580 }); text(1222, 410, '모든 고래가 똑같이\n이렇게 적혀 있다', { s: 26, c: C.sub, w: 580 });
  rect(1190, 552, 634, 276, '241F38'); ribs(1650, 806, 300, 190, true); text(1222, 572, '실제 뼈', { s: 26, c: DK, w: 300 }); text(1222, 622, '늑골마다\n같은 크기의\n구멍', { s: 44, c: C.ivory, w: 300 });
  text(1440, 506, '≠', { s: 40, c: C.a3, w: 130, al: 'c' });
  intent('네레아는 이 구멍을 보고도 그날 밤까지 침묵했다. 3막에서 플레이어가 직접 뼈를 보고 기록이 거짓임을 안다.', C.a5);
  foot('2부 · 0');
});
add('대동결', () => {
  gauge('-1,200m', C.ink);
  head('300년 전 · 대동결의 밤', '부풀린 장부가 마지막 고래를 묶었고, 값은 아이들이 치렀다', C.ink);
  const P = [['장부72', '원로회가 장부를 내민다', '"72시간 안에 4만 명이\n얼어 죽는다"'], ['장부믿음', '아우렐이 믿는다', '의심하지 않고\n결박을 맡았다'], ['사슬', '고래를 묶는다', '브론이 강요받아 만든\n사슬이다'], ['찢긴노래', '노래를 찢는다', '자장가, 찬가, 만가를\n사제 셋이 품었다'], ['폭주', '고래가 폭주한다', '잠들지도 죽지도\n못하게 됐다'], ['닫힌문', '해구 문이 닫힌다', '아이들의 기록에\n대답은 없었다']];
  P.forEach(([sc, k, v], i) => {
    const x = 240 + (i % 3) * 540, y = 236 + Math.floor(i / 3) * 326;
    S[sc](x, y, 300, 290); oval(x + 28, y + 28, 22, C.a3); text(x + 6, y + 9, String(i + 1), { s: 26, c: C.ivory, w: 44, al: 'c' });
    text(x + 314, y + 40, k.replace(' ', '\n'), { s: 31, w: 216 }); text(x + 314, y + 140, v, { s: 22, c: C.sub, w: 226 });
  });
  intent('맨 앞에는 장부가, 맨 끝에는 아이들이 있다. 결정 하나가 다음 일을 부르고, 그 값이 가장 약한 쪽으로 흘러가게 짰다.', C.ink);
  foot('2부 · 0');
});
add('72시간', () => {
  gauge('-1,200m', C.ink);
  head('300년 전 · 72시간의 진실', '72시간은 반은 사실, 반은 핑계였다. 다른 길이 있었다', C.ink);
  rect(240, 236, 780, 200, C.stage); rect(1044, 236, 780, 200, C.a3);
  text(272, 250, '사실', { s: 26, c: DK, w: 200 }); text(272, 292, '고래는 늙었고 도시는\n추워지고 있었다', { s: 40, c: C.ivory, w: 500 }); whale(890, 336, 210, { eye: 'shut' });
  text(1076, 250, '핑계', { s: 26, c: C.ivory, w: 200 }); text(1076, 292, '\'72시간\'이라는 기한과\n\'다른 길은 없다\'는 말', { s: 40, c: C.ivory, w: 520 }); book(1710, 336, 150, 108, C.ivory);
  text(240, 456, '감춰진 다른 길', { s: 28, c: C.a2, w: 500 });
  const y = 506, hh = 150;
  [['고래가 스스로\n나눠 주는 500', (x) => { whale(x + 70, y + 74, 112, {}); drop(x + 36, y + 32, 13); }], ['열수 배관', (x) => { pipe([[x + 18, y + 110], [x + 56, y + 110], [x + 56, y + 46], [x + 122, y + 46]], K.R, 16); drop(x + 100, y + 90, 16, K.R); }], ['발광 배양', (x) => { rect(x + 38, y + 30, 64, 92, null, { s: K.L, sw: 4 }); [[56, 60], [84, 74], [62, 98], [82, 46], [76, 104]].forEach(([a, b]) => oval(x + a, y + b, 7, K.T)); }]].forEach(([t, fn], i) => {
    const x = 240 + i * 330; rect(x, y, 140, hh, C.stage); fn(x); text(x + 150, y + 44, t, { s: 23, w: 156 }); if (i < 2) text(x + 288, y + 44, '+', { s: 48, c: C.a2, w: 40, al: 'c' });
  });
  arrow(1180, y + 75, 1236, y + 75, C.a2, 6, 24);
  rect(1256, y, 270, hh, C.a2); text(1256, y + 22, '4만 명은\n버틸 수 있었다', { s: 34, c: C.ivory, w: 270, al: 'c' });
  rect(1554, y, 270, hh, null, { s: C.a3, sw: 5 }); text(1554, y + 22, '원로들의 온실은\n식는다', { s: 34, c: C.a3, w: 270, al: 'c' });
  rect(240, 686, 1584, 78, C.win); text(268, 702, '"그래, 다른 길은 있었다. 우리 온실이 식는 길이었지."', { s: 36, c: C.ivory, w: 1200 }); text(1500, 712, '헥사 원로장 (가칭)', { s: 23, c: DK, w: 300, al: 'r' });
  sheet(320, 828, 150, 78, '500 = 500', C.a2); text(420, 786, '증거는 해구 무덤에 있다', { s: 28, w: 600 }); text(420, 826, '"나눠 주는 온기 500. 다시 차는 온기 500. 72시간 뒤에 멈출 조짐 없음." 잠수부대의 실측 기록', { s: 24, c: C.sub, w: 1400 });
  intent('원로회의 말이 절반은 맞아서 그럴듯하게 들린다. 증거는 스스로 찾아낸 플레이어만 본다.', C.ink);
  foot('2부 · 0');
});
add('남은 5년', () => {
  gauge(null, C.a1);
  head('300년 전에서 지금으로 · 남은 온기', '1만 나누기 2천은 5년. 원로들에게는 딱 맞는 숫자다', C.a1);
  [['묶이기 전', '500이 나가고 500이 다시 찬다', '줄지 않는다', 240, 0], ['지금', '2,000이 나가고 다시 차지 않는다', '5년 뒤 바닥난다', 240, 1]].forEach(([a, b, r, x, i]) => {
    const y = 236 + i * 296; rect(x, y, 620, 272, C.stage); text(x + 24, y + 14, a, { s: 32, c: i ? K.R : K.T, w: 300 });
    whale(x + 310, y + 136, 220, { eye: i ? 'shut' : 'open' }); if (i) { chain(x + 262, y + 76, x + 270, y + 196, K.G, 8); chain(x + 350, y + 76, x + 346, y + 196, K.G, 8); }
    if (!i) arrow(x + 50, y + 136, x + 176, y + 136, K.T, 8, 26); else { line(x + 84, y + 110, x + 136, y + 162, K.L, 6); line(x + 136, y + 110, x + 84, y + 162, K.L, 6); }
    arrow(x + 444, y + 136, x + 580, y + 136, i ? K.R : K.T, i ? 26 : 8, i ? 52 : 26);
    text(x + 24, y + 214, b, { s: 25, c: C.ivorySub, w: 400 }); text(x + 370, y + 208, r, { s: 30, c: i ? K.R : K.T, w: 226, al: 'r' });
  });
  const base = 640, x0 = 920;
  text(x0, 236, '남은 온기', { s: 28, c: C.a1, w: 400 }); line(x0, base, 1824, base, C.ink, 2);
  [10000, 8000, 6000, 4000, 2000, 0].forEach((v, i) => { const x = x0 + i * 152, h = v * 0.032; if (h) rect(x, base - h, 126, h, i ? 'D9A441' : C.a1); text(x, base - h - 38, v.toLocaleString('en-US'), { s: 27, c: v ? C.ink : C.a3, w: 126, al: 'c' }); text(x, base + 8, i ? i + '년 뒤' : '지금', { s: 24, c: i === 5 ? C.a3 : C.sub, w: 126, al: 'c' }); });
  // 누가 그때까지 사나
  rect(x0, 706, 744, 40, C.a3); text(x0 + 16, 710, '원로들에게 남은 수명, 5년쯤', { s: 24, c: C.ivory, w: 600 });
  rect(x0, 762, 904, 40, C.a2); tri(1846, 782, 0, 40, C.a2); text(x0 + 16, 766, '제0호와 카일, 어린 고래가 살아갈 날', { s: 24, c: C.ivory, w: 700 });
  line(1664, 690, 1664, 814, C.ink, 3); text(1364, 822, '여기서부터는 온기가 없다', { s: 27, c: C.a3, w: 460, al: 'r' });
  intent('원로장은 말한다. "남은 온기는 5년 치. 우리가 사는 동안은 충분하다." 다음 세대의 막대만 빈 곳으로 이어진다.', C.a1);
  foot('2부 · 0');
});

// ── 3부 인물 한눈에 ─────────────────────────────────────────
add('부3', () => section(2, 'cast_row.jpg', '함께하는 여섯, 싸우지 않는 원로회 셋, 싸우는 여덟', [['등장인물 17명', '17명'], ['300년 전의 관계', '관계 옛날'], ['지금의 관계', '관계 지금']]));
add('17명', () => {
  gauge(null, C.a1);
  head('인물 · 한눈에', '등장인물 17명. 붉은 테두리는 맞서는 쪽이다', C.a1);
  const cell = (x, y, s, f, n, t, b, ref) => { face(f, x, y, s, b); text(x - 6, y + s + 6, n, { s: 26, w: s + 24 }); text(x - 6, y + s + 40, t, { s: 20, c: C.sub, w: s + 26 }); text(x + s - 60, y + s + 8, String(pg(ref)), { s: 20, c: C.a1, w: 60, al: 'r' }); };
  text(240, 226, '함께하는 여섯', { s: 28, c: C.a2, w: 400 });
  [['cut_pilgrim.png', '제0호', '목소리를 잃은 아이'], ['cut_serena.png', '세레나', '침묵한 서기'], ['cut_orphe.png', '오르페', '항구를 지킨 어른'], ['cut_cornel.png', '코넬', '지도 상인'], ['cut_kyle.png', '카일', '숨기는 동족'], ['cut_bron.png', '브론', '사슬을 만든 손']].forEach(([f, n, t], i) => cell(240 + i * 176, 268, 150, f, n, t, false, n));
  line(1300, 236, 1300, 500, C.faint, 2);
  text(1326, 226, '원로회 셋 (악당, 싸우지 않음)', { s: 28, c: C.a3, w: 500 });
  [['share', '헥사 원로장', '(가칭) 몫을 정함'], ['ledger', '장부 원로', '숫자를 적음'], ['pipe', '배관 원로', '온기를 돌림']].forEach(([f, n, t], i) => { const x = 1326 + i * 172; face(f, x, 268, 150, true); text(x - 4, 424, n, { s: 26, w: 172 }); text(x - 4, 458, t, { s: 20, c: C.sub, w: 172 }); });
  text(240, 520, '싸우는 여덟 (보스 6, 히든 1, 최종전의 원념)', { s: 28, c: C.a3, w: 900 });
  [['cut_nautilarch_f1.png', '노틸라크', '수문이 된 짐승'], ['cut_coralia.png', '코랄리아', '고래의 면역체'], ['boss_pelagia.jpg', '펠라기아', '봉인 1 자장가'], ['boss_aurel.jpg', '아우렐', '봉인 2 찬가'], ['emblem_17.png', '제17호', '히든. 옛 전우'], ['boss_nerea.jpg', '네레아', '봉인 3 만가'], ['boss_orcanos.jpg', '오르카노스', '마지막 고래'], ['emblem_chorus.png', '침묵의 합창', '잠수부대의 원념']].forEach(([f, n, t], i) => cell(240 + i * 201, 564, 176, f, n, t, true, n));
  text(240, 836, '숫자는 소개하는 장. ' + MARK + '. 제17호와 침묵의 합창도 상징 문양', { s: 20, c: C.sub, w: 1584 });
  intent('쓰러뜨리는 여덟은 대부분 피해자고, 악당 셋은 칼을 들지 않는다. 누구와 싸우고 누구에게 답해야 하는지를 갈라 놓았다.', C.a1);
  foot('3부 · 0');
});
// 관계도 부품: 이름표가 달린 얼굴과, 가운데 글이 있는 화살표
function node(f, n, cx, cy, s, b) { face(f, cx - s / 2, cy - s / 2, s, b); const w = n.length * 24 + 24; rect(cx - w / 2, cy + s / 2 + 4, w, 34, C.ink); text(cx - w / 2, cy + s / 2 + 6, n, { s: 23, c: C.ivory, w, al: 'c' }); }
function link(x1, y1, x2, y2, t, c = C.ink, k = 0.5) { arrow(x1, y1, x2, y2, c, 3, 20); const L = t.split('\n'), w = Math.max(...L.map(q => q.length)) * 23 + 12, h = L.length * 34 + 2, cx = x1 + (x2 - x1) * k, cy = y1 + (y2 - y1) * k; rect(cx - w / 2, cy - h / 2, w, h, C.paper); text(cx - w / 2 - 8, cy - h / 2, t, { s: 24, c, w: w + 16, al: 'c' }); }
// 자리가 좁을 때는 글을 화살표 옆에 둔다
function linkSide(x1, y1, x2, y2, t, c, tx, ty, w, al = 'c') { arrow(x1, y1, x2, y2, c, 3, 20); text(tx, ty, t, { s: 24, c, w, al }); }
add('관계 옛날', () => {
  gauge(null, C.sub);
  head('인물 관계 · 300년 전', '모든 화살표를 거슬러 올라가면 원로회의 장부가 나온다', C.ink);
  rect(262, 236, 420, 176, 'E7E2D6'); ['share', 'ledger', 'pipe'].forEach((m, i) => face(m, 282 + i * 130, 254, 118, true)); text(262, 376, '원로회', { s: 26, c: C.a3, w: 420, al: 'c' });
  node('cut_serena.png', '세레나', 340, 646, 120); node('cut_bron.png', '브론', 600, 646, 120);
  node('boss_aurel.jpg', '아우렐', 960, 316, 140, true); node('boss_nerea.jpg', '네레아', 960, 600, 116, true); node('cut_kyle.png', '카일', 840, 796, 104); node('boss_pelagia.jpg', '펠라기아', 1220, 780, 124, true);
  node('boss_orcanos.jpg', '오르카노스', 1450, 440, 220, true); node('cut_pilgrim.png', '제0호', 1756, 320, 120); node('cut_coralia.png', '코랄리아', 1756, 590, 120, true); node('emblem_chorus.png', '합창 잠수부대', 1540, 780, 124, true);
  link(340, 582, 340, 418, '틀린 걸 알고도\n침묵했다'); link(600, 418, 600, 582, '사슬을\n주문했다', C.a3); link(690, 316, 884, 316, '부풀린\n장부로\n속였다', C.a3);
  link(1036, 330, 1334, 400, '장부를 믿고\n사슬로 묶었다', C.a3); linkSide(960, 538, 960, 432, '유일하게\n반대했다', C.a2, 800, 450, 146, 'r'); link(1020, 392, 1180, 712, '봉인을\n맡겼다', C.ink, 0.62);
  link(896, 796, 1154, 786, '봉인 밸브를\n잠갔다'); linkSide(1520, 714, 1500, 596, '폭주를 재우러\n내려갔다', C.ink, 1528, 622, 164, 'l'); linkSide(1566, 384, 1690, 340, '첫 숨결을\n줬다', C.a2, 1562, 268, 130); linkSide(1566, 520, 1690, 570, '몸에서\n떼어 냈다', C.ink, 1562, 446, 130);
  text(1024, 94, '붉은 화살표는 비극을 만든 일, 옥색은 거스르거나 살린 일. ' + MARK, { s: 20, c: C.sub, w: 800, al: 'r' });
  intent('원로회는 직접 손을 대지 않았다. 장부를 내밀고, 주문하고, 남이 실행하게 했다.', C.ink);
  foot('3부 · 0');
});
add('관계 지금', () => {
  gauge(null, C.a1);
  head('인물 관계 · 지금', '모두가 제0호에게 무언가를 건넨다. 원로회만 달라고 한다', C.a1);
  oval(1032, 530, 176, C.stage, { s: C.ink, sw: 4 }); stand('cut_pilgrim.png', 902, 392, 260, 270); text(880, 716, '제0호', { s: 36, w: 304, al: 'c' });
  const Lf = [['cut_serena.png', '세레나', '제4화음을 알아본다'], ['cut_orphe.png', '오르페', '작살 세검을 건넨다'], ['cut_cornel.png', '코넬', '지도를 판다'], ['cut_kyle.png', '카일', '거짓말을 하다 고백한다'], ['cut_bron.png', '브론', '사슬 끊을 도끼를 건넨다']];
  Lf.forEach(([f, n, t], i) => { const y = 232 + i * 128; face(f, 240, y, 108); text(364, y + 12, n, { s: 32, w: 300 }); text(364, y + 56, t, { s: 25, c: C.sub, w: 330 }); arrow(690, y + 54, 852, 530 + (y + 54 - 530) * 0.42, C.a2, 4, 22); });
  const R = [[['share'], '원로회', '새 사슬이 되라고 한다', C.a3, 1], [['cut_coralia.png'], '코랄리아', '오해로 맞서다\n공명 음차를 건넨다', C.a2], [['boss_pelagia.jpg'], '펠라기아 · 아우렐 · 네레아', '풀려나며 능력을 남긴다', C.a2], [['emblem_17.png'], '제17호 · 침묵의 합창', '같은 부대였음을 알려 준다', C.a2], [['boss_orcanos.jpg'], '오르카노스', '마지막 노래를 맡긴다', C.a2]];
  R.forEach(([f, n, t, c, ask], i) => { const y = 232 + i * 128; face(f[0], 1396, y, 108, true); text(1518, y + (t.includes('\n') ? 0 : 12), n, { s: n.length > 9 ? 27 : 32, w: 316 }); text(1518, y + (t.includes('\n') ? 40 : 56), t, { s: 24, c: ask ? C.a3 : C.sub, w: 316 });
    const ey = 530 + (y + 54 - 530) * 0.42; if (ask) arrow(1212, ey, 1380, y + 54, C.a3, 10, 34); else arrow(1380, y + 54, 1212, ey, c, 4, 22); });
  text(780, 800, '첫 보스 노틸라크도 풀려나며 조류 대시를 남긴다', { s: 24, c: C.sub, w: 504, al: 'c' });
  intent('화살표의 방향이 곧 편가름이다. 싸운 상대조차 무언가를 남기는데, 다정한 원로회 쪽만 화살표가 반대로 간다. (' + MARK + ')', C.a1);
  foot('3부 · 0');
});
require('./4부_이야기.cjs')({ step, person, section, ruler, DK, ZC, ACT, MARK, node, link });
require('./5부_엔딩과_부록.cjs')({ step, person, section, ruler, DK, ZC, ACT, MARK, node, link });
D.build(process.argv[2] || '빌드_svg');
