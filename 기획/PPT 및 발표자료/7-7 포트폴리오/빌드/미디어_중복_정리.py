# 덱 파일 안에서 똑같은 그림이 여러 번 들어간 것을 하나로 합친다.
# 그림 자체는 한 픽셀도 바꾸지 않는다(화질 그대로). 용량만 준다.
# 실행: python 미디어_중복_정리.py <pptx 파일>
import hashlib, os, re, sys, zipfile

src = sys.argv[1]
tmp = src + '.tmp'
zin = zipfile.ZipFile(src)
names = zin.namelist()

# 1. 그림 파일마다 내용 지문을 떠서, 같은 내용이면 처음 것으로 모은다
first = {}   # 지문 → 남길 파일 이름
alias = {}   # 지울 파일 이름 → 남길 파일 이름
for n in names:
    if n.startswith('ppt/media/'):
        h = hashlib.sha256(zin.read(n)).hexdigest()
        if h in first:
            alias[n] = first[h]
        else:
            first[h] = n

# 2. 장마다 그림을 가리키는 연결표를 남길 파일로 바꿔 적고, 겹친 그림은 빼고 다시 묶는다
pat = re.compile(r'Target="\.\./media/([^"]+)"')
def fix(m):
    full = 'ppt/media/' + m.group(1)
    return 'Target="../media/%s"' % os.path.basename(alias.get(full, full))

with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as zout:
    for info in zin.infolist():
        if info.filename in alias:
            continue
        data = zin.read(info.filename)
        if info.filename.endswith('.rels'):
            data = pat.sub(fix, data.decode('utf-8')).encode('utf-8')
        zout.writestr(info, data)
zin.close()

before = os.path.getsize(src)
os.replace(tmp, src)
print('겹친 그림 %d개 합침: %.1fMB → %.1fMB' % (len(alias), before / 1048576, os.path.getsize(src) / 1048576))
