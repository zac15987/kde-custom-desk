#!/usr/bin/env bash
# Puts the live wallpaper together: build.sh <folder>. The pictures and the title are those of the splash screens, so they are not kept twice.
# With "shaders" as the only argument it compiles shaders/*.frag instead (needs qt6-shadertools; the results are kept in the repository).
set -euo pipefail
cd "$(dirname "$0")"
if [ "${1:-}" = shaders ]; then
    mkdir -p package/contents/ui/shaders
    for f in shaders/*.frag; do /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "package/contents/ui/$f.qsb" "$f"; done
    exit
fi
out=${1:?folder missing}; mkdir -p "$out"; cp -r package/. "$out/"; ui=$out/contents/ui; mkdir -p "$ui/art"
cp ../splash/{Lettering.qml,lettering.js,scenes.js} "$ui/"
cp ../splash/art/{network-first.jpg,network-ink.png,boot.jpg,boot-ink.png,title.ttf,title-OFL.txt} "$ui/art/"
