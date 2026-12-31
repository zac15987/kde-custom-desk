"""The machine in the reactor splash screen, rendered with Blender. Called by render.sh:
    blender -b --factory-startup -P reactor.py -- <folder> <width> <samples> [key coil cells core]
One picture for every kind of light, always of the same machine: key (the dim room), coil (the twelve magnets), cells (the ring of
48 slots), core. theme/splash/reactor.frag adds them up, so what the splash screen switches on really lights the metal around it.
1 unit = 100 pixels of the 1920 x 1080 sheet at height 0. Nothing may reach over the gaps at the radii 1.64, 2.46, 3.32, 4.02 and 4.74: the splash screen lowers the rings one by one."""
import bpy, math, random, sys
from mathutils import Vector
A=sys.argv[sys.argv.index('--')+1:]; OUT,W,SPP=A[0],int(A[1]),int(A[2]); PASSES=A[3:] or ['key','coil','cells','core']; rg=random.Random(5); TAU=math.tau; FAR=26
bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine='CYCLES'
p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='OPTIX'; p.get_devices()
for d in p.devices: d.use=d.type=='OPTIX'
c=s.cycles; c.device='GPU'; c.samples=SPP; c.use_adaptive_sampling=True; c.adaptive_threshold=.012; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'; c.denoising_prefilter='ACCURATE'
c.max_bounces=7; c.glossy_bounces=5; c.diffuse_bounces=3; c.sample_clamp_indirect=6; c.caustics_reflective=False
s.render.resolution_x=W; s.render.resolution_y=W*9//16; s.world=bpy.data.worlds.new('w'); s.world.use_nodes=True; s.world.node_tree.nodes['Background'].inputs[1].default_value=0
s.view_settings.view_transform='Standard'; s.render.image_settings.file_format='PNG'

def mat(col,rough,metal=1.,brushed=0.,wear=.18):
    m=bpy.data.materials.new('m'); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Metallic'].default_value=metal
    g=t.nodes.new('ShaderNodeNewGeometry'); n=t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=6; n.inputs['Detail'].default_value=10; n.inputs['Roughness'].default_value=.7; t.links.new(g.outputs['Position'],n.inputs['Vector'])
    def ramp(a,z):
        r=t.nodes.new('ShaderNodeMapRange'); r.inputs[1].default_value=.32; r.inputs[2].default_value=.68; r.inputs[3].default_value=a; r.inputs[4].default_value=z; t.links.new(n.outputs[0],r.inputs[0]); return r.outputs[0]
    t.links.new(ramp(rough*(1-wear),rough*(1+wear)),b.inputs['Roughness'])
    x=t.nodes.new('ShaderNodeVectorMath'); x.operation='SCALE'; x.inputs[0].default_value=col; t.links.new(ramp(1-wear*.7,1+wear*.2),x.inputs['Scale']); t.links.new(x.outputs[0],b.inputs['Base Color'])
    v=t.nodes.new('ShaderNodeBevel'); v.samples=4; v.inputs[0].default_value=.012; t.links.new(v.outputs[0],b.inputs['Normal'])
    if brushed: a=t.nodes.new('ShaderNodeTangent'); a.direction_type='RADIAL'; a.axis='Z'; t.links.new(a.outputs[0],b.inputs['Tangent']); b.inputs['Anisotropic'].default_value=brushed
    return m
LAMPS={k:[] for k in('key','coil','cells','core')}
def lamp(kind,col,power):
    m=bpy.data.materials.new('l'); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); e=t.nodes.new('ShaderNodeEmission'); o=t.nodes.new('ShaderNodeOutputMaterial'); e.inputs[0].default_value=(*col,1); t.links.new(e.outputs[0],o.inputs[0]); LAMPS[kind].append((lambda v,e=e:setattr(e.inputs[1],'default_value',v),power)); return m
STEEL=mat((.62,.64,.67),.3,brushed=.75); DARK=mat((.17,.18,.2),.36,brushed=.5); BLACK=mat((.045,.048,.055),.45,wear=.2); COPPER=mat((.9,.42,.2),.27); BRASS=mat((.75,.55,.28),.3); PLATE=mat((.1,.105,.115),.4,wear=.16)
COIL=lamp('coil',(.32,.8,1),9); CELL=lamp('cells',(.22,.72,1),7); CORE=lamp('core',(.75,.93,1),14)
def mesh(v,f,m,bevel=.018):
    d=bpy.data.meshes.new('x'); d.from_pydata(v,[],f); d.update(); o=bpy.data.objects.new('x',d); s.collection.objects.link(o); d.materials.append(m)
    if bevel: b=o.modifiers.new('b','BEVEL'); b.width=bevel; b.segments=3; b.limit_method='ANGLE'; b.angle_limit=.6; b.harden_normals=False
    return o
def lathe(pts,m,n=256,bevel=.015):
    """turns a closed outline of (radius, height) about the axis"""
    k=len(pts); v=[(r*math.sin(i*TAU/n),r*math.cos(i*TAU/n),z) for i in range(n) for r,z in pts]; return mesh(v,[(i*k+j,i*k+(j+1)%k,(i+1)%n*k+(j+1)%k,(i+1)%n*k+j) for i in range(n) for j in range(k)],m,bevel)
