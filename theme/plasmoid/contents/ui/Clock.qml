import QtQuick
Item {
    id: c
    property string variant: "network"
    property date now: new Date()
    signal clicked()
    function pulse() { for (const t of [t1, t2, t3, t4]) t.decode() }
    Theme { id: th }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { const d = new Date(); if (c.variant === "boot" || d.getMinutes() !== c.now.getMinutes() || d.getDate() !== c.now.getDate()) c.now = d } }
    readonly property string hm: Qt.formatTime(now, "HH:mm")
    readonly property string date: Qt.formatDate(now, "MM/dd")
    implicitWidth: variant === "boot" ? 150 : arrowRow.implicitWidth + 42
    implicitHeight: 53
    Arrow { visible: c.variant !== "boot"; fill: c.variant === "target" ? th.alert : "white"; width: parent.width; height: 46; anchors.verticalCenter: parent.verticalCenter
        Row { id: arrowRow; x: 27; height: parent.height; spacing: 8
            T { id: t1; text: c.hm; px: 24; ink: c.variant === "target" ? "white" : th.ink; height: parent.height }
            T { id: t2; text: c.date; px: 14; font.bold: c.variant === "target"; ink: c.variant === "target" ? "white" : th.ink; height: parent.height } } }
    Item { visible: c.variant === "boot"; width: 150; height: 53; anchors.verticalCenter: parent.verticalCenter
        Rectangle { x: 34; width: 64; height: 5; color: "white" }
        Rectangle { y: 7; width: 140; height: 29; color: "white"; T { id: t3; anchors.centerIn: parent; text: Qt.formatTime(c.now, "HH:mm:ss"); px: 23; ink: th.ink } }
        Rectangle { x: 20; y: 38; width: 130; height: 15; color: th.cyan; T { id: t4; anchors.centerIn: parent; text: Qt.formatDate(c.now, "yyyy-MM-dd"); px: 12; font.family: th.mono; font.bold: false; ink: th.ink } } }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: c.clicked() }
}
