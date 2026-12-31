#!/usr/bin/env python3
"""Generate the three Watch Dogs style Plasma themes and the plasmoid's images. build.py <outdir>"""
import math, os, random, re, sys, json, shutil
OUT=sys.argv[1]; C='#12c8f4'; K='#0a0c0e'; S='#e0745c'; WH='#ffffff'; G='#56636d'; L='#dbe9f0'
HERE=os.path.dirname(os.path.abspath(__file__))
def w(p,s):
    p=os.path.join(OUT,p); os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'w').write(s)
svg=lambda W,H,i:f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{i}</svg>'
hid=lambda x,y,a,b:f'<rect x="{x}" y="{y}" width="{a}" height="{b}" fill="#000" fill-opacity="0"/>'

# ---------- task tiles (9-slice) ----------
def frame(prefix,ox,oy,fill,fo,border,r=8,bracket=None,dot=None):
    N=16; p=prefix+'-' if prefix else ''
    # filled shapes only: strokes widen the element's bounding box and leave seams between slices
    def corner(a,q,col,o): return f'<path d="M16 {a}H{a+q}A{q} {q} 0 0 0 {a} {a+q}V16H16Z" fill="{col}" fill-opacity="{o}"/>' if q>0 else f'<rect x="{a}" y="{a}" width="{16-a}" height="{16-a}" fill="{col}" fill-opacity="{o}"/>'
    q=max(0,r-2)
    sh=lambda a,q:f'M16 {a}H{a+q}A{q} {q} 0 0 0 {a} {a+q}V16H16Z' if q else f'M16 {a}H{a}V16H16Z'
    c=(f'<path d="{sh(6,r)}{sh(8,q)}" fill="{border}" fill-rule="evenodd"/>'+corner(8,q,fill,fo)) if border else corner(6,r,fill,fo)
    if bracket: c+=f'<path d="M2 2H14V5H5V14H2Z" fill="{bracket}"/>'
    e=''
    for name,x,y,t in [('topleft',0,0,''),('topright',32,0,'translate(16 0) scale(-1 1)'),('bottomleft',0,32,'translate(0 16) scale(1 -1)'),('bottomright',32,32,'translate(16 16) scale(-1 -1)')]:
        d=f'<rect x="1" y="9" width="6" height="6" fill="{dot}"/>' if dot and name=='topright' else ''
        e+=f'<g id="{p}{name}" transform="translate({ox+x} {oy+y})">{hid(0,0,N,N)}<g transform="{t}">{c}</g>{d}</g>'
    def edge(name,x,y,rx,ry,rw,rh,bx,by,bw,bh):
        b=f'<rect x="{bx}" y="{by}" width="{bw}" height="{bh}" fill="{border}"/>' if border else ''
        return f'<g id="{p}{name}" transform="translate({ox+x} {oy+y})">{hid(0,0,N,N)}<rect x="{rx}" y="{ry}" width="{rw}" height="{rh}" fill="{fill}" fill-opacity="{fo}"/>{b}</g>'
    e+=edge('top',16,0,0,8,16,8,0,6,16,2)+edge('bottom',16,32,0,0,16,8,0,8,16,2)+edge('left',0,16,8,0,8,16,6,0,2,16)+edge('right',32,16,0,0,8,16,8,0,2,16)
    e+=f'<rect id="{p}center" x="{ox+16}" y="{oy+16}" width="16" height="16" fill="{fill}" fill-opacity="{fo}"/>'
    for s in('top','bottom','left','right'): e+=f'<rect id="{p}hint-{s}-margin" x="{ox}" y="{oy+52}" width="8" height="8" fill="#f0f" fill-opacity="0"/>'
    return e
