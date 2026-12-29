import QtQuick
// boot: shifting bars from the boot sequence. target: dot grid and crosses.
Item {
    id: d
    property string variant: "boot"
    signal pulse()
    implicitWidth: variant === "boot" ? 70 : 62; implicitHeight: 46
    Pic { visible: d.variant === "target"; anchors.centerIn: parent; name: "marks"; width: 60; height: 46; fillMode: Image.PreserveAspectFit; sourceSize: Qt.size(120, 92)
        Item { id: win; clip: true; width: 16; height: parent.height; x: -20; visible: x > -20 && x < 62
            Pic { x: -win.x; name: "marks-hot"; width: 60; height: 46; sourceSize: Qt.size(120, 92) }
            NumberAnimation on x { id: hot; running: false; from: -20; to: 64; duration: 800 } }
        Connections { target: d; function onPulse() { hot.restart() } } }
    Repeater {
        model: d.variant === "boot" ? [[0, 38, "white"], [12, 54, "white"], [2, 46, "#12c8f4"], [18, 26, "white"]] : []
        Rectangle { id: b; required property var modelData; required property int index
            x: modelData[0]; y: 1 + index * 12; width: modelData[1]; height: 9; color: modelData[2]
            SequentialAnimation { id: shift; loops: 3
                PauseAnimation { duration: b.index * 90 }
                PropertyAction { target: b; property: "x"; value: b.modelData[0] + 10 } PauseAnimation { duration: 110 }
                PropertyAction { target: b; property: "x"; value: Math.max(0, b.modelData[0] - 6) } PauseAnimation { duration: 110 }
                PropertyAction { target: b; property: "x"; value: b.modelData[0] } }
            Connections { target: d; function onPulse() { shift.restart() } } } }
}
