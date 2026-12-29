import QtQuick
import "img/net.js" as Net
// Little data packets that run along the network lines
Item {
    id: k
    property string variant: "network"
    function pt(i) { const n = Net.points.length; return variant === "network" ? [Net.points[i % n][0] + 480 * Math.floor(i / n), Net.points[i % n][1] * height / 60] : [i * 60, height / 2] }
    function play() { for (let i = 0; i < rep.count; i++) rep.itemAt(i).go(i) }
    Repeater { id: rep; model: 5
        Rectangle { id: r; property int at: 0; property int hops: 0
            width: 7; height: 7; color: index % 2 ? "white" : "#12c8f4"; opacity: 0; required property int index
            function go(i) { at = Math.floor(k.width / 60 * i / 5); hops = 7; const p = k.pt(at); x = p[0] - 3; y = p[1] - 3; opacity = 1; next() }
            function next() { if (hops-- <= 0) { opacity = 0; return } at++; const p = k.pt(at); ax.to = p[0] - 3; ay.to = p[1] - 3; mv.restart() }
            ParallelAnimation { id: mv; onFinished: r.next()
                NumberAnimation { id: ax; target: r; property: "x"; duration: 260 } NumberAnimation { id: ay; target: r; property: "y"; duration: 260 } } } }
}
