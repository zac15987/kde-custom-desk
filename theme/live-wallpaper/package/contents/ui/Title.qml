import QtQuick
// The big title. It is the same lettering as on the wallpaper; now and then, when touched, or when a click passes, it tears for a moment.
Item {
    id: me
    required property var scene
    required property string kind
    property real power: 0
    property real wait: 5
    readonly property bool touched: scene.near > .3 && Math.abs(scene.pointer.x - 960) < letters.wide[0] / 2 && Math.abs(scene.pointer.y - (y + height * .47)) < height * .33
    onTouchedChanged: if (touched) hit(.6)
    function hit(strength) { power = Math.max(power, strength) }
    x: letters.area[0]; y: letters.area[1]; width: letters.area[2]; height: letters.area[3]
    Lettering { id: letters; x: 0; y: 0; kind: me.kind; part: "title"; words: me.scene.words; art: me.scene.art; detail: me.scene.detail; film: true }
    ShaderEffectSource { id: source; sourceItem: letters; hideSource: true; visible: false; textureSize: Qt.size(Math.round(me.width * me.scene.detail), Math.round(me.height * me.scene.detail)) }
    ShaderEffect {
        anchors.fill: parent; fragmentShader: "shaders/tear.frag.qsb"
        property var words: source
        property real t: me.scene.t
        property real power: me.power
        property real near: me.scene.near
        property point pointer: Qt.point(me.scene.pointer.x - me.x, me.scene.pointer.y - me.y)
        property size size: Qt.size(me.width, me.height)
    }
    Connections { target: me.scene
        function onTick(step) {
            if (me.power > 0) me.power = me.power < .02 ? 0 : me.power * Math.exp(-step * 6)
            if ((me.wait -= step) < 0) { me.wait = 6 + 7 * Math.random(); me.hit(.35 + .4 * Math.random()) }
            const r = me.scene.ring; if (r.w > 0 && Math.abs(Math.hypot(r.x - 960, r.y - me.y - me.height * .47) - r.z) < 60) me.hit(r.w)
        } }
}
