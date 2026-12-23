"""기록책 디자인 부품(책 틀 8장, 표지 틀, 봉인, 방울, 방 32개 문)을 먹선과 2~3단 명암으로 그려 PNG로 뽑는다.
실행: python 부품_만들기.py <PNG 출력 폴더>   (Pillow, 크롬, 경기천년제목 글꼴 필요)
색과 자리는 디자인_기준.md와 같다. 좌표는 1920x1080 기준이고 PNG는 두 배 크기다."""
import math, os, random, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
OUT = os.path.abspath(sys.argv[1]); os.makedirs(OUT, exist_ok=True)
CHROME = os.environ.get('CHROME', '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome')
FONT = os.path.expanduser('~/Library/Fonts/경기천년제목_Bold.ttf')
DESK = 'C9D2D1'
INK='0B161D';RED='A93432';TEAL='0F6A66';SUB='46565E';LN='C3CDCB';PAPER='FBFBF8';GOLD='A67C35'
D=['0m','-150m','-350m','-420m','-580m','-850m','-1,200m']
Z=['B98A33','2A8580','B23C3A','2F5F9C','8F4A20','4E4088','1B3540'];ZT=['7A5600','0F6A66','A93432','27528A','83400F','4E4088','1B3540']
def mix(a,b,k): return ''.join(f'{round(int(a[i:i+2],16)*(1-k)+int(b[i:i+2],16)*k):02X}' for i in (0,2,4))
def lo(c,k=.34): return mix(c,'06121A',k)
def hi(c,k=.34): return mix(c,'FFFFFF',k)
SID=[0]
def noise(n,step,rg):  # 부드러운 흔들림
    k=[rg.uniform(-1,1) for _ in range(int(n/step)+3)]
    o=[]
    for i in range(n):
        q=i/step;a=int(q);f=q-a;f=f*f*(3-2*f);o.append(k[a]*(1-f)+k[a+1]*f)
    return o
def samp(P,d=9):
    o=[]
    for (x0,y0),(x1,y1) in zip(P,P[1:]):
        n=max(1,int(math.hypot(x1-x0,y1-y0)/d))
        o+=[(x0+(x1-x0)*i/n,y0+(y1-y0)*i/n) for i in range(n)]
    return o+[P[-1]]
def bz(p0,p1,p2,p3,n=30): return [tuple((1-t)**3*p0[k]+3*(1-t)**2*t*p1[k]+3*(1-t)*t*t*p2[k]+t**3*p3[k] for k in(0,1)) for t in [i/n for i in range(n+1)]]
def ink(P,w,c=INK,t0=.55,t1=.35,jit=.9,var=.28,d=9):
    """굵기가 변하는 먹선"""
    SID[0]+=1;rg=random.Random(SID[0]*7+3);S=samp(P,d);n=len(S)
    if n<3: S=samp(P,1.5);n=len(S)
    N=noise(n,9,rg);J=noise(n,14,rg);L=[];R=[]
    for i,(x,y) in enumerate(S):
        a=S[max(0,i-1)];b=S[min(n-1,i+1)];dx,dy=b[0]-a[0],b[1]-a[1];m=math.hypot(dx,dy) or 1;nx,ny=-dy/m,dx/m
        q=i/(n-1);e=min(1,t0+(1-t0)*min(1,q/.12))*min(1,t1+(1-t1)*min(1,(1-q)/.16))
        h=w/2*(1+var*N[i])*e;j=J[i]*jit
        L.append((x+nx*(h+j),y+ny*(h+j)));R.append((x-nx*(h-j),y-ny*(h-j)))
    return '<path fill="#%s" d="M%sZ"/>'%(c,'L'.join(f'{x:.1f} {y:.1f}' for x,y in L+R[::-1]))
def poly(P,f): return '<path fill="#%s" d="M%sZ"/>'%(f,'L'.join(f'{x:.1f} {y:.1f}' for x,y in P))
def frame(P,w=7,o=5):  # 모서리에서 선이 조금 넘치는 액자. 빛은 왼쪽 위
    s='';n=len(P)
    for i in range(n):
        a,b=P[i],P[(i+1)%n];m=math.hypot(b[0]-a[0],b[1]-a[1]);ux,uy=(b[0]-a[0])/m,(b[1]-a[1])/m
        k=[.72,1.2,1.35,.8][i%4] if n==4 else 1
        s+=ink([(a[0]-ux*o,a[1]-uy*o),(b[0]+ux*o,b[1]+uy*o)],w*k,t0=.75,t1=.6)
    return s
