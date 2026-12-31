import QtQuick
// A discharge between two points; strike() lets it flash for a moment
ShaderEffect {
    id: me
    required property var scene
    property real x0; property real y0; property real x1; property real y1
    property real power: 0
    property real span: Math.max(1, Math.hypot(x1 - x0, y1 - y0))
    property real seed: 0
    property real t: scene.t
    function strike(a, b, c, d) { x0 = a; y0 = b; x1 = c; y1 = d; seed = Math.random() * 50; power = 1 }
    visible: power > 0; blending: true
    x: x0; y: y0 - height / 2; width: span; height: 150; transformOrigin: Item.Left; rotation: Math.atan2(y1 - y0, x1 - x0) * 180 / Math.PI
    fragmentShader: "shaders/bolt.frag.qsb"
    Connections { target: me.scene; enabled: me.power > 0; function onTick(step) { me.power = Math.max(0, me.power - step / .7) } }
}
