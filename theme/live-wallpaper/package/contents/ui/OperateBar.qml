import QtQuick
// The way back from the web page to the desktop. It hides at the top edge and comes out when the pointer gets there.
Item {
    id: me
    signal done()
    anchors { top: parent?.top; horizontalCenter: parent?.horizontalCenter }
    width: 300; height: edge.hovered || hello.running ? 54 : 6
    onVisibleChanged: if (visible) hello.restart()
    Timer { id: hello; interval: 4000 }
    HoverHandler { id: edge }
    Rectangle {
        width: label.implicitWidth + 36; height: 34; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height > 10 ? 12 : -40; color: tap.containsMouse ? "#12c8f4" : "white"
        Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Text { id: label; anchors.centerIn: parent; text: "結束操作，回到桌面"; color: "#050708"; font.bold: true; font.pixelSize: 14 }
        MouseArea { id: tap; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: me.done() }
    }
}