def rc(x,y,w,h): return [(x,y),(x+w,y),(x+w,y+h),(x,y+h)]
def svg(s,z=''): return f'<svg class="a" style="left:0;top:0;{z}" width="1920" height="1080">{s}</svg>'
def rivet(x,y,s=6): return f'<circle cx="{x}" cy="{y}" r="{s+2.4}" fill="#{INK}"/><circle cx="{x}" cy="{y}" r="{s}" fill="#{lo(GOLD,.3)}"/><circle cx="{x-1.2}" cy="{y-1.4}" r="{s*.66}" fill="#{hi(GOLD,.35)}"/>'
def corner(x,y,sx,sy):  # 황동 모서리 장식
    f=lambda P:[(x+a*sx,y+b*sy) for a,b in P]
    dk=sx<0 or sy<0
    A=[(0,0),(78,0),(70,12),(12,70),(0,78)];B=[(6,6),(60,6),(6,60)]
    s=poly(f(A),lo(GOLD,.5) if dk else lo(GOLD,.2))+poly(f(B),lo(GOLD,.2) if dk else hi(GOLD,.12))
    s+=ink(f([(78,0),(70,12),(12,70),(0,78)]),4.5,t0=.9,t1=.9,d=4)
    return s+rivet(x+20*sx,y+20*sy,4.5)
CX,CY,CW,CH=18,18,1768,1044; PX,PY,PW,PH=58,38,1698,994
def book(k):
    C='2B3A42';s=poly(rc(CX,CY,CW,CH),C)+poly(rc(CX,CY,CW,9),hi(C,.22))+poly(rc(CX,CY+CH-14,CW,14),lo(C,.45))
    # 책등과 묶음 띠
    s+=poly(rc(CX,CY,30,CH),lo(C,.3))+poly(rc(CX+5,CY,7,CH),hi(C,.12))
    for y in (250,540,830): s+=poly(rc(CX,y-17,40,34),lo(C,.5))+poly(rc(CX,y-17,40,7),hi(C,.18))+ink([(CX,y-18),(CX+42,y-18)],3)+ink([(CX,y+18),(CX+42,y+18)],4)
    s+=frame(rc(CX,CY,CW,CH),8,2)
    # 색인표
    for i,d in enumerate(D):
        on=i==k;y=98+i*128;R=1914 if on else 1896;c=Z[i] if on else 'E9ECE8';T=[(1740,y),(R-12,y),(R,y+12),(R,y+94),(R-12,y+106),(1740,y+106)]
        s+=poly(T,c)+poly([(1740,y+93),(R,y+92),(R,y+94),(R-12,y+106),(1740,y+106)],lo(c,.3 if on else .16))
        s+=ink([(1740,y),(R-12,y),(R,y+12)],3.6,d=5)+ink([(R,y+11),(R,y+94),(R-12,y+106),(1740,y+106)],5.2,d=5)
    # 겹친 종이 (오른쪽, 아래)
    for j in (3,2,1): s+=poly([(PX+6,PY+4),(PX+PW+j*7,PY+4+j*2),(PX+PW+j*7-1,PY+PH+j*5),(PX+8,PY+PH+j*5)],['','F1F2EE','D2D9D6','E6EAE7'][j])+ink([(PX+PW+j*7,PY+4+j*2),(PX+PW+j*7-1,PY+PH+j*5)],2.2)+ink([(PX+PW+j*7-1,PY+PH+j*5),(PX+8,PY+PH+j*5)],2.2)
    e=[(PX,PY),(PX+PW,PY),(PX+PW,PY+PH),(PX,PY+PH)]
    s+=poly(e,PAPER)
    g=[(PX,PY)];nz=noise(60,5,random.Random(5));g+=[(PX+17+nz[i]*5,PY+i*PH/59) for i in range(60)]+[(PX,PY+PH)]
    s+=poly(g,'E1E7E4')+frame(e,5.5,2)
    h=svg(s)
    for i,d in enumerate(D):
        on=i==k;y=98+i*128
        h+=f'<div class="n" style="left:{1786 if on else 1784}px;top:{y}px;width:{124 if on else 112}px;height:98px;color:#{"FFFFFF" if on else "33434B"};font-size:{(26 if i==6 else 29) if on else 25}px;letter-spacing:{"-.5px" if i==6 else 0};display:flex;align-items:center;justify-content:center">{d}</div>'
    return h
