"""The server hall behind one of the wallpapers, rendered with Blender. Called by render.sh:
    blender -b --factory-startup -P hall.py -- <out.png> <width> <samples>"""
import bpy, math, random, sys, time
import numpy as np
from mathutils import Vector
A=sys.argv[sys.argv.index('--')+1:]; OUT,W,SPP=A[0],int(A[1]),int(A[2]); rg=random.Random(11); U_=rg.uniform
bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine='CYCLES'
p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='OPTIX'; p.get_devices()
for d in p.devices: d.use=d.type=='OPTIX'
c=s.cycles; c.device='GPU'; c.samples=SPP; c.use_adaptive_sampling=True; c.adaptive_threshold=.012; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'; c.denoising_prefilter='ACCURATE'
c.max_bounces=8; c.glossy_bounces=5; c.diffuse_bounces=4; c.transparent_max_bounces=16; c.sample_clamp_indirect=4; c.caustics_reflective=False; c.volume_bounces=0
s.render.resolution_x=W; s.render.resolution_y=W*9//16; s.world=bpy.data.worlds.new('w'); s.world.use_nodes=True; s.world.node_tree.nodes['Background'].inputs[1].default_value=0

# Modelled on photographs of real halls: rows of identical perforated doors, racks filled with the same unit again and again, silver handles.
# materials: every surface is slightly worn, every edge slightly round (EDGE, metres)
EDGE={}
def node(t,k,**v):
    n=t.nodes.new(k)
    for a,b in v.items(): setattr(n,a,b)
    return n
def math_(t,op,a,b=None):
    n=node(t,'ShaderNodeMath',operation=op)
    for i,x in enumerate((a,b)):
        if x is None: continue
        if isinstance(x,(int,float)): n.inputs[i].default_value=x
        else: t.links.new(x,n.inputs[i])
    return n.outputs[0]
def holes(t,pitch,r,floor=False):
    """1 inside the holes of a sheet punched in a honeycomb pattern"""
    g=node(t,'ShaderNodeNewGeometry'); x=node(t,'ShaderNodeSeparateXYZ'); t.links.new(g.outputs['Position'],x.inputs[0]); a,b=(x.outputs[0],x.outputs[1]) if floor else (x.outputs[1],x.outputs[2]); out=[]
    for o in(0,.5):
        q=[math_(t,'MULTIPLY',math_(t,'SUBTRACT',math_(t,'FRACT',math_(t,'ADD',math_(t,'DIVIDE',v,k),50+o)),.5),k) for v,k in((a,pitch),(b,pitch*3**.5))]
        out.append(math_(t,'SQRT',math_(t,'ADD',math_(t,'MULTIPLY',q[0],q[0]),math_(t,'MULTIPLY',q[1],q[1]))))
    return math_(t,'LESS_THAN',math_(t,'MINIMUM',*out),r)
