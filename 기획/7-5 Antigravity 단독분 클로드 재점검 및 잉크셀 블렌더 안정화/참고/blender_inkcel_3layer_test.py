# 7-5 참고용 Blender 헤드리스 3층 시험 스크립트 (1-B가 2026-12-16 시안 03을 만들 때 쓴 원본).
# 실행: Blender -b --factory-startup --python blender_inkcel_3layer_test.py -- <출력 폴더>
# 규격 확인용입니다. 실제 그림은 아트 지시서 절차대로 새로 만듭니다.
import bpy, math, random, sys, os
out = sys.argv[sys.argv.index("--")+1]
random.seed(11)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'BLENDER_EEVEE'
sc.render.resolution_x, sc.render.resolution_y = 1600, 720
sc.render.film_transparent = True
sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'
def lin(h):
    h=h.lstrip('#'); c=[int(h[i:i+2],16)/255.0 for i in (0,2,4)]
    return tuple(x/12.92 if x<=0.04045 else ((x+0.055)/1.055)**2.4 for x in c)
sc.render.use_freestyle = True; sc.render.line_thickness_mode = 'ABSOLUTE'
vl = sc.view_layers[0]; fs = vl.freestyle_settings
ls = fs.linesets[0] if fs.linesets else fs.linesets.new("ink")
if ls.linestyle is None: ls.linestyle = bpy.data.linestyles.new("ink")
ls.linestyle.color = lin('040A10'); ls.linestyle.thickness = 3.0
ls.select_silhouette = ls.select_border = True; ls.select_crease = False
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[1].default_value = 0.0
def toon(name, dark, mid, light, cut=(0.22,0.6)):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt=m.node_tree; nt.nodes.clear()
    o=nt.nodes.new("ShaderNodeOutputMaterial"); d=nt.nodes.new("ShaderNodeBsdfDiffuse"); s=nt.nodes.new("ShaderNodeShaderToRGB")
    bw=nt.nodes.new("ShaderNodeRGBToBW"); cr=nt.nodes.new("ShaderNodeValToRGB"); cr.color_ramp.interpolation='CONSTANT'
    e=cr.color_ramp.elements; e[0].color=(*lin(dark),1); e[1].position=cut[0]; e[1].color=(*lin(mid),1); n=e.new(cut[1]); n.color=(*lin(light),1)
    em=nt.nodes.new("ShaderNodeEmission"); L=nt.links
    L.new(d.outputs[0],s.inputs[0]); L.new(s.outputs[0],bw.inputs[0]); L.new(bw.outputs[0],cr.inputs[0]); L.new(cr.outputs[0],em.inputs[0]); L.new(em.outputs[0],o.inputs[0])
    return m
M = {  # 거리별로 명도·채도를 계단식으로 낮춤 (공기원근 = 셀 단계로만, 그라데이션 0)
 'far_bone': toon('fb','0E2230','1F4658','3C7486'), 'far_rock': toon('fr','0B1C28','16364A','24526A'),
 'mid_stone': toon('ms','0C1E28','245262','4E96A0'), 'mid_glow': toon('mg','0F5652','3FD8C8','D2FFF6',(0.1,0.45)),
 'mid_coral': toon('mc','30101A','8A3036','E07062'),
 'near_rock': toon('nr','03080C','0A161E','15303C',(0.35,0.8)), 'near_kelp': toon('nk','040C0C','0C2420','1A4A3E',(0.35,0.8)),
}
def col(n): c=bpy.data.collections.new(n); sc.collection.children.link(c); return c
def put(o,c,m):
    for cc in o.users_collection: cc.objects.unlink(o)
    c.objects.link(o); o.data.materials.append(M[m]); return o
def smooth(o, lvl=2):
    md=o.modifiers.new("s",'SUBSURF'); md.levels=md.render_levels=lvl
    for p in o.data.polygons: p.use_smooth=True
def rock(c,m,x,y,z,s,sq=0.7):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=s,location=(x,y,z)); o=bpy.context.object
    for v in o.data.vertices: v.co*=random.uniform(0.82,1.12)
    o.scale=(random.uniform(1.2,2.0),1,sq); o.rotation_euler=(0,random.uniform(-.3,.3),0); put(o,c,m); smooth(o,1); return o
