# PELAGOS 포트폴리오 덱용 블렌더 가안 그림 생성기
# 아트 파트에 넘길 '시안 가안'이다. 기본 도형(공·원기둥·상자)으로 장면을 짓고,
# 2단 셀 음영 + 바깥 잉크선(뒤집은 껍질)으로 잉크·셀 느낌만 낸다. 원본 에셋은 쓰지도 고치지도 않는다.
# 실행: Blender -b --factory-startup -P 가안_만들기.py -- <출력 폴더> [장면 이름 ...]
# 좌표: x 오른쪽, z 위, 카메라는 -y에서 +y를 본다(정사영). 바닥 윗면 z = -3.
import bpy, math, sys, os

ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.join(os.path.dirname(__file__), '..', '그림')
ONLY = set(ARGS[1:])
W, H = 1200, 675
FLOOR = -3.0

# ── 색 ─────────────────────────────────────────────
INK = '0A1218'
BG = '1E2A33'; BG_FLOOR = '2C3B46'
WHITE = 'EFECE3'; BODY = '1F3E50'; TEAL = '5CE6D2'; SCARF = 'C8463C'
GOLD = 'E2B04A'; IRON = '4A5560'; SILVER = 'C9D3D8'; CORAL = 'E0604E'
ENEMY = '5A4E66'; PEARL = 'DCE6E3'; BRASS = 'C29235'; VIOLET = '8E7BD6'; HEAT = 'F08A48'


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c] + [1]


def shade(h, k):
    return ''.join('%02X' % max(0, min(255, int(int(h[i:i + 2], 16) * k))) for i in (0, 2, 4))


_mats = {}


def toon(h):
    """2단 셀 음영 재질: 빛 받는 면은 제 색, 그늘은 62% 밝기."""
    key = 'toon_' + h
    if key in _mats: return _mats[key]
    m = bpy.data.materials.new(key); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    d = nt.nodes.new('ShaderNodeBsdfDiffuse')
    s2r = nt.nodes.new('ShaderNodeShaderToRGB')
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.interpolation = 'CONSTANT'
    ramp.color_ramp.elements[0].color = lin(shade(h, 0.62))
    ramp.color_ramp.elements[1].position = 0.28
    ramp.color_ramp.elements[1].color = lin(h)
    em = nt.nodes.new('ShaderNodeEmission')
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    bw = nt.nodes.new('ShaderNodeRGBToBW')
    nt.links.new(d.outputs[0], s2r.inputs[0])
    nt.links.new(s2r.outputs[0], bw.inputs[0])
    nt.links.new(bw.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], em.inputs[0])
    nt.links.new(em.outputs[0], out.inputs[0])
    _mats[key] = m
    return m


def flat(h, strength=1.0):
    """빛과 상관없는 평면 색(효과·빛나는 것)."""
    key = 'flat_%s_%.2f' % (h, strength)
    if key in _mats: return _mats[key]
    m = bpy.data.materials.new(key); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    em = nt.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value = lin(h); em.inputs[1].default_value = strength
    out = nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(em.outputs[0], out.inputs[0])
    _mats[key] = m
    return m


def ink_mat():
    if 'ink' in _mats: return _mats['ink']
    m = flat(INK); m = m.copy(); m.name = 'ink'
    m.use_backface_culling = True
    _mats['ink'] = m
    return m


def finish(o, mat, outline=0.035):
    o.data.materials.append(mat)
    if outline:
        o.data.materials.append(ink_mat())
        s = o.modifiers.new('잉크선', 'SOLIDIFY')
        s.thickness = outline; s.offset = 1; s.use_flip_normals = True; s.material_offset = 1
        s.use_rim = False
    for p in o.data.polygons: p.use_smooth = True
    return o


def sphere(loc, scale, mat, outline=0.035, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=20, location=loc, rotation=rot)
    o = bpy.context.object; o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, mat, outline)


def cyl(loc, r, depth, mat, rot=(0, 0, 0), outline=0.03, verts=32, r2=None):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot)
    return finish(bpy.context.object, mat, outline)


def box(loc, size, mat, rot=(0, 0, 0), outline=0.03):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object; o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    f = finish(o, mat, outline)
    for p in f.data.polygons: p.use_smooth = False
    return f


def ring(loc, r, w, mat, y=-1.5, sx=1.0, sz=1.0):
    """화면에 보이는 고리(카메라를 향한 얇은 원판 고리)."""
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=w, location=(loc[0], y, loc[1]), rotation=(math.pi / 2, 0, 0), major_segments=96, minor_segments=8)
    o = bpy.context.object; o.scale = (sx, sz, 0.15)
    return finish(o, mat, 0)


def arc(c, r, a0, a1, w, mat, y=-1.5, n=40):
    """원호(라디안). 가는 상자를 이어 그린다."""
    pts = [(c[0] + r * math.cos(a0 + (a1 - a0) * i / n), c[1] + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
    return poly(pts, w, mat, y)


def seg(p, q, w, mat, y=-1.5, outline=0):
    dx, dz = q[0] - p[0], q[1] - p[1]
    L = math.hypot(dx, dz)
    return box(((p[0] + q[0]) / 2, y, (p[1] + q[1]) / 2), (L + w * 0.9, w * 0.6, w), mat, rot=(0, -math.atan2(dz, dx), 0), outline=outline)


def poly(pts, w, mat, y=-1.5):
    for a, b in zip(pts, pts[1:]): seg(a, b, w, mat, y)


def star(c, r, mat, y=-1.6, thin=0.22):
    """뾰족한 네 갈래 반짝임."""
    for ang in (0, math.pi / 2):
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=r * thin, radius2=0, depth=r, location=(0, 0, 0))
        top = bpy.context.object
        for sgn in (1, -1):
            o = top if sgn == 1 else top.copy()
            if sgn == -1: o.data = top.data.copy(); bpy.context.collection.objects.link(o)
            o.rotation_euler = (0, ang + (0 if sgn == 1 else math.pi), 0)
            o.location = (c[0] + math.sin(ang) * r / 2 * sgn, y, c[1] + math.cos(ang) * r / 2 * sgn)
            o.scale = (1, 0.2, 1)
            if not o.data.materials: o.data.materials.append(mat)


def tri(c, r, ang, mat, y=-1.5, outline=0):
    """뾰족한 세모(화살촉·가시). ang은 끝이 가리키는 방향."""
    bpy.ops.mesh.primitive_cone_add(vertices=3, radius1=r * 0.45, radius2=0, depth=r, location=(c[0], y, c[1]), rotation=(0, math.pi / 2 - ang, 0))
    o = bpy.context.object; o.scale = (1, 0.3, 1)
    return finish(o, mat, outline)


def bubbles(pts, r, mat, y=-1.4):
    for p in pts: sphere((p[0], y, p[1]), (r, r * 0.3, r), mat, 0)


# ── 장면 바탕 ─────────────────────────────────────────
def reset(scale=10.0, bg=BG, floor=True, floor_col=BG_FLOOR, camx=0.0, h=None, w=None):
    """h를 주면 가로로 긴 그림(보스 패턴 칸은 1200×462, 비율 2.6)을 그린다.
    w를 주면 폭을 바꾼다(세로로 긴 그림). scale은 언제나 가로 폭이다."""
    global H, W
    H = h or 675
    W = w or 1200
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    sc = bpy.context.scene
    try: sc.render.engine = 'BLENDER_EEVEE_NEXT'
    except TypeError:
        try: sc.render.engine = 'BLENDER_EEVEE'
        except TypeError as e: print('엔진', e)
    sc.render.resolution_x, sc.render.resolution_y = W, H
    sc.render.film_transparent = False
    sc.view_settings.view_transform = 'Standard'
    try: sc.eevee.taa_render_samples = 32
    except Exception: pass
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = lin(bg)
    w.node_tree.nodes['Background'].inputs[1].default_value = 0.0
    cam = bpy.data.cameras.new('cam'); cam.type = 'ORTHO'; cam.ortho_scale = scale; cam.sensor_fit = 'HORIZONTAL'
    co = bpy.data.objects.new('cam', cam); sc.collection.objects.link(co)
    hh = scale * H / W / 2; co.location = (camx, -30, FLOOR + 0.64 * hh); co.rotation_euler = (math.pi / 2, 0, 0); sc.camera = co
    sun = bpy.data.lights.new('sun', 'SUN'); sun.energy = 3.0; sun.use_shadow = False
    so = bpy.data.objects.new('sun', sun); sc.collection.objects.link(so)
    so.rotation_euler = (math.radians(50), 0, math.radians(-35))
    # 바탕판(빛과 상관없는 평면 색)
    box((0, 8, 0), (40, 0.2, 30), flat(bg), outline=0)
    if floor:
        box((0, 2, FLOOR - 4), (40, 14, 8), flat(floor_col), outline=0)
        seg((-20, FLOOR), (20, FLOOR), 0.06, flat(INK), y=-4.9)


def render(name):
    sc = bpy.context.scene
    # 평면 색 그림이라 JPEG 92로도 화면에서 차이가 없다 (장당 약 60KB, 덱 25MB 한도 안에 둔다)
    sc.render.filepath = os.path.join(OUT, name + '.jpg')
    sc.render.image_settings.file_format = 'JPEG'
    sc.render.image_settings.color_mode = 'RGB'
    sc.render.image_settings.quality = 92
    bpy.ops.render.render(write_still=True)
    print('그림', name)


# ── 등장 요소 ─────────────────────────────────────────
def pilgrim(x=0.0, z=FLOOR, s=1.0, face=1, glow=False, pose='stand', weapon=None, eyes_closed=False):
    """제0호: 흰 둥근 머리, 큰 청록 눈, 붉은 머플러, 어두운 몸과 흰 배, 꼬리 끝 방울. 등불·가면 없음."""
    f = face
    P = lambda dx, dz: (x + dx * s * f, z + dz * s)
    lean = {'stand': 0, 'crouch': -0.12, 'dash': 0.0}.get(pose, 0)
    body_z = 0.78 if pose != 'crouch' else 0.66
    # 꼬리와 방울(몸 뒤, 낮게 뻗었다가 위로 휜다)
    t0, t1, t2 = P(-0.35, 0.3), P(-0.9, 0.2), P(-1.14, 0.42)
    seg(t0, t1, 0.24 * s, toon(BODY), y=0.3, outline=0.03)
    seg(t1, t2, 0.16 * s, toon(BODY), y=0.3, outline=0.03)
    fx, fz = P(-1.2, 0.58)
    sphere((fx, 0.3, fz), (0.24 * s, 0.08 * s, 0.09 * s), toon('2F8F86'), rot=(0, math.radians(-60 * f), 0))
    bx_, bz_ = P(-0.72, 0.1)
    seg((bx_, bz_ + 0.18 * s), P(-0.72, 0.27), 0.03 * s, flat(INK), y=0.0)
    sphere((bx_, -0.05, bz_), (0.11 * s, 0.1 * s, 0.11 * s), toon(GOLD))
    # 다리
    for dx in (-0.2, 0.2):
        lx, lz = P(dx, 0.16)
        cyl((lx, 0.05, lz), 0.13 * s, 0.34 * s, toon(BODY))
    # 몸, 배
    bx, bz = P(lean, body_z)
    sphere((bx, 0, bz), (0.52 * s, 0.45 * s, 0.6 * s), toon(BODY))
    ex, ez = P(lean + 0.08, body_z - 0.04)
    sphere((ex, -0.25, ez), (0.32 * s, 0.25 * s, 0.42 * s), toon(WHITE), outline=0.02)
    # 몸의 청록 빛 무늬 두 줄
    for k in (-1, 1):
        px, pz = P(lean - 0.36, body_z + 0.08 * k)
        sphere((px, -0.32, pz), (0.05 * s, 0.03, 0.16 * s), flat(TEAL, 1.6 if glow else 1.0), outline=0)
    # 머플러
    hx, hz = P(lean * 1.4, body_z + 0.98)
    mx, mz = P(lean * 1.2, body_z + 0.5)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.4 * s, minor_radius=0.13 * s, location=(mx, -0.02, mz), rotation=(math.radians(8), 0, 0))
    finish(bpy.context.object, toon(SCARF))
    sx, sz = P(lean - 0.55, body_z + 0.35)
    box((sx, 0.1, sz), (0.55 * s, 0.12 * s, 0.2 * s), toon(SCARF), rot=(0, math.radians(-25 * f), 0))
    # 머리
    sphere((hx, 0, hz), (0.64 * s, 0.6 * s, 0.6 * s), toon(WHITE))
    for dx in (-0.2, 0.24):
        ex_ = hx + dx * s * f
        ez_ = hz - 0.04 * s
        ey = -0.6 * s * math.sqrt(max(0.05, 1 - (dx / 0.64) ** 2 - (0.04 / 0.6) ** 2)) + 0.03
        if eyes_closed:
            seg((ex_ - 0.1 * s, ez_), (ex_ + 0.1 * s, ez_), 0.05 * s, flat(INK), y=ey - 0.05)
        else:
            sphere((ex_, ey, ez_), (0.16 * s, 0.06, 0.19 * s), flat(TEAL, 1.8 if glow else 1.0), outline=0.02)
            sphere((ex_ - 0.04 * s * f, ey - 0.06, ez_ + 0.06 * s), (0.05 * s, 0.02, 0.05 * s), flat('FFFFFF'), outline=0)
    return dict(hand=P(lean + 0.62, body_z + 0.1), head=(hx, hz), body=(bx, bz))


