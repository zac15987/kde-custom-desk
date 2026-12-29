import QtQuick
import QtQuick.Effects
// Short colour-split glitch drawn over any item. Costs nothing while idle.
Item {
    id: g
    property Item target
    property int step: 0
    readonly property bool busy: step > 0
    function play() { if (target) step = 8 }
    Timer { interval: 45; repeat: true; running: g.busy; onTriggered: g.step-- }
    Loader {
        active: g.busy; anchors.fill: parent
        sourceComponent: Item {
            readonly property var dx: [0, 0, 2, -3, 5, -6, 3, -4, 7]
            MultiEffect { source: g.target; anchors.fill: parent; anchors.leftMargin: parent.dx[g.step]; anchors.rightMargin: -parent.dx[g.step]; colorization: 1; colorizationColor: "#12c8f4"; brightness: .3; opacity: g.step % 3 ? .75 : 0 }
            MultiEffect { source: g.target; anchors.fill: parent; anchors.leftMargin: -parent.dx[g.step]; anchors.rightMargin: parent.dx[g.step]; anchors.topMargin: 1; colorization: 1; colorizationColor: "#e0745c"; opacity: g.step % 2 ? .6 : 0 }
            Rectangle { width: parent.width + 10; x: -5; height: 2; y: parent.height * (8 - g.step) / 8; color: "#dbe9f0" }
        }
    }
}