def arch(c,x,y,r,t,m,base=-2.2):
    bpy.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=t,major_segments=40,minor_segments=10,location=(x,y,base+3.0))
    o=bpy.context.object; o.rotation_euler=(math.pi/2,0,0); o.scale=(1,1,1.6); put(o,c,m)
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,base+3.0-r*0.55)); cut=bpy.context.object; cut.scale=(r*2.6,4,r*1.1)
    b=o.modifiers.new("cut",'BOOLEAN'); b.object=cut; b.operation='DIFFERENCE'; cut.hide_render=True; cut.hide_viewport=True
    for sx in (-1,1):
        bpy.ops.mesh.primitive_cylinder_add(vertices=10,radius=t*1.15,depth=3.2,location=(x+sx*r,y,base+1.5)); put(bpy.context.object,c,m)
        bpy.ops.mesh.primitive_cube_add(size=1,location=(x+sx*r,y,base+0.1)); cap=bpy.context.object; cap.scale=(t*3.2,t*3.2,0.35); put(cap,c,m)
def rib(c,x,y,r,m):
    bpy.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=0.22,major_segments=48,minor_segments=8,location=(x,y,-4.5))
    o=bpy.context.object; o.rotation_euler=(math.pi/2,0,math.radians(8)); o.scale=(0.75,1,1); put(o,c,m)
def kelp(c,x,y,h,m,lean):
    pts=[(x+math.sin(i*0.9)*0.35+lean*i*0.08, y, -4.0+i*h/8) for i in range(9)]
    cu=bpy.data.curves.new("k",'CURVE'); cu.dimensions='3D'; cu.bevel_depth=0.16; cu.bevel_resolution=2
    sp=cu.splines.new('POLY'); sp.points.add(len(pts)-1)
    for i,p in enumerate(pts): sp.points[i].co=(*p,1)
    o=bpy.data.objects.new("kelp",cu); c.objects.link(o); cu.materials.append(M[m])
far, mid, near = col("far"), col("mid"), col("near")
# 원경 (y=40): 고래 갈비뼈 군 + 먼 언덕
for i,x in enumerate([-14,-10,-6,-2]): rib(far,x,40,7.5-i*0.5,'far_bone')
for i in range(10): rock(far,'far_rock',random.uniform(-22,22),40,-6.2,random.uniform(2.0,3.4),0.6)
# 중경 (y=16): 유리 회랑 아치 + 발광 수정 + 산호
for x in (-9,-3,3,9): arch(mid,x,16,2.3,0.3,'mid_stone')
for x in (-6,0,6):
    bpy.ops.mesh.primitive_cone_add(vertices=6,radius1=0.4,depth=1.8,location=(x,15,-1.5)); put(bpy.context.object,mid,'mid_glow')
for i in range(12): rock(mid,'mid_stone',random.uniform(-14,14),16,-2.8,random.uniform(0.8,1.4),0.55)
for x in (-11.5,7.5):
    for k in range(4):
        bpy.ops.mesh.primitive_cone_add(vertices=8,radius1=0.12,radius2=0.04,depth=random.uniform(1.0,1.8),location=(x+random.uniform(-.4,.4),15,-1.6))
        o=bpy.context.object; o.rotation_euler=(0,random.uniform(-.5,.5),0); put(o,mid,'mid_coral')
# 근경 (y=-6, 화면 앞): 가장자리 실루엣만 — 가운데(플레이 영역)는 비움
for x,s in ((-11.5,1.6),(-10,1.2),(10.5,1.7),(11.8,1.1)): rock(near,'near_rock',x,-6,-4.0,s,0.9)
for x,l in ((-11,1),(-9.6,0.6),(9.8,-0.8),(11.2,-1.2)): kelp(near,x,-6,random.uniform(6,8),'near_kelp',l)
bpy.ops.mesh.primitive_cube_add(size=1,location=(0,-6,5.0)); top=bpy.context.object; top.scale=(30,1,1.4); put(top,near,'near_rock')
cam=bpy.data.cameras.new("cam"); cam.type='ORTHO'; cam.ortho_scale=24; cam.clip_end=300
co=bpy.data.objects.new("cam",cam); sc.collection.objects.link(co); co.location=(0,-30,0); co.rotation_euler=(math.pi/2,0,0); sc.camera=co
sun=bpy.data.lights.new("sun",'SUN'); sun.energy=4.0; so=bpy.data.objects.new("sun",sun); sc.collection.objects.link(so); so.rotation_euler=(math.radians(-30),math.radians(25),0)
def only(n):
    for c in (near,mid,far): vl.layer_collection.children[c.name].exclude=(c.name!=n)
for n,th in (("far",2.0),("mid",3.0),("near",3.5)):  # 먼 층일수록 잉크선 얇게
    ls.linestyle.thickness=th; only(n); sc.render.filepath=os.path.join(out,f"v2_{n}.png"); bpy.ops.render.render(write_still=True)
print("DONE")
