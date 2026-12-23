"""7-14 지형 렌더 시험 도구 (1-B 메인 기획이 가능 여부를 확인하려고 만든 시작점).
배치 좌표.json의 방 하나를 읽어 바닥·발판·가시를 투명 PNG로 렌더한다. 완성 에셋이 아니다.
실행: Blender -b --python "블렌더 지형 렌더 시험.py" -- "<배치 좌표.json>" <방 id> <나올 PNG> [배율]
"""
import json
import bpy,random,math,sys
A=sys.argv[sys.argv.index('--')+1:]
ROOM=next(r for r in json.load(open(A[0],encoding='utf-8'))['rooms'] if r['id']==A[1])
SC=float(A[3]) if len(A)>3 else 1.0
RW,RH=ROOM['width'],ROOM['height']
random.seed(int(A[1][1:3]+A[1][-2:]))
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene
def lin(h):
    c=[int(h[i:i+2],16)/255 for i in(0,2,4)]
    return [x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c]+[1]
def cel(n,cols,pos=(0,.32,.72)):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; t.nodes.clear()
    d=t.nodes.new('ShaderNodeBsdfDiffuse'); s=t.nodes.new('ShaderNodeShaderToRGB'); r=t.nodes.new('ShaderNodeValToRGB'); e=t.nodes.new('ShaderNodeEmission'); o=t.nodes.new('ShaderNodeOutputMaterial')
    d.inputs[0].default_value=(1,1,1,1); r.color_ramp.interpolation='CONSTANT'
    while len(r.color_ramp.elements)<len(cols): r.color_ramp.elements.new(.5)
    for el,p,c in zip(r.color_ramp.elements,pos,cols): el.position=p; el.color=lin(c)
    t.links.new(d.outputs[0],s.inputs[0]);t.links.new(s.outputs[0],r.inputs[0]);t.links.new(r.outputs[0],e.inputs[0]);t.links.new(e.outputs[0],o.inputs[0]); return m
def flat(n,h):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); e=t.nodes.new('ShaderNodeEmission'); o=t.nodes.new('ShaderNodeOutputMaterial'); e.inputs[0].default_value=lin(h); t.links.new(e.outputs[0],o.inputs[0]); return m
STONE=[cel('st%d'%i,c) for i,c in enumerate([['23404C','4A6975','86A2AB'],['1F3945','436270','7C99A3'],['274551','527380','90ABB3']])]
TOP=cel('top',['3C5C68','7F9CA6','B4C7CB']); BR=cel('brass',['4B2F1C','8F6234','D0A05A']); GL=cel('glass',['1C7F8C','54D6CF','D9FBF6'],(0,.3,.66)); IRON=cel('iron',['16262E','35505C','6D8A94']); MOSS=cel('moss',['17453F','2C7A68','5FB893']); CY=flat('crack','7DF3E6'); CO=cel('coral',['7C2430','D2503F','F58A6A'])
def P(x,y): return (x/100,-y/100)
def box(x0,x1,y0,y1,mat,dep=1.2,yy=0,bev=.05,jit=.03):
    X0,Z0=P(x0,y0);X1,Z1=P(x1,y1)
    bpy.ops.mesh.primitive_cube_add(size=1,location=((X0+X1)/2,yy,(Z0+Z1)/2)); o=bpy.context.object; o.scale=(X1-X0,dep,Z0-Z1); bpy.ops.object.transform_apply(location=False,scale=True)
    for v in o.data.vertices:
        v.co.x+=random.uniform(-jit,jit); v.co.z+=random.uniform(-jit,jit)*.8; v.co.y+=random.uniform(-jit,jit)
    b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=2; o.data.materials.append(mat); return o
def crack(x,y,n,l,ang):
    cu=bpy.data.curves.new('c','CURVE'); cu.dimensions='3D'; cu.bevel_depth=.013; s=cu.splines.new('POLY'); s.points.add(n)
    px,py=x,y
    for i in range(n+1):
        X,Z=P(px,py); s.points[i].co=(X,-.72,Z,1); s.points[i].radius=1.3-i/n
        a=ang+random.uniform(-.8,.8); px+=math.cos(a)*l; py+=math.sin(a)*l
    o=bpy.data.objects.new('c',cu); S.collection.objects.link(o); cu.materials.append(CY)
