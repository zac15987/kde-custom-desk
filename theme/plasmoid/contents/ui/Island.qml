import QtQuick
import QtQuick.Shapes
// One translucent plate. The pattern stays put in panel coordinates, so a growing plate uncovers it.
Item {
    id: p
    property string variant
    property real cut: 12       // size of the clipped corners
    property bool mirror: false // right-hand plate
    property real wave: -999
    property real merged: 0
    property real opaque: .76
    property real span: 0       // panel width
    property alias packets: pk
    readonly property bool bar: merged === 1
    Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        transform: Scale { origin.x: p.width / 2; xScale: p.mirror ? -1 : 1 }
        ShapePath { strokeWidth: p.bar ? -1 : 1; strokeColor: "#8856636d"; fillColor: Qt.rgba(.028, .036, .044, p.opaque)
            startX: 0; startY: 0
            PathLine { x: p.width - p.cut; y: 0 } PathLine { x: p.width; y: p.cut } PathLine { x: p.width; y: p.height }
            PathLine { x: p.cut; y: p.height } PathLine { x: 0; y: p.height - p.cut } PathLine { x: 0; y: 0 } } }
    Item { id: view; clip: true; x: p.mirror ? p.cut : 0; width: Math.max(0, p.width - p.cut); height: p.height
        Item { id: world; x: -p.x - view.x; width: p.span; height: p.height
            Repeater { model: Math.ceil(p.span / 480); Image { required property int index; x: index * 480; width: 480; height: p.height; source: Qt.resolvedUrl("img/pattern-" + p.variant + ".svg"); sourceSize: Qt.size(960, 112); fillMode: Image.Stretch } }
            Packets { id: pk; visible: p.variant !== "boot"; variant: p.variant; anchors.fill: parent }
            Rectangle { x: p.wave - 120; width: 120; height: parent.height; visible: p.wave > -100; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: "#5512c8f4" } } }
            Rectangle { x: p.wave; width: 2; height: parent.height; color: "#dbe9f0"; visible: p.wave > -100 } } }
    // accents
    Rectangle { visible: p.variant === "network"; x: p.mirror ? 0 : p.cut; width: parent.width - p.cut; height: 2; anchors.bottom: parent.bottom; color: "#12c8f4" }
    Rectangle { visible: p.variant === "boot"; x: p.mirror ? p.cut : 0; width: parent.width - p.cut; height: 2; color: "#dbe9f0" }
    Rectangle { visible: p.variant === "boot"; x: p.mirror ? p.cut : 0; y: 4; width: parent.width - p.cut; height: 1; color: "#12c8f4" }
    Rectangle { visible: !p.bar; width: 3; height: p.height * .42; anchors.bottom: parent.bottom; x: p.mirror ? 0 : p.width - 3; color: p.variant === "target" && p.mirror ? "#e0745c" : p.variant === "boot" ? "#dbe9f0" : "#12c8f4" }
}
