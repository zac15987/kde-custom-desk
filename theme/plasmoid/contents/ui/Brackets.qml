import QtQuick
// Four corner marks that snap onto their parent
Item {
    id: b
    property color tint: "#12c8f4"
    property bool loop: false
    anchors.fill: parent; opacity: 0
    function play() { snap.restart() }
    Repeater { model: 4
        Item { required property int index; width: 12; height: 12; rotation: index * 90
            x: index === 1 || index === 2 ? b.width - 14 : 2; y: index > 1 ? b.height - 14 : 2
            Rectangle { width: 12; height: 3; color: b.tint } Rectangle { width: 3; height: 12; color: b.tint } } }
    SequentialAnimation { id: snap; loops: b.loop ? Animation.Infinite : 1
        ParallelAnimation {
            NumberAnimation { target: b; property: "scale"; from: 1.7; to: 1; duration: 320; easing.type: Easing.OutBack }
            NumberAnimation { target: b; property: "rotation"; from: 45; to: 0; duration: 320; easing.type: Easing.OutCubic }
            NumberAnimation { target: b; property: "opacity"; from: 0; to: 1; duration: 140 } }
        PropertyAction { target: b; property: "opacity"; value: .2 } PauseAnimation { duration: 60 }
        PropertyAction { target: b; property: "opacity"; value: 1 } PauseAnimation { duration: 180 }
        NumberAnimation { target: b; property: "opacity"; to: 0; duration: 220 } }
}
