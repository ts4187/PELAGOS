# 스킬·전투기획 파트의 설계 콘티에서 덱에 쓸 칸만 잘라 '그림/'에 사본으로 둔다.
# 원본 콘티는 읽기만 한다. 칸 위치는 콘티 바탕색을 훑어 찾은 값이다(1440px 폭 기준).
# 실행: python 콘티_자르기.py   (빌드 폴더에서)
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.normpath(os.path.join(HERE, '..', '..', '..', '스킬 및 전투 설계', '시안'))
OUT = os.path.normpath(os.path.join(HERE, '..', '그림'))
IN = 8  # 둥근 모서리를 덜어 낸다

COL = [0, 468, 936]          # 3칸 콘티: 예고 · 공격 · 빈틈
ROW = lambda r: 110 + 392 * r  # 칸 높이 182

JOBS = []
for name, src, rows in [('cor', '02_coralia1_patterns.png', [0, 2, 4]),
                        ('nau', '04_nautilarch_vfx.png', [0, 1]),
                        ('pel', '06_pelagia_vfx.png', [0, 2, 4])]:
    for r in rows:
        for c, x in enumerate(COL):
            JOBS.append((src, (x, ROW(r), x + 448, ROW(r) + 182), f'co_{name}_{r}{c}.png'))
for i, y in enumerate([62, 740, 1419, 2097]):      # 패링 네 상태의 큰 칸
    JOBS.append(('01_parry_vfx.png', (0, y, 720, y + 400), f'co_parry_{i + 1}.png'))
for i, (x, y) in enumerate([(0, 0), (732, 0), (0, 408), (732, 408)]):  # 노틸라크가 쓰러지는 네 칸
    JOBS.append(('05_nautilarch_ending.png', (x, y, x + 708, y + 287), f'co_nauend_{i + 1}.png'))

cache = {}
for src, (x0, y0, x1, y1), out in JOBS:
    im = cache.setdefault(src, Image.open(os.path.join(SRC, src)).convert('RGB'))
    im.crop((x0 + IN, y0 + IN, x1 - IN, y1 - IN)).save(os.path.join(OUT, out), optimize=True)
    print(out)
