#!/usr/bin/env bash
# Draw the three wallpapers and the layered pictures of the splash screens again. Needs Blender, Pillow and numpy; takes about a minute.
# The results are kept in the repository, so installing the panel needs none of this.
set -euo pipefail
cd "$(dirname "$0")"; work=${1:-$(mktemp -d)}; mkdir -p "$work" ../splash/art
city() { blender -b --factory-startup -P city.py -- "$work/$1" 3840 "$2" "$1" >"$work/$1.log" 2>&1 || { cat "$work/$1.log"; exit 1; }; }
city scan 16; city map 16; city mapcode 8
[ -s "$work/scan.npy" ] && [ -s "$work/map.json" ] && [ -s "$work/mapcode.npy" ] || { grep -h -A8 Traceback "$work"/*.log; exit 1; }
draw() { python3 compose.py "$1" "$work" "$2" ../splash/art; }
draw network ../wallpapers/WatchDogs-Network.png & a=$!
draw target ../wallpapers/WatchDogs-Target.png & b=$!
wait $a; wait $b
draw boot ../wallpapers/WatchDogs-Boot.png & a=$!
draw reactor - & b=$!
wait $a; wait $b
python3 - "$work" >../splash/scenes.js <<'P'
import json,sys
print('.pragma library\n// Written by theme/art/render.sh: where the parts of each picture are, on a 1920 x 1080 sheet, and when they appear.\n// tiles: x, y, width, height, effect, seconds, progress of the login')
for k in('network','target','boot','reactor'): print(f'const {k} = '+json.dumps(json.load(open(f'{sys.argv[1]}/{k}.scene.json')),separators=(',',':')))
P
