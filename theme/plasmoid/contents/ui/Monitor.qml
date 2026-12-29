import QtQuick
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.plasma5support as P5
Item {
    id: m
    property string variant: "network"
    property bool compact: false
    Theme { id: th }
    implicitWidth: row.implicitWidth; implicitHeight: 46
    component S: Sensors.Sensor { updateRateLimit: 1500 }
    S { id: cpu; sensorId: "cpu/all/usage" }
    S { id: temp; sensorId: "cpu/all/averageTemperature"; enabled: m.variant === "target" }
    S { id: down; sensorId: "network/all/download" }
    S { id: up; sensorId: "network/all/upload"; enabled: m.variant === "target" }
    S { id: used; sensorId: "memory/physical/used" }
    S { id: usedP; sensorId: "memory/physical/usedPercent" }
    S { id: total; sensorId: "memory/physical/total"; enabled: m.variant === "target" }
    property var hc: []
    property var hn: []
    Timer { interval: 1500; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { m.hc = m.hc.concat(num(cpu.value)).slice(-24); m.hn = m.hn.concat(num(down.value)).slice(-24) } }
    function num(v) { const n = Number(v); return isFinite(n) ? n : 0 }
    function size(v) { let n = num(v), u = ["B", "K", "M", "G", "T"], i = 0; while (n >= 1000 && i < 4) { n /= 1024; i++ } return (n < 10 && i > 1 ? n.toFixed(1) : Math.round(n)) + u[i] }
    // boxes light up one after another when the wave arrives
    property int lit: -1
    function pulse() { lit = 0; step.restart() }
    Timer { id: step; interval: 170; repeat: true; onTriggered: if (++m.lit > 2) { m.lit = -1; stop() } }
    readonly property string cpuT: Math.round(num(cpu.value)) + "%"
    readonly property string netT: size(down.value)
    readonly property string memT: (num(used.value) / 1073741824).toFixed(1) + "G"

    component Box: Rectangle {
        id: bx; property int nr; readonly property bool lit: m.lit === nr
        onLitChanged: if (lit) { bg1.play(); bb.play(); b1.decode(); b2.decode() }
        Brackets { id: bb; anchors.margins: -4 }
        property string pic; property string title; property string value
        default property alias extra: slot.data
        height: 46; width: inner.implicitWidth + 18; color: th.ink; border.width: 2; border.color: th.line
        Row { id: inner; anchors.centerIn: parent; spacing: 7
            Pic { id: bp; name: parent.parent.pic; anchors.verticalCenter: parent.verticalCenter; Glitch { id: bg1; target: bp; anchors.fill: parent } }
            Column { anchors.verticalCenter: parent.verticalCenter; width: 46
                T { id: b1; text: parent.parent.parent.title; px: 12; font.family: th.mono; font.bold: false; ink: th.cyan }
                T { id: b2; text: parent.parent.parent.value; px: 16 } }
            Item { id: slot; visible: !m.compact; width: 38; height: 34; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    component Card: Item {
        id: cd; property int nr; readonly property bool lit: m.lit === nr
        onLitChanged: if (lit) { cg.play(); cb.play(); ct.decode(); cv.decode(); cs.decode() }
        property string pic; property string title; property string value; property string sub
        default property alias extra: cslot.data
        width: m.compact ? 108 : 150; height: 53
        Rectangle { width: 38; height: 38; color: th.ink; border.width: 2; border.color: th.cyan; Pic { id: cp; name: parent.parent.pic; size: 23; anchors.centerIn: parent; Glitch { id: cg; target: cp; anchors.fill: parent } } Brackets { id: cb; tint: "white"; anchors.margins: -5 } }
        Rectangle { x: 38; width: ct.implicitWidth + 12; height: 16; color: th.cyan; T { id: ct; anchors.centerIn: parent; text: parent.parent.title; px: 12; font.family: th.mono; font.bold: false; ink: th.ink } }
        Rectangle { x: 38; y: 16; width: parent.width - 38; height: 22; color: "white"
            T { id: cv; x: 6; height: parent.height; text: parent.parent.value; px: 16; ink: th.ink }
            Item { id: cslot; visible: !m.compact; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } width: 48; height: 18 } }
        Rectangle { x: 38; y: 38; width: cs.implicitWidth + 12; height: 15; color: th.ink; T { id: cs; x: 6; height: parent.height; text: parent.parent.sub; px: 11; font.bold: false } }
    }
    component Gem: Row {
        id: gm; property int nr; readonly property bool lit: m.lit === nr
        onLitChanged: if (lit) { gg.play(); turn.restart(); gv.decode() }
        property string pic; property string value
        default property alias extra: gslot.data
        spacing: 8
        Item { width: 44; height: 44
            Rectangle { id: dia; anchors.centerIn: parent; width: 30; height: 30; rotation: 45; NumberAnimation on rotation { id: turn; running: false; from: 45; to: 225; duration: 700; easing.type: Easing.InOutBack } color: "#050607"; border.width: 2; border.color: th.soft; antialiasing: true }
            Pic { id: gp; name: parent.parent.pic; size: 20; anchors.centerIn: parent; Glitch { id: gg; target: gp; anchors.fill: parent } } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 3; width: 54
            T { id: gv; text: parent.parent.value; px: 16 }
            Item { id: gslot; width: 54; height: 14 } }
    }
    Component { id: networkView; Row { spacing: 6
        Box { nr: 0; pic: "cpu"; title: "CPU_"; value: m.cpuT; Donut { anchors.centerIn: parent; value: m.num(cpu.value) } }
        Box { nr: 1; pic: "net"; title: "NET_"; value: m.netT; Spark { anchors.fill: parent; points: m.hn; fill: "#1e5566" } }
        Box { nr: 2; pic: "mem"; title: "MEM_"; value: m.memT; Donut { anchors.centerIn: parent; value: m.num(usedP.value); tint: "white" } } } }
    Component { id: targetView; Row { spacing: 10
        Card { nr: 0; pic: "cpu"; title: "CPU_LOAD"; value: m.cpuT; sub: "溫度 / " + Math.round(m.num(temp.value)) + "°C"; Spark { anchors.fill: parent; points: m.hc; ceiling: 100; tint: th.ink } }
        Card { nr: 1; pic: "net"; title: "NET_LINK"; value: m.netT; sub: "上傳 / " + m.size(up.value); Spark { anchors.fill: parent; points: m.hn; tint: th.ink } }
        Card { nr: 2; pic: "mem"; title: "MEM_USED"; value: m.memT; sub: "全部 / " + (m.num(total.value) / 1073741824).toFixed(1) + "G"; Bar { anchors.verticalCenter: parent.verticalCenter; width: 48; height: 9; color: "#c9d2d8"; tint: th.ink; value: m.num(usedP.value) } } } }
    Component { id: bootView; Row { spacing: 10
        Gem { nr: 0; pic: "cpu"; value: m.cpuT; Bar { width: 54; y: 3; value: m.num(cpu.value) } }
        Gem { nr: 1; pic: "net"; value: m.netT; Spark { anchors.fill: parent; points: m.hn; tint: th.cyan } }
        Gem { nr: 2; pic: "mem"; value: m.memT; Bar { width: 54; y: 3; value: m.num(usedP.value); tint: "white" } } } }
    Loader { id: row; anchors.centerIn: parent; sourceComponent: m.variant === "network" ? networkView : m.variant === "target" ? targetView : bootView }
    P5.DataSource { id: exec; engine: "executable"; onNewData: source => disconnectSource(source) }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: exec.connectSource("plasma-systemmonitor") }
}
