"""The daylight city, rendered with Blender from the Chicago model of watch-dogs-fanmade. Called by chicago.sh:
    blender -b --factory-startup -P chicago.py -- <folder with city.dat, mask.webp, streets.json> <out.png> <width> <samples>
Same camera as the pictures taken in the browser, so the night city lies exactly on top. Units: metres, x east, y north."""
import bpy, gzip, json, math, sys, time
import numpy as np
from mathutils import Vector
SRC,OUT,W,SPP=(sys.argv[sys.argv.index('--')+1:]+[0]*4)[:4]; W,SPP=int(W),int(SPP); rg=np.random.default_rng(5); T0=time.time()
bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine='CYCLES'
p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='OPTIX'; p.get_devices()
for d in p.devices: d.use=d.type=='OPTIX'
c=s.cycles; c.device='GPU'; c.samples=SPP; c.use_adaptive_sampling=True; c.adaptive_threshold=.01; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'; c.denoising_prefilter='ACCURATE'; c.max_bounces=6; c.diffuse_bounces=4; c.glossy_bounces=3; c.sample_clamp_indirect=6; c.caustics_reflective=False
s.render.resolution_x=W; s.render.resolution_y=W*9//16
EYE,LOOK=(-250,-1190,640),(-330,90,10); HAZE=(.80,.88,1.0)

b=gzip.open(SRC+'/city.dat').read(); nv,ni,_=np.frombuffer(b,'u4',3); v=np.frombuffer(b,'i2',nv*4,12).reshape(-1,4)[:,:3].astype('f8')/10; F=np.frombuffer(b,'u4',ni,12+nv*8).reshape(-1,3).astype('i8'); V=np.stack([v[:,0],-v[:,2],v[:,1]],1)
a_,b_,c_=V[F[:,0]],V[F[:,1]],V[F[:,2]]; nr=np.cross(b_-a_,c_-a_); ar=np.linalg.norm(nr,axis=1); nr/=np.maximum(ar,1e-9)[:,None]; roof=np.abs(nr[:,2])>.5
# which triangles belong to one building: points in the same place are one point, then the smallest number spreads through each building
_,key=np.unique(np.round(V*5).astype('i8')@np.array([1,40000,1600000000]),return_inverse=True); G=key.ravel()[F]; lab=np.arange(G.max()+1)
while True:
    m=lab[G].min(1); new=lab.copy(); [np.minimum.at(new,G[:,k],m) for k in range(3)]; new=new[new]
    if (new==lab).all(): break
    lab=new
_,bid=np.unique(lab[G[:,0]],return_inverse=True); bid=bid.ravel(); nb=bid.max()+1; top=np.zeros(nb); np.maximum.at(top,bid,V[F].max(1)[:,2]); print('BUILDINGS',nb,'%.0fs'%(time.time()-T0),flush=True)
R=rg.random((nb,4)); tall=top>70; kind=np.where(tall,np.where(R[:,0]<.4,2,np.where(R[:,0]<.72,1,0)),np.where(R[:,0]<.7,0,1))   # 0 single windows, 1 ribbons, 2 piers from bottom to top
bay=np.choose(kind,[2.6+R[:,1]*2.2,7+R[:,1]*4,2.2+R[:,1]*2.6]); edge=np.choose(kind,[.2+R[:,2]*.1,.03+0*bay,.2+R[:,2]*.12]); sill=np.choose(kind,[.32+R[:,2]*.1,.36+R[:,3]*.12,.1+R[:,3]*.12]); tone=.66+R[:,3]*.2

def node(t,k,**kw):
    n=t.nodes.new(k); [setattr(n,a,b) for a,b in kw.items()]; return n
class E_:   # arithmetic on sockets, written as formulas
    def __init__(o,t,x): o.t,o.x=t,x
    def op(o,k,*q):
        n=node(o.t,'ShaderNodeMath',operation=k)
        for i,z in enumerate((o,*q)): z=z.x if isinstance(z,E_) else z; o.t.links.new(z,n.inputs[i]) if hasattr(z,'node') else setattr(n.inputs[i],'default_value',float(z))
        return E_(o.t,n.outputs[0])
    __add__=__radd__=lambda o,q:o.op('ADD',q); __mul__=__rmul__=lambda o,q:o.op('MULTIPLY',q); __sub__=lambda o,q:o.op('SUBTRACT',q); __truediv__=lambda o,q:o.op('DIVIDE',q)
    __gt__=lambda o,q:o.op('GREATER_THAN',q); __lt__=lambda o,q:o.op('LESS_THAN',q); fract=lambda o:o.op('FRACT'); floor=lambda o:o.op('FLOOR'); inv=lambda o:o*-1+1
