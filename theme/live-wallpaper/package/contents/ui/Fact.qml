import QtQuick
// A small label with its value: label left, value right
Item {
    property string label
    property alias say: value.say
    property alias panel: value.panel
    property alias px: value.px
    property color mark: "transparent"
    height: 24
    Rectangle { width: 10; height: 10; anchors.verticalCenter: parent.verticalCenter; color: parent.mark; visible: color.a > 0 }
    Text { x: parent.mark.a > 0 ? 17 : 0; anchors.verticalCenter: parent.verticalCenter; text: parent.label; color: "#b0ffffff"; font { family: "Adwaita Mono"; pixelSize: 15 } }
    Figure { id: value; anchors { right: parent.right; verticalCenter: parent.verticalCenter } px: 18 }
}
