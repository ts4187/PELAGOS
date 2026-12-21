"""글 상자마다 한 줄 폭을 재서, 기본 글꼴과 폴백 글꼴(맑은 고딕·Apple SD Gothic Neo)에서 자동 줄바꿈이 생기는지 찾는다.
실행: python 폭_검사.py <글_배치.json> <글꼴 폴더>   여유가 12px보다 작으면 출력한다."""
import json, os, sys
from PIL import ImageFont

rows, fonts = json.load(open(sys.argv[1], encoding='utf-8')), sys.argv[2]
GT = os.path.expanduser('~/Library/Fonts')
MAL = '/Applications/Microsoft PowerPoint.app/Contents/Resources/DFonts/'
SETS = {
    # 12/22부터 본문 글꼴은 경기천년제목(사용자 글꼴 폴더에 설치된 것). B=Bold, Md=Medium
    '기본': {'B': (os.path.join(GT, '경기천년제목_Bold.ttf'), 0), 'Md': (os.path.join(GT, '경기천년제목_Medium.ttf'), 0)},
    '맑은 고딕': {k: (MAL + 'malgun.ttf', 0) for k in ('B', 'Md')},
    '애플 고딕': {k: ('/System/Library/Fonts/AppleSDGothicNeo.ttc', 0) for k in ('B', 'Md')},
}
cache, bad = {}, 0
for label, fs in SETS.items():
    for page, els in enumerate(rows):
        for e in els:
            f = cache.setdefault((label, e['f'], e['s']), ImageFont.truetype(fs[e['f']][0], round(e['s'] * 4), index=fs[e['f']][1]))
            for ln in e['t'].split('\n'):
                w = f.getlength(ln) / 4 + e['ls'] * len(ln)
                if w > e['w'] - 12:
                    bad += 1
                    print(f"{label} {page}쪽 폭 {w:.0f} / 상자 {e['w']}: {ln}")
print('여유 12px 미만', bad, '건')
