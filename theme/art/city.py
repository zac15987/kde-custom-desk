"""The city behind two of the wallpapers, rendered with Blender. Called by render.sh:
    blender -b --factory-startup -P city.py -- <out> <width> <samples> scan|map|mapcode
scan and mapcode write what faces where, how far and the window pattern; map writes glassy tones, plus the corners of every building on screen."""
import bpy, math, random, sys, time, json
import numpy as np
from mathutils import Vector, Matrix
from bpy_extras.object_utils import world_to_camera_view as wv
A=sys.argv[sys.argv.index('--')+1:]; OUT=A[0]; W=int(A[1]); SPP=int(A[2])
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine='CYCLES'
    p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='OPTIX'; p.get_devices()
    for d in p.devices: d.use=d.type=='OPTIX'
    c=s.cycles; c.device='GPU'; c.samples=SPP; c.use_adaptive_sampling=True; c.adaptive_threshold=.02; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'
    c.max_bounces=6; c.diffuse_bounces=2; c.glossy_bounces=4; c.transmission_bounces=6; c.volume_bounces=0; c.sample_clamp_indirect=4; c.caustics_reflective=False; c.caustics_refractive=False
    s.render.resolution_x=W; s.render.resolution_y=W*9//16; s.render.resolution_percentage=100
    s.world=bpy.data.worlds.new('w'); return s
class N:
    "small helper to write shader maths"
    def __init__(s,mat): mat.use_nodes=True; s.t=mat.node_tree; s.t.nodes.clear(); s.mat=mat
    def new(s,k,**kw):
        n=s.t.nodes.new('ShaderNode'+k)
        for a,b in kw.items(): setattr(n,a,b)
        return n
    def put(s,v,sock):
        if hasattr(v,'node'): s.t.links.new(v,sock)
        else:
            if sock.type=='RGBA' and len(v)==3: v=(*v,1)
            sock.default_value=v
    def m(s,op,*v):
        n=s.new('Math',operation=op)
        for i,x in enumerate(v): s.put(x,n.inputs[i])
        return n.outputs[0]
    def mix(s,f,a,b,color=False):
        n=s.new('Mix',data_type='RGBA' if color else 'FLOAT'); I=[i for i in n.inputs if i.enabled]; s.put(f,I[0]); s.put(a,I[1]); s.put(b,I[2]); return [o for o in n.outputs if o.enabled][0]
    def xyz(s,x,y,z):
        n=s.new('CombineXYZ'); [s.put(v,n.inputs[i]) for i,v in enumerate((x,y,z))]; return n.outputs[0]
    def between(s,x,a,b): return s.m('MULTIPLY',s.m('GREATER_THAN',x,a),s.m('LESS_THAN',x,b))
    def noise(s,vec,scale,detail=3):
        n=s.new('TexNoise'); s.put(vec,n.inputs['Vector']); n.inputs['Scale'].default_value=scale; n.inputs['Detail'].default_value=detail; return n.outputs[0]
    def rnd(s,vec): n=s.new('TexWhiteNoise',noise_dimensions='3D'); s.put(vec,n.inputs['Vector']); return n.outputs['Value'],n.outputs['Color']
def pos(n): g=n.new('NewGeometry'); a=n.new('SeparateXYZ'); b=n.new('SeparateXYZ'); n.t.links.new(g.outputs['Position'],a.inputs[0]); n.t.links.new(g.outputs['True Normal'],b.inputs[0]); return g,a.outputs,b.outputs
def boxes(name,B,mats):
    "one mesh from (centre x,y,z, size x,y,z, material index)"
    me=bpy.data.meshes.new(name); V=[];F=[];I=[]
    for x,y,z,a,b,c,m in B:
        k=len(V); V+=[(x+i*a/2,y+j*b/2,z+l*c/2) for i in(-1,1) for j in(-1,1) for l in(-1,1)]; F+=[tuple(k+q for q in f) for f in((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3))]; I+=[m]*6
    me.from_pydata(V,[],F); [me.materials.append(m) for m in mats]; me.polygons.foreach_set('material_index',I); me.update(); return me
def add(name,me,loc=(0,0,0),rot=(0,0,0),scale=(1,1,1)):
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); o.location=loc; o.rotation_euler=rot; o.scale=scale; return o
def camera(loc,at,lens,focus=None,f=2.8,roll=0):
    c=bpy.data.cameras.new('c'); c.lens=lens; c.clip_end=20000; c.clip_start=.05; o=add('c',c,loc); q=(Vector(at)-Vector(loc)).to_track_quat('-Z','Y'); o.rotation_euler=(q.to_matrix()@Matrix.Rotation(roll,3,'Z')).to_euler(); bpy.context.scene.camera=o
    if focus: c.dof.use_dof=True; c.dof.focus_distance=focus; c.dof.aperture_fstop=f; c.dof.aperture_blades=6
    return o