def step(x,a,b): return ((x-a)*(1/(b-a))).op('MINIMUM',1).op('MAXIMUM',0)
def split(t,sock): n=node(t,'ShaderNodeSeparateXYZ'); t.links.new(sock,n.inputs[0]); return [E_(t,q) for q in n.outputs]
def join(t,*q):
    n=node(t,'ShaderNodeCombineXYZ')
    for i,z in enumerate(q): t.links.new(z.x,n.inputs[i]) if isinstance(z,E_) else setattr(n.inputs[i],'default_value',z)
    return n.outputs[0]
def noise(t,vec,scale,detail=3): n=node(t,'ShaderNodeTexNoise'); n.inputs['Scale'].default_value=scale; n.inputs['Detail'].default_value=detail; t.links.new(vec,n.inputs['Vector']); return E_(t,n.outputs[0])
def finish(m,air=True):
    """distance: everything pales into the sky"""
    t=m.node_tree; bs,out=t.nodes['Principled BSDF'],t.nodes['Material Output']; cd=node(t,'ShaderNodeCameraData'); lp=node(t,'ShaderNodeLightPath'); em=node(t,'ShaderNodeEmission'); em.inputs[0].default_value=(*HAZE,1); em.inputs[1].default_value=SKY; mx=node(t,'ShaderNodeMixShader')
    d=step(E_(t,cd.outputs['View Z Depth']),1150,3700); d=d.op('POWER',1.5)*E_(t,lp.outputs['Is Camera Ray']); t.links.new(d.x,mx.inputs[0]); t.links.new(bs.outputs[0],mx.inputs[1]); t.links.new(em.outputs[0],mx.inputs[2]); t.links.new(mx.outputs[0],out.inputs[0]); return m
def new(name): m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; return m,t,t.nodes['Principled BSDF']
SKY=7.5
m,t,bs=new('city'); g=node(t,'ShaderNodeNewGeometry'); P=split(t,g.outputs['Position']); Nn=split(t,g.outputs['True Normal']); A=[split(t,node(t,'ShaderNodeAttribute',attribute_name=k).outputs['Vector']) for k in('style','look')]
wall=(Nn[2].op('ABSOLUTE'))<.5; u=P[0]*Nn[1]-P[1]*Nn[0]; fl=P[2]/3.9; cu=u/A[0][0]; fu,fz=cu.fract(),fl.fract(); lo,ed=A[0][2],A[0][1]
win=wall*(fu>ed)*(fu<ed.inv())*(fz>lo)*(fz<.93)*(P[2]>4.5)*(P[2]<(A[1][1]-2.2)); wn=node(t,'ShaderNodeTexWhiteNoise'); t.links.new(join(t,cu.floor(),fl.floor(),A[1][2]),wn.inputs['Vector']); r=E_(t,wn.outputs['Value'])
lintel=(fz>.8)*.45; glass=(r*.22+.16)*(lintel.inv()); worn=noise(t,g.outputs['Position'],.05,6)*.22+.89; grain=noise(t,g.outputs['Position'],1.3,2)*.12+.94
slab=wall*(fz<.06)*-.12+1; body=A[1][0]*worn*grain*slab; rf=wall.inv()*(A[1][2]/97*-.5+.08)+1
mix=lambda a,b_:a*win.inv()+b_*win
t.links.new(join(t,mix(body*rf*1.0,glass*.86),mix(body*rf*.992,glass*.98),mix(body*rf*.975,glass*1.14)),bs.inputs['Base Color']); t.links.new(mix(E_(t,node(t,'ShaderNodeValue').outputs[0])*0+.72,r*.12+.06).x,bs.inputs['Roughness']); finish(m); CITY=m
m,t,bs=new('ground'); g=node(t,'ShaderNodeNewGeometry'); P=split(t,g.outputs['Position']); im=node(t,'ShaderNodeTexImage',interpolation='Cubic',extension='EXTEND'); im.image=bpy.data.images.load(SRC+'/mask.webp'); im.image.colorspace_settings.name='Non-Color'; t.links.new(join(t,P[0]/4800+.5,P[1]/4800+.5,0.),im.inputs[0]); k=split(t,im.outputs[0])[0]
water=step(k,.2,.36).inv(); road=step(k,.6,.67); n1=noise(t,g.outputs['Position'],.03,8)*.3+.85; n2=noise(t,g.outputs['Position'],.9,3)*.2+.9; pave=((P[0]/3).fract()<.05)*-.08+1
land=n1*n2*pave*.62*(road.inv())+road*n1*n2*.2; dry=water.inv(); t.links.new(join(t,land*dry+water*.035,land*dry*.995+water*.085,land*dry*.98+water*.12),bs.inputs['Base Color']); t.links.new((dry*.75+water*.07).x,bs.inputs['Roughness'])
bp=node(t,'ShaderNodeBump'); bp.inputs['Distance'].default_value=.5; t.links.new((noise(t,g.outputs['Position'],.12,5)*water).x,bp.inputs['Height']); bp.inputs['Strength'].default_value=.25; t.links.new(bp.outputs[0],bs.inputs['Normal']); finish(m); GROUND=m
def plain(name,col,rough,metal=0): m,t,bs=new(name); bs.inputs['Base Color'].default_value=(*col,1); bs.inputs['Roughness'].default_value=rough; bs.inputs['Metallic'].default_value=metal; return finish(m)
def mesh(name,V,F,mats,idx=None,smooth=False):
    k=F.shape[1]; me=bpy.data.meshes.new(name); me.vertices.add(len(V)); me.vertices.foreach_set('co',V.astype('f4').ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index',F.astype('i4').ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start',(np.arange(len(F))*k).astype('i4')); [me.materials.append(q) for q in mats]
    if idx is not None: me.polygons.foreach_set('material_index',idx.astype('i4'))
    me.polygons.foreach_set('use_smooth',np.full(len(F),smooth)); me.update(calc_edges=True); s.collection.objects.link(bpy.data.objects.new(name,me)); return me
