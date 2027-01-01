import QtQuick
// What the drawn scenes share: a clock that can stand still, the pointer and the wave of a click in units of the sheet (1920 x 1080), the sheet itself, and
// the events: like the pulse of the panel, but of several kinds and at random moments. A scene answers to happened(); what covers the whole picture is done here.
Item {
    id: me
    default property alias parts: sheet.data
    property bool running: true
    property int fps: 30
    property int pace: 9             // seconds between two events, on average; 0: none
    property var allowed: kinds      // the kinds that may happen by themselves
    property bool programs: true     // show the names of processes
    property var words: ({})
    property real t: 0
    property alias readings: values
    readonly property url art: Qt.resolvedUrl("art/")
    readonly property real zoom: Math.max(width / 1920, height / 1080)
    readonly property real detail: Math.max(.5, Math.min(2, zoom * Screen.devicePixelRatio))   // pixels per unit

    property point aim               // where the pointer is; `pointer` follows it
    property bool here: false
    property point pointer: Qt.point(960, 540)
    property real near: 0            // how much the pointer counts, 0..1
    property vector4d ring: Qt.vector4d(960, 540, -400, 0)
    property real ringAge: 99
    readonly property real ringSpeed: 1100
    signal tick(real step)
    signal tapped(real x, real y)
    function sheetPoint(x, y) { return Qt.point((x - width / 2) / zoom + 960, (y - height / 2) / zoom + 540) }
    function pointAt(x, y) { aim = sheetPoint(x, y); if (!here) { here = true; if (near < .05) pointer = aim } }
    function pointAway() { here = false }
    function wave(x, y) { ringAge = 0; ring = Qt.vector4d(x, y, 0, 1) }
    function press(x, y) { const p = sheetPoint(x, y); wave(p.x, p.y); tapped(p.x, p.y) }
    function release(x, y) {}

    // ---- events
    readonly property var kinds: ["pulse", "surge", "scan", "intake", "glitch", "blackout"]
    readonly property var odds: [5, 5, 3, 3, 2, 1]
    property string last
    property real wait: 4            // seconds until the next event
    property real whole: 4           // how long this wait was
    readonly property bool lively: pace > 0 && kinds.some(k => allowed.includes(k))
    readonly property real charge: lively ? Math.max(0, Math.min(1, 1 - wait / whole)) : 1
    property real since: 99          // seconds since the last event
    property real glitch: 0          // 1..0
    property real beam: -1           // where the scan is, 0..1; -1: none
    readonly property real beamX: beam < 0 ? -9999 : -300 + 2520 * beam
    signal happened(string kind)
    function fire(kind) {
        if (!kind) { const may = kinds.filter(k => allowed.includes(k)), own = kinds.map((k, i) => !may.includes(k) || (k === last && may.length > 1) ? 0 : odds[i]); let r = Math.random() * own.reduce((a, b) => a + b); kind = kinds[own.findIndex(v => (r -= v) < 0)] ?? may[0] }
        last = kind; since = 0; whole = wait = Math.max(3, pace * (.55 + .9 * Math.random()))
        if (kind === "glitch") glitch = 1; if (kind === "scan") beam = 0
        happened(kind)
    }

    Readings { id: values; running: me.running; onSurged: what => { const kind = what === "cpu" ? "pulse" : "intake"; if (me.pace > 0 && me.since > 4 && me.allowed.includes(kind)) me.fire(kind) } }
    clip: true
    // A timer and not an animation: an animation would redraw the desktop at the full rate of the screen
    Timer {
        property real last: 0
        interval: Math.round(1000 / me.fps); repeat: true; running: me.running; triggeredOnStart: true
        onRunningChanged: last = 0
        onTriggered: {
            const now = Date.now(), step = last ? Math.min(.1, (now - last) / 1000) : .001; last = now
            const k = 1 - Math.exp(-step * 16); me.near += ((me.here ? 1 : 0) - me.near) * (1 - Math.exp(-step * 5))
            if (Math.abs(me.aim.x - me.pointer.x) + Math.abs(me.aim.y - me.pointer.y) > .2) me.pointer = Qt.point(me.pointer.x + (me.aim.x - me.pointer.x) * k, me.pointer.y + (me.aim.y - me.pointer.y) * k)
            if (me.ringAge < 3) { me.ringAge += step; me.ring = Qt.vector4d(me.ring.x, me.ring.y, me.ringAge * me.ringSpeed, Math.max(0, 1 - me.ringAge / 1.5)) }
            if (me.glitch > 0) me.glitch = Math.max(0, me.glitch - step / .75)
            if (me.beam >= 0) { me.beam += step / 1.7; if (me.beam > 1) me.beam = -1 }
            me.since += step; values.age += step; me.t += step; if (me.lively && (me.wait -= step) < 0) me.fire(); me.tick(step)
        }
    }
    Item {
        id: sheet; width: 1920; height: 1080; anchors.centerIn: parent; scale: me.zoom
        // only while something is wrong with the picture, it goes through one more shader
        layer.enabled: me.glitch > 0; layer.textureSize: Qt.size(Math.round(1920 * me.detail), Math.round(1080 * me.detail))
        layer.effect: ShaderEffect { fragmentShader: "shaders/disturb.frag.qsb"; property real t: me.t; property real power: me.glitch }
    }
    // the light of the scan
    ShaderEffect { visible: me.beam >= 0; width: 420 * me.zoom; height: parent.height; x: me.width / 2 + (me.beamX - 960) * me.zoom - width + 12 * me.zoom; fragmentShader: "shaders/beam.frag.qsb"; property real t: me.t; property size size: Qt.size(420, height / me.zoom) }
}
