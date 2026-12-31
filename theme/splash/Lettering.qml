import QtQuick
import "lettering.js" as Letters
// The words of one picture that people can change, at their place on the 1920 x 1080 sheet
Item {
    id: me
    required property string kind
    required property string part
    property var words: ({})
    property url art                 // the folder with the font
    property real detail: 1          // pixels per unit of the sheet
    property bool film: false        // as on the wallpaper, see draw()
    property bool drawn: false
    readonly property var area: Letters.PARTS[kind][part]
    readonly property var lines: Letters.lines(kind, part, words, face.name)
    // a long word gets smaller instead of leaving its place
    readonly property var sizes: lines.map((l, i) => Math.min(l[2], l[3] * 200 / Math.max(1, (i ? second : first).advanceWidth)))
    readonly property var wide: lines.map((l, i) => (i ? second : first).advanceWidth * sizes[i] / 200)
    readonly property var box: Letters.box(kind, part, wide)
    x: area[0]; y: area[1]; width: area[2]; height: area[3]
    FontLoader { id: face; source: me.kind === "target" ? "" : me.art + "title.ttf" }
    component Size: TextMetrics { property int at: 0; readonly property var line: me.lines[at] || ["", "Liberation Sans"]; text: line[0]; font.family: line[1].replace(/ bold$/, "") || "Liberation Sans"; font.bold: / bold$/.test(line[1]); font.pixelSize: 200 }
    Size { id: first }
    Size { id: second; at: 1 }
    onWideChanged: paper.requestPaint()
    onLinesChanged: paper.requestPaint()
    Canvas {
        id: paper
        width: Math.round(me.width * me.detail); height: Math.round(me.height * me.detail); scale: 1 / me.detail; transformOrigin: Item.TopLeft
        renderStrategy: Canvas.Immediate
        onPaint: if (me.kind === "target" || face.status !== FontLoader.Loading) { Letters.draw(getContext("2d"), me.kind, me.part, me.words, face.name, me.sizes, me.wide, me.detail, me.film); me.drawn = true }
    }
}
