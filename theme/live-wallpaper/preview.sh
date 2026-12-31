#!/usr/bin/env bash
# Shows a scene in a window, without installing anything: preview.sh network|boot
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
"$here/build.sh" "$work"; cp "$here/Preview.qml" "$work/"
/usr/lib/qt6/bin/qml "$work/Preview.qml" -- "${1:-network}"
