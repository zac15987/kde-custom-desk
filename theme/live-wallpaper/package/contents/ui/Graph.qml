import QtQuick
// The last minute of one or two values (the second hangs below the line). It is painted once a second and slides in between.
Item {
    id: me
    required property var scene
    property var values: []
    property var under: null
    property real most: 1            // the value at the edge
    property bool marks: true        // lines at half and full height
    property color ink: "#12c8f4"
    readonly property real step: width / 60
    readonly property real f: Math.min(1, scene.readings.age)
    readonly property real mid: under ? height * .6 : height
    onValuesChanged: paper.requestPaint()
    onMostChanged: paper.requestPaint()
    Repeater { model: me.marks ? (me.under ? [0] : [0, .5]) : []; Rectangle { required property real modelData; y: Math.round(me.mid * modelData); width: me.width; height: 1; color: "#26ffffff" } }
    Repeater { model: me.marks ? 5 : 0; Rectangle { required property int index; x: me.width * (index + 1) / 6; width: 1; height: me.height; color: "#17ffffff" } }
    Item { anchors.fill: parent; clip: true
        Canvas {
            id: paper; readonly property real dots: me.scene.detail
            width: (me.width + me.step) * dots; height: me.height * dots; scale: 1 / dots; transformOrigin: Item.TopLeft; x: -me.step * me.f; renderStrategy: Canvas.Cooperative
            onPaint: { const c = getContext("2d"); c.reset(); c.scale(dots, dots)
                const draw = (q, y0, h, col, fill) => { if (q.length < 2) return; const x = i => me.width + me.step - (q.length - 1 - i) * me.step, y = v => y0 - h * Math.min(1, v / me.most)
                    c.beginPath(); c.moveTo(x(0), y0); q.forEach((v, i) => c.lineTo(x(i), y(v))); c.lineTo(x(q.length - 1), y0); c.closePath(); const g = c.createLinearGradient(0, y0 - h, 0, y0); g.addColorStop(0, `rgba(${fill},.5)`); g.addColorStop(1, `rgba(${fill},.08)`); c.fillStyle = g; c.fill()
                    c.beginPath(); q.forEach((v, i) => i ? c.lineTo(x(i), y(v)) : c.moveTo(x(i), y(v))); c.lineWidth = 2; c.lineJoin = "round"; c.strokeStyle = col; c.stroke() }
                draw(me.values, me.mid - 1, me.mid - 3, String(me.ink), [me.ink.r, me.ink.g, me.ink.b].map(v => Math.round(v * 255)).join(",")); if (me.under) draw(me.under, me.mid + 1, -(me.height - me.mid - 3), "#ffffff", "255,255,255") }
        } }
    Rectangle { y: me.mid - 1; width: me.width; height: 1; color: "#80ffffff" }
    // where it is now
    Rectangle { readonly property var q: me.values; readonly property real v: q.length > 1 ? q[q.length - 2] + (q[q.length - 1] - q[q.length - 2]) * me.f : 0; x: me.width - 4; y: me.mid - 1 - (me.mid - 3) * Math.min(1, v / me.most) - 4; width: 8; height: 8; color: "white"; visible: q.length > 1
        Rectangle { anchors.centerIn: parent; readonly property real u: me.scene.t % 1.4 / 1.4; width: 8 + 18 * u; height: width; color: "transparent"; border.color: me.ink; border.width: 1.5; opacity: 1 - u } }
}