def seal(cx,cy,s=1.0,rib=1):
    rg=random.Random(11);f=lambda P:[(cx+a*s,cy+b*s) for a,b in P];R=RED;o=''
    if rib:
        for Q in ([(-34,40),(-4,50),(-14,150),(-30,132),(-54,142)],[(2,50),(34,40),(58,136),(36,130),(22,148)]):
            o+=poly(f(Q),lo(R,.38))+poly(f([Q[0],((Q[0][0]+Q[1][0])/2,45),((Q[2][0]+Q[4][0])/2-2,138),Q[4]]),lo(R,.12))+ink(f(Q+[Q[0]]),5*s**.5,t0=.9,t1=.9,d=4)
    ph=[rg.uniform(0,6.28) for _ in range(4)]
    def blob(r,k=1,dx=0,dy=0): return f([(dx+(r+k*(4.6*math.sin(3*a+ph[0])+3.4*math.sin(5*a+ph[1])+2.2*math.sin(8*a+ph[2])))*math.cos(a),dy+(r+k*(4.6*math.sin(3*a+ph[0])+3.4*math.sin(5*a+ph[1])+2.2*math.sin(8*a+ph[2])))*math.sin(a)) for a in [i*math.pi/60 for i in range(121)]])
    ci=lambda r,dx=0,dy=0:f([(dx+r*math.cos(i*math.pi/40),dy+r*math.sin(i*math.pi/40)) for i in range(81)])
    o+=poly(blob(80),lo(R,.42))+poly(blob(74,1,-4,-5),R)+poly(blob(70,1,-8,-9),hi(R,.2))+poly(blob(69,1,-3,-4),R)
    o+=poly(ci(54),lo(R,.45))+poly(ci(51,3,4),R)+poly(ci(49,1,1),lo(R,.16))
    hx=lambda r,dx=0,dy=0:f([(dx+r*math.sin(i*math.pi/3),dy-r*math.cos(i*math.pi/3)) for i in range(7)])
    o+=ink(hx(36,1.6,2),5.5*s,hi(R,.3),t0=1,t1=1,d=4)+ink(hx(36),5.5*s,lo(R,.62),t0=1,t1=1,d=4)
    for x,y,r in ((0,-7,14),(-13,18,4.6),(13,18,4.6)): o+=poly(ci(r,x+1.5,y+2),hi(R,.3))+poly(ci(r,x,y),lo(R,.62))
    o+=ink(f([(68*math.cos(a),68*math.sin(a)) for a in [3.5+i*.05 for i in range(17)]]),7*s,hi(R,.62),t0=.1,t1=.1,d=3)
    return svg(o+ink(blob(80),6.5*s**.6,t0=1,t1=1,d=4))
def bell(cx,cy,s=1.0,cord=None):
    f=lambda P:[(cx+a*s,cy+b*s) for a,b in P];G='C08F35';o=''
    if cord:
        o+=ink(cord,8.5*s**.5,INK,t0=1,t1=1,d=5)+ink(cord,3.8*s**.5,'8A4B33',t0=1,t1=1,d=5)
        x,y=cord[0];o+=f'<circle cx="{x}" cy="{y}" r="13" fill="#{INK}"/><circle cx="{x}" cy="{y}" r="9.5" fill="#{GOLD}"/><circle cx="{x}" cy="{y}" r="5" fill="#{INK}"/>'
    ci=lambda r,dx,dy:f([(dx+r*math.cos(i*math.pi/30),dy+r*math.sin(i*math.pi/30)) for i in range(61)])
    o+=ink(ci(12,0,-70),11*s,INK,t0=1,t1=1,d=3)+ink(ci(12,0,-70),5*s,G,t0=1,t1=1,d=3)
    Lh=bz((0,-58),(-34,-58),(-42,-30),(-44,8))+bz((-44,8),(-46,28),(-54,36),(-66,48));B=Lh+[(-x,y) for x,y in Lh[::-1]]
    o+=poly(ci(13,3,60),lo(G,.5))+poly(ci(8,0,57),G)+ink(ci(13,3,60),4*s**.5,t0=1,t1=1,d=3)
    o+=poly(f(B),G)
    # 그늘 / 빛
    o+=poly(f([(6,-58)]+bz((6,-58),(34,-56),(42,-30),(44,8))+bz((44,8),(46,28),(54,36),(66,48))+[(30,48)]+bz((30,48),(22,24),(24,-30),(6,-58))),lo(G,.4))
    o+=poly(f(bz((-10,-50),(-28,-44),(-32,-20),(-33,14))+bz((-20,16),(-20,-18),(-18,-36),(-10,-50))),hi(G,.55))
    lip=[(-66,46),(66,46),(70,58),(-70,58)];o+=poly(f(lip),G)+poly(f([(20,46),(66,46),(70,58),(26,58)]),lo(G,.45))+poly(f([(-62,48),(-24,48),(-26,53),(-65,53)]),hi(G,.55))
    o+=ink(f([(-46,18),(-20,23),(20,23),(46,18)]),4*s**.6,lo(G,.62),d=4)
    o+=ink(f(B),6.5*s**.6,t0=1,t1=1,d=4)+ink(f(lip+[lip[0]]),5.5*s**.6,t0=1,t1=1,d=4)
    return svg(o)