me=mesh('city',V,F,[CITY])
for k,q in(('style',(bay,edge,sill)),('look',(tone,top,R[:,1]*97))): me.attributes.new(k,'FLOAT_VECTOR','FACE').data.foreach_set('vector',np.stack(q,1)[bid].astype('f4').ravel())
mesh('ground',np.array([(-9000,-9000,-.05),(9000,-9000,-.05),(9000,9000,-.05),(-9000,9000,-.05)],'f8'),np.array([[0,1,2,3]]),[GROUND])

# where there is room: a map of the ground, 1.17 m a pixel, 1 where a building stands
w,h=im.image.size; q=np.empty(w*h*4,'f4'); im.image.pixels.foreach_get(q); K=q.reshape(h,w,4)[...,0]; full=np.zeros((h,w),bool); px=lambda x:np.clip(((x+2400)/4800*w).astype(int),0,w-1); near=ar>.02; tr=V[F[roof&near]]
for i in range(9):   # sample every roof triangle densely enough for its size
    n=np.minimum(400,np.maximum(1,(ar[roof&near]/2/1.2).astype(int))); z=np.repeat(np.arange(len(tr)),n); x=rg.random((len(z),2)); f=x.sum(1)>1; x[f]=1-x[f]; o=tr[z,0]+(tr[z,1]-tr[z,0])*x[:,:1]+(tr[z,2]-tr[z,0])*x[:,1:]; full[px(o[:,1]),px(o[:,0])]=True
def spread(m,r):
    for _ in range(r): m=m|np.roll(m,1,0)|np.roll(m,-1,0)|np.roll(m,1,1)|np.roll(m,-1,1)
    return m
road_=K>.62; wet=K<.36; free=~spread(full,3)&~spread(road_,2)&~spread(wet,3); side=free&spread(road_,6); park=free&~spread(full|road_,16)
def scatter(m,n): y,x=np.nonzero(m); i=rg.choice(len(x),min(n,len(x)),replace=False); return np.stack([(x[i]+rg.random(len(i)))/w*4800-2400,(y[i]+rg.random(len(i)))/h*4800-2400],1)
T=np.concatenate([scatter(side,15000),scatter(park,9000)]); T=T[(T[:,1]>-1300)&(T[:,1]<1500)]
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=1); o=bpy.context.object; sv=np.array([v.co for v in o.data.vertices]); sf=np.array([list(p_.vertices) for p_ in o.data.polygons]); bpy.data.objects.remove(o)
sz=rg.uniform(2,4.2,len(T)); lump=1+rg.normal(0,.13,(len(T),len(sv))); tv=sv[None]*lump[...,None]*np.stack([sz,sz,sz*1.15],1)[:,None]+np.stack([T[:,0],T[:,1],sz*1.15+1.5],1)[:,None]
mesh('trees',tv.reshape(-1,3),(sf[None]+(np.arange(len(T))*len(sv))[:,None,None]).reshape(-1,3),[plain('leaf',(.30,.35,.33),.85)])
q=np.nonzero(roof&(ar>90)&(nr[:,2]>0)&(V[F].min(1)[:,2]>8))[0]; q=rg.choice(q,min(len(q),16000),p=ar[q]/ar[q].sum()); f=rg.dirichlet((3,3,3),len(q)); o=(V[F[q]]*f[...,None]).sum(1); d=rg.uniform((.6,.6,.7),(2.6,2.1,2.4),(len(q),3)); cube=np.array([(i,j,k) for i in(-1,1) for j in(-1,1) for k in(0,1)],'f8'); bf=np.array([(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)])   # machines on the roofs
mesh('plant',(o[:,None]+cube[None]*d[:,None]).reshape(-1,3),(bf[None]+(np.arange(len(q))*8)[:,None,None]).reshape(-1,4),[plain('duct',(.62,.63,.64),.45,.3),plain('dark duct',(.22,.23,.24),.6)],np.repeat(rg.random(len(q))<.35,6))
C=[]   # cars, right-hand traffic
for l in json.load(open(SRC+'/streets.json')):
    if l['k']!='s': continue
    q=np.array(l['p'],'f8').reshape(-1,2)
    for a,b in zip(q,q[1:]):
        L=np.hypot(*(b-a))
        if L<12: continue
        d=(b-a)/L; nn=np.array([d[1],-d[0]])
        for sd in(1,-1):
            for lane in(1.9,5):
                x=rg.uniform(0,30)
                while x<L-5: C.append((*(a+d*x+nn*sd*lane),*d)); x+=rg.exponential(26)+7