def tasks(v):
    r=0 if v=='boot' else 8
    st=[('',K,.62,G,None,None),('normal',K,.72,'#8fa3af',None,C),('focus',WH,1,WH,C,C),('hover','#16323c',1,C,None,None),('attention','#3a1c16',1,S,S,S),('minimized','#14181b',.6,'#39444c',None,'#8fa3af'),('progress',C,.35,None,None,None),('launcher',K,.62,G,None,None)]
    o=''.join(frame(n,20+i*70,10,f,fo,b,r,br,d) for i,(n,f,fo,b,br,d) in enumerate(st))
    # the small mark on grouped windows
    for i,(n,a,b) in enumerate([('top',10,3),('bottom',10,3),('left',3,10),('right',3,10)]): o+=f'<rect id="group-expander-{n}" x="{20+i*20}" y="90" width="{a}" height="{b}" fill="{C}"/>'
    return svg(600,110,o)

# ---------- panel background ----------
def panelbg(v):
    """Clear background: the plasmoid paints the plates itself. The margins still come from here."""
    o=f'<rect id="center" width="40" height="40" fill="#000" fill-opacity="0"/>'
    for pre in('','thick-'):
        for s_,n in(('top',6),('bottom',6),('left',8),('right',8)): o+=f'<rect id="{pre}hint-{s_}-margin" x="0" y="100" width="{n}" height="{n}" fill="#f0f"/>'
    return svg(60,120,o)
def pattern(v):
    global NET
    random.seed({'network':6,'target':3,'boot':8}[v]); W=480; H=60; body=''
    if v=='network':
        n=8; pts=[(i*W/n+(random.randint(-14,14) if i else 0),[8,36,16,42,10,30,18,40][i]) for i in range(n)]
        pts+=[(x+W,y) for x,y in pts[:3]]
        for i in range(n):
            a,b,c=pts[i:i+3]; tri=[a,b,c]
            f=[.0,.16,.05,.22,.0,.12,.18,.06][i]
            seg='M'+'L'.join(f'{x:.1f} {y}' for x,y in tri)+'Z'
            for dx in ((0,-W) if c[0]>W else (0,)):
                q=[(max(0,min(W,x+dx)),y) for x,y in tri]
                # clip by hand: interpolate where an edge crosses the tile border
                poly=[];src=[(x+dx,y) for x,y in tri]
                for k in range(3):
                    p1,p2=src[k],src[(k+1)%3]
                    if 0<=p1[0]<=W: poly.append(p1)
                    for bx in ((0,W) if p1[0]<p2[0] else (W,0)):
                        if (p1[0]-bx)*(p2[0]-bx)<0: poly.append((bx,p1[1]+(p2[1]-p1[1])*(bx-p1[0])/(p2[0]-p1[0])))
                poly=[p for p in poly if -1e-6<=p[0]<=W+1e-6]
                if len(poly)>2 and f: body+='<path d="M'+'L'.join(f'{x:.1f} {y:.1f}' for x,y in poly)+f'Z" fill="{C}" fill-opacity="{f}"/>'
                for p1,p2 in((src[0],src[1]),(src[0],src[2])):
                    if p2[0]<=0 or p1[0]>=W: continue
                    y=lambda bx:p1[1]+(p2[1]-p1[1])*(bx-p1[0])/(p2[0]-p1[0])
                    A=p1 if p1[0]>=0 else (0,y(0)); B=p2 if p2[0]<=W else (W,y(W))
                    body+=f'<path d="M{A[0]:.1f} {A[1]:.1f}L{B[0]:.1f} {B[1]:.1f}" stroke="#8fa3af" stroke-opacity=".5" stroke-width="1.2"/>'
        for x,y in pts[1:n]: body+=f'<rect x="{x-2.5:.1f}" y="{y-2.5}" width="5" height="5" fill="{L}" fill-opacity=".8"/>'
    if v=='target': body+=f'<rect y="{H//2}" width="{W}" height="1" fill="{L}" fill-opacity=".35"/>'+''.join(f'<rect x="{x}" y="{H//2-3}" width="7" height="7" fill="{K}" stroke="{L}" stroke-opacity=".5"/>' for x in (60,300))
    if v=='boot': body+=''.join(f'<rect x="{x}" y="{y}" width="1.500" height="1.500" fill="#5c6a74" fill-opacity=".55"/>' for x in range(4,W,8) for y in range(5,H,8))
    if v=='network': NET=[[round(x,1),y] for x,y in pts[:n]]
    return svg(W,H,body)

