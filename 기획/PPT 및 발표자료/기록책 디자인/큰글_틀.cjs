// 큰 글자 판의 장 틀. 제목 42pt, 본문 20pt, 가장 작은 글자 18pt.
// 오른쪽 색인표는 다섯 부의 이름이고, 핵심 시스템 장은 제목 위에 메시지 한 줄을 두어 지금 맡은 말을 켠다.
// 좌표는 1920×1080 px. 본문 x 112~1712. 라벨 y 56, 제목 y 100, 이유 글 y 208, 내용 y 340부터.
'use strict';
const path = require('path');
const B = require('./책_틀.cjs');
const { T, I, Q, lo, hi, ink, box, frame } = B;
T.config({ big: 44, min: 36 });
T.C.paper = 'C9D2D1'; T.C.ink = Q.text;
const PARTS = [['기획 의도', '무엇을 말하고 싶었나'], ['설계 방향', '그 말을 전하려면 무엇이 필요했나'], ['핵심 시스템', '그래서 어떻게 만들었나'], ['게임 콘텐츠', '그 안에 무엇을 담았나'], ['수익과 기대 효과', '얼마나 팔리고, 무엇이 남을까']];
const TAB = ['기획\n의도', '설계\n방향', '핵심\n시스템', '게임\n콘텐츠', '수익과\n효과'];
const MSG = ['미래 세대에게', '희생을', '강요하지 마라'];
const tx = (x, y, t, s = 40, o = {}) => T.text(x, y, t, { s, c: Q.text, w: 1600, ...o });
// 여러 줄 글: 폭에 맞춰 고르게 나눠 적고 다음 y를 돌려준다
const para = (x, y, t, s, w, o = {}) => tx(x, y, T.wrap(t, s, w), s, { w: w + 12, ...o });