view=A[3]; code=view in('scan','mapcode'); view='map' if view=='mapcode' else view; s=reset(); rg=random.Random(21); s.cycles.use_denoising=False; s.cycles.transparent_max_bounces=40
P=84 if view!='map' else 72; ST=16 if view!='map' else 13; B=[]; RIVER=lambda y:-70+math.sin(y*.0022)*150
def core(x,y):
    c={'scan':[(330,1250,330,300,1),(-620,1500,260,260,.8),(20,2100,600,300,.5)],'map':[(500,1500,500,400,.25)]}[view]
    return sum(a*math.exp(-((x-p)**2/2/u**2+(y-q)**2/2/v**2)) for p,q,u,v,a in c)
def bld(x,y,w,d,h):
    m=rg.randrange(6); add=B.append; z=0; k=rg.random()
    if h<46:
        add((x,y,h/2,w,d,h,m));
        if k<.35 and min(w,d)>14: add((x+w*.22*rg.choice([-1,1]),y+d*.2*rg.choice([-1,1]),h+3,w*.5,d*.5,6+rg.uniform(0,8),m))
        elif k<.6: [add((x+q*(w/2-.5),y,h+.7,1,d,1.4,m)) for q in(-1,1)]; [add((x,y+q*(d/2-.5),h+.7,w,1,1.4,m)) for q in(-1,1)]
    else:
        base=rg.uniform(.06,.2)*h; add((x,y,base/2,w,d,base,m)); a,b=w*rg.uniform(.6,.9),d*rg.uniform(.6,.9); z=base; n=rg.choice([1,1,2,3,5])
        for i in range(n):
            t=(h-base)*(1 if n==1 else [.5,.3,.2,.12,.08][i]); add((x,y,z+t/2,a,b,t,m))
            if k<.3:
                q=max(3,int(a/4)); [add((x-a/2+(j+.5)*a/q,y+g*(b/2+.3),z+t/2,a/q*.4,.9,t,m)) for j in range(q) for g in(-1,1)]
            elif k<.5: [add((x+g*a*.36,y+f*b*.36,z+t/2,a*.34,b*.34,t+3,m)) for g in(-1,1) for f in(-1,1)]
            z+=t; a*=rg.uniform(.68,.9); b*=rg.uniform(.68,.9)
        h=z
        if h>170: t=rg.uniform(25,70); [add((x+g,y,h+t/2,1.6,1.6,t,m)) for g in((-6,6) if k>.7 else (0,))]
    for _ in range(rg.randint(1,5)): u,v,t=rg.uniform(1.5,w*.2),rg.uniform(1.5,d*.2),rg.uniform(1.5,5); add((x+rg.uniform(-.25,.25)*w,y+rg.uniform(-.25,.25)*d,h+t/2,u,v,t,m))
def lots(x0,y0,x1,y1,dep=0):
    w,d=x1-x0,y1-y0
    big=view!='map' and core((x0+x1)/2,(y0+y1)/2)>.22
    if max(w,d)>(62 if big else 44) or (max(w,d)>(40 if big else 21) and rg.random()<(.45 if big else .62)):
        f=rg.uniform(.36,.64)
        if w>d: c=x0+w*f; lots(x0,y0,c-1.2,y1); lots(c+1.2,y0,x1,y1)
        else: c=y0+d*f; lots(x0,y0,x1,c-1.2); lots(x0,c+1.2,x1,y1)
        return
    if rg.random()<.07: return
    x,y=(x0+x1)/2,(y0+y1)/2; h=7+18*rg.random()**2+330*core(x,y)*(.12+rg.random()**1.7)+(34*rg.random() if rg.random()<.13 else 0); bld(x,y,w,d,h)
for i in range(-30,31):
    for j in range(-4,48 if view!='map' else 34):
        x,y=i*(P+ST),j*(P*1.25+ST)
        if abs(x-RIVER(y))<78 and view!='map': continue
        if view=='map' and abs(x-60-y*.0)<20: continue
        lots(x-P/2,y-P*.62,x+P/2,y+P*.62)
print('BOXES',len(B))
if view!='map':
    for j in range(0,46,3): y=j*(P*1.25+ST)+P*.62+8; x=RIVER(y); B+=[(x,y,6,190,9,2,0),(x-40,y,9,3,10,6,0),(x+40,y,9,3,10,6,0)]
