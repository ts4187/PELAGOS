"""다섯 부 색인표가 달린 책 틀 6장(없음 + 1~5부)을 뽑는다. 부품_만들기.py의 먹선 함수를 그대로 쓴다.
실행: python 부품_만들기_다섯부.py <PNG 출력 폴더>. 색인표의 글은 PPT에서 고칠 수 있게 글상자로 따로 얹는다."""
import os, sys
here = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(here, '부품_만들기.py'), encoding='utf-8').read()
head, tail = src.split('# ── 여기부터 부품 목록 ──')
exec(compile(head, 'head', 'exec'))
ON = '0F6A66'  # 켜진 색인표
TY, TH, TG = 66, 164, 182
def book(k):
    C='2B3A42';s=poly(rc(CX,CY,CW,CH),C)+poly(rc(CX,CY,CW,9),hi(C,.22))+poly(rc(CX,CY+CH-14,CW,14),lo(C,.45))
    s+=poly(rc(CX,CY,30,CH),lo(C,.3))+poly(rc(CX+5,CY,7,CH),hi(C,.12))
    for y in (250,540,830): s+=poly(rc(CX,y-17,40,34),lo(C,.5))+poly(rc(CX,y-17,40,7),hi(C,.18))+ink([(CX,y-18),(CX+42,y-18)],3)+ink([(CX,y+18),(CX+42,y+18)],4)
    s+=frame(rc(CX,CY,CW,CH),8,2)
    for i in range(5):
        on=i==k;y=TY+i*TG;R=1914 if on else 1896;c=ON if on else 'E9ECE8';B=y+TH
        T=[(1740,y),(R-14,y),(R,y+14),(R,B-14),(R-14,B),(1740,B)]
        s+=poly(T,c)+poly([(1740,B-14),(R,B-15),(R,B-14),(R-14,B),(1740,B)],lo(c,.3 if on else .16))
        if on: s+=poly([(1756,y+6),(R-18,y+6),(R-10,y+14),(1756,y+14)],hi(c,.25))
        s+=ink([(1740,y),(R-14,y),(R,y+14)],3.6,d=5)+ink([(R,y+13),(R,B-14),(R-14,B),(1740,B)],5.2,d=5)
    for j in (3,2,1): s+=poly([(PX+6,PY+4),(PX+PW+j*7,PY+4+j*2),(PX+PW+j*7-1,PY+PH+j*5),(PX+8,PY+PH+j*5)],['','F1F2EE','D2D9D6','E6EAE7'][j])+ink([(PX+PW+j*7,PY+4+j*2),(PX+PW+j*7-1,PY+PH+j*5)],2.2)+ink([(PX+PW+j*7-1,PY+PH+j*5),(PX+8,PY+PH+j*5)],2.2)
    e=[(PX,PY),(PX+PW,PY),(PX+PW,PY+PH),(PX,PY+PH)]
    s+=poly(e,PAPER)
    g=[(PX,PY)];nz=noise(60,5,random.Random(5));g+=[(PX+17+nz[i]*5,PY+i*PH/59) for i in range(60)]+[(PX,PY+PH)]
    s+=poly(g,'E1E7E4')+frame(e,5.5,2)
    return svg(s)
part = tail.split("NAMES=[")[0]; run = 'def shot(it):' + tail.split('def shot(it):')[1]
exec(compile(part, 'part', 'exec'))
JOBS = {'부_없음': (DESK, book(None)+fittings())}
for k in range(5): JOBS[f'부_{k+1}'] = (DESK, book(k)+fittings())
exec(compile(run, 'run', 'exec'))