function open(k) {
  T.raw({ k: 'bg', path: path.join(__dirname, '부품', `부_${k === null ? '없음' : k + 1}.png`) });
  TAB.forEach((n, i) => tx(1770, 66 + i * 182 + 31, n, 36, { w: i === k ? 146 : 134, al: 'c', f: 'B', c: i === k ? 'FFFFFF' : '3B4B53', page: true }));
}
// 메시지 한 줄. on = 지금 장이 맡은 말(0~2)
function message(x, y, on, s = 36, c = Q.teal, off = '7A878C') {
  MSG.forEach((m, i) => {
    const w = T.wide(m, s, i === on ? 'B' : 'Md');
    if (i === on) ink([[x - 4, y + s * 1.34], [x + w + 6, y + s * 1.34]], 7, c, { t0: 0.8, t1: 0.3 });
    tx(x, y, m, s, { w: w + 20, f: i === on ? 'B' : 'Md', c: i === on ? c : off }); x += w + s * 0.42;
  });
}
// 장 머리. o: {label, msg, lead, s, w}
function head(title, o = {}) {
  const w = o.w || 1600;
  if (o.msg !== undefined) message(112, 54, o.msg); else if (o.label) tx(112, 54, o.label, 36, { c: Q.sub, w });
  tx(112, 98, title, T.fit(title, o.s || 84, w, 60), { w });
  if (o.lead && o.lead.includes('\n')) return tx(114, 206, o.lead, T.fit(o.lead, 40, w + 12), { w: w + 12, c: '24343D' });
  if (o.lead) return para(114, 206, o.lead, 40, w, { c: '24343D' });
  return 206;
}
// 찢긴 종이 가장자리: 가로 또는 세로로 지나갈 점들
function tear(a, b, at, o = {}) {
  let r = (o.seed || 7) * 9301 + 49297; const rnd = () => { r = (r * 9301 + 49297) % 233280; return r / 233280 * 2 - 1; };
  const P = [], amp = o.amp || 8; let p = a;
  while (p < b) { const big = rnd() > 0.86 ? 1.9 : 1; P.push([p, at + rnd() * amp * big]); p += 16 + (rnd() + 1) * 13; }
  P.push([b, at + rnd() * amp]); return o.v ? P.map(([u, v]) => [v, u]) : P;
}
// 쪽 아래를 그림으로 꽉 채운다. 종이가 찢긴 자리 아래로 그림이 보인다
const LOW = y => [[60, y], [1754, y], [1754, 1002], [1726, 1030], [84, 1030], [60, 1008]];
function plate(file, y, o = {}) {
  I.pic(file, LOW(y - 22), { px: 0.5, py: 0.5, ...o }); if (o.on) o.on();
  const e = tear(58, 1757, y, { seed: o.seed || 5 });
  T.poly([[58, y - 30], ...e.map(([a, b]) => [a, b + 11]), [1757, y - 30]], 'BFCBC8'); ink(e.map(([a, b]) => [a, b + 11]), 6, Q.ink, { t0: 1, t1: 1, vary: 0.45, jit: 0.4 });
  T.poly([[58, y - 30], ...e, [1757, y - 30]], Q.paper); T.rect(58, y - 30, 19, 26, 'E1E7E4');
  ink([[1757, y - 34], [1757, 1000], [1727, 1031]], 6.6, Q.ink, { t0: 1, t1: 1, vary: 0.15, jit: 0.3 }); ink([[1728, 1031], [82, 1031], [58, 1008], [58, y - 34]], 6, Q.ink, { t0: 1, t1: 1, vary: 0.15, jit: 0.3 });
}
// 그림 위의 말 상자: 먹선 액자를 두른 종이. 아래와 오른쪽에 한 단 어두운 면
function note(x, y, w, h, c = Q.paper) { T.rect(x, y, w, h, c); T.poly([[x + w, y], [x + w, y + h], [x, y + h], [x + 9, y + h - 9], [x + w - 9, y + h - 9], [x + w - 9, y + 9]], lo(c, 0.14)); frame(box(x, y, w, h), 5); }
// 가리키는 선과 끝점
function point(P, c = Q.gold) { ink(P, 9, Q.ink, { t0: 1, t1: 1, vary: 0.1 }); ink(P, 4.5, hi(c, 0.35), { t0: 1, t1: 1, vary: 0.1 }); const [x, y] = P[P.length - 1]; T.oval(x, y, 13, Q.ink); T.oval(x, y, 9, hi(c, 0.35)); }
// 세로 유리관. v = 채운 높이(px)
function vtube(x, y, w, h, v, c) {
  T.rect(x, y, w, h, 'DDE8E6'); T.rect(x + w * 0.76, y, w * 0.24, h, 'C2D2CF');
  if (v > 0) { const t = y + h - v; T.rect(x, t, w, v, c); T.rect(x + w * 0.7, t, w * 0.3, v, lo(c, 0.3)); if (v > 40) T.rect(x + w * 0.12, t + 16, w * 0.1, v - 36, hi(c, 0.5)); ink([[x, t], [x + w, t]], 5, Q.ink, { t0: 1, t1: 1 }); for (let i = 0; i < Math.floor(v / 62); i++) T.oval(x + w * (0.34 + ((i * 37) % 28) / 100), y + h - 36 - i * 58, 4 + (i * 5) % 4, null, { s: hi(c, 0.6), sw: 2.6 }); }
  ink([[x, y], [x, y + h]], 5, Q.ink, { t0: 1, t1: 1 }); ink([[x + w, y], [x + w, y + h]], 8, Q.ink, { t0: 1, t1: 1 });
  [y - 14, y + h - 10].forEach(q => { T.rect(x - 9, q, w + 18, 24, Q.gold); T.rect(x - 9, q + 15, w + 18, 9, lo(Q.gold, 0.36)); T.rect(x - 3, q + 4, w * 0.4, 5, hi(Q.gold, 0.55)); frame(box(x - 9, q, w + 18, 24), 5, 1); });
}
module.exports = { ...B, B, PARTS, TAB, MSG, tx, para, open5: open, message, head5: head, tear, plate, note, point, vtube, LOW };
