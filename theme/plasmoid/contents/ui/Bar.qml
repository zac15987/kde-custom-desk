import QtQuick
Rectangle {
    property real value: 0
    property color tint: "#12c8f4"
    color: "#39444c"; height: 6
    Rectangle { height: parent.height; width: parent.width * Math.min(1, parent.value / 100); color: parent.tint }
}
