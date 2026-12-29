import QtQuick
import "emblems.js" as Emblems
// One launcher icon: a steady "reactor" loop, plus play() for the pulse
Item {
    id: e
    property string icon: "orig-a"
    property real size: 48
    property bool idle: true     // keep running between pulses
    property real speed: 1
    property real glow: .8       // strength of the blue light, 0 = off
    property int fps: 30
    property real angle: 0
    property real beat: 0
    property int turns: 0
    property real since: 99      // seconds since the last pulse
    property double last: 0
    readonly property bool moving: visible && (idle || since < 3)
    width: size; height: size
    function play() { turns = (turns + 1) % 6; since = 0; last = Date.now() }
    function step() {
        const now = Date.now(), d = Math.min(.1, (now - last) / 1000); last = now
        if (idle) { const v = speed * (hover.hovered ? 2.2 : 1); angle = (angle + d * 60 * v) % 25200; beat = (beat + d * 3.3 * v) % (20 * Math.PI) }
        since = Math.min(99, since + d); cv.requestPaint()
    }
    onMovingChanged: { last = Date.now(); cv.requestPaint() }
    onIconChanged: cv.requestPaint()
    onGlowChanged: cv.requestPaint()
    Timer { interval: 1000 / Math.max(5, e.fps); repeat: true; running: e.moving; onTriggered: e.step() }
    HoverHandler { id: hover }
    Canvas { id: cv; anchors.centerIn: parent; width: Math.ceil(e.size * 1.5); height: width
        onPaint: Emblems.draw(getContext("2d"), e.size, (width - e.size) / 2, e.icon, Emblems.state(e.angle, e.beat, e.turns, e.since), e.glow) }
}