def arm(p, q, s=1.0):
    seg(p, q, 0.2 * s, toon(BODY), y=-0.6, outline=0.03)
    sphere((q[0], -0.65, q[1]), (0.13 * s, 0.13 * s, 0.13 * s), toon(BODY))


def weapon(kind, hand, ang=0.0, s=1.0, f=1):
    """오른손 무기. ang은 날 끝 방향(라디안, 0 = 앞)."""
    hx, hz = hand
    d = lambda L: (hx + math.cos(ang) * L * s, hz + math.sin(ang) * L * s)
    if kind == 'harpoon':
        seg((hx - math.cos(ang) * 0.2, hz - math.sin(ang) * 0.2), d(2.3), 0.07 * s, toon(SILVER), y=-0.7, outline=0.025)
        tri(d(2.45), 0.35 * s, ang, toon(SILVER), y=-0.7, outline=0.02)
        sphere((hx, -0.72, hz), (0.16 * s, 0.05, 0.16 * s), toon(GOLD), outline=0.02)
    elif kind == 'daggers':
        for k, off in ((0, 0), (1, 0.5)):
            a = ang + (0.35 if k else -0.1)
            p = (hx - 0.15 * k, hz - 0.15 * k)
            q = (p[0] + math.cos(a) * 0.9 * s, p[1] + math.sin(a) * 0.9 * s)
            seg(p, q, 0.14 * s, toon(CORAL), y=-0.7 + 0.1 * k, outline=0.025)
            tri((q[0] + math.cos(a) * 0.15, q[1] + math.sin(a) * 0.15), 0.3 * s, a, toon(CORAL), y=-0.7 + 0.1 * k, outline=0.02)
    elif kind == 'axe':
        seg((hx, hz), d(1.6), 0.1 * s, toon('6B4A32'), y=-0.7, outline=0.025)
        hx2, hz2 = d(1.45)
        box((hx2, -0.72, hz2), (0.75 * s, 0.12, 0.5 * s), toon(IRON), rot=(0, -ang + math.pi / 2, 0))
        seg((hx2 - 0.2, hz2), (hx2 + 0.2, hz2), 0.05, flat(HEAT, 1.5), y=-0.8)
    elif kind == 'anchor':
        seg((hx, hz), d(2.4), 0.34 * s, toon(IRON), y=-0.7, outline=0.03)
        tri(d(2.75), 0.6 * s, ang, toon(IRON), y=-0.7, outline=0.03)
        ax, az = hx - math.cos(ang) * 0.1, hz - math.sin(ang) * 0.1
        arc((ax, az), 0.45 * s, ang + math.pi * 0.55, ang + math.pi * 1.45, 0.12 * s, toon(IRON), y=-0.72)
    elif kind == 'hammer':
        seg((hx, hz), d(1.5), 0.1 * s, toon('6B4A32'), y=-0.7, outline=0.025)
        hx2, hz2 = d(1.55)
        cyl((hx2, -0.72, hz2), 0.42 * s, 0.7 * s, toon(BRASS), rot=(0, -ang, 0), r2=0.26 * s)


def grunt(x, z=FLOOR, s=1.0, face=-1, stunned=False, col=ENEMY):
    """잡몹 허수아비: 둥근 몸 + 집게 둘."""
    sphere((x, 0, z + 0.55 * s), (0.75 * s, 0.5 * s, 0.55 * s), toon(col))
    for k in (-1, 1):
        sphere((x + face * 0.75 * s, -0.1, z + (0.75 + 0.25 * k) * s), (0.28 * s, 0.2 * s, 0.18 * s), toon(shade(col, 1.2)))
    for dx in (0.18, 0.42):
        sphere((x + face * dx * s, -0.5, z + 0.75 * s), (0.08 * s, 0.03, 0.1 * s), flat('F4F0E6'), outline=0)
    if stunned:
        for i in range(3):
            a = i * 2.1
            star((x + math.cos(a) * 0.6 * s, z + 1.45 * s + math.sin(a) * 0.15), 0.32 * s, flat(GOLD))


# ── 장면들 ───────────────────────────────────────────
SCENES = {}


def scene(fn):
    SCENES[fn.__name__] = fn
    return fn


@scene
def bl_pose_charge():
    """무기 모으기: X를 0.65초 누르고 있는 자세. 무기를 뒤로 당기고 고리가 오므라든다."""
    reset()
    p = pilgrim(-0.6, pose="crouch")
    hand = (p['body'][0] - 0.55, p['body'][1] + 0.15)
    arm((p['body'][0] - 0.1, p['body'][1] + 0.2), hand)
    weapon('harpoon', hand, ang=math.radians(160))
    for r, a in ((1.9, 1.0), (1.45, 1.0), (1.0, 1.0)):
        ring((p['body'][0], p['body'][1] + 0.3), r, 0.035, flat(GOLD, a))
    bubbles([(-2.6, -1.4), (-2.3, -0.8), (-2.8, -0.2), (1.4, -1.2), (1.7, -0.5)], 0.08, flat(GOLD))
    render('bl_pose_charge')


@scene
def bl_pose_resonance():
    """공명: C를 누르고 있으면 회복. 몸의 청록 무늬와 눈이 밝아지고 물방울이 모인다."""
    reset()
    p = pilgrim(0.0, glow=True)
    c = (p['body'][0], p['body'][1] + 0.5)
    for r in (1.7, 2.4, 3.1):
        ring(c, r, 0.04, flat(TEAL, 1.2))
    pts = [(c[0] + math.cos(a) * 2.6, c[1] + math.sin(a) * 2.0) for a in [i * math.pi / 4 + 0.3 for i in range(8)]]
    bubbles(pts, 0.14, flat('E8FFF9'))
    for a in [i * math.pi / 4 + 0.3 for i in range(0, 8, 2)]:
        q = (c[0] + math.cos(a) * 2.2, c[1] + math.sin(a) * 1.7)
        tri(q, 0.3, a + math.pi, flat(TEAL), y=-1.4)
    render('bl_pose_resonance')


# ── 더 많은 등장 요소 ───────────────────────────────────
def ghost(x, z=FLOOR, s=1.0, col='35505F'):
    """대시 잔상: 테두리 없는 평면 실루엣."""
    sphere((x, 0.6, z + 0.78 * s), (0.5 * s, 0.1, 0.58 * s), flat(col), 0)
    sphere((x, 0.6, z + 1.76 * s), (0.62 * s, 0.1, 0.58 * s), flat(col), 0)


def bullet(c, r=0.22, y=-1.3):
    """적 탄환: 순백 알맹이 + 진한 산호 테."""
    sphere((c[0], y, c[1]), (r, r * 0.4, r), flat(CORAL), 0)
    sphere((c[0], y - 0.1, c[1]), (r * 0.6, r * 0.3, r * 0.6), flat('FFFFFF'), 0)


def diver_boss(x, z=FLOOR, pose='windup', s=1.0, cracked=False, ghost=False):
    """첫 보스 가안: 앵무조개 껍데기를 등에 진 잠수 투구 거수 + 작살창. 왼쪽을 본다.
    pose: windup·tell(겨눔) / thrust(찌름) / stuck(비스듬히 박힘) / raise(머리 위로 치켜듦) / slam(곧게 내려 박음)
    ghost=True면 테두리 없는 흐린 평면 실루엣(빈 갑옷)."""
    G = '2C3B45'
    M = (lambda h: flat(G)) if ghost else toon
    ol = 0 if ghost else 0.03
    # 껍데기
    sphere((x + 0.9 * s, 0.6, z + 2.6 * s), (1.55 * s, 0.9 * s, 1.55 * s), M('7E8C92'), outline=0 if ghost else 0.035)
    if not ghost:
        for r in (1.15, 0.75, 0.38):
            arc((x + 0.9 * s, z + 2.6 * s), r * s, 0, math.pi * 1.6, 0.07, flat('4A565C'), y=-0.4)
    # 다리, 몸
    for dx in (-0.35, 0.45):
        cyl((x + dx * s, 0.2, z + 0.45 * s), 0.28 * s, 0.9 * s, M('3C4C57'), outline=ol)
    sphere((x, 0, z + 1.55 * s), (0.95 * s, 0.7 * s, 0.85 * s), M('3C4C57'), outline=0 if ghost else 0.035)
    # 투구
    hx, hz = x - 0.45 * s, z + 2.55 * s
    sphere((hx, -0.3, hz), (0.72 * s, 0.65 * s, 0.72 * s), M(BRASS), outline=0 if ghost else 0.035)
    if not ghost:
        sphere((hx - 0.42 * s, -0.75, hz), (0.34 * s, 0.1, 0.34 * s), flat('9FF3E6' if pose != 'stuck' else '5CA79C'), outline=0.03)
    # 팔과 창
    if pose in ('windup', 'tell'):
        hand = (x + 0.6 * s, z + 1.9 * s); tip = (hand[0] - 3.2 * s, hand[1] + 0.25 * s)
    elif pose == 'thrust':
        hand = (x - 1.0 * s, z + 1.6 * s); tip = (hand[0] - 3.4 * s, hand[1])
    elif pose == 'raise':  # 창을 머리 위로 치켜듦: 창끝이 뒤쪽 위를 본다
        hand = (x - 0.3 * s, z + 3.2 * s); tip = (hand[0] + 2.0 * s, hand[1] + 0.8 * s)
    elif pose == 'slam':  # 창을 앞에 곧게 내려 박음
        hand = (x - 1.0 * s, z + 2.5 * s); tip = (hand[0] - 0.5 * s, z - 0.1)
    else:  # stuck: 창 끝이 바닥에 비스듬히 박혔다
        hand = (x - 0.9 * s, z + 1.5 * s); tip = (hand[0] - 1.4 * s, z - 0.1)
    seg((x - 0.2 * s, z + 1.8 * s), hand, 0.32 * s, M('3C4C57'), y=-0.8, outline=ol)
    ang = math.atan2(tip[1] - hand[1], tip[0] - hand[0])
    butt = (hand[0] - math.cos(ang) * 0.6 * s, hand[1] - math.sin(ang) * 0.6 * s)
    if not ghost:
        seg(butt, tip, 0.12 * s, toon(SILVER), y=-0.9, outline=0.03)
        tri((tip[0] + math.cos(ang) * 0.2, tip[1] + math.sin(ang) * 0.2), 0.55 * s, ang, toon(SILVER), y=-0.9, outline=0.03)
        sphere((hand[0], -1.0, hand[1]), (0.22 * s, 0.1, 0.22 * s), toon(BRASS), outline=0.03)  # 창끝 밸브
    if cracked and not ghost:  # 갑옷과 껍데기의 금(청록 빛이 샌다)
        for pts in (((x - 0.5, z + 1.9), (x - 0.2, z + 1.5), (x - 0.4, z + 1.1), (x - 0.1, z + 0.8)),
                    ((x + 0.5, z + 3.6), (x + 0.9, z + 3.1), (x + 0.7, z + 2.7), (x + 1.2, z + 2.2)),
                    ((hx - 0.2, hz + 0.6), (hx + 0.1, hz + 0.25), (hx - 0.05, hz - 0.1))):
            poly([(px * 1, pz) for px, pz in pts], 0.06, flat(TEAL, 1.4), y=-1.2)
    return dict(tip=tip, hand=hand, head=(hx, hz), body=(x, z + 1.55 * s))


