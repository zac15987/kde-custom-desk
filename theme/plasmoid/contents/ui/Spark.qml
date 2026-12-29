import QtQuick
Canvas {
    property var points: []
    property real ceiling: 0      // 0 = scale to the highest recent value
    property color tint: "white"
    property color fill: "transparent"
    onPointsChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"); c.reset()
        const n = points.length; if (n < 2) return
        const top = ceiling > 0 ? ceiling : Math.max(1, ...points)
        const X = i => i * width / (n - 1), Y = i => height - 2 - Math.min(1, points[i] / top) * (height - 4)
        c.beginPath(); c.moveTo(0, Y(0)); for (let i = 1; i < n; i++) c.lineTo(X(i), Y(i))
        c.strokeStyle = tint; c.lineWidth = 1.8; c.lineJoin = "round"; c.stroke()
        c.lineTo(width, height); c.lineTo(0, height); c.closePath(); c.fillStyle = fill; c.fill()
    }
}
