"""대체 글이 '모양:x y,x y,...|설명'으로 시작하는 그림에 그 모양대로 잘린 틀을 입히고, 대체 글에는 설명만 남긴다.
그림은 자르기만 하고 바꾸지 않으므로 PowerPoint에서 '그림 바꾸기'를 하면 같은 모양으로 새 그림이 들어간다.
실행: python 그림_모양_자르기.py <pptx 파일>"""
import os, re, sys, zipfile
src = sys.argv[1]; tmp = src + '.tmp'; n = 0
def geom(pts):
    P = [tuple(round(float(v) * 100000) for v in p.split()) for p in pts.split(',')]
    if P == [(0, 0), (100000, 0), (100000, 100000), (0, 100000)]: return None
    m = ''.join(('<a:moveTo>' if i == 0 else '<a:lnTo>') + f'<a:pt x="{x}" y="{y}"/>' + ('</a:moveTo>' if i == 0 else '</a:lnTo>') for i, (x, y) in enumerate(P))
    return '<a:custGeom><a:avLst/><a:gdLst/><a:ahLst/><a:cxnLst/><a:rect l="0" t="0" r="r" b="b"/><a:pathLst><a:path w="100000" h="100000">' + m + '<a:close/></a:path></a:pathLst></a:custGeom>'
def one(m):
    global n
    s = m.group(0); d = re.search(r'descr="((?:모양:([^|"]*))?\|([^"]*))"', s)
    if not d: return s
    s = s.replace(d.group(0), f'descr="{d.group(3)}"')
    g = geom(d.group(2)) if d.group(2) else None
    if g: s, k = re.subn(r'<a:prstGeom prst="rect">.*?</a:prstGeom>', g, s, flags=re.S); assert k == 1; n += 1
    return s
with zipfile.ZipFile(src) as zi, zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as zo:
    for it in zi.infolist():
        b = zi.read(it.filename)
        if re.fullmatch(r'ppt/slides/slide\d+\.xml', it.filename): b = re.sub(r'<p:pic>.*?</p:pic>', one, b.decode('utf-8'), flags=re.S).encode('utf-8')
        zo.writestr(it, b)
os.replace(tmp, src); print('모양대로 자른 그림', n, '장')