def whale(x, z, L, col, belly=WHITE, face=1, eye_closed=False, glow=None, fin=True):
    """고래: 긴 몸 + 이마 + 꼬리자루 + 꼬리지느러미."""
    f = face
    sphere((x, 0.5, z), (L * 0.5, L * 0.22, L * 0.2), toon(col))
    sphere((x + f * L * 0.36, 0.45, z + L * 0.03), (L * 0.18, L * 0.18, L * 0.16), toon(col))
    sphere((x + f * L * 0.05, 0.3, z - L * 0.07), (L * 0.36, L * 0.14, L * 0.1), toon(belly), outline=0.02)
    seg((x - f * L * 0.42, z + L * 0.02), (x - f * L * 0.62, z + L * 0.08), L * 0.08, toon(col), y=0.55, outline=0.03)
    for k in (1, -1):
        sphere((x - f * L * 0.68, 0.55, z + L * 0.08 + k * L * 0.08), (L * 0.06, L * 0.04, L * 0.12), toon(col), rot=(0, math.radians(30 * k * f), 0))
    if fin:
        sphere((x + f * L * 0.1, 0.0, z - L * 0.14), (L * 0.1, L * 0.03, L * 0.04), toon(shade(col, 0.85)), rot=(0, math.radians(25 * f), 0))
    ex, ez = x + f * L * 0.34, z + L * 0.03
    if eye_closed:
        arc((ex, ez + L * 0.02), L * 0.03, math.pi * 1.15, math.pi * 1.85, L * 0.008 + 0.03, flat(INK), y=0.5 - L * 0.2)
    else:
        sphere((ex, 0.5 - L * 0.17, ez), (L * 0.025, 0.05, L * 0.03), flat(INK), outline=0)
    if glow:
        for k in range(4):
            sphere((x - f * L * (0.25 - k * 0.12), 0.5 - L * 0.2, z + L * 0.12), (L * 0.025, 0.03, L * 0.025), flat(glow, 1.5), outline=0)


def wave(c, r, a0, a1, mat, n=3, gap=0.45, w=0.1):
    for i in range(n): arc(c, r + i * gap, a0, a1, w, mat)


def rock(x0, x1, top, col='33424D'):
    box(((x0 + x1) / 2, 0.4, (top + FLOOR - 6) / 2), (x1 - x0, 1.6, top - FLOOR + 6), toon(col), outline=0.04)


def dots(p, q, n, r, mat, h=0.0):
    """점선 궤적(포물선 높이 h)."""
    for i in range(n + 1):
        t = i / n
        sphere((p[0] + (q[0] - p[0]) * t, -1.3, p[1] + (q[1] - p[1]) * t + h * 4 * t * (1 - t)), (r, 0.05, r), mat, 0)


def jelly_cap(c, s=1.0):
    sphere((c[0], -0.2, c[1]), (0.95 * s, 0.5 * s, 0.45 * s), flat('9FF3E6', 1.0), outline=0.04)
    for dx in (-0.6, -0.2, 0.2, 0.6):
        seg((c[0] + dx * s, c[1] - 0.15 * s), (c[0] + dx * 1.1 * s, c[1] - 1.1 * s), 0.05, flat('9FF3E6'), y=-0.25)


# ── 보스 예고 4단계 (자세 → 0.3초 반짝임 → 공격 → 빈틈) ─────────
@scene
def bl_tell_1_pose():
    reset(scale=14)
    b = diver_boss(3.6, pose='windup')
    pilgrim(-4.2)
    for k in range(3):  # 몸 떨림 표시
        arc((3.6, FLOOR + 1.6), 1.45 + k * 0.22, math.pi * 0.35, math.pi * 0.65, 0.05, flat('8FA3AD'))
    render('bl_tell_1_pose')


@scene
def bl_tell_2_flash():
    reset(scale=14)
    b = diver_boss(3.6, pose='tell')
    pilgrim(-4.2)
    star(b['tip'], 1.3, flat('FFFFFF', 1.5))
    ring(b['hand'], 0.45, 0.05, flat(BRASS))
    render('bl_tell_2_flash')


@scene
def bl_tell_3_attack():
    reset(scale=14)
    b = diver_boss(3.6, pose='thrust')
    t = b['tip']
    for dz, L in ((0.35, 3.2), (-0.35, 2.6), (0.0, 4.2)):
        seg((t[0] + 0.4, t[1] + dz), (t[0] + 0.4 + L, t[1] + dz), 0.07, flat('9FF3E6'))
    p = pilgrim(-4.6, z=FLOOR + 2.2)  # 뛰어서 피했다
    dots((-4.0, FLOOR + 0.2), (-4.6, FLOOR + 2.0), 6, 0.06, flat('8FA3AD'))
    render('bl_tell_3_attack')


@scene
def bl_tell_4_opening():
    reset(scale=14)
    b = diver_boss(3.6, pose='stuck')
    bubbles([(2.2, 0.0), (2.6, 0.7), (3.3, 0.3), (1.8, 1.0), (3.0, 1.4), (2.4, 1.9)], 0.16, flat(TEAL, 1.3))
    p = pilgrim(-0.7, face=1, pose='crouch')
    hand = (p['body'][0] + 0.6, p['body'][1] + 0.3)
    arm((p['body'][0] + 0.1, p['body'][1] + 0.2), hand)
    weapon('harpoon', hand, ang=math.radians(15))
    star((2.5, FLOOR + 1.6), 0.6, flat('FFFFFF'))  # 흰 번쩍임(경직 없음)
    render('bl_tell_4_opening')


# ── 주인공 무기 모으기 다섯 ───────────────────────────────
@scene
def bl_charge_harpoon():
    """조류 끌기: 작살을 날려 꽂고, 줄을 따라 끌려가 찌른다."""
    reset(scale=14)
    grunt(3.8)
    p = pilgrim(-3.2, pose='dash')
    hand = (p['body'][0] + 0.6, p['body'][1] + 0.15)
    arm((p['body'][0] + 0.1, p['body'][1] + 0.2), hand)
    seg(hand, (3.0, FLOOR + 0.8), 0.05, flat(SILVER))
    tri((3.15, FLOOR + 0.8), 0.45, 0.0, toon(SILVER), y=-1.0, outline=0.02)
    for k, gx in enumerate((-5.2, -4.4)):
        ghost(gx)
    for dz in (0.4, 1.0, 1.6):
        seg((-6.4, FLOOR + dz), (-4.6, FLOOR + dz), 0.05, flat(TEAL))
    render('bl_charge_harpoon')


@scene
def bl_charge_daggers():
    """가시꽃: X자로 뚫고 지나가면 0.4초 뒤 적 자리에 산호꽃이 핀다."""
    reset(scale=14)
    grunt(0.0)
    seg((-1.3, FLOOR + 0.1), (1.3, FLOOR + 1.6), 0.12, flat(CORAL, 1.2))
    seg((-1.3, FLOOR + 1.6), (1.3, FLOOR + 0.1), 0.12, flat(CORAL, 1.2))
    for i in range(7):
        a = math.pi * (0.1 + 0.8 * i / 6)
        tri((math.cos(a) * 1.5, FLOOR + 0.9 + math.sin(a) * 1.5), 0.6, a, flat(CORAL, 1.3), y=-1.4)
    ghost(-3.4); ghost(-2.4)
    p = pilgrim(3.6, face=1)
    hand = (p['body'][0] + 0.6, p['body'][1] + 0.1)
    arm((p['body'][0] + 0.1, p['body'][1] + 0.2), hand)
    weapon('daggers', hand, ang=math.radians(-20))
    render('bl_charge_daggers')


@scene
def bl_charge_axe():
    """열수 균열: 바닥을 찍어 200px 균열. 맞은 적은 4초 동안 피해를 더 받는다."""
    reset(scale=14)
    p = pilgrim(-3.6, pose='crouch')
    hand = (p['body'][0] + 0.7, p['body'][1] + 0.1)
    arm((p['body'][0] + 0.1, p['body'][1] + 0.3), hand)
    weapon('axe', hand, ang=math.radians(-20))
    pts = [(-2.6, FLOOR), (-1.8, FLOOR - 0.25), (-1.0, FLOOR + 0.05), (-0.2, FLOOR - 0.2), (0.6, FLOOR + 0.05), (1.4, FLOOR - 0.2), (2.2, FLOOR)]
    for a, b in zip(pts, pts[1:]): seg(a, b, 0.12, flat(HEAT, 1.4), y=-5.3)
    for x in (-1.8, -0.2, 1.4):
        bubbles([(x, FLOOR + 0.5), (x + 0.2, FLOOR + 1.1), (x - 0.1, FLOOR + 1.7)], 0.13, flat('F6C28E'))
    grunt(2.6)
    for k in range(3):
        tri((3.4 + k * 0.4, FLOOR + 2.0), 0.35, -math.pi / 2, flat(HEAT), y=-1.4)
    render('bl_charge_axe')


