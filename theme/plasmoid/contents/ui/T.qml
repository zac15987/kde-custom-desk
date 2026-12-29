import QtQuick
Text {
    id: t
    property int px: 15
    property string noise: ""
    property int ticks: 0
    font.pixelSize: px
    font.family: "Liberation Sans"
    font.bold: true
    color: noise ? "transparent" : ink
    property color ink: "white"
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
    // "decode" effect: random characters that settle from left to right; the layout keeps the real text's width
    function decode() { ticks = 9 }
    Timer { interval: 45; repeat: true; running: t.ticks > 0; onTriggered: {
        t.ticks--; const s = t.text, n = Math.ceil(s.length * (1 - t.ticks / 9)); let o = s.slice(0, n)
        for (let i = n; i < s.length; i++) o += s[i] === " " ? " " : "01#/<>X%A7E_"[Math.floor(Math.random() * 12)]
        t.noise = t.ticks ? o : "" } }
    Text { visible: t.noise !== ""; anchors.fill: parent; clip: true; text: t.noise; font: t.font; color: t.ink; textFormat: Text.PlainText; verticalAlignment: Text.AlignVCenter }
}