def ring(a,b,lo,hi,m,**k): return lathe([(a,lo),(b,lo),(b,hi),(a,hi)],m,**k)
def seg(a,b,at,wide,lo,hi,m,bevel=.018,taper=0,straight=0):
    """a block that is part of a ring: radii a..b, angle at +- wide/2 (straight: the width in units is the same inside and outside)"""
    n=max(2,int(wide*b*7)); v=[]
    for i in range(n+1):
        u=i/n-.5
        for r,z,t in((a,lo,0),(b,lo,0),(b,hi,taper),(a,hi,taper)):
            w=(wide-(2*t/r)) if not straight else (straight-2*t)/r; r2=r+(t if r==a else -t); x=at+u*w; v.append((r2*math.sin(x),r2*math.cos(x),z))
    f=[(i*4+j,i*4+(j+1)%4,i*4+4+(j+1)%4,i*4+4+j) for i in range(n) for j in range(4)]+[(3,2,1,0),(n*4,n*4+1,n*4+2,n*4+3)]; return mesh(v,f,m,bevel)
def bolt(r,a,z,size,m=STEEL):
    x,y=r*math.sin(a),r*math.cos(a); t=rg.random(); n=6
    v=[(x+size*math.cos(i*TAU/n+t),y+size*math.sin(i*TAU/n+t),h) for h in(z-.05,z+size*.7) for i in range(n)]; mesh(v,[tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],m,.008)
    ring_=[(x+size*1.5*math.cos(i*TAU/24),y+size*1.5*math.sin(i*TAU/24),h) for h in(z-.05,z+.018) for i in range(24)]; mesh(ring_,[tuple(range(24,48))]+[(i,(i+1)%24,24+(i+1)%24,24+i) for i in range(24)],DARK,.006)
def tube(pts,r,m):
    d=bpy.data.curves.new('t','CURVE'); d.dimensions='3D'; d.bevel_depth=r; d.bevel_resolution=5; q=d.splines.new('NURBS'); q.points.add(len(pts)-1); q.use_endpoint_u=True; q.order_u=3
    for a,b in zip(q.points,pts): a.co=(*b,1)
    o=bpy.data.objects.new('t',d); s.collection.objects.link(o); d.materials.append(m)
pol=lambda r,a,z:(r*math.sin(a),r*math.cos(a),z)

# ---- the wall it is set into: plates in three circles, and the dark shaft behind the rings
for a,b,n,o in((5.0,6.45,24,0),(6.53,8.6,24,.5),(8.68,12.4,48,0)):
    for i in range(n):
        at=(i+o)*TAU/n; h=-.32+rg.choice((0,0,.05,.09)); seg(a,b,at,TAU/n-.075/b,h-.4,h,PLATE,.025,.02)
        if a<6: [bolt(r,at+q*(TAU/n/2-.045),h,.035) for r in(a+.17,b-.17) for q in(-1,1)]
        if a<6 and i%3==1: seg(a+.35,b-.35,at,.0,h-.1,h+.05,BLACK,.02,.015,straight=.62); [seg(a+.45+.13*k,a+.5+.13*k,at,0,h,h+.09,DARK,.01,0,straight=.5) for k in range(5)]
lathe([(4.8,-3),(5,-3),(5,-.2),(4.8,-.2)],DARK); lathe([(0,-3.2),(5,-3.2),(5,-3),(0,-3)],BLACK,64,0)
for i in range(8):   # pipes across the plates
    a=(i+.5)*TAU/8; [tube([pol(4.9,a+k*.028,-.2),pol(5.6,a+k*.024,-.12),pol(6.7,a+k*.02,-.1),pol(9,a+k*.016+(.1 if i%2 else -.1),-.1),pol(13,a+k*.012+(.16 if i%2 else -.16),-.1)],.052,(COPPER,DARK,STEEL)[k+1]) for k in(-1,0,1)]
# ---- 1: the outer ring, in four arcs with a lock between them
ring(4.1,4.66,-.7,-.2,BLACK)
for q in range(4):
    for i in range(5): at=q*TAU/4+(i-2)*.262; seg(4.12,4.64,at,.248,-.25,.06,DARK,.022,.02); seg(4.26,4.5,at,.17,0,.11,STEEL if i!=2 else BLACK,.018,.015); [bolt(4.2,at+k*.095,.06,.022) for k in(-1,1)]
    at=TAU/8+q*TAU/4; seg(4.1,4.67,at,0,-.3,.16,STEEL,.03,.03,straight=.72); seg(4.2,4.57,at,0,.1,.24,BLACK,.02,.02,straight=.42); bolt(4.385,at,.24,.06,BRASS)
