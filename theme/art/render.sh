#!/usr/bin/env bash
# Draw the wallpapers and the layered pictures of the splash screens again. Needs Blender, Pillow, numpy, pycairo and what install.fish needs; takes about five minutes.
# The Chicago pictures behind the daylight city come from chicago.sh and are kept in chicago/.
# The results are kept in the repository, so installing the panel needs none of this.
set -euo pipefail
cd "$(dirname "$0")"; work=${1:-$(mktemp -d)}; mkdir -p "$work" ../splash/art
city() { blender -b --factory-startup -P city.py -- "$work/$1" 3840 "$2" "$1" >"$work/$1.log" 2>&1 || { cat "$work/$1.log"; exit 1; }; }
city scan 16; city map 16; city mapcode 8
blender -b --factory-startup -P hall.py -- "$work/hall.png" 3840 128 >"$work/hall.log" 2>&1 || { cat "$work/hall.log"; exit 1; }
[ -s "$work/scan.npy" ] && [ -s "$work/map.json" ] && [ -s "$work/mapcode.npy" ] && [ -s "$work/hall.png" ] || { grep -h -A8 Traceback "$work"/*.log; exit 1; }
# the reactor: the same machine under four kinds of light, added up by theme/splash/reactor.frag
blender -b --factory-startup -P reactor.py -- "$work" 2560 160 >"$work/reactor.log" 2>&1 || { cat "$work/reactor.log"; exit 1; }
python3 - "$work" <<'P'
import sys
from PIL import Image
for k in('key','coil','cells','core'): Image.open(f'{sys.argv[1]}/reactor-{k}.png').convert('RGB').save(f'../splash/art/reactor-{k}.jpg',quality=88,subsampling=0,optimize=True)
P
draw() { python3 compose.py "$1" "$work" "$2" ../splash/art; }
draw network "$work/network.png" & a=$!
draw target "$work/target.png" & b=$!
wait $a; wait $b
draw boot "$work/boot.png" & a=$!
draw reactor - & b=$!
wait $a; wait $b
# the words come from the same code that draws them for the user
(cd ../.. && cargo build --release)
for k in network target boot; do CUSTOM_PANEL_WORDS='{"title":"","system":"CachyOS"}' ../../target/release/custom-panel-config --wallpaper "$k" "../wallpapers/WatchDogs-${k^}.png" "$work/$k.png" "$(realpath ../splash/art)"; done
for k in globe signal circuit terrain corridor; do python3 extra.py "$k" "../wallpapers/WatchDogs-${k^}.png" "$work/hall.png"; done
python3 extra.py daylight ../wallpapers/WatchDogs-Daylight.png chicago ../splash/art "$work/daylight.scene.json"
python3 - "$work" >../splash/scenes.js <<'P'
import json,sys
print('.pragma library\n// Written by theme/art/render.sh: where the parts of each picture are, on a 1920 x 1080 sheet, and when they appear.\n// tiles: x, y, width, height, effect, seconds, progress of the login')
for k in('network','target','daylight','boot','reactor'): print(f'const {k} = '+json.dumps(json.load(open(f'{sys.argv[1]}/{k}.scene.json')),separators=(',',':')))
P