M=[]
def mat(col,rough,metal=1.,edge=.0012,wear=.35,punch=None,through=False,speck=0,coat=0,floor=False):
    m=bpy.data.materials.new('m%d'%len(M)); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Metallic'].default_value=metal; b.inputs['Coat Weight'].default_value=coat; b.inputs['Coat Roughness'].default_value=.08
    g=node(t,'ShaderNodeNewGeometry'); n=node(t,'ShaderNodeTexNoise'); n.inputs['Scale'].default_value=7; n.inputs['Detail'].default_value=9; n.inputs['Roughness'].default_value=.68; t.links.new(g.outputs['Position'],n.inputs['Vector'])
    r=node(t,'ShaderNodeMapRange'); r.inputs[1].default_value=.3; r.inputs[2].default_value=.7; r.inputs[3].default_value=rough*(1-wear); r.inputs[4].default_value=rough*(1+wear); t.links.new(n.outputs[0],r.inputs[0]); t.links.new(r.outputs[0],b.inputs['Roughness'])
    k=node(t,'ShaderNodeMapRange'); k.inputs[1].default_value=.3; k.inputs[2].default_value=.7; k.inputs[3].default_value=1-wear*.4; k.inputs[4].default_value=1+wear*.3; t.links.new(n.outputs[0],k.inputs[0]); v=k.outputs[0]
    if speck: w=node(t,'ShaderNodeTexNoise'); w.inputs['Scale'].default_value=420; w.inputs['Detail'].default_value=2; t.links.new(g.outputs['Position'],w.inputs['Vector']); v=math_(t,'MULTIPLY',v,math_(t,'ADD',1-speck/2,math_(t,'MULTIPLY',w.outputs[0],speck)))
    if punch:
        h=holes(t,*punch,floor)
        if through: t.links.new(math_(t,'SUBTRACT',1,h),b.inputs['Alpha'])
        else: v=math_(t,'MULTIPLY',v,math_(t,'SUBTRACT',1,math_(t,'MULTIPLY',h,.97))); t.links.new(math_(t,'MULTIPLY',metal,math_(t,'SUBTRACT',1,h)),b.inputs['Metallic'])
    x=node(t,'ShaderNodeCombineXYZ'); [t.links.new(math_(t,'MULTIPLY',v,col[i]),x.inputs[i]) for i in range(3)]; t.links.new(x.outputs[0],b.inputs['Base Color'])
    M.append(m); EDGE[len(M)-1]=edge; return len(M)-1
def light(col,e):
    m=bpy.data.materials.new('l%d'%len(M)); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(.02,.02,.02,1); b.inputs['Emission Color'].default_value=(*col,1); b.inputs['Emission Strength'].default_value=e; M.append(m); return len(M)-1
CY=(.03,.5,1)
FRAME=mat((.055,.058,.062),.38,.0,.003,coat=.25); DOOR=mat((.12,.125,.132),.4,.6,0,punch=(.0108,.0043),through=True); STEEL=mat((.36,.37,.385),.36,1,.0008); UNIT=mat((.075,.078,.083),.45,.7,.001)
GRILL=mat((.17,.175,.185),.42,.9,0,punch=(.0046,.0019)); BIG=mat((.09,.094,.1),.4,.8,.001,punch=(.0105,.0044)); PLASTIC=mat((.03,.03,.033),.38,0,.0012,coat=.1); DARK=mat((.006,.006,.007),.7,0,0); LABEL=mat((.62,.63,.62),.55,0,.0005)
FLOOR=mat((.3,.305,.31),.24,0,.0018,.12,speck=1.1,coat=.3); VENT=mat((.34,.345,.35),.36,.6,.0018,punch=(.03,.0115),floor=True); CEIL=mat((.05,.052,.055),.8,0,.002); GLASS=mat((.02,.022,.025),.08,0,0)
LAMP=light((.9,.95,1),34); BLUE=light((.02,.38,1),17); WHITE=light((.85,.95,1),15); BAR=light(CY,5); BACK=light((.75,.88,1),2.2)
CHROME=mat((.62,.63,.65),.24,1,0); PATCH=(mat((.02,.2,.36),.4,0,0),mat((.5,.51,.52),.42,0,0))
CABLE=[mat((.012,.012,.014),.42,0,0),mat((.10,.105,.115),.45,0,0),mat((.42,.43,.44),.45,0,0),mat((.01,.16,.3),.42,0,0)]

