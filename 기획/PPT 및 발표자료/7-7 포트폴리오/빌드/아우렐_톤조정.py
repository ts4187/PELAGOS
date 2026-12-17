"""덱에 넣는 아우렐 그림 사본만 네온·과채도를 낮추고 평면 셀 단계로 정리한다.
실행: python 아우렐_톤조정.py <교체본 원본 jpg> <그림 폴더>   (원본은 읽기만 한다)"""
import sys, os
from PIL import Image, ImageFilter, ImageChops

src, out = sys.argv[1:3]
im = Image.open(src).convert('RGB')
# 1) 잔 번짐을 먼저 고른 면으로 모은다
im = im.filter(ImageFilter.MedianFilter(3))
h, s, v = im.convert('HSV').split()
# 2) 청록(네온) 색상대는 채도를 3분의 1쯤 낮추고, 황동·산호색은 거의 그대로 둔다
cyan = h.point(lambda x: 255 if 112 <= x <= 150 else 0).filter(ImageFilter.GaussianBlur(1))
s = Image.composite(s.point(lambda x: int(x * 0.66)), s.point(lambda x: int(x * 0.92)), cyan)
# 3) 밝은 청록 빛은 눌러 준다 (얼굴·칼날의 흰빛은 채도가 낮아 그대로 남는다)
v = Image.composite(v.point(lambda x: int(x if x < 70 else 70 + (x - 70) * 0.66)), v.point(lambda x: int(x * 0.97)), cyan)
im = Image.merge('HSV', (h, s, v)).convert('RGB')
# 4) 색 수를 줄여 빛 번짐을 평면 단계로 바꾼다
im = im.quantize(110, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB').filter(ImageFilter.MedianFilter(3))
im.save(os.path.join(out, 'boss_aurel.jpg'), quality=90)
im.resize((260, 260), Image.LANCZOS).save(os.path.join(out, 'th_boss_aurel.jpg'), quality=90)