def column(x0,x1,top,bot=RH):
    # 윗돌
    x=x0
    while x<x1-1:
        w=min(random.randint(74,120),x1-x); 
        if x1-(x+w)<46: w=x1-x
        box(x+1,x+w-1,top,top+24,TOP,1.5,-.05,.05,.012); x+=w
    # 놋쇠 띠
    box(x0+4,x1-4,top+26,top+40,BR,1.36,0,.02,0)
    for i in range(int((x1-x0)/46)):
        X,Z=P(x0+24+i*46,top+33); bpy.ops.mesh.primitive_uv_sphere_add(radius=.034,location=(X,-.7,Z),segments=12,ring_count=8); bpy.context.object.data.materials.append(BR)
    y=top+42;r=0
    while y<bot:
        h=random.randint(48,64); x=x0-(r%2)*38
        while x<x1:
            w=random.randint(78,132); a,b=max(x,x0),min(x+w,x1)
            if b-a>14: box(a+1.5,b-1.5,y+1.5,y+h-1.5,random.choice(STONE),1.2+random.uniform(-.1,.08),0,.06,.03)
            x+=w
        y+=h;r+=1
    for _ in range(max(1,int((x1-x0)/160))): crack(random.uniform(x0+30,x1-40),random.uniform(top+60,top+130),6,17,random.uniform(.6,2.2))
    # 이끼
    for _ in range(int((x1-x0)/60)):
        mx=random.choice([random.uniform(x0+6,x0+60),random.uniform(x1-60,x1-6),random.uniform(x0,x1)])
        for k in range(4):
            X,Z=P(mx+random.uniform(-16,16),top+random.uniform(1,12)); bpy.ops.mesh.primitive_uv_sphere_add(radius=random.uniform(.04,.085),location=(X,-.78,Z),segments=14,ring_count=8); o=bpy.context.object; o.scale=(1.5,.6,.7); o.data.materials.append(MOSS); bpy.ops.object.shade_smooth()
def ledge(x0,x1,y):
    n=max(2,round((x1-x0)/70)); w=(x1-x0)/n
    for i in range(n): box(x0+i*w+1,x0+(i+1)*w-1,y,y+20,TOP,1.1,0,.04,.012)
    for i in range(n):
        d=random.randint(16,30)*(1 if 0<i<n-1 else .7); box(x0+i*w+5,x0+(i+1)*w-5,y+20,y+22+d,random.choice(STONE),.9,.05,.07,.04)
    for cx in(x0+20,x1-20):
        box(cx-9,cx+9,y-6,y+26,BR,1.2,0,.02,0)
        yy=y-14;k=0
        while yy>0:
            X,Z=P(cx,yy); bpy.ops.mesh.primitive_torus_add(major_radius=.075,minor_radius=.023,location=(X,.1,Z),rotation=(math.pi/2,0,0) if k%2==0 else (math.pi/2,0,math.pi/2),major_segments=20,minor_segments=8)
            o=bpy.context.object; o.scale=(.75,1.3,1) if k%2==0 else (.75,1.3,1); o.data.materials.append(IRON); bpy.ops.object.shade_smooth(); yy-=16;k+=1
    crack((x0+x1)/2+random.uniform(-40,40),y+4,4,13,1.4)
def spikes(x0,x1,y):
    box(x0,x1,y-8,RH,STONE[1],1.2,0,.04,.02)
    x=x0+10
    while x<x1-8:
        h=random.randint(48,92); X,Z=P(x,y-6); r=random.uniform(.075,.12)
        bpy.ops.mesh.primitive_cone_add(vertices=6,radius1=r,radius2=.004,depth=h/100,location=(X,random.uniform(-.4,.1),Z+h/200),rotation=(0,random.uniform(-.26,.26),random.uniform(0,1))); bpy.context.object.data.materials.append(GL)
        if random.random()<.3:
            bpy.ops.mesh.primitive_cone_add(vertices=6,radius1=.05,radius2=.004,depth=.34,location=(X+.07,-.5,Z+.15),rotation=(0,random.uniform(-.5,.5),0)); bpy.context.object.data.materials.append(CO)
        x+=random.randint(13,20)
spk=ROOM['spikes']
for g in ROOM['ground']:
    if not any(p[0]>=g[0] and p[1]<=g[1] and p[2]==g[2] and g[1]-g[0]-(p[1]-p[0])<=12 for p in spk): column(*g)
for p in ROOM['platforms']:
    if p[3]<=40: ledge(*p[:3])
    else: column(p[0],p[1],p[2],p[2]+p[3])
for p in spk: spikes(*p)
sun=bpy.data.lights.new('s','SUN'); sun.energy=3.1; so=bpy.data.objects.new('s',sun); S.collection.objects.link(so); so.rotation_euler=(math.radians(48),math.radians(-24),0)
cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=max(RW,RH)/100; co=bpy.data.objects.new('c',cam); S.collection.objects.link(co); co.location=(RW/200,-20,-RH/200); co.rotation_euler=(math.pi/2,0,0); S.camera=co
R=S.render; R.engine='BLENDER_EEVEE'; R.resolution_x=int(RW*SC);R.resolution_y=int(RH*SC);R.resolution_percentage=100;R.film_transparent=True;R.image_settings.file_format='PNG';R.image_settings.color_mode='RGBA'; S.view_settings.view_transform='Standard'
R.use_freestyle=True; f=S.view_layers[0].freestyle_settings
for l in list(f.linesets): f.linesets.remove(l)
l=f.linesets.new('i'); 
if l.linestyle is None: l.linestyle=bpy.data.linestyles.new('i')
l.select_crease=False;l.select_border=True;l.select_silhouette=True;l.linestyle.color=lin('040A10')[:3];l.linestyle.thickness=2.0*SC
R.filepath=A[2]; bpy.ops.render.render(write_still=True)