# ---- 2: a machined ring with a scale
ring(3.4,3.96,-.7,-.16,BLACK); lathe([(3.4,-.3),(3.96,-.3),(3.96,-.02),(3.88,.05),(3.76,.05),(3.74,-.01),(3.62,-.01),(3.6,.05),(3.48,.05),(3.4,-.02)],STEEL)
for i in range(120): seg(3.635,3.725,i*TAU/120,0,-.02,.025 if i%5 else .05,BLACK if i%5 else BRASS,.004,0,straight=.028 if i%5 else .05)
for i in range(24): bolt(3.82,(i+.5)*TAU/24,.05,.026,DARK)
# ---- 3: the stator: 48 cooling fins with light in between
ring(2.54,3.26,-.8,-.32,BLACK); lathe([(3.14,-.4),(3.26,-.4),(3.26,.0),(3.22,.05),(3.14,.02)],DARK); lathe([(2.54,-.4),(2.64,-.4),(2.64,.02),(2.58,.05),(2.54,.0)],DARK)
for i in range(48): at=(i+.5)*TAU/48; seg(2.72,3.06,at,TAU/48*.46,-.33,-.22,CELL,.0); seg(2.62,3.16,i*TAU/48,0,-.4,.1,STEEL,.016,.018,straight=.13)
# ---- 4: twelve magnets: a dark yoke, copper windings, a slit of light
ring(1.7,2.4,-.8,-.34,BLACK)
for i in range(12):
    at=i*TAU/12; seg(1.72,2.38,at,TAU/12-.07,-.4,-.04,DARK,.03,.03); seg(1.82,2.28,at,TAU/12-.2,-.1,.1,BLACK,.025,.03)
    for k in range(7): seg(1.835+k*.063,1.885+k*.063,at,TAU/12-.165,-.05,.15,COPPER,.022)
    seg(1.9,2.2,at,.075,.1,.19,STEEL,.012); seg(1.93,2.17,at,.036,.17,.2,COIL,0)
    [seg(1.76,2.34,at+q*(TAU/24-.055),0,-.1,.06,COIL,0,straight=.022) for q in(-1,1)]; bolt(2.33,at,-.04,.022)
# ---- 5: the housing, three shutters and the core behind them
lathe([(1.34,-.6),(1.58,-.6),(1.58,.02),(1.5,.1),(1.42,.1),(1.34,.02)],STEEL); lathe([(1.24,-.7),(1.34,-.7),(1.34,-.1),(1.24,-.14)],BRASS)
for i in range(18): bolt(1.46,i*TAU/18,.1,.024,DARK)
for i in range(3):
    at=TAU/6+i*TAU/3; seg(.52,1.2,at,TAU/6-.02,-.42,-.3,DARK,.025,.02); [seg(.64+k*.16,.72+k*.16,at,TAU/6-.22,-.32,-.25,STEEL,.012) for k in range(3)]; bolt(1.1,at,-.3,.04,BRASS); [tube([pol(.5,at+q*.43,-.34),pol(1.24,at+q*.49,-.34)],.022,COPPER) for q in(-1,1)]
lathe([(.4,-.7),(.52,-.7),(.52,-.24),(.48,-.18),(.42,-.18),(.4,-.24)],STEEL); lathe([(0,-1.1),(1.3,-1.1),(1.3,-1),(0,-1)],BLACK,96,0)
bpy.ops.mesh.primitive_uv_sphere_add(radius=.33,location=(0,0,-.38),segments=64,ring_count=32); o=bpy.context.object; o.data.materials.append(CORE); bpy.ops.object.shade_smooth()

def light(kind,where,size,power,col,to=(0,0,0),spot=None):
    l=bpy.data.lights.new('l','AREA' if size and kind=='key' else 'POINT'); l.color=col
    if l.type=='AREA': l.size=size
    else: l.shadow_soft_size=size
    o=bpy.data.objects.new('l',l); o.location=where; o.rotation_euler=(Vector(to)-Vector(where)).to_track_quat('-Z','Y').to_euler(); o.visible_camera=False; s.collection.objects.link(o); LAMPS[kind].append((lambda v,l=l:setattr(l,'energy',v),power))
light('key',(-9,8,7),5,1500,(.62,.78,1)); light('key',(10,-7,5),3,650,(1,.72,.48)); light('key',(2,11,14),7,900,(.7,.85,1))
light('core',(0,0,1.5),.35,330,(.72,.92,1)); light('core',(0,0,5),.6,1500,(.55,.82,1)); light('core',(0,0,-.1),.3,45,(.8,.95,1))   # the air above the core glows too, and that is what reaches the wall
light('coil',(0,0,1.1),1.2,60,(.4,.8,1)); light('cells',(0,0,1.4),2,60,(.3,.75,1))
cam=bpy.data.cameras.new('c'); cam.lens_unit='FOV'; cam.angle=2*math.atan(9.6/FAR); cam.clip_end=100; o=bpy.data.objects.new('c',cam); o.location=(0,0,FAR); s.collection.objects.link(o); s.camera=o
for k in PASSES:
    for n,l in LAMPS.items(): [f(v if n==k else 0) for f,v in l]
    s.render.filepath=f'{OUT}/reactor-{k}.png'; bpy.ops.render.render(write_still=True)