@scene
def bl_charge_anchor():
    """닻 소용돌이: 반경 120px를 두 바퀴. 보통 탄은 닿으면 지워진다."""
    reset(scale=14)
    p = pilgrim(0.0)
    hand = (p['body'][0] + 0.6, p['body'][1] + 0.1)
    arm((p['body'][0] + 0.1, p['body'][1] + 0.2), hand)
    weapon('anchor', hand, ang=0.0)
    c = (0.0, FLOOR + 1.3)
    arc(c, 2.6, 0.2, math.pi * 1.9, 0.12, flat(SILVER, 1.1))
    arc(c, 2.2, math.pi * 0.4, math.pi * 2.2, 0.08, flat(TEAL))
    for a in (0.4, 1.3, 2.4, 3.0):
        bullet((c[0] + math.cos(a) * 4.0, c[1] + math.sin(a) * 2.2 + 0.5))
    for a in (0.8, 2.0, 2.7):
        q = (c[0] + math.cos(a) * 2.7, c[1] + math.sin(a) * 2.0)
        bubbles([q, (q[0] + 0.25, q[1] + 0.2), (q[0] - 0.2, q[1] + 0.3)], 0.08, flat('E8FFF9'))
    render('bl_charge_anchor')


@scene
def bl_charge_hammer():
    """메아리 종: 0.5초 뒤 반경 140px 메아리. 일반 적은 기절한다."""
    reset(scale=14)
    p = pilgrim(-3.4)
    hand = (p['body'][0] + 0.7, p['body'][1] + 0.1)
    arm((p['body'][0] + 0.1, p['body'][1] + 0.3), hand)
    weapon('hammer', hand, ang=math.radians(-18))
    c = (-1.2, FLOOR)
    for r in (2.4, 3.4, 4.4):
        ring(c, r, 0.06, flat(BRASS, 1.1))
    grunt(1.6, stunned=True)
    grunt(4.4, stunned=True, s=0.9)
    render('bl_charge_hammer')


# ── 주문: 기본 → 봉인을 풀면 자란 모습 ─────────────────────
@scene
def bl_spell_wave_base():
    reset(scale=14)
    pilgrim(-4.4, glow=True)
    wave((-3.4, FLOOR + 1.3), 1.2, -0.7, 0.7, flat(TEAL), n=3, gap=0.7)
    grunt(3.4)
    render('bl_spell_wave_base')


@scene
def bl_spell_wave_lullaby():
    reset(scale=14)
    pilgrim(-4.4, glow=True)
    wave((-3.4, FLOOR + 1.3), 1.2, -0.7, 0.7, flat(PEARL), n=4, gap=0.7)
    grunt(3.4)
    bubbles([(3.2, FLOOR + 1.6), (3.5, FLOOR + 2.2), (3.1, FLOOR + 2.8), (3.6, FLOOR + 3.3)], 0.17, flat(PEARL))
    for dx in (0.18, 0.42):  # 졸린 눈
        seg((3.4 - dx - 0.12, FLOOR + 0.75), (3.4 - dx + 0.12, FLOOR + 0.75), 0.06, flat(INK), y=-0.75)
    render('bl_spell_wave_lullaby')


@scene
def bl_spell_geyser_base():
    reset(scale=14)
    pilgrim(-1.2, glow=True)
    box((0.6, -0.8, FLOOR + 2.6), (0.9, 0.3, 5.2), flat(TEAL), outline=0)
    bubbles([(0.2, FLOOR + 5.0), (1.0, FLOOR + 5.3), (0.6, FLOOR + 5.6)], 0.15, flat('E8FFF9'))
    grunt(0.7, z=FLOOR + 5.6, s=0.7, col='6A5A78')
    render('bl_spell_geyser_base')


@scene
def bl_spell_geyser_hymn():
    reset(scale=14)
    pilgrim(-2.4, glow=True)
    for k, h in enumerate((3.6, 5.0, 4.2)):
        x = -0.6 + k * 1.3
        box((x, -0.8, FLOOR + h / 2), (0.8, 0.3, h), flat('F2D493'), outline=0)
        box((x, -0.9, FLOOR + h), (1.0, 0.3, 0.25), flat(BRASS), outline=0)
    grunt(0.7, z=FLOOR + 5.4, s=0.6, col='6A5A78')
    grunt(2.0, z=FLOOR + 4.7, s=0.6, col='6A5A78')
    render('bl_spell_geyser_hymn')


@scene
def bl_spell_slam_base():
    reset(scale=14)
    pilgrim(0.0, z=FLOOR + 0.4)
    for dx in (-0.5, 0.0, 0.5):
        seg((dx, FLOOR + 3.4), (dx, FLOOR + 5.2), 0.06, flat(TEAL))
    arc((0.0, FLOOR), 1.6, 0.0, math.pi, 0.1, flat(TEAL, 1.2))
    grunt(-3.6, face=1); grunt(3.8)
    render('bl_spell_slam_base')


@scene
def bl_spell_slam_dirge():
    reset(scale=14)
    pilgrim(0.0, z=FLOOR + 0.4)
    for dx in (-0.5, 0.0, 0.5):
        seg((dx, FLOOR + 3.4), (dx, FLOOR + 5.2), 0.06, flat(VIOLET))
    for r in (2.4, 3.1):
        arc((0.0, FLOOR), r, 0.0, math.pi, 0.11, flat(VIOLET, 1.2))
    grunt(-4.0, face=1); grunt(4.2)
    for sgn in (1, -1):  # 끌어당김
        for k in range(2):
            tri((sgn * (3.3 - k * 0.5), FLOOR + 1.6), 0.45, math.pi if sgn > 0 else 0.0, flat(VIOLET), y=-1.4)
    render('bl_spell_slam_dirge')


# ── 이동 능력: 막힌 길 → 열린 길 ───────────────────────────
def tunnel_wall():
    box((4.2, 0.4, FLOOR + 6.2), (7.0, 1.6, 7.4), toon('6E3B3A'), outline=0.04)   # 산호 벽(틈 위)
    for k in range(9):
        sphere((0.9 + k * 0.75, -0.5, FLOOR + 2.6 + (k % 2) * 0.18), (0.32, 0.2, 0.3), toon(CORAL), outline=0.03)


@scene
def bl_move_dash_before():
    """조류 대시 전: 낮은 틈에서 물살이 뿜어 나와 걸어서는 밀려난다."""
    reset(scale=14)
    tunnel_wall()
    for dz in (0.45, 0.95, 1.45, 1.95):
        seg((0.6, FLOOR + dz), (-1.6, FLOOR + dz), 0.05, flat('9FD8E0'))
        tri((-1.75, FLOOR + dz), 0.3, math.pi, flat('9FD8E0'), y=-1.4)
    p = pilgrim(-3.2, face=1)
    tri((-4.6, FLOOR + 1.0), 0.45, math.pi, flat('8FA3AD'), y=-1.4)
    render('bl_move_dash_before')


@scene
def bl_move_dash_after():
    reset(scale=14)
    tunnel_wall()
    pilgrim(1.7, s=0.8, pose='dash')
    for dz in (0.4, 0.85, 1.3):
        seg((-3.9, FLOOR + dz), (0.5, FLOOR + dz), 0.06, flat(TEAL, 1.2))
    ghost(-2.6, s=0.8); ghost(-1.0, s=0.8)
    render('bl_move_dash_after')


def chasm(gap_l=-2.2, gap_r=3.6):
    reset(scale=14, floor=False)
    rock(-9, gap_l, FLOOR); rock(gap_r, 9, FLOOR)
    for k in range(4):  # 떨어지는 바닷물 비
        seg((gap_l + 1.0 + k * 1.3, FLOOR + 3.5), (gap_l + 0.8 + k * 1.3, FLOOR - 2), 0.04, flat('4E6C7A'))


@scene
def bl_move_glide_before():
    chasm()
    pilgrim(-3.2)
    dots((-2.8, FLOOR + 1.2), (0.2, FLOOR - 1.4), 10, 0.07, flat('8FA3AD'), h=1.2)
    render('bl_move_glide_before')


@scene
def bl_move_glide_after():
    chasm()
    pilgrim(1.2, z=FLOOR + 0.6, s=0.8)
    jelly_cap((1.25, FLOOR + 3.0), s=0.9)
    dots((-2.8, FLOOR + 1.2), (0.6, FLOOR + 1.6), 10, 0.07, flat(TEAL), h=1.0)
    dots((1.8, FLOOR + 1.0), (4.6, FLOOR + 0.2), 8, 0.07, flat(TEAL), h=0.3)
    render('bl_move_glide_after')


def rib_ledge():
    reset(scale=14)
    rock(1.0, 9, FLOOR + 3.6, col='3A4752')
    for k in range(3):  # 고래 갈비뼈 아치
        arc((5.0 + k * 1.6, FLOOR + 3.6), 1.3, 0.1, math.pi - 0.1, 0.22, toon('D9D2C0'))


@scene
def bl_move_jump_before():
    rib_ledge()
    pilgrim(-2.6)
    dots((-2.2, FLOOR + 1.8), (0.6, FLOOR + 1.6), 10, 0.07, flat('8FA3AD'), h=1.6)
    render('bl_move_jump_before')


@scene
def bl_move_jump_after():
    rib_ledge()
    pilgrim(2.4, z=FLOOR + 3.6, s=0.85)
    dots((-2.2, FLOOR + 1.8), (-0.6, FLOOR + 3.0), 6, 0.07, flat(TEAL), h=1.0)
    ring((-0.6, FLOOR + 2.8), 0.7, 0.05, flat(TEAL, 1.2), sz=0.35)
    dots((-0.6, FLOOR + 3.0), (1.8, FLOOR + 4.8), 6, 0.07, flat(TEAL), h=1.0)
    render('bl_move_jump_after')


def false_wall(cracked=False, opened=False):
    reset(scale=14)
    if not opened:
        box((3.2, 0.2, FLOOR + 3.5), (3.4, 1.4, 7.0), toon('3B4650'), outline=0.04)
        pts = [(2.2, FLOOR + 4.6), (2.7, FLOOR + 3.6), (2.3, FLOOR + 2.6), (2.9, FLOOR + 1.5), (2.6, FLOOR + 0.4)]
        for a, b in zip(pts, pts[1:]):
            seg(a, b, 0.09 if cracked else 0.04, flat(TEAL, 1.5) if cracked else flat('2E3740'), y=-0.6)
    else:
        box((5.6, 0.2, FLOOR + 3.5), (1.2, 1.4, 7.0), toon('3B4650'), outline=0.04)
        for k, (dx, dz) in enumerate(((1.6, 0.3), (2.4, 0.2), (2.0, 0.5), (3.0, 0.3))):
            box((dx, -0.2, FLOOR + dz), (0.6, 0.6, 0.5), toon('3B4650'), rot=(0, 0.3 * k, 0), outline=0.03)
        for k in range(3):  # 잠수부대 인식표 무덤
            x = 3.4 + k * 0.7
            box((x, 0.3, FLOOR + 0.6), (0.4, 0.3, 1.2), toon('8A9298'), outline=0.03)
            ring((x, FLOOR + 1.0), 0.12, 0.03, flat(GOLD), y=0.1)


@scene
def bl_move_sonar_before():
    false_wall()
    pilgrim(-2.4)
    render('bl_move_sonar_before')


