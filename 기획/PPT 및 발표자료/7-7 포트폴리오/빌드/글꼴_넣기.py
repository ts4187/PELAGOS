"""경기천년제목 Bold·Medium에서 덱에 쓴 글자만 남겨, 윈도우에서도 같은 글꼴로 보이도록 pptx 안에 넣는다.
실행: python 글꼴_넣기.py <입력.pptx> <출력.pptx> <전체_글.txt>   (fonttools 필요)
글꼴은 오피스가 쓰는 EOT 형식(압축 없음)으로 감싼다. 글꼴 사용 허락(fsType 4)은 보기·인쇄용 넣기를 허락한다."""
import sys, os, re, zipfile, io
from fontTools import subset
from fontTools.ttLib import TTFont
src, dst, txt = sys.argv[1:4]; test = sys.argv[4] if len(sys.argv) > 4 else None  # 시험용: 가짜 이름으로 넣어 넣은 글꼴이 실제로 쓰이는지 본다
chars = set(open(txt, encoding='utf-8').read()) | set(' 0123456789~')
D = os.path.expanduser('~/Library/Fonts')
fonts = [('GyeonggiTitle Bold', '경기천년제목_Bold.ttf'), ('GyeonggiTitle Medium', '경기천년제목_Medium.ttf')]
blobs = []
import struct
def eot(f, data):
    # 압축하지 않은 EOT(버전 0x00020001)로 감싼다
    os2, head, nm = f['OS/2'], f['head'], f['name']
    def nstr(i):
        r = nm.getName(i, 3, 1, 0x409) or nm.getName(i, 3, 1)
        b = (r.toUnicode() if r else '').encode('utf-16-le'); return struct.pack('<H', len(b)) + b
    panose = os2.panose; pb = bytes([panose.bFamilyType, panose.bSerifStyle, panose.bWeight, panose.bProportion, panose.bContrast, panose.bStrokeVariation, panose.bArmStyle, panose.bLetterForm, panose.bMidline, panose.bXHeight])
    body = pb + struct.pack('<BBIHH', 1, 1 if head.macStyle & 2 else 0, os2.usWeightClass, 0, 0x504C)
    body += struct.pack('<IIIIII', os2.ulUnicodeRange1, os2.ulUnicodeRange2, os2.ulUnicodeRange3, os2.ulUnicodeRange4, os2.ulCodePageRange1, os2.ulCodePageRange2)
    body += struct.pack('<I', head.checkSumAdjustment) + b'\0' * 16
    body += b'\0\0' + nstr(1) + b'\0\0' + nstr(2) + b'\0\0' + nstr(5) + b'\0\0' + nstr(4) + b'\0\0' + struct.pack('<H', 0)
    total = 16 + len(body) + len(data)
    return struct.pack('<IIII', total, len(data), 0x00020001, 0) + body + data
for name, fn in fonts:
    f = TTFont(os.path.join(D, fn))
    o = subset.Options(); o.name_IDs = ['*']; o.name_languages = ['*']; o.notdef_outline = True; o.layout_features = ['*']
    s = subset.Subsetter(o); s.populate(text=''.join(chars)); s.subset(f)
    if test:
        new = test + name.split()[-1]
        for r in f['name'].names:
            if r.nameID in (1, 4, 6, 16): r.string = new
        name = new
    b = io.BytesIO(); f.save(b); blobs.append((name, eot(f, b.getvalue())))
zi = zipfile.ZipFile(src); zo = zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED)
for it in zi.infolist():
    d = zi.read(it.filename)
    if it.filename == '[Content_Types].xml':
        d = d.replace(b'<Default Extension="xml"', b'<Default Extension="fntdata" ContentType="application/x-fontdata"/><Default Extension="xml"', 1)
    elif it.filename == 'ppt/_rels/presentation.xml.rels':
        d = d.replace(b'</Relationships>', ''.join(f'<Relationship Id="rIdFont{i+1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/font" Target="fonts/font{i+1}.fntdata"/>' for i in range(len(blobs))).encode() + b'</Relationships>')
    elif it.filename == 'ppt/presentation.xml':
        s = d.decode('utf-8')
        s = s.replace('saveSubsetFonts="1"', 'embedTrueTypeFonts="1" saveSubsetFonts="1"', 1)
        lst = '<p:embeddedFontLst>' + ''.join(f'<p:embeddedFont><p:font typeface="{n}" pitchFamily="2" charset="-127"/><p:regular r:id="rIdFont{i+1}"/></p:embeddedFont>' for i, (n, _) in enumerate(blobs)) + '</p:embeddedFontLst>'
        s = re.sub(r'(<p:notesSz[^>]*/>)', r'\1' + lst, s, 1)
        d = s.encode('utf-8')
    elif test and it.filename.startswith('ppt/slides/slide'):
        for n, _ in fonts: d = d.replace(n.encode(), (test + n.split()[-1]).encode())
    zo.writestr(it, d)
for i, (_, b) in enumerate(blobs): zo.writestr(f'ppt/fonts/font{i+1}.fntdata', b)
zo.close()
print('글꼴', [(n, len(b) // 1024) for n, b in blobs], 'KB →', os.path.getsize(dst) // 1024, 'KB')
