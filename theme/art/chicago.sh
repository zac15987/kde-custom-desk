#!/usr/bin/env bash
# Picture the Chicago model of https://github.com/zac15987/watch-dogs-fanmade for the daylight wallpaper and its splash screen.
#   chicago.sh <checkout of that repository>          needs node, python3, Google Chrome and Blender; works on a copy; about two minutes
# Writes chicago/day.jpg and night.jpg (one city, two readings: the day is rendered by chicago.py, the night photographed in the browser), when.png (how far every pixel is from where the wave starts) and points.json (tower tops).
# The pictures are kept in the repository, so render.sh needs none of this. Map data (c) OpenStreetMap contributors, ODbL.
set -euo pipefail
out=$(cd "$(dirname "$0")" && pwd)/chicago; src=$(cd "$1" && pwd); work=$(mktemp -d); trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$work"' EXIT
git -C "$src" archive HEAD | tar x -C "$work"; cd "$work"; npm ci --no-audit --no-fund >/dev/null
python3 - <<'P'
s=open('src/city.js').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(a,s.count(a)); s=s.replace(a,b)
r(' * (W * H * Math.min(devicePixelRatio, 2) ** 2 > 6e6 ? .8 : 1)','')                       # full resolution
r('uniform float uWave, uTime, uPx;','uniform float uWave, uTime, uPx, uMap;'); r('uWave: { value: -400 },','uWave: { value: -400 }, uMap: { value: 0 },')
far='if(uMap>.5) gl_FragColor=vec4(vec3(clamp((uWave-behind(%s))/3200.,0.,.96)),1.);\n     }`, { polygonOffset'
r('gl_FragColor=vec4(c,1.);\n     }`, { polygonOffset','gl_FragColor=vec4(c,1.); '+far%'vW')
r('h21(floor(vW.xz/38.)+7.)),1.);\n     }`, { polygonOffset','h21(floor(vW.xz/38.)+7.)),1.); '+far%'vec3(vW.x,0.,vW.z)')
r('gl_FragColor=vec4(vec3(.93,.95,.95)*a,a);','a=min(1.,a*1.7); gl_FragColor=vec4(vec3(.93,.95,.95)*a,a);')
r('add(new THREE.Points(','const cars=add(new THREE.Points('); r('add(new THREE.LineSegments(ng','const mesh=add(new THREE.LineSegments(ng'); r('u, wire,','u, wire, cars, mesh, tops, renderer, scene, cam,'); r('antialias: true','antialias: !location.search')
open('src/city.js','w').write(s)
P
cat >shot.html <<'P'
<!doctype html><style>*{margin:0}canvas{width:1920px;height:1080px;display:block}</style><canvas id=c></canvas>
<script>let q=7;Math.random=()=>{q=(q*16807)%2147483647;return q/2147483647}</script>
<script type=module>
const post=(n,b)=>fetch('/save/'+n,{method:'POST',body:b})
try{
  const {createCity}=await import('/src/city.js'), C=document.getElementById('c'), c=await createCity(C,'/'), map=!!location.search
  const V=[-250,640,1190,-330,10,-90], hub=c.tops[7]; c.u.uOrigin.value.set(...hub); c.view(V); c.mesh.visible=false
  const shot=async(n,w)=>{c.u.uWave.value=w; c.cars.visible=!map; c.wire.visible=!map; c.render(3); if(map){c.renderer.setClearColor(0xffffff);c.renderer.render(c.scene,c.cam)} await post(n,await new Promise(r=>C.toBlob(r)))}
  if(map){c.u.uMap.value=1; await shot('when.png',0)} else await shot('night.png',9000)
  await post('points.json',new Blob([JSON.stringify(c.tops.map(p=>c.project(p)).map(p=>p&&p.map(Math.round)))]))
  await post('done',new Blob(['ok']))
}catch(e){await post('error',new Blob([String(e.stack||e)]))}
</script>
P
cat >save.py <<'P'
import http.server
class H(http.server.BaseHTTPRequestHandler):
    def do_POST(s): open('shot-'+s.path.strip('/').replace('/','_'),'wb').write(s.rfile.read(int(s.headers['content-length']))); s.send_response(200); s.end_headers()
    def log_message(s,*a): pass
http.server.ThreadingHTTPServer(('127.0.0.1',5298),H).serve_forever()
P
echo "export default { server: { proxy: { '/save': { target: 'http://127.0.0.1:5298', rewrite: p => p.slice(5) } } } }" >shot.config.js
python3 save.py & npx vite --config shot.config.js --port 5299 --strictPort >vite.log 2>&1 & sleep 2
take() { rm -f shot-done shot-error; google-chrome-stable --headless=new --user-data-dir="$work/profile$2" --no-first-run --use-angle=gl-egl --ignore-gpu-blocklist --force-device-scale-factor="$1" --window-size=1920,1080 --remote-debugging-port=0 "http://localhost:5299/shot.html$2" >chrome.log 2>&1 & local p=$!
    for _ in $(seq 80); do [ -e shot-done ] || [ -e shot-error ] && break; sleep .5; done; kill $p; wait $p 2>/dev/null || true; [ -e shot-done ] || { cat shot-error chrome.log; exit 1; }; }
take 1.3333333 ''; mv shot-night.png night.png; take 1 '?map'
blender -b --factory-startup -P "$(dirname "$out")/chicago.py" -- "$work/public/city" "$work/day.png" 3840 128 >blender.log 2>&1 && [ -s day.png ] || { cat blender.log; exit 1; }
mkdir -p "$out"; python3 - "$out" <<'P'
import sys; from PIL import Image
o=sys.argv[1]+'/'; print(Image.open('day.png').size,Image.open('night.png').size,Image.open('shot-when.png').size)
Image.open('day.png').convert('RGB').save(o+'day.jpg',quality=93,subsampling=0); Image.open('night.png').convert('RGB').save(o+'night.jpg',quality=92,subsampling=0); Image.open('shot-when.png').convert('L').save(o+'when.png',optimize=True); open(o+'points.json','w').write(open('shot-points.json').read())
P