# ---------- pictograms and emblem ----------
PI={'cpu':'<rect x="6" y="6" width="12" height="12"/><rect x="10" y="10" width="4" height="4"/><path d="M9 2v4M15 2v4M9 18v4M15 18v4M2 9h4M2 15h4M18 9h4M18 15h4"/>',
'net':'<path d="M12 10v12M8 22l4-12 4 12M9.500 17h5"/><path d="M8 11a5.500 5.500 0 0 1 0-7M16 4a5.500 5.500 0 0 1 0 7M5 13.500a10 10 0 0 1 0-12M19 1.500a10 10 0 0 1 0 12"/>',
'mem':'<path d="M2 7h20v10H2zM6 7v5M10 7v5M14 7v5M18 7v5M5 17v3M9 17v3M15 17v3M19 17v3"/>'}
def emblem(v):
    """Static launcher icon, only seen if the animated one (emblems.js) cannot load."""
    cx=cy=50; h={'network':32,'target':33,'boot':30}[v]; c=WH; sw=4.5   # black and white only, one triangle: more lines or colours turn to mush at 48 px
    P=[(cx+h*math.sin(math.pi/3*i),cy-h*math.cos(math.pi/3*i)) for i in range(6)]; pt=lambda i:f'{P[i][0]:.1f} {P[i][1]:.1f}'
    o=''
    if v=='target': o+=f'<path d="M0 0H100V100H16L0 84Z" fill="{K}"/>'+''.join(f'<path transform="rotate({a} 50 50)" d="M37 14L50 4L63 14" fill="none" stroke="{WH}" stroke-width="5"/>' for a in(0,90,180,270))
    if v=='boot': o+=f'<path d="M50 4L96 50L50 96L4 50Z" fill="#050607" stroke="{L}" stroke-width="2.5"/>'
    if v=='network': o+=f'<circle cx="50" cy="50" r="39" fill="{K}" stroke="{c}" stroke-width="3"/>'
    o+=f'<path d="M{"L".join(pt(i) for i in range(6))}Z" fill="{K}" stroke="{c}" stroke-width="{sw}" stroke-linejoin="round"/>'+f'<path d="M{pt(0)}L{pt(2)}L{pt(4)}Z" fill="none" stroke="{c}" stroke-width="{sw}" stroke-linejoin="round"/>'
    return svg(100,100,o)

base=open('/usr/share/plasma/desktoptheme/breeze-dark/colors').read() if os.path.exists('/usr/share/plasma/desktoptheme/breeze-dark/colors') else ''
def colors(name):
    s=re.sub(r'(?m)^(DecorationFocus|DecorationHover)=.*$',r'\1=18,200,244',base)
    out=[];sec=''
    for l in s.splitlines():
        if l.startswith('['): sec=l
        if sec=='[Colors:Selection]' and l.startswith('BackgroundNormal='): l='BackgroundNormal=14,130,160'
        if sec in('[Colors:Window]','[Colors:Header]') and l.startswith('BackgroundNormal='): l='BackgroundNormal=14,17,20'
        if sec=='[Colors:View]' and l.startswith('BackgroundNormal='): l='BackgroundNormal=10,12,14'
        if l.startswith(('ColorScheme=','Name=')): l=l.split('=')[0]+'='+name
        out.append(l)
    return '\n'.join(out)+'\n'
for v,n in(('network','入侵網路'),('target','目標檔案'),('boot','開機序列')):
    d=f'plasma/desktoptheme/watchdogs-{v}/'
    w(d+'metadata.json',json.dumps({"KPlugin":{"Id":f"watchdogs-{v}","Name":f"Watch Dogs {n}","Description":"Watch Dogs inspired panel","License":"MIT","Version":"2.0"},"X-Plasma-API":"5.0"},ensure_ascii=False,indent=2))
    w(d+'plasmarc','[AdaptiveTransparency]\nenabled=false\n'); w(d+'colors',colors(f'Watch Dogs {v}'))
    w(d+'widgets/panel-background.svg',panelbg(v)); w(f'plasma/plasmoids/local.custompanel/contents/ui/img/pattern-{v}.svg',pattern(v)); w(d+'widgets/tasks.svg',tasks(v))
    w(f'plasma/plasmoids/local.custompanel/contents/ui/img/emblem-{v}-base.svg',emblem(v))
