import QtQuick
Canvas {
    property real value: 0
    property color tint: "#12c8f4"
    width: 34; height: 34
    Behavior on value { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
    onValueChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"); c.reset(); c.lineWidth = 5
        const r = width / 2 - 3
        c.strokeStyle = "#3a4650"; c.beginPath(); c.arc(width/2, height/2, r, 0, 2*Math.PI); c.stroke()
        c.strokeStyle = tint; c.beginPath(); c.arc(width/2, height/2, r, -Math.PI/2, -Math.PI/2 + 2*Math.PI*Math.min(1, value/100)); c.stroke()
    }
}