@scene
def bl_move_sonar_after():
    false_wall(opened=True)
    p = pilgrim(-2.4, glow=True)
    for r in (1.6, 2.6, 3.6):
        ring((-2.2, FLOOR + 1.6), r, 0.05, flat(TEAL, 1.2))
    render('bl_move_sonar_after')


# ── 엔딩 C 장면 넷 ──────────────────────────────────────
@scene
def bl_endc_1_bell():
    """제0호가 꼬리 방울을 풀어 어린 고래에게 건넨다."""
    reset(scale=14)
    whale(6.0, FLOOR + 5.0, 12, '2A3F4E', belly='4A6070', face=-1, eye_closed=True, fin=False)
    p = pilgrim(-2.6)
    hand = (p['body'][0] + 0.75, p['body'][1] + 0.4)
    arm((p['body'][0] + 0.1, p['body'][1] + 0.3), hand)
    sphere((hand[0] + 0.25, -0.9, hand[1] + 0.05), (0.2, 0.18, 0.2), toon(GOLD))
    for r in (0.45, 0.75):
        ring((hand[0] + 0.25, hand[1] + 0.05), r, 0.03, flat(GOLD, 1.2), y=-1.0)
    whale(0.9, FLOOR + 1.3, 2.4, WHITE, belly='FFFFFF', face=-1)
    render('bl_endc_1_bell')


@scene
def bl_endc_2_song():
    """늙은 고래가 눈을 감으며 어린 고래에게 노래를 물려준다. 사슬은 끊겨 바닥에 있다."""
    reset(scale=14)
    whale(-3.0, FLOOR + 3.0, 11, '2A3F4E', belly='4A6070', face=1, eye_closed=True, fin=False)
    whale(4.4, FLOOR + 2.6, 2.4, WHITE, belly='FFFFFF', face=-1, glow=TEAL)
    for k in range(4):
        x = 1.0 + k * 0.7
        ring((x, FLOOR + 2.8 + 0.25 * math.sin(k * 1.4)), 0.16, 0.04, flat(GOLD, 1.3))
    for k in range(5):  # 끊긴 사슬 고리
        ring((-5.0 + k * 0.75 + (1.4 if k > 2 else 0), FLOOR + 0.22), 0.32, 0.08, flat('8F9AA2'), y=-5.3, sz=0.6)
    render('bl_endc_2_song')


@scene
def bl_endc_3_city():
    """어린 고래가 사슬 없이 온기를 나누고, 주민도 열수 배관과 발광 배양으로 함께 버틴다."""
    reset(scale=14)
    whale(0.0, FLOOR + 5.0, 2.6, WHITE, belly='FFFFFF', face=1, glow=TEAL)
    for r in (1.8, 2.6):
        ring((0.0, FLOOR + 5.0), r, 0.04, flat('F2BD54', 1.0))
    for x, r in ((-4.2, 1.6), (-1.4, 2.2), (2.0, 1.8), (4.8, 1.3)):
        sphere((x, 0.6, FLOOR), (r, r, r), toon('6FA8A8'), outline=0.04)
        for k in range(3):
            box((x - r * 0.4 + k * r * 0.4, 0.6 - r - 0.2, FLOOR + r * 0.35), (0.16, 0.1, 0.22), flat('F2BD54', 1.3), outline=0)
    poly([(-6.5, FLOOR + 0.5), (-5.6, FLOOR + 0.5), (-5.6, FLOOR + 2.0), (-3.0, FLOOR + 2.0)], 0.18, flat(HEAT))
    poly([(6.5, FLOOR + 0.7), (5.8, FLOOR + 0.7), (5.8, FLOOR + 1.6), (3.6, FLOOR + 1.6)], 0.18, flat(HEAT))
    for x in (-2.6, 0.4, 3.4):
        cyl((x, -1.2, FLOOR + 0.5), 0.3, 1.0, flat(TEAL, 1.2), outline=0.03)
    render('bl_endc_3_city')


@scene
def bl_endc_4_stele():
    """세레나가 광장에 진실 비석을 세운다."""
    reset(scale=14)
    box((0.0, 0.4, FLOOR + 1.9), (1.4, 0.5, 3.8), toon('B9C4C6'), outline=0.05)
    for k in range(5):
        seg((-0.45, FLOOR + 3.2 - k * 0.5), (0.45, FLOOR + 3.2 - k * 0.5), 0.06, flat('7A8689'), y=0.1)
    # 세레나(클리오네): 투명한 몸 + 붉은 심장 + 날개 둘
    sx, sz = 2.2, FLOOR + 2.4
    sphere((sx, -0.3, sz), (0.45, 0.4, 0.9), toon('D8EEF0'))
    sphere((sx, -0.75, sz - 0.1), (0.16, 0.05, 0.2), flat(CORAL, 1.2), outline=0)
    for k in (1, -1):
        sphere((sx + k * 0.6, -0.2, sz + 0.1), (0.4, 0.1, 0.22), toon('BFE6EA'), rot=(0, math.radians(-30 * k), 0))
    pilgrim(-2.6)
    for k, x in enumerate((-5.4, -4.4, 4.4, 5.5)):  # 주민들
        sphere((x, 0.5, FLOOR + 0.8), (0.45, 0.4, 0.8), toon(('5A6E7A', '6E5E70', '5E7062', '6A6450')[k]))
        sphere((x, 0.5, FLOOR + 1.85), (0.38, 0.36, 0.36), toon(('7D919C', '8E7E90', '7E9082', '8A8470')[k]))
    render('bl_endc_4_stele')


# ── 콘티를 블렌더 가안으로 다시 그린 장면 (패링 4 · 노틸라크 10 · 코랄리아 9 · 펠라기아 9) ──
WIDE = 462  # 보스 패턴 칸 비율 2.6에 맞춘 높이
SKIN = 'F1ECE4'; HAIR = '4FB0A6'; ROBE = '2E8C84'; ANTLER = 'D9473F'
DROP = '7FE3D6'; GREY = '8C9399'


def pil(x, z=FLOOR, ang=0.0, face=1, pose='stand', s=1.0, glow=False):
    """작살 세검을 든 제0호. ang은 창끝 방향(라디안)."""
    p = pilgrim(x, z, s, face, glow=glow, pose=pose)
    b = p['body']
    hand = (b[0] + 0.6 * face * s, b[1] + 0.25 * s)
    arm((b[0] + 0.1 * face * s, b[1] + 0.2 * s), hand, s)
    weapon('harpoon', hand, ang, s)
    return p, hand


NOTE = 'F7FBFA'; NOTE_RING = '7FD6E8'  # 게임 코드(bullet.gd)의 음표 색


def note(c, r=0.26, ring_r=None, col=NOTE, ring_col=NOTE_RING, y=-1.3):
    """음표탄: 순백 알맹이 + (있으면) 옥색 고리. 받아친 뒤에는 col에 금빛을 준다. 받아칠 수 있는 유일한 탄."""
    sphere((c[0], y, c[1]), (r * 1.15, r * 0.4, r * 0.85), flat(col, 1.2), outline=0.03)
    sphere((c[0] - r * 0.3, y - 0.12, c[1] + r * 0.25), (r * 0.3, 0.05, r * 0.22), flat('FFFFFF'), 0)
    if ring_r: ring(c, ring_r, 0.045, flat(ring_col), y=y + 0.05)


def drop(c, r=0.24, y=-1.3):
    """물방울탄: 옥색 테 + 흰 알맹이."""
    sphere((c[0], y, c[1]), (r, r * 0.4, r), flat(DROP), 0)
    sphere((c[0], y - 0.1, c[1]), (r * 0.55, r * 0.3, r * 0.55), flat('FFFFFF'), 0)


def trail(p, q, n=5, r=0.07, col='8FA3AD'):
    """움직인 자취(작아지는 점)."""
    for i in range(n):
        t = i / max(1, n - 1)
        rr = r * (0.5 + 0.5 * t)
        sphere((p[0] + (q[0] - p[0]) * t, -1.25, p[1] + (q[1] - p[1]) * t), (rr, 0.04, rr), flat(col), 0)


def hit(c, r=0.7):
    """때렸을 때 흰 번쩍임."""
    star(c, r, flat('FFFFFF', 1.5))


def zzz(c):
    """졸음 거품."""
    bubbles([(c[0], c[1]), (c[0] + 0.3, c[1] + 0.45), (c[0] + 0.5, c[1] + 0.95)], 0.1, flat('E8FFF9'))
    bubbles([(c[0] + 0.3, c[1] + 0.45)], 0.14, flat('E8FFF9'))