MB=B
if code:   # flat codes: facing, distance, line pattern
    n=N(bpy.data.materials.new('code')); g,Q,R=pos(n); side=n.m('GREATER_THAN',n.m('ABSOLUTE',R[0]),.5); up=n.m('GREATER_THAN',R[2],.5); u=n.mix(side,Q[0],Q[1])
    floor=n.m('LESS_THAN',n.m('FRACT',n.m('DIVIDE',Q[2],4.2)),.3); mull=n.m('LESS_THAN',n.m('FRACT',n.m('DIVIDE',u,3.1)),.3); wn,_=n.rnd(n.xyz(n.m('FLOOR',n.m('DIVIDE',u,3.1)),n.m('FLOOR',n.m('DIVIDE',Q[2],4.2)),side))
    pat=n.m('MULTIPLY',n.m('SUBTRACT',1,up),n.m('ADD',n.m('MULTIPLY',floor,n.m('ADD',.25,n.m('MULTIPLY',.75,wn))),n.m('MULTIPLY',mull,n.m('MULTIPLY',.5,n.m('GREATER_THAN',wn,.6)))))
    d=n.new('CameraData').outputs['View Distance']; e=n.new('Emission'); c=n.new('CombineColor'); n.put(n.m('ADD',n.m('MULTIPLY',up,1),n.m('MULTIPLY',side,.5)),c.inputs[0]); n.put(n.m('DIVIDE',d,1000),c.inputs[1]); n.put(pat,c.inputs[2]); n.t.links.new(c.outputs[0],e.inputs[0]); o=n.new('OutputMaterial'); n.t.links.new(e.outputs[0],o.inputs[0]); mats=[n.mat]; B=[(*b[:6],0) for b in B]
    s.cycles.filter_width=1
if view=='map':  # glassy slabs, each a flat tone that adds up
    keep=mats if code else None; mats=[]
    for t,al in((.018,.5),(.04,.45),(.08,.45),(.15,.4),(.42,.4),(1.15,.5)):
        n=N(bpy.data.materials.new('m')); g,Q,R=pos(n); up=n.m('GREATER_THAN',R[2],.5); side=n.m('GREATER_THAN',n.m('ABSOLUTE',R[0]),.5); k=n.m('MULTIPLY',t,n.m('ADD',n.m('MULTIPLY',up,.75),n.m('ADD',.25,n.m('MULTIPLY',side,.2)))); w=n.noise(g.outputs['Position'],.03,2); k=n.m('MULTIPLY',k,n.m('ADD',.25,n.m('MULTIPLY',w,1.5)))
        e=n.new('Emission'); n.put(k,e.inputs[1]); T=n.new('BsdfTransparent'); m=n.new('MixShader'); m.inputs[0].default_value=al; n.t.links.new(T.outputs[0],m.inputs[1]); n.t.links.new(e.outputs[0],m.inputs[2]); o=n.new('OutputMaterial'); n.t.links.new(m.outputs[0],o.inputs[0]); mats.append(n.mat)
    B=MB; W_=[0]*6+[1]*7+[2]*6+[3]*4+[4]*2+[5]; q=None; C=[]
    for b in B:
        if q is None or b[2]-b[5]/2<.01: q=rg.choice(W_)
        C.append((*b[:6],q))
    B=C
    if code: mats=keep; B=[(*b[:6],0) for b in B]
n=N(bpy.data.materials.new('ground')); e=n.new('Emission'); e.inputs[1].default_value=.004; o=n.new('OutputMaterial'); n.t.links.new(e.outputs[0],o.inputs[0]); flat=n.mat
add('city',boxes('city',B,mats)); G=mats[0] if view!='map' or code else flat; add('ground',boxes('gr',[(0,1500,-1,9000,9000,2,0)],[G]))
s.world=None
if view=='scan': camera((-150,-190,205),(55,900,40),25)
if view=='map': camera((-300,170,430),(20,600,0),30,roll=math.radians(-7))
if view=='map' and not code:
    bpy.context.view_layer.update(); O=[]
    for i,b in enumerate(C):
        if b[2]-b[5]/2>.01 or b[3]*b[4]<130: continue
        c=[wv(s,s.camera,Vector((b[0]+x*b[3]/2,b[1]+y*b[4]/2,b[2]+z*b[5]/2))) for z in(-1,1) for x,y in((-1,-1),(1,-1),(1,1),(-1,1))]
        if all(0<p.x<1 and 0<p.y<1 for p in c): O.append([b[6]]+[[round(p.x*1920,1),round((1-p.y)*1080,1)] for p in c])
    json.dump(O,open(OUT+'.json','w')); print('ONSCREEN',len(O))
im=s.render.image_settings
try: im.media_type='IMAGE'
except Exception: pass
im.file_format='OPEN_EXR'; im.color_depth='16' if not code else '32'; s.render.filepath=OUT+'.exr'; t=time.time(); bpy.ops.render.render(write_still=True); print('RENDER %.0fs'%(time.time()-t))
i=bpy.data.images.load(OUT+'.exr'); w,h=i.size; a=np.empty(w*h*4,'f4'); i.pixels.foreach_get(a); np.save(OUT+'.npy',a.reshape(h,w,4)[::-1,:,:3].astype('f4'))