B=[]; C={m:[] for m in(*CABLE,*PATCH,CHROME)}
def box(x0,x1,y0,y1,z0,z1,m): B.append(((x0+x1)/2,(y0+y1)/2,(z0+z1)/2,abs(x1-x0),abs(y1-y0),abs(z1-z0),m))
def cable(pts,r,m,n=16):
    """a cable through the points, as a smooth curve"""
    P=[Vector(q) for q in pts]; P=[P[0]*2-P[1]]+P+[P[-1]*2-P[-2]]; out=[]; k=max(3,n//(len(P)-3))
    for i in range(1,len(P)-2):
        a,b,c_,d=P[i-1:i+3]
        for j in range(k): t=j/k; out.append(.5*((2*b)+(c_-a)*t+(2*a-5*b+4*c_-d)*t*t+(3*b-a-3*c_+d)*t**3))
    C[m].append((out+[P[-2]],r))
X0,HT,RW,N,U=.62,2.1,.6,30,.04445; Y0=-.9; OPEN={(1,3),(1,4),(1,5),(1,8),(-1,6),(-1,7),(1,13),(-1,12)}   # racks without a door
def rack(sd,i):
    f=lambda d:sd*(X0+d); y=Y0+i*RW; e=y+RW; opened=(sd,i) in OPEN; near=i<(13 if opened else 8); D=.05   # D: how far the units sit behind the front
    def lamp(d,q,z,m=None,w=.0024): box(f(d-.0012),f(d),q,q+w,z,z+w,m if m is not None else rg.choices((BLUE,WHITE),(88,12))[0])
    box(f(.32),f(1.05),y,e,0,HT,DARK)
    for a in(y+.0015,e-.0565): box(f(.012),f(.34),a,a+.055,0,HT,FRAME)
    box(f(.012),f(.34),y+.0015,e-.0015,HT-.05,HT,FRAME); box(f(.012),f(.34),y+.0015,e-.0015,0,.055,FRAME)
    a,b=y+.0585,e-.0585; z=.062; ports=[]   # 483 mm between the posts
    plan=[]; top=int((HT-.05-z)/U)   # what is in the rack: a few models, each repeated
    while sum(k for _,k in plan)<top-3:
        kind,k,n=rg.choice((('small',2,rg.randrange(3,8)),('large',2,rg.randrange(3,7)),('server',1,rg.randrange(6,15)),('large',4,rg.randrange(2,4)))); plan+=[(kind,k)]*n
    while sum(k for _,k in plan)>top-3: plan.pop()
    rg.random()<.4 and plan.insert(len(plan)//2,('blank',1)); plan+=[('switch',1),('rings',1),('switch',1)]
    for kind,k in plan:
        h=k*U; z0,z1=z+.0006,z+h-.0006; q0,q1=a+.021,b-.021; d=D
        if z1>HT-.045: break
        box(f(d),f(.32),a,b,z0,z1,UNIT)
        if kind in('small','large','server'):   # ears with handles and lamps
            for q,left in((a,0),(q1,1)):
                box(f(d-.006),f(d),q+.001,q+.02,z0+.0004,z1-.0004,STEEL)
                if near: v0,v1=(z0+.006,z1-.006) if k==1 else (z1-.062,z1-.012); cable([(f(d-.006),q+.0105,v0),(f(d-.026),q+.0105,v0+.001),(f(d-.034),q+.0105,v0+.008),(f(d-.034),q+.0105,v1-.008),(f(d-.026),q+.0105,v1-.001),(f(d-.006),q+.0105,v1)],.0036,CHROME,20)
                if left==0 and k>1: lamp(d-.006,q+.006,z0+.011); lamp(d-.006,q+.0125,z0+.011,WHITE); near and box(f(d-.0068),f(d-.006),q+.0065,q+.0145,z0+.018,z0+.024,PLASTIC)
            on=rg.random()<.93
            if kind=='server': cols,rows,hx=8,1,q0+.29; box(f(d-.004),f(d),hx+.004,q1-.004,z0+.003,z1-.003,BIG); [lamp(d-.004,q1-.012,z0+.012+v*.009) for v in range(3) if rg.random()<.8]
            else: cols,rows,hx=(24,1,q1) if kind=='small' else (4,k*3//2,q1)
            w=(hx-q0)/cols; hh=(z1-z0-.003)/rows
            for rr in range(rows):
                for j in range(cols):
                    q=q0+j*w; v=z0+.0015+rr*hh; tall=kind=='small'
                    if rg.random()<.012: continue
                    box(f(d-.006),f(d),q+.0007,q+w-.0007,v+.0006,v+hh-.0006,GRILL)
                    if near:
                        if tall: box(f(d-.013),f(d-.006),q+w*.16,q+w*.84,v+.014,v+hh-.006,PLASTIC); box(f(d-.0136),f(d-.013),q+w*.3,q+w*.7,v+.03,v+hh-.02,GRILL); box(f(d-.0145),f(d-.013),q+w*.24,q+w*.76,v+.0155,v+.0255,STEEL)
                        else: box(f(d-.0125),f(d-.006),q+.004,q+w-.012,v+.0025,v+hh*.4,PLASTIC); box(f(d-.0135),f(d-.0125),q+w-.034,q+w-.014,v+.004,v+hh*.4-.0015,STEEL)
                    if tall: on and lamp(d-.006,q+w*.3,v+.006,BLUE); rg.random()<.3 and lamp(d-.006,q+w*.58,v+.006)
                    else: on and lamp(d-.006,q+w-.0085,v+hh*.62,BLUE); rg.random()<.3 and lamp(d-.006,q+w-.0085,v+hh*.36)
            if near and rg.random()<.12: q=U_(q0+.05,q1-.08); box(f(d-.0142),f(d-.0136),q,q+.03,z1-.011,z1-.003,LABEL)
        elif kind=='switch':
            for j in range(24):
                q=a+.036+j*.0158+(j//6)*.006
                for rr in(0,1):
                    v=z0+.005+rr*.0165; box(f(d-.0015),f(d),q,q+.0132,v,v+.0125,DARK); rg.random()<.7 and lamp(d-.0015,q+.002+.007*rr,z1-.0042,None,.002)
                    if near and rg.random()<.75: ports.append((d,q+.0066,v+.006))
        elif kind=='rings':
            box(f(d-.003),f(d),a,b,z0,z1,PLASTIC)
            for j in range(5): q=a+.04+j*.098; near and cable([(f(d),q,z0+.004),(f(d-.05),q,z0+.004),(f(d-.056),q,z0+.022),(f(d-.05),q,z1-.004),(f(d),q,z1-.004)],.003,CABLE[0],14)
        z+=h
    for d,q,v in ports:   # patch leads: out of the port, into a bundle beside the units, down
        m=PATCH[i%2] if rg.random()<.8 else CABLE[0]; right=q>(a+b)/2; side=(b+.004 if right else a-.004); o=d-U_(.03,.045); end=U_(.15,1.3); jj=lambda k:U_(-k,k)
        if not opened: o=d-U_(.015,.03)
        cable([(f(d),q,v),(f(d-.02),q,v),(f(o),q+(side-q)*.3,v-U_(.008,.022)),(f(o+jj(.005)),q+(side-q)*.8,v-U_(.012,.03)),(f(o+.006+jj(.006)),side+jj(.009),v-U_(.05,.08)),(f(o+.012+jj(.006)),side+jj(.009),(v+end)/2),(f(o+.016),side+jj(.008),end)],.0024,m,30); box(f(d-.017),f(d),q-.0052,q+.0052,v-.0042,v+.0042,PLASTIC)
    if not opened:   # the door: a punched sheet in a frame, a swing handle with a lock
        box(f(-.004),f(-.0028),y+.04,e-.04,.05,HT-.04,DOOR)
        for q in(y+.003,e-.048): box(f(-.016),f(.004),q,q+.045,.012,HT-.004,FRAME)
        for v,k in((.012,.06),(.93,.065),(HT-.069,.065)): box(f(-.0155),f(.004),y+.045,e-.045,v,v+k,FRAME)
        box(f(-.03),f(-.016),e-.04,e-.013,.98,1.17,PLASTIC); box(f(-.0335),f(-.03),e-.034,e-.019,1.035,1.16,STEEL); box(f(-.0165),f(-.0155),e-.0285,e-.0235,1.24,1.31,BAR); box(f(-.0165),f(-.0158),y+.012,y+.04,1.5,1.53,LABEL); box(f(-.0162),f(-.0153),y+.24,y+.36,HT-.052,HT-.022,LABEL); box(f(-.0168),f(-.0162),y+.25,y+.3,HT-.043,HT-.031,PLASTIC)
for sd in(-1,1): [rack(sd,i) for i in range(N)]
L=Y0+N*RW
for sd in(-1,1):   # over the racks: a wire tray full of cables, some going down
    f=lambda d:sd*(X0+d)
    for u in(.02,.46): box(f(u),f(u+.006),-1,L,2.42,2.5,STEEL)
    for j in range(int((L+1)/.1)): box(f(.02),f(.466),-1+j*.1,-.995+j*.1,2.42,2.425,STEEL)
    for j in range(int(L/1.2)): box(f(.0),f(.49),j*1.2,j*1.2+.03,2.385,2.415,FRAME); [box(f(u),f(u+.01),j*1.2+.01,j*1.2+.02,2.4,3.0,STEEL) for u in(.0,.48)]
    for j in range(46):
        x,z=.045+U_(0,.39),2.432+U_(0,.05); cable([(f(x+U_(-.02,.02)),-1+k*1.5,z+U_(-.006,.008)) for k in range(int(L/1.5)+2)],U_(.0032,.0062),rg.choices(CABLE,(50,28,14,8))[0],60)
    for i in range(N):
        for j in range(rg.randrange(3,9)): y=Y0+i*RW+U_(.12,.48); cable([(f(U_(.1,.3)),y+.18,2.45),(f(.07),y+.05,2.44+U_(0,.04)),(f(U_(.045,.075)),y,2.32),(f(U_(.05,.09)),y,HT-.01)],U_(.003,.005),rg.choices(CABLE,(50,28,14,8))[0])
T=.6
for i in range(-2,2):
    for j in range(-2,int(L/T)+3): v=i==-1 and j%4==1 or i==0 and j%4==3; box(i*T+.001,(i+1)*T-.001,j*T+.001,(j+1)*T-.001,-.04,U_(-.0004,.0004),VENT if v else FLOOR)
box(-3,3,-2,L+2,-.06,-.041,DARK); box(-3,3,-2,L+2,3.0,3.05,CEIL)
for j in range(int(L/.6)+3): box(-3,3,-1+j*.6,-.976+j*.6,2.985,3.0,FRAME)
for x in(-.5,.5): cable([(x,-1.5,2.9),(x,L/2,2.9),(x,L,2.9)],.03,CABLE[1]); [box(x-.036,x+.036,j*1.8,j*1.8+.03,2.86,3,STEEL) for j in range(int(L/1.8)+1)]
for j in range(int(L/1.8)+1): y=.5+j*1.8; box(-.06,.06,y,y+1.3,2.78,2.784,LAMP); box(-.075,.075,y-.02,y+1.32,2.784,2.83,FRAME); [box(-.002,.002,q,q+.004,2.83,3,STEEL) for q in(y+.2,y+1.1)]
box(-2,-.62,L,L+.1,0,3,CEIL); box(.62,2,L,L+.1,0,3,CEIL); box(-.62,.62,L,L+.1,2.2,3,CEIL); box(-1.5,1.5,L+3,L+3.05,2.3,2.9,BACK); box(-1.6,1.6,L+3.1,L+3.2,0,3,FLOOR); box(-3,3,L,L+3.2,3,3.05,CEIL)   # the way out: glass doors, a lit room behind
[box(-.05,.05,L+.5+k,L+1.1+k,2.7,2.71,LAMP) for k in(0,1.2)]
for x in(-.62,-.02,.0,.58): box(x,x+.04 if abs(x)>.1 else x+.02,L-.03,L+.05,0,2.2,FRAME)
for z in(0,.95,2.16): box(-.6,.6,L-.02,L+.04,z,z+(.12 if z==0 else .04),FRAME)

def mesh(name,V,corners,sizes,mats):
    me=bpy.data.meshes.new(name); me.vertices.add(len(V)); me.vertices.foreach_set('co',V.astype('f4').ravel()); me.loops.add(len(corners)); me.loops.foreach_set('vertex_index',corners.astype('i4')); me.polygons.add(len(sizes)); me.polygons.foreach_set('loop_start',np.concatenate([[0],np.cumsum(sizes)[:-1]]).astype('i4')); [me.materials.append(m) for m in M]
    me.polygons.foreach_set('material_index',mats.astype('i4')); me.polygons.foreach_set('use_smooth',np.zeros(len(sizes),bool)); me.update(calc_edges=True); s.collection.objects.link(bpy.data.objects.new(name,me))
b=np.array(B); n=len(b); cut=np.minimum([EDGE.get(int(m),0) for m in b[:,6]],b[:,3:6].min(1)*.3); g=[(i,j,k) for i in(-1,1) for j in(-1,1) for k in(-1,1)]; at=lambda q:g.index(tuple(q))
q=b[cut<1e-5]; F=np.array([(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]); mesh('plain',(q[:,None,:3]+np.array(g)[None]/2*q[:,None,3:6]).reshape(-1,3),(F[None]+np.arange(len(q))[:,None,None]*8).ravel(),np.full(len(q)*6,4),np.repeat(q[:,6],6))
q=b[cut>=1e-5]; k=cut[cut>=1e-5]; V=np.stack([q[:,:3]+np.array(o)*(q[:,3:6]/2-np.where(np.arange(3)==ax,0,k[:,None])) for o in g for ax in range(3)],1)   # each corner becomes three points
F=[]
for ax in range(3):
    u,v=[w for w in range(3) if w!=ax]
    for o in(-1,1):
        l=[]
        for x,y in((-1,-1),(1,-1),(1,1),(-1,1)): z=[0]*3; z[ax],z[u],z[v]=o,x,y; l.append(at(z)*3+ax)
        F.append(l)
    for x in(-1,1):   # the edges along this axis
        for y in(-1,1): z=[0]*3; z[u],z[v]=x,y; z[ax]=-1; i0=at(z); z[ax]=1; i1=at(z); F.append([i0*3+u,i1*3+u,i1*3+v,i0*3+v])
F+=[[i*3,i*3+1,i*3+2] for i in range(8)]; sz=np.array([len(l) for l in F]); F=np.concatenate(F); mesh('round',V.reshape(-1,3),(F[None]+np.arange(len(q))[:,None]*24).ravel(),np.tile(sz,len(q)),np.repeat(q[:,6],len(sz)))
for m,q in C.items():
    cu=bpy.data.curves.new('cables','CURVE'); cu.dimensions='3D'; cu.bevel_depth=1; cu.bevel_resolution=2; cu.materials.append(M[m]); s.collection.objects.link(bpy.data.objects.new('cables',cu))
    for pts,r in q: k=cu.splines.new('POLY'); k.points.add(len(pts)-1); k.points.foreach_set('co',[v for w in pts for v in(*w,1)]); k.points.foreach_set('radius',[r]*len(pts)); k.use_smooth=True
bpy.ops.mesh.primitive_cube_add(location=(0,L/2-.4,1.5),scale=(2,L/2+1.3,1.49)); o=bpy.context.object; m=bpy.data.materials.new('haze'); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); v=node(t,'ShaderNodeVolumeScatter'); v.inputs['Density'].default_value=.019; v.inputs['Color'].default_value=(.8,.92,1,1); v.inputs['Anisotropy'].default_value=.35; t.links.new(v.outputs[0],node(t,'ShaderNodeOutputMaterial').inputs['Volume']); o.data.materials.append(m)
print('BOXES',n,'CABLES',sum(map(len,C.values())),flush=True)
cm=bpy.data.cameras.new('c'); cm.lens=24; cm.clip_start=.02; cm.dof.use_dof=True; cm.dof.focus_distance=2.2; cm.dof.aperture_fstop=3.5; o=bpy.data.objects.new('c',cm); s.collection.objects.link(o); o.location=(-.1,0,1.3); o.rotation_euler=(Vector((.14,8,1.2))-o.location).to_track_quat('-Z','Y').to_euler(); s.camera=o
v=s.view_settings; v.view_transform='AgX'; v.look='AgX - Medium High Contrast'; v.exposure=.25
im=s.render.image_settings; im.file_format='PNG'; im.color_mode='RGB'; im.color_depth='8'; s.render.filepath=OUT; t=time.time(); bpy.ops.render.render(write_still=True); print('RENDER %.0fs'%(time.time()-t))