# ── 여기부터 부품 목록 ──
CSS = "@font-face{font-family:B;src:url('file://%s')}*{margin:0;box-sizing:border-box}body{width:1920px;height:1080px;overflow:hidden;position:relative;background:%%s}.a{position:absolute}.n{position:absolute;white-space:nowrap;font-family:B;line-height:1.2}" % FONT
def fittings(): return svg(corner(CX+2,CY+2,1,1)+corner(CX+CW-2,CY+2,-1,1)+corner(CX+2,CY+CH-2,1,-1)+corner(CX+CW-2,CY+CH-2,-1,-1))
def cover_board():
    C='2B3A42';w=1884;s=poly(rc(CX,CY,w,CH),C)+poly(rc(CX,CY,w,9),hi(C,.22))+poly(rc(CX,CY+CH-14,w,14),lo(C,.45))
    s+=poly(rc(CX,CY,70,CH),lo(C,.3))+poly(rc(CX+8,CY,12,CH),hi(C,.12))+ink([(CX+72,CY),(CX+72,CY+CH)],6)
    for y in (220,540,860): s+=poly(rc(CX,y-26,72,52),lo(C,.5))+poly(rc(CX,y-26,72,10),hi(C,.18))+ink([(CX,y-27),(CX+74,y-27)],4)+ink([(CX,y+27),(CX+74,y+27)],5.5)
    s+=ink([(118,50),(1872,50)],2.4,hi(C,.25),t0=1,t1=1)+ink([(118,1030),(1872,1030)],2.4,hi(C,.25),t0=1,t1=1)+ink([(118,50),(118,1030)],2.4,hi(C,.25),t0=1,t1=1)+ink([(1872,50),(1872,1030)],2.4,hi(C,.25),t0=1,t1=1)
    s+=frame(rc(CX,CY,w,CH),9,2)
    return svg(s+corner(CX+2,CY+2,1,1)+corner(CX+w-2,CY+2,-1,1)+corner(CX+2,CY+CH-2,1,-1)+corner(CX+w-2,CY+CH-2,-1,-1))
def doors():
    s='';j=0
    for zi,cnt in enumerate([2,6,4,4,8,4,4]):
        for _ in range(cnt):
            cx=10+(j%16)*63.4;cy=10+(j//16)*66;c=Z[zi];R=rc(cx,cy,54,56)
            a=lambda m:[(cx+m,cy+56),(cx+m,cy+26)]+[(cx+27-(27-m)*math.cos(q*math.pi/12),cy+26-(27-m)*math.sin(q*math.pi/12)) for q in range(1,12)]+[(cx+54-m,cy+26),(cx+54-m,cy+56)]
            s+=poly(R,lo(c,.62))+poly(a(9),c)+poly([(cx+33,cy+56),(cx+33,cy+11),(cx+40,cy+15),(cx+45,cy+26),(cx+45,cy+56)],lo(c,.3))+ink(a(9),3,d=4)+frame(R,4,1);j+=1
    return svg(s)
NAMES=['0m','150m','350m','420m','580m','850m','1200m']
JOBS={'틀_없음':(DESK,book(None)+fittings()),'틀_표지':(DESK,cover_board())}
for k,n in enumerate(NAMES): JOBS['틀_'+n]=(DESK,book(k)+fittings())
JOBS['봉인']=(None,seal(300,300,2)); JOBS['방울']=(None,bell(300,300,2)); JOBS['방울_끈']=(None,bell(200,520,.98,bz((260,60),(288,210),(178,320),(200,448))))
JOBS['방_32개']=(None,doors())
def shot(it):
    n,(bg,h)=it;d=tempfile.mkdtemp();p=os.path.join(d,'p.html');o=os.path.join(d,'o.png')
    open(p,'w',encoding='utf-8').write('<meta charset="utf-8"><style>'+CSS%('#'+bg if bg else 'transparent')+'</style>'+h)
    pr=subprocess.Popen([CHROME,'--headless=new','--disable-gpu','--hide-scrollbars','--allow-file-access-from-files','--force-device-scale-factor=2','--default-background-color=00000000','--user-data-dir='+d+'/u','--window-size=1920,1200','--virtual-time-budget=2000','--screenshot='+o,'file://'+p],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    for _ in range(80):
        if os.path.exists(o) and os.path.getsize(o)>0: break
        time.sleep(.4)
    time.sleep(.6);pr.kill()
    m=Image.open(o).convert('RGBA').crop((0,0,3840,2160))
    if bg: m=m.convert('RGB').quantize(200,dither=Image.Dither.NONE)
    else: m=m.crop(m.getbbox())
    m.save(os.path.join(OUT,n+'.png'),optimize=True);return n,m.size,os.path.getsize(os.path.join(OUT,n+'.png'))
with ThreadPoolExecutor(6) as ex:
    for r in ex.map(shot,JOBS.items()): print(*r)