def coralia(x, z=FLOOR, pose='stand', s=1.0, face=-1, red=False, ghost=False, tilt=0.0):
    """라이벌 코랄리아 가안: 옥색 긴 머리, 붉은 산호 뿔, 옥색 옷자락, 진주 창. 기본은 왼쪽을 본다.
    pose: stand / tell(허리에 붙여 겨눔) / lunge(돌진) / recover(창끝이 바닥) / fan(창은 등 뒤, 빈손을 내밂)
          bow(깊이 숙여 인사) / dive(공중에서 내리꽂기) / landed(창을 바닥에 박음) / spin(머리 위로 가로들기)"""
    f = face
    P = lambda dx, dz: (x + dx * s * f, z + dz * s)
    M = (lambda h: flat('35505F')) if ghost else toon
    ol = 0 if ghost else 0.03
    lean = {'lunge': 0.3, 'recover': 0.2, 'bow': 0.75, 'landed': 0.2, 'dive': 0.15}.get(pose, 0.0)
    drop_h = {'bow': 0.85}.get(pose, 0.0)
    # 옷자락(원뿔), 몸통
    cyl((x + lean * 0.3 * s * f, 0.1, z + 0.95 * s), 0.8 * s, 1.9 * s, M(ROBE), outline=ol, r2=0.3 * s)
    bx, bz = P(lean * 0.6, 1.95 - drop_h * 0.5)
    sphere((bx, -0.05, bz), (0.36 * s, 0.3 * s, 0.4 * s), M(ROBE), outline=ol)
    hx, hz = P(lean, 2.6 - drop_h)
    # 머리카락(뒤), 얼굴
    sphere((hx - 0.12 * s * f, 0.35, hz - 0.05 * s), (0.56 * s, 0.4 * s, 0.56 * s), M(HAIR), outline=ol)
    seg((hx - 0.25 * s * f, hz - 0.2 * s), P(lean * 0.4 - 0.6, 1.0), 0.45 * s, M(HAIR), y=0.4, outline=ol)
    sphere((hx, 0, hz), (0.48 * s, 0.44 * s, 0.48 * s), M(SKIN), outline=ol)
    th = math.radians(tilt)
    rot = lambda dx, dz: (hx + (dx * math.cos(th) - dz * math.sin(th)) * s * f, hz + (dx * math.sin(th) + dz * math.cos(th)) * s)
    if not ghost:
        for dx in (-0.12, 0.2):
            ex_, ez_ = rot(dx, -0.02)
            ey = -0.44 * s * math.sqrt(max(0.05, 1 - (dx / 0.48) ** 2)) + 0.03
            sphere((ex_, ey, ez_), (0.1 * s, 0.05, 0.13 * s), flat(TEAL, 1.2), outline=0.02)
            sphere((ex_ - 0.03 * s * f, ey - 0.05, ez_ + 0.04 * s), (0.035 * s, 0.02, 0.035 * s), flat('FFFFFF'), outline=0)
    # 산호 뿔 두 갈래
    for k in (-1, 1):
        b0 = rot(0.14 * k, 0.36); b1 = rot(0.36 * k, 0.98)
        m = rot(0.25 * k, 0.66)
        seg(b0, b1, 0.1 * s, M(ANTLER), y=0.1, outline=ol * 0.8)
        seg(m, rot(0.52 * k, 0.86), 0.08 * s, M(ANTLER), y=0.1, outline=ol * 0.8)
        seg(b1, rot(0.24 * k, 1.2), 0.07 * s, M(ANTLER), y=0.1, outline=ol * 0.8)
    if red and not ghost:  # 2페이즈: 뿔에서 붉은 잉크가 옷자락으로 번진다
        for k, (a, b) in enumerate((((0.2, 1.7), (0.35, 1.2)), ((0.35, 1.2), (0.25, 0.7)), ((-0.15, 1.5), (-0.3, 0.9)))):
            seg(P(lean * 0.3 + a[0], a[1]), P(lean * 0.3 + b[0], b[1]), 0.06 * s, flat(ANTLER), y=-0.75)
    # 팔과 창
    sh = P(lean * 0.6 + 0.15, 2.05 - drop_h * 0.5)
    spear = {
        'stand': ((0.55, 1.5), (0.75, 0.1), (0.75, 3.6)),
        'tell': ((0.35, 1.45), (-0.9, 1.4), (2.3, 1.5)),
        'lunge': ((0.95, 1.6), (-0.4, 1.6), (3.2, 1.55)),
        'recover': ((0.75, 1.3), (-0.3, 1.95), (2.1, 0.05)),
        'fan': ((-0.35, 1.5), (-0.85, 0.2), (-0.1, 3.5)),
        'bow': ((-0.25, 1.35), (0.9, 1.25), (-1.9, 1.55)),
        'dive': ((0.5, 1.3), (-0.6, 2.5), (1.8, -0.25)),
        'landed': ((0.7, 1.4), (-0.3, 2.3), (1.7, -0.1)),
        'spin': ((0.1, 2.75), (-1.6, 2.95), (1.7, 2.95)),
    }[pose]
    hand = P(*spear[0]); butt = P(*spear[1]); tip = P(*spear[2])
    behind = pose in ('fan', 'bow', 'stand')
    yy = 0.5 if behind else -0.8
    if not ghost:
        seg(butt, tip, 0.07 * s, toon(SILVER), y=yy, outline=0.025)
        ang = math.atan2(tip[1] - butt[1], tip[0] - butt[0])
        tri((tip[0] + math.cos(ang) * 0.15, tip[1] + math.sin(ang) * 0.15), 0.4 * s, ang, toon(CORAL if red else SILVER), y=yy, outline=0.02)
        sphere((butt[0], yy - 0.05, butt[1]), (0.13 * s, 0.1, 0.13 * s), toon(PEARL), outline=0.02)
    seg(sh, hand, 0.2 * s, M(shade(ROBE, 0.85)), y=-0.6 if not behind else 0.2, outline=ol)  # 소매
    sphere((hand[0], -0.65 if not behind else 0.15, hand[1]), (0.12 * s, 0.1, 0.12 * s), M(SKIN), outline=ol)
    free = None
    if pose in ('fan', 'bow'):  # 빈손
        free = P(lean * 0.6 + 0.95, 2.0) if pose == 'fan' else P(lean * 0.6 + 1.1, 0.75)
        seg(sh, free, 0.2 * s, M(shade(ROBE, 0.85)), y=-0.6, outline=ol)
        sphere((free[0], -0.65, free[1]), (0.12 * s, 0.1, 0.12 * s), M(SKIN), outline=ol)
    return dict(tip=tip, hand=hand, head=(hx, hz), body=(bx, bz), free=free)


def pelagia(x, z, pose='arms', s=1.0, glow=1.0):
    """첫 봉인 펠라기아 가안: 커다란 해파리 갓 + 붉은 산호 가지, 갓 아래 고요한 얼굴, 가슴의 빛 구슬, 옥색 촉수.
    z는 가슴 높이. pose: arms(두 팔을 펼침) / orb(구슬을 품음) / sing(하늘을 보며 노래) / sleep(졸며 내려앉음)"""
    S = lambda dx, dz: (x + dx * s, z + dz * s)
    # 촉수(맨 뒤)
    for i, dx in enumerate((-0.5, -0.25, 0.0, 0.25, 0.5)):
        L = 1.5 if pose != 'sleep' else 0.9
        pts = [S(dx * (1 + 0.4 * t) + 0.12 * math.sin(t * 5 + i), -0.75 - L * t) for t in [k / 8 for k in range(9)]]
        poly(pts, 0.07 * s, flat(DROP, 1.1), y=0.6)
    # 갓
    sphere((x, 0.4, z + 1.3 * s), (1.35 * s, 0.85 * s, 1.0 * s), toon('CDEDEC'), outline=0.04)
    for k in range(11):  # 갓 가장자리 술
        a = math.pi * (1.05 + 0.09 * k)
        sphere((x + math.cos(a) * 1.3 * s * 0.98, -0.3, z + 1.3 * s + math.sin(a) * 0.95 * s * 0.55 - 0.05), (0.17 * s, 0.1, 0.12 * s), toon('B4E0DE'), outline=0.02)
    for k in range(5):  # 갓 위 줄무늬
        a = math.pi * (0.2 + 0.15 * k)
        seg(S(math.cos(a) * 0.4, 1.3 + math.sin(a) * 0.35), S(math.cos(a) * 1.15, 1.3 + math.sin(a) * 0.75), 0.04 * s, flat('A9D8D6'), y=-0.5)
    # 산호 가지(오른쪽 위)
    b0, b1 = S(0.55, 2.1), S(1.15, 2.75)
    seg(b0, b1, 0.08 * s, toon(CORAL), y=-0.3, outline=0.02)
    seg(S(0.85, 2.42), S(1.25, 2.35), 0.06 * s, toon(CORAL), y=-0.3, outline=0.02)
    seg(S(0.75, 2.3), S(0.7, 2.75), 0.06 * s, toon(CORAL), y=-0.3, outline=0.02)
    # 옷과 얼굴
    cyl((x, -0.2, z - 0.15 * s), 0.6 * s, 1.5 * s, toon('1F5058'), r2=0.3 * s)
    fz = 1.0 if pose != 'sing' else 1.08
    sphere((x, -0.55, z + fz * s), (0.36 * s, 0.3 * s, 0.42 * s), toon('E6EEEC'))
    for dx in (-0.13, 0.13):  # 감은 눈
        c = S(dx, fz + (0.0 if pose != 'sing' else 0.06))
        arc((c[0], c[1] + 0.06 * s), 0.08 * s, math.pi * 1.15, math.pi * 1.85, 0.04 * s, flat(INK), y=-0.88)
    # 팔
    sh = (S(-0.3, 0.55), S(0.3, 0.55))
    hands = {'arms': (S(-1.35, 0.75), S(1.35, 0.75)), 'orb': (S(-0.18, 0.28), S(0.18, 0.28)),
             'sing': (S(-0.95, 1.05), S(0.95, 1.05)), 'sleep': (S(-0.45, 0.0), S(0.45, 0.0))}[pose]
    for a, b in zip(sh, hands):
        seg(a, b, 0.2 * s, toon('1F5058'), y=-0.65, outline=0.03)
        sphere((b[0], -0.72, b[1]), (0.11 * s, 0.08, 0.11 * s), toon('E6EEEC'), outline=0.02)
    # 가슴의 빛 구슬
    o = S(0, 0.25)
    sphere((o[0], -0.85, o[1]), (0.22 * s, 0.1, 0.22 * s), flat('C8FFF6', 1.3 * glow), outline=0.025)
    ring(o, 0.34 * s, 0.03, flat(TEAL, glow), y=-0.9)
    return dict(orb=o, top=S(0, 2.3), face=S(0, fz), bell=S(0, 1.3))


# 패링 네 결과 (16:9, 크게)
def parry_base(stance_ang=0.0, pose='stand'):
    reset(scale=8)
    return pil(-2.4, ang=stance_ang, pose=pose)


def strings(x0, z0, h, mode):
    """칼 앞의 물의 줄 세 가닥. mode: taut(팽팽) / shake(떨림) / slack(처짐)"""
    for i in range(3):
        x = x0 + i * 0.22
        if mode == 'taut':
            seg((x, z0), (x, z0 + h), 0.05, flat(TEAL, 1.3))
        elif mode == 'shake':
            arc((x - 0.9, z0 + h / 2), math.hypot(0.9, h / 2), -math.atan2(h / 2, 0.9), math.atan2(h / 2, 0.9), 0.05, flat(TEAL, 1.5))
        else:
            pts = [(x + 0.25 * math.sin(t * math.pi) + 0.1 * t, z0 + h - h * 0.85 * t) for t in [k / 10 for k in range(11)]]
            poly(pts, 0.05, flat(GREY))


@scene
def bl_parry_1_stance():
    p, hand = parry_base()
    strings(0.35, FLOOR + 0.5, 1.9, 'taut')
    note((2.4, FLOOR + 1.45), ring_r=0.55)
    trail((3.4, FLOOR + 1.45), (2.95, FLOOR + 1.45), 4)
    render('bl_parry_1_stance')


@scene
def bl_parry_2_success():
    p, hand = parry_base()
    strings(0.35, FLOOR + 0.5, 1.9, 'shake')
    c = (0.55, FLOOR + 1.45)
    for r in (0.45, 0.75, 1.05):
        ring(c, r, 0.04, flat(GOLD, 1.3))
    note((2.1, FLOOR + 1.6), col='FFD36B')
    trail((1.1, FLOOR + 1.5), (1.75, FLOOR + 1.58), 4, col=GOLD)
    render('bl_parry_2_success')


@scene
def bl_parry_3_break():
    p, hand = parry_base()
    strings(0.35, FLOOR + 0.5, 1.9, 'slack')
    for (dx, dz, a) in ((1.6, 0.4, 0.4), (2.0, -0.2, -0.6), (2.3, 0.3, 2.4), (1.8, -0.5, 3.6), (2.5, -0.1, 1.2)):
        tri((dx, FLOOR + 1.45 + dz), 0.28, a, flat(GREY))
    sphere((2.05, -1.3, FLOOR + 1.45), (0.12, 0.05, 0.1), flat(GOLD), 0)
    render('bl_parry_3_break')


@scene
def bl_parry_4_hit():
    reset(scale=8)
    p = pilgrim(-2.2, face=1, pose='crouch')
    b = p['body']
    hand = (b[0] + 0.4, b[1] + 0.45)
    arm((b[0] + 0.1, b[1] + 0.2), hand)
    weapon('harpoon', hand, math.radians(-55))
    c = (b[0] + 0.85, b[1] + 0.3)
    for k in range(7):  # 맞은 자리에서 뾰족한 산호빛 가시만 (둥근 고리 없음)
        a = math.radians(-75 + k * 25)
        tri((c[0] + math.cos(a) * 0.55, c[1] + math.sin(a) * 0.55), 0.4, a, flat(CORAL, 1.3), y=-1.6)
    trail((1.6, FLOOR + 1.45), (0.6, FLOOR + 1.4), 5, col=CORAL)
    render('bl_parry_4_hit')


