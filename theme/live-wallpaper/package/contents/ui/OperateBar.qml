import QtQuick
// The way back from the web page to the desktop. It hides at the top edge and comes out when the pointer gets there.
Item {
    id: me
    signal done()
    property bool picking: false     // stays, says how it works, and keeps away from the pointer
    property bool low: false
    anchors { top: parent?.top; horizontalCenter: parent?.horizontalCenter }
    width: picking ? label.implicitWidth + 40 : 300; height: picking || edge.hovered || hello.running ? 54 : 6
    anchors.topMargin: picking && !low && parent ? parent.height - 130 : 0
    onVisibleChanged: if (visible) hello.restart()
    Timer { id: hello; interval: 4000 }
    HoverHandler { id: edge }
    Rectangle {
        width: label.implicitWidth + 36; height: 34; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height > 10 ? 12 : -40; color: tap.containsMouse ? "#12c8f4" : "white"
        Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Text { id: label; anchors.centerIn: parent; text: me.picking ? "點一下就隱藏　滾輪：選大一點或小一點　Ctrl+Z：復原　Esc 或按這裡：完成" : "結束操作，回到桌面"; color: "#050708"; font.bold: true; font.pixelSize: 14 }
        MouseArea { id: tap; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: me.done() }
    }
}
