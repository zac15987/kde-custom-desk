import QtQuick
import QtQuick.Window
Image {
    property string name
    property real size: 22
    width: size; height: size
    sourceSize: Qt.size(size * Screen.devicePixelRatio, size * Screen.devicePixelRatio)
    source: Qt.resolvedUrl("img/" + name + ".svg")
}
