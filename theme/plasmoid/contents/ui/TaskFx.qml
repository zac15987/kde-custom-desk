import QtQuick
// Sits on top of one task manager tile
Item {
    id: f
    property Item task
    property real wave: -999
    property real cx: 0
    property bool animate: true
    readonly property bool isTileFx: true
    readonly property bool focused: task && task.model ? task.model.IsActive === true : false
    readonly property bool starting: task && task.model ? task.model.IsStartup === true : false
    readonly property bool hot: task ? task.highlighted === true : false
    readonly property bool hit: wave > cx
    anchors.fill: parent; enabled: false; z: 20
    function icon(it) { for (const c of it.children) { if (c === f) continue; if (String(c).startsWith("Icon")) return c; const r = icon(c); if (r) return r } return null }
    function glitch() { const i = icon(task); if (!i) return; const p = i.mapToItem(f, 0, 0); gl.x = p.x; gl.y = p.y; gl.width = i.width; gl.height = i.height; gl.target = i; gl.play() }
    onHitChanged: if (hit && animate) glitch()
    onHotChanged: if (hot && animate) glitch()
    onFocusedChanged: if (focused && animate) br.play()
    onStartingChanged: if (starting && animate) br.play()
    Glitch { id: gl }
    Brackets { id: br; loop: f.starting }
}