for k,i in PI.items(): w(f'plasma/plasmoids/local.custompanel/contents/ui/img/{k}.svg',svg(24,24,f'<g fill="none" stroke="{C}" stroke-width="2" stroke-linejoin="round">{i}</g>'))
w('plasma/plasmoids/local.custompanel/contents/ui/img/marks.svg',svg(60,46,''.join(f'<rect x="{2+i*7}" y="{4+j*7}" width="2" height="2" fill="#8fa3af"/>' for i in range(8) for j in range(4))+''.join(f'<path d="M{2+i*11} 38l5 5M{7+i*11} 38l-5 5" stroke="#8fa3af" stroke-width="1.500"/>' for i in range(5))))
w('plasma/plasmoids/local.custompanel/contents/ui/img/marks-hot.svg',svg(60,46,''.join(f'<rect x="{2+i*7}" y="{4+j*7}" width="2" height="2" fill="#12c8f4"/>' for i in range(8) for j in range(4))+''.join(f'<path d="M{2+i*11} 38l5 5M{7+i*11} 38l-5 5" stroke="#12c8f4" stroke-width="1.500"/>' for i in range(5))))
w('plasma/plasmoids/local.custompanel/contents/ui/img/net.js','.pragma library\nvar points='+json.dumps(NET)+'\n')
# the layers each splash screen shows (SplashView.qml)
ART={'sequence':'','network':'network-first.jpg network.jpg network-ink.png network-rest.png network-title.png title.ttf title-OFL.txt','target':'target-first.jpg target.jpg target-ink.png target-rest.png target-host.png target-profile.png','boot':'boot.jpg boot-ink.png boot-rest.png boot-title.png title.ttf title-OFL.txt','daylight':'daylight.jpg daylight-first.jpg daylight-when.png daylight-ink.png daylight-rest.png wave.qsb','reactor':'reactor-key.jpg reactor-coil.jpg reactor-cells.jpg reactor-core.jpg reactor-ink.png reactor-rest.png reactor.qsb'}
for v,n in(('sequence','幾何序列'),('network','入侵網路'),('target','目標檔案'),('daylight','白晝城市'),('boot','開機序列'),('reactor','反應爐')):
    d=f'plasma/look-and-feel/local.custompanel.splash.{v}/'; src=os.path.join(HERE,'splash')
    w(d+'metadata.json',json.dumps({"KPackageStructure":"Plasma/LookAndFeel","KPlugin":{"Id":f"local.custompanel.splash.{v}","Name":f"KDE Custom Desk {n}","Description":"Animated splash screen","License":"MIT","Version":"1.0"},"X-Plasma-APIVersion":"2"},ensure_ascii=False,indent=2))
    w(d+'contents/splash/Splash.qml',open(os.path.join(src,'Splash.qml')).read().replace('@KIND@',v))
    for f in('SplashView.qml','SplashClock.qml','Lettering.qml','lettering.js','splash.js','scenes.js','emblems.js'): shutil.copy(os.path.join(src,f),os.path.join(OUT,d,'contents/splash',f))
    w(d+'contents/splash/words.js','.pragma library\n// written by `custom-panel words`\nconst words = {}\n')
    os.makedirs(os.path.join(OUT,d,'contents/splash/art'),exist_ok=True)
    for f in ART[v].split(): shutil.copy(os.path.join(src,'art',f),os.path.join(OUT,d,'contents/splash/art',f))
    os.makedirs(os.path.join(OUT,d,'contents/previews'),exist_ok=True); shutil.copy(os.path.join(src,f'previews/{v}.png'),os.path.join(OUT,d,'contents/previews/splash.png'))
shutil.copytree(os.path.join(HERE,'plasmoid'),os.path.join(OUT,'plasma/plasmoids/local.custompanel'),dirs_exist_ok=True)