# 노틸라크
NX, PX = 4.0, -4.6


@scene
def bl_nau_thrust_1():
    reset(scale=15, h=WIDE)
    b = diver_boss(NX, pose='tell')
    pil(PX)
    star(b['tip'], 1.2, flat('FFFFFF', 1.5))
    for k in range(3):  # 철컥: 밸브가 잠기는 표시
        arc(b['hand'], 0.45 + k * 0.18, math.pi * 0.2, math.pi * 0.8, 0.05, flat(BRASS))
    render('bl_nau_thrust_1')


@scene
def bl_nau_thrust_2():
    reset(scale=15, h=WIDE)
    b = diver_boss(NX - 0.6, pose='thrust')
    t = b['tip']
    for dz, L in ((0.35, 2.6), (-0.35, 2.0), (0.0, 3.4)):
        seg((t[0] + 0.5, t[1] + dz), (t[0] + 0.5 + L, t[1] + dz), 0.07, flat('9FF3E6'))
    pil(-3.2, z=FLOOR + 2.0)
    dots((-4.4, FLOOR + 0.2), (-3.4, FLOOR + 1.9), 6, 0.06, flat('8FA3AD'), h=0.3)
    render('bl_nau_thrust_2')


@scene
def bl_nau_thrust_3():
    reset(scale=15, h=WIDE)
    b = diver_boss(NX - 0.6, pose='stuck')
    bubbles([(b['head'][0] + 0.1, b['head'][1] + 0.9), (b['head'][0] + 0.4, b['head'][1] + 1.3), (b['head'][0] - 0.1, b['head'][1] + 1.6)], 0.14, flat(TEAL, 1.3))
    p, hand = pil(-0.4, z=FLOOR + 1.5, ang=math.radians(8))  # 뛰어올라 투구를 친다
    hit((b['head'][0] - 0.5, b['head'][1] - 0.1), 0.9)
    render('bl_nau_thrust_3')


@scene
def bl_nau_slam_1():
    reset(scale=15, h=WIDE)
    b = diver_boss(NX, pose='raise')
    pil(PX)
    star(b['tip'], 1.0, flat('FFFFFF', 1.5))
    for k in range(3):
        arc((NX, FLOOR + 1.6), 1.45 + k * 0.22, math.pi * 0.35, math.pi * 0.65, 0.05, flat('8FA3AD'))
    render('bl_nau_slam_1')


def low_waves(x0, x1, step=0.55, h=0.45):
    x = x0
    while x <= x1:
        tri((x, FLOOR + h * 0.45), h, math.pi / 2, flat('E8FFF9'))
        x += step


@scene
def bl_nau_slam_2():
    reset(scale=15, h=WIDE)
    b = diver_boss(NX, pose='slam')
    t = b['tip']
    for k, (dx, hh) in enumerate(((-0.45, 0.9), (-0.15, 1.3), (0.15, 1.1), (0.45, 0.8))):  # 물 왕관
        tri((t[0] + dx, FLOOR + hh * 0.45), hh, math.pi / 2 + dx * 0.6, flat('E8FFF9'))
    low_waves(-6.5, t[0] - 0.9)
    pil(-4.0, z=FLOOR + 1.7)
    render('bl_nau_slam_2')


@scene
def bl_nau_slam_3():
    reset(scale=15, h=WIDE)
    b = diver_boss(NX, pose='slam')
    bubbles([(b['tip'][0] - 0.6, FLOOR + 0.6), (b['tip'][0] - 0.9, FLOOR + 1.2), (b['tip'][0] - 0.4, FLOOR + 1.7)], 0.13, flat(TEAL, 1.3))
    # 박힌 창 자루를 밟고 튀어 오르는 포고
    p, hand = pil(b['tip'][0] - 1.3, z=FLOOR + 2.3, ang=math.radians(-60))
    hit((b['tip'][0] + 0.15, FLOOR + 1.2), 0.6)
    for k in range(3):
        arc((b['tip'][0] - 1.0, FLOOR + 2.0), 0.5 + k * 0.2, math.pi * 0.6, math.pi * 0.9, 0.04, flat('8FA3AD'))
    render('bl_nau_slam_3')


def sluice_wall(open_=False, gate_x=(-1.0, 1.6)):
    """오른쪽 수문 장치(금빛 리벳 벽)와 바닥의 금빛 수문."""
    box((7.4, 0.3, FLOOR + 2.8), (1.2, 1.0, 6.4), toon('2A353D'), outline=0.04)
    for z in (0.8, 2.2, 3.6):
        sphere((6.95, -0.3, FLOOR + z), (0.14, 0.08, 0.14), toon(GOLD), outline=0.02)
    g0, g1 = gate_x
    if open_:
        box(((g0 + g1) / 2, -4.95, FLOOR - 0.25), (g1 - g0, 0.1, 0.5), flat('0B1419'), outline=0)
        for k, gx in enumerate((g0 - 0.25, g1 + 0.25)):  # 양옆으로 열린 금빛 문짝
            box((gx, -4.95, FLOOR - 0.05), (0.5, 0.1, 0.36), toon(GOLD), outline=0.025)
    else:
        box(((g0 + g1) / 2, -4.95, FLOOR - 0.12), (g1 - g0, 0.1, 0.3), toon(GOLD), outline=0.025)


def chain(p, q, n=7):
    for i in range(n + 1):
        t = i / n
        ring((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t), 0.16, 0.04, flat(GOLD), y=-1.1, sx=1.3 if i % 2 else 0.8)


@scene
def bl_nau_end_1():
    reset(scale=15, h=WIDE)
    sluice_wall()
    b = diver_boss(3.6, pose='stuck', cracked=True)
    chain((4.6, FLOOR + 1.6), (6.8, FLOOR + 1.6))
    hit((2.6, FLOOR + 2.4), 1.4)
    pil(-3.8)
    render('bl_nau_end_1')


@scene
def bl_nau_end_2():
    reset(scale=15, h=WIDE)
    sluice_wall()
    b = diver_boss(4.4, pose='stuck', cracked=True)
    chain((5.3, FLOOR + 1.6), (6.8, FLOOR + 1.6), 5)
    for dz in (0.6, 1.5, 2.4):  # 끌려가는 방향
        seg((1.2, FLOOR + dz), (2.4, FLOOR + dz), 0.06, flat('9FF3E6'))
    for k in range(3):  # 수문 장치가 감는다
        arc((6.9, FLOOR + 1.6), 0.4 + k * 0.18, math.pi * 0.6, math.pi * 1.4, 0.05, flat(GOLD))
    pil(-3.8)
    render('bl_nau_end_2')


@scene
def bl_nau_end_3():
    reset(scale=15, h=WIDE)
    sluice_wall(open_=True)
    b = diver_boss(5.4, pose='stuck', cracked=True)
    hit((6.6, FLOOR + 2.6), 1.8)
    for k in range(4):
        a = math.pi * (0.6 + 0.25 * k)
        tri((6.4 + math.cos(a) * 1.4, FLOOR + 2.6 + math.sin(a) * 1.4), 0.4, a, flat('E8FFF9'))
    pil(-3.8)
    render('bl_nau_end_3')


@scene
def bl_nau_end_4():
    reset(scale=15, h=WIDE)
    sluice_wall(open_=True)
    diver_boss(5.4, pose='stuck', ghost=True)
    # 빠져나오는 작은 앵무조개
    cx, cz = 0.4, FLOOR + 1.6
    sphere((cx + 0.25, -0.2, cz), (0.7, 0.4, 0.7), toon('D9D2C3'))
    for r in (0.48, 0.26):
        arc((cx + 0.25, cz), r, 0, math.pi * 1.6, 0.05, flat('8A7F6E'), y=-0.7)
    for k in range(5):
        seg((cx - 0.3, cz - 0.15 + k * 0.1), (cx - 1.0, cz - 0.5 + k * 0.16), 0.08, toon('E0B49A'), y=-0.3, outline=0.015)
    sphere((cx - 0.15, -0.75, cz + 0.18), (0.08, 0.03, 0.09), flat(INK), 0)
    bubbles([(cx + 0.2, cz + 0.8), (cx - 0.1, cz + 1.2), (cx + 0.4, cz + 1.6)], 0.1, flat('E8FFF9'))
    for dz in (0.5, 1.0, 1.5):  # 맑은 물살
        arc((0.4, FLOOR - 1.2 + dz), 1.4 + dz * 0.3, math.pi * 0.25, math.pi * 0.75, 0.06, flat(TEAL, 1.2))
    pil(-3.8)
    render('bl_nau_end_4')


# 코랄리아
CX = 4.2


@scene
def bl_cor_thrust_1():
    reset(scale=15, h=WIDE)
    c = coralia(CX, pose='tell')
    star(c['tip'], 1.0, flat('FFFFFF', 1.5))
    pil(PX)
    render('bl_cor_thrust_1')


@scene
def bl_cor_thrust_2():
    reset(scale=15, h=WIDE)
    c = coralia(1.4, pose='lunge')
    for dz, L in ((1.0, 2.6), (1.5, 3.6), (2.0, 2.2)):
        seg((2.5, FLOOR + dz), (2.5 + L, FLOOR + dz), 0.07, flat(CORAL))
    pil(PX)
    render('bl_cor_thrust_2')


@scene
def bl_cor_thrust_3():
    reset(scale=15, h=WIDE)
    c = coralia(-1.4, pose='recover')
    for gx in (-3.4, -1.0):  # 대시로 뚫고 지나간 자취
        ghost(gx)
    for dz in (0.7, 1.4, 2.1):
        seg((-4.4, FLOOR + dz), (0.6, FLOOR + dz), 0.04, flat(TEAL))
    p, hand = pil(1.9, face=-1, ang=math.pi)
    hit((-0.8, FLOOR + 1.5), 0.9)
    render('bl_cor_thrust_3')


@scene
def bl_cor_fan_1():
    reset(scale=15, h=WIDE)
    c = coralia(CX, pose='fan')
    fr = c['free']
    for k in range(6):  # 진주가 손으로 모인다
        a = k * math.pi / 3
        bubbles([(fr[0] - 0.3 + math.cos(a) * 0.75, fr[1] + math.sin(a) * 0.75)], 0.09, flat(PEARL))
    star((fr[0] - 0.2, fr[1]), 0.9, flat('FFFFFF', 1.5))
    pil(PX)
    render('bl_cor_fan_1')


@scene
def bl_cor_fan_2():
    reset(scale=15, h=WIDE)
    c = coralia(CX + 0.6, pose='fan')
    fr = c['free']
    for k, a in enumerate((-0.5, -0.25, 0.25, 0.5)):
        L = 3.2
        bullet((fr[0] - math.cos(a) * L, fr[1] + math.sin(a) * L), r=0.2)
    note((fr[0] - 2.4, fr[1] - 0.05), ring_r=0.5)
    trail((fr[0] - 0.6, fr[1]), (fr[0] - 1.7, fr[1] - 0.04), 4)
    pil(PX)
    render('bl_cor_fan_2')