C=np.array(C); C=C[(C[:,1]>-1300)&(C[:,1]<1300)]; bx=np.array([(i,j,k) for i in(-1,1) for j in(-1,1) for k in(0,1)],'f8'); bf=np.array([(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)])
def boxes(l,w_,z0,z1,off=0): D=C[:,2:4]; N_=np.stack([D[:,1],-D[:,0]],1); q=C[:,None,:2]+(bx[None,:,:1]*l+off)*D[:,None]+bx[None,:,1:2]*w_*N_[:,None]; return np.concatenate([q,np.broadcast_to(z0+bx[None,:,2:]*(z1-z0),(len(C),8,1))],2)
cv=np.concatenate([boxes(2.25,.92,.25,.95),boxes(1.15,.8,.95,1.5,-.2)]).reshape(-1,3); col=rg.choice(4,len(C),p=(.42,.33,.2,.05)); mesh('cars',cv,(bf[None]+(np.arange(len(C)*2)*8)[:,None,None]).reshape(-1,4),[plain('white',(.8,.8,.8),.25),plain('black',(.03,.03,.035),.2),plain('grey',(.3,.31,.33),.25,.6),plain('cyan',(.02,.5,.75),.25)],np.repeat(np.concatenate([col,col]),6)); print('TREES',len(T),'CARS',len(C),'%.0fs'%(time.time()-T0),flush=True)

l=bpy.data.lights.new('sun','SUN'); l.energy=9.5; l.angle=math.radians(.8); l.color=(1,.87,.71); o=bpy.data.objects.new('sun',l); o.rotation_euler=Vector((-.88,-.34,.56)).to_track_quat('Z','Y').to_euler(); s.collection.objects.link(o)
wd=bpy.data.worlds.new('w'); s.world=wd; wd.use_nodes=True; t=wd.node_tree; bg=t.nodes['Background']; bg.inputs[0].default_value=(.62,.78,1,1); bg.inputs[1].default_value=1.15; b2=node(t,'ShaderNodeBackground'); b2.inputs[0].default_value=(*HAZE,1); b2.inputs[1].default_value=SKY; mx=node(t,'ShaderNodeMixShader'); t.links.new(node(t,'ShaderNodeLightPath').outputs['Is Camera Ray'],mx.inputs[0]); t.links.new(bg.outputs[0],mx.inputs[1]); t.links.new(b2.outputs[0],mx.inputs[2]); t.links.new(mx.outputs[0],t.nodes['World Output'].inputs[0])
cm=bpy.data.cameras.new('c'); cm.sensor_fit='VERTICAL'; cm.angle=math.radians(38); cm.clip_start=20; cm.clip_end=20000; o=bpy.data.objects.new('c',cm); o.location=EYE; o.rotation_euler=(Vector(LOOK)-Vector(EYE)).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o); s.camera=o
vs=s.view_settings; vs.view_transform='AgX'; vs.look='AgX - High Contrast'; vs.exposure=-.8
i=s.render.image_settings; i.file_format='PNG'; i.color_mode='RGB'; s.render.filepath=OUT; t=time.time(); bpy.ops.render.render(write_still=True); print('RENDER %.0fs'%(time.time()-t))
