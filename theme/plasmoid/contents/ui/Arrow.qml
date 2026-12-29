import QtQuick
import QtQuick.Shapes
Shape {
    id: s
    property color fill: "white"
    property real tip: 15
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: -1; fillColor: s.fill
        startX: s.tip; startY: 0
        PathLine { x: s.width; y: 0 } PathLine { x: s.width; y: s.height } PathLine { x: s.tip; y: s.height } PathLine { x: 0; y: s.height / 2 } PathLine { x: s.tip; y: 0 }
    }
}