@scene
def bl_cor_fan_3():
    reset(scale=15, h=WIDE)
    c = coralia(CX + 0.6, pose='stand', tilt=-24)
    p, hand = pil(PX + 1.4)
    for r in (0.4, 0.7):
        ring((hand[0] + 2.4, hand[1]), r, 0.04, flat(GOLD, 1.3))
    note((1.6, FLOOR + 2.0), col='FFD36B')
    trail((-1.2, FLOOR + 1.6), (0.9, FLOOR + 1.92), 6, col=GOLD)
    render('bl_cor_fan_3')


@scene
def bl_cor_waltz_1():
    reset(scale=15, h=WIDE)
    c = coralia(CX, pose='bow', red=True)
    pil(PX)
    for k in range(3):
        arc((CX - 0.2, FLOOR + 2.0), 1.2 + k * 0.22, math.pi * 0.3, math.pi * 0.7, 0.05, flat(CORAL))
    render('bl_cor_waltz_1')


@scene
def bl_cor_waltz_2():
    reset(scale=15, h=WIDE)
    coralia(-3.4, pose='lunge', ghost=True)
    coralia(4.6, pose='lunge', face=1, ghost=True)
    c = coralia(2.2, z=FLOOR + 0.6, pose='dive', red=True)
    pts = [(-2.6 + 6.4 * t, FLOOR + 3.3 + 0.9 * math.sin(t * math.pi)) for t in [k / 12 for k in range(13)]]
    for a, b in zip(pts[::2], pts[1::2]):
        seg(a, b, 0.06, flat(CORAL))
    pil(-1.0)
    render('bl_cor_waltz_2')


@scene
def bl_cor_waltz_3():
    reset(scale=15, h=WIDE)
    c = coralia(1.2, pose='landed', red=True)
    t = c['tip']
    for dx, hh in ((-0.45, 0.8), (-0.15, 1.2), (0.15, 1.0), (0.45, 0.7)):
        tri((t[0] + dx, FLOOR + hh * 0.45), hh, math.pi / 2 + dx * 0.6, flat('E8FFF9'))
    p, hand = pil(-2.9)
    hit((0.6, FLOOR + 1.9), 0.9)
    render('bl_cor_waltz_3')


# 펠라기아
QX = 3.8


@scene
def bl_pel_ring_1():
    reset(scale=16, h=WIDE)
    q = pelagia(QX, FLOOR + 1.8, pose='arms')
    star(q['orb'], 1.0, flat('FFFFFF', 1.5))
    pil(PX)
    render('bl_pel_ring_1')


@scene
def bl_pel_ring_2():
    reset(scale=16, h=WIDE)
    q = pelagia(QX, FLOOR + 1.8, pose='arms')
    o = q['orb']
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        drop((o[0] + math.cos(a) * 3.3, o[1] + math.sin(a) * 2.2))
    pil(-0.9)
    render('bl_pel_ring_2')


@scene
def bl_pel_ring_3():
    reset(scale=16, h=WIDE)
    q = pelagia(QX - 0.6, FLOOR + 1.25, pose='sleep', glow=0.6)
    zzz((q['top'][0] + 1.2, q['top'][1] - 0.4))
    p, hand = pil(0.0)
    hit((QX - 1.5, FLOOR + 1.6), 0.9)
    render('bl_pel_ring_3')


def counter(n_lit, x0=-1.2, z=FLOOR + 4.3):
    """박자 세기: 금빛 점 넷. 켜진 점 = 지난 박자."""
    for i in range(4):
        c = (x0 + i * 0.55, z)
        if i < n_lit:
            sphere((c[0], -1.3, c[1]), (0.14, 0.05, 0.14), flat(GOLD, 1.3), outline=0.02)
        else:
            ring(c, 0.14, 0.035, flat(GOLD))


@scene
def bl_pel_note_1():
    reset(scale=16, h=WIDE)
    q = pelagia(QX, FLOOR + 1.8, pose='orb')
    star(q['orb'], 0.9, flat('FFFFFF', 1.5))
    pil(PX)
    render('bl_pel_note_1')


@scene
def bl_pel_note_2():
    reset(scale=16, h=WIDE)
    q = pelagia(QX, FLOOR + 1.8, pose='orb')
    c = (-0.4, FLOOR + 1.5)
    note(c)
    ring(c, 0.9, 0.05, flat(NOTE_RING, 1.2))
    dots(q['orb'], (c[0] + 1.0, c[1]), 8, 0.05, flat('C9DDE2'))
    counter(3, x0=-1.2)
    pil(PX)
    render('bl_pel_note_2')


@scene
def bl_pel_note_3():
    reset(scale=16, h=WIDE)
    q = pelagia(QX - 0.4, FLOOR + 1.25, pose='sleep', glow=0.6)
    zzz((q['top'][0] + 1.2, q['top'][1] - 0.4))
    p, hand = pil(PX + 0.4)
    c = (hand[0] + 2.4, hand[1])
    for r in (0.45, 0.75):
        ring(c, r, 0.04, flat(GOLD, 1.3))
    note((c[0] + 1.6, c[1] + 0.2), col='FFD36B')
    counter(4, x0=-1.2)
    render('bl_pel_note_3')


@scene
def bl_pel_big_1():
    reset(scale=16, h=WIDE)
    q = pelagia(QX, FLOOR + 1.8, pose='sing', glow=1.4)
    star(q['top'], 1.1, flat('FFFFFF', 1.5))
    for k in range(3):
        arc(q['bell'], 1.7 + k * 0.25, math.pi * 0.15, math.pi * 0.85, 0.05, flat(TEAL, 1.2))
    pil(PX)
    render('bl_pel_big_1')


@scene
def bl_pel_big_2():
    reset(scale=16, h=WIDE)
    q = pelagia(QX, FLOOR + 1.8, pose='sing', glow=1.4)
    o = q['orb']
    for j, (R, gap, off) in enumerate(((2.0, 1, 0.0), (3.2, 2, 0.6), (4.4, 5, 1.3))):
        n = 12
        for k in range(n):
            if k in (gap, gap + 1): continue
            a = off + k * 2 * math.pi / n
            drop((o[0] + math.cos(a) * R, o[1] + math.sin(a) * R * 0.62), r=0.2)
        a = off + (gap + 0.5) * 2 * math.pi / n  # 도는 방향
        tri((o[0] + math.cos(a + 0.5) * R, o[1] + math.sin(a + 0.5) * R * 0.62), 0.3, a + 0.5 + (math.pi / 2 if j % 2 == 0 else -math.pi / 2), flat(TEAL, 1.3))
    pil(-2.6)
    render('bl_pel_big_2')


@scene
def bl_pel_big_3():
    reset(scale=16, h=WIDE)
    q = pelagia(QX - 0.6, FLOOR + 1.25, pose='sleep', glow=0.6)
    zzz((q['top'][0] + 1.2, q['top'][1] - 0.4))
    p, hand = pil(QX - 2.6, z=FLOOR + 1.9, ang=math.radians(-35))
    hit((QX - 1.2, FLOOR + 2.4), 0.9)
    render('bl_pel_big_3')



# ── 밸런스 기준표 장 (세로로 긴 그림) ─────────────────────
def gauge_bar(x0, x1, z, h, frac, col, ticks=()):
    """막대 게이지: 어두운 바탕 + 채운 만큼 색 + 잉크 테두리 + 눈금."""
    box(((x0 + x1) / 2, -1.0, z), (x1 - x0, 0.1, h), flat('0E171D'), outline=0)
    fx = x0 + (x1 - x0) * frac
    box(((x0 + fx) / 2, -1.1, z), (fx - x0, 0.1, h * 0.8), flat(col, 1.2), outline=0)
    for a, b in (((x0, z - h / 2), (x1, z - h / 2)), ((x0, z + h / 2), (x1, z + h / 2)), ((x0, z - h / 2), (x0, z + h / 2)), ((x1, z - h / 2), (x1, z + h / 2))):
        seg(a, b, 0.05, flat(INK), y=-1.2)
    for t, c, k in ticks:
        tx = x0 + (x1 - x0) * t
        seg((tx, z - h / 2 - 0.12 * k), (tx, z + h / 2 + 0.12 * k), 0.05 * k, flat(c), y=-1.25)


@scene
def bl_bal_pilgrim():
    """주인공 밸런스: 체력 5칸 중 1칸이 비었고, 여력 막대 1/3(33)을 써서 그 칸을 채운다."""
    reset(scale=5.0, w=600, h=1130)
    top = FLOOR + 6.8
    for i in range(5):
        c = (-1.8 + i * 0.9, top)
        if i < 4: sphere((c[0], -1.0, c[1]), (0.32, 0.12, 0.36), toon(WHITE), outline=0.03)
        else: ring(c, 0.3, 0.05, flat(WHITE), y=-1.0, sz=1.12)
    gz = FLOOR + 5.5
    gauge_bar(-2.1, 2.1, gz, 0.42, 0.74, TEAL, ticks=((1 / 3, INK, 1), (2 / 3, INK, 1)))
    trail((-2.1 + 4.2 * 0.6, gz + 0.35), (1.8, top - 0.45), n=6, r=0.08, col=TEAL)
    tri((1.8, top - 0.42), 0.3, math.pi / 2, flat(TEAL, 1.3), y=-1.3)
    p = pilgrim(0.3, s=1.4, glow=True)
    c = (p['body'][0], p['body'][1] + 0.6)
    for r in (1.75, 2.3):
        ring(c, r, 0.045, flat(TEAL, 1.2))
    bubbles([(c[0] + math.cos(a) * 2.0, c[1] + math.sin(a) * 1.7) for a in [i * math.pi / 3 + 0.4 for i in range(6)]], 0.11, flat('E8FFF9'))
    render('bl_bal_pilgrim')


@scene
def bl_bal_boss():
    """보스 밸런스: 체력 막대(가운데 금 눈금 = 2페이즈 시작), 처치 시간 시계, 빈틈에 때리는 제0호."""
    reset(scale=6.4, w=600, h=1090)
    bz = FLOOR + 7.9
    gauge_bar(-2.8, 2.8, bz, 0.4, 0.62, CORAL, ticks=((0.5, GOLD, 2),))
    tc = (0.0, FLOOR + 6.0)
    ring(tc, 0.78, 0.06, flat(WHITE), y=-1.0)
    n = 24
    for k in range(n):
        if k > n * 0.62: break
        a = math.pi / 2 - k * 2 * math.pi / n
        seg((tc[0] + math.cos(a) * 0.15, tc[1] + math.sin(a) * 0.15), (tc[0] + math.cos(a) * 0.62, tc[1] + math.sin(a) * 0.62), 0.07, flat(GOLD, 1.1), y=-0.9)
    seg(tc, (tc[0], tc[1] + 0.68), 0.08, flat(INK), y=-1.2)
    seg((tc[0] - 0.2, tc[1] + 0.98), (tc[0] + 0.2, tc[1] + 0.98), 0.12, flat(WHITE), y=-1.0)
    diver_boss(1.15, s=0.72, pose='stuck')
    p, hand = pil(-1.9, ang=0.0)
    hit((0.55, FLOOR + 1.4), 0.75)
    bubbles([(0.2, FLOOR + 0.4), (0.5, FLOOR + 0.7), (0.0, FLOOR + 0.9)], 0.1, flat(TEAL, 1.2))
    render('bl_bal_boss')


def run(names):
    os.makedirs(OUT, exist_ok=True)
    for n, fn in SCENES.items():
        if names and n not in names: continue
        fn()


run(ONLY)
