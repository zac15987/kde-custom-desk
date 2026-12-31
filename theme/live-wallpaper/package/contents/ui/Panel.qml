import QtQuick
// One panel of the boot scene. hit() makes it answer to an event: the head flashes, the brackets jump, the figures are read again. restart() lets it go dark first.
Item {
    id: me
    required property var scene
    property string title
    property string note
    property int nr
    default property alias parts: inside.data
    property real heat: 0            // 1..0 after a hit
    property real scramble: 0        // 1..0: figures are being read again
    property real dark: 0            // seconds it stays off
    property bool passed: true
    readonly property bool hot: scene.near > .3 && scene.pointer.x > x && scene.pointer.x < x + width && scene.pointer.y > y && scene.pointer.y < y + height
    property real hover: 0
    readonly property color cyan: "#12c8f4"
    function hit(power) { heat = Math.max(heat, power); if (power > .5) scramble = 1 }
    function restart(delay) { dark = delay }
    Connections { target: me.scene
        function onTick(step) {
            if (me.dark > 0 && (me.dark -= step) <= 0) { me.dark = 0; me.hit(1) }
            if (me.heat > 0) me.heat = me.heat < .01 ? 0 : me.heat * Math.exp(-step * 2.6)
            if (me.scramble > 0) me.scramble = Math.max(0, me.scramble - step / .4)
            me.hover += ((me.hot ? 1 : 0) - me.hover) * (1 - Math.exp(-step * 12)); if (me.hover < .004) me.hover = 0
            const s = me.scene, x = me.x + me.width / 2, y = me.y + me.height / 2, r = s.ring
            if (r.w > .05 && Math.abs(Math.hypot(r.x - x, r.y - y) - r.z) < 60 || s.beam >= 0 && Math.abs(s.beamX - x) < 60) { if (!me.passed) { me.passed = true; me.hit(.9) } } else me.passed = false
        } }
    // off, then two flickers, then on
    opacity: dark > .16 ? 0 : dark > .11 ? .6 : dark > .06 ? .1 : dark > 0 ? .7 : 1
    Rectangle { anchors.fill: parent; color: "#e6030506"; border.width: 1; border.color: Qt.rgba(1 - .93 * me.heat, 1 - .22 * me.heat, 1 - .04 * me.heat, .4 + .6 * me.heat) }
    Rectangle { anchors.fill: parent; color: me.cyan; opacity: .13 * me.heat }
    Rectangle {
        id: head; width: parent.width; height: 28; color: Qt.rgba(.95 - .88 * tint, .955 - .17 * tint, .965 - .005 * tint, 1); readonly property real tint: Math.min(1, me.heat * 1.2 + me.hover)
        Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: me.title; color: "#050607"; font { family: "Adwaita Mono"; bold: true; pixelSize: 18; letterSpacing: 1 } }
        Text { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: parent.width * .62; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; text: me.note; color: "#050607"; font { family: "Adwaita Mono"; pixelSize: 14 } }
    }
    // a light runs down through the panel after a hit
    Rectangle { visible: me.heat > .08; x: 1; width: parent.width - 2; height: 46; y: 28 + (parent.height - 74) * (1 - me.heat); opacity: me.heat * .5; gradient: Gradient { GradientStop { position: 0; color: "#0012c8f4" } GradientStop { position: 1; color: "#12c8f4" } } }
    Item { id: inside; y: 28; width: parent.width; height: parent.height - 28 }
    Repeater { model: 4   // brackets
        Item { required property int index; readonly property bool r: index % 2; readonly property bool b: index > 1; readonly property real gap: 6 + 14 * me.heat - 2 * me.hover; x: r ? me.width + gap : -gap; y: b ? me.height + gap : -gap
            Rectangle { color: me.hover > .5 || me.heat > .1 ? me.cyan : "#b3ffffff"; width: 16; height: 2; x: parent.r ? -16 : 0; y: parent.b ? -2 : 0 } Rectangle { color: me.hover > .5 || me.heat > .1 ? me.cyan : "#b3ffffff"; width: 2; height: 16; x: parent.r ? -2 : 0; y: parent.b ? -16 : 0 } } }
}
