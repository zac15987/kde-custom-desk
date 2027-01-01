import QtQuick
import "scenes.js" as Scenes
// Breaking in: the city is being scanned, data runs along the mesh, and the mesh reaches for the pointer. A click sends a wave from the nearest node through everything it is linked to; the events do the same and more at random moments.
Scene {
    id: me
    readonly property var base: Scenes.network.nodes
    readonly property var keys: Object.keys(base)
    readonly property var edges: Scenes.network.edges
    readonly property var names: ({ k: "SESSION", r: "PIPEWIRE", d: "KWIN", m: "POLKIT", e: "DBUS", c: "PLASMA", i: "NETWORK", n: "SYSTEMD", p: "WAYLAND", t: "UDEV", g: "PORTAL", j: "BLUETOOTH" })
    readonly property var cable: Scenes.network.cable
    readonly property real slope: Math.atan2(cable[1][1] - cable[0][1], cable[1][0] - cable[0][0])
    property var at: base            // where the nodes are now
    property var close: []           // the nodes nearest to the pointer: [key, distance]
    property var reach: ({})         // how far every node is from where the last wave began, along the lines
    property real front: -1          // how far the wave has come
    property real quiet: 4           // seconds until the next one that comes by itself
    property real travel: 0          // the way the data on the cable has gone
    property real flow: 0
    readonly property real speed: 1500
    property real burst: 0           // 1..0: a load of data on the cable
    property real dark: 0            // 1..0: districts without power
    property string victim           // the node that is being broken into
    property real victimAge: 99
    property var later: []           // [seconds, what]: things an event does a moment after it began
    function strike(a, b) { bolts.itemAt(spare = (spare + 1) % 4).strike(at[a][0], at[a][1], at[b][0], at[b][1]) }
    property int spare: 0
    function inside(k) { const p = base[k]; return p[0] > 150 && p[0] < 1770 && p[1] > 110 && p[1] < 960 && !(p[0] > 400 && p[0] < 1520 && p[1] > 430 && p[1] < 670) }
    function breach(k) {   // its neighbours discharge into it, then it opens and the wave starts there
        victim = k; victimAge = 0; const near_ = edges.filter(e => e[0] === k || e[1] === k).map(e => e[0] === k ? e[1] : e[0])
        near_.slice(0, 4).forEach((n, i) => later.push([.25 + i * .16, () => strike(n, k)])); later.push([1, () => { wave_(k); title.hit(.5) }])
    }
    function wave_(k) { wave(at[k][0], at[k][1]); run(k) }
    onHappened: kind => {
        const seen = keys.filter(inside), any = () => seen[Math.floor(Math.random() * seen.length)]
        if (kind === "pulse") { wave_(any()); title.hit(.8) }
        if (kind === "surge") breach(any())
        if (kind === "intake") { burst = 1; run("m"); later.push([.9, () => title.hit(.6)]) }
        if (kind === "scan") later.push([.85, () => title.hit(.8)])
        if (kind === "blackout") { dark = 1; title.hit(1); later.push([1.6, () => wave_(any())]) }
    }

    function run(from) {
        const N = base, D = { [from]: 0 }, len = (a, b) => Math.hypot(N[a][0] - N[b][0], N[a][1] - N[b][1])
        for (let k = 0; k < keys.length; k++) { let same = true; for (const [a, b] of edges) for (const [x, y] of [[a, b], [b, a]]) if (x in D && !(D[y] <= D[x] + len(x, y))) { D[y] = D[x] + len(x, y); same = false } if (same) break }
        reach = D; front = 0; quiet = 8 + 5 * Math.random()
    }
    function nearest(x, y) { return keys.map(k => [k, Math.hypot(at[k][0] - x, at[k][1] - y)]).sort((a, b) => a[1] - b[1]) }
    onTapped: (x, y) => run(nearest(x, y)[0][0])
    onTick: step => {
        const p = pointer, now = {}; let i = 0
        for (const k in base) { i++; const x = base[k][0] + 8 * Math.sin(t * .5 + i * 2.1), y = base[k][1] + 7 * Math.cos(t * .43 + i * 1.7), d = Math.hypot(p.x - x, p.y - y), pull = near * .24 * Math.exp(-d * d / 60000); now[k] = [x + (p.x - x) * pull, y + (p.y - y) * pull] }
        at = now; close = near > .02 ? nearest(p.x, p.y).slice(0, 4) : []
        flow += (readings.traffic - flow) * (1 - Math.exp(-step * 1.5)); travel += step * (190 + 900 * flow + 1300 * burst)
        if (front >= 0) { front += step * speed; if (front > 6000) front = -1 }
        if ((quiet -= step) < 0 && since > 3) run("m")
        if (later.length) { const now = []; later = later.filter(v => (v[0] -= step) > 0 || !now.push(v[1])); now.forEach(f => f()) }
        burst = Math.max(0, burst - step / 2.6); dark = Math.max(0, dark - step / 2.4); victimAge += step
    }

    ShaderEffect {
        anchors.fill: parent; fragmentShader: "shaders/city.frag.qsb"
        property var city: Image { source: me.art + "network-first.jpg"; visible: false; asynchronous: true }
        property real t: me.t
        property real near: me.near
        property real beam: me.beamX
        property real dark: me.dark > .85 ? (1 - me.dark) / .15 : me.dark / .85
        property point pointer: me.pointer
        property vector4d ring: me.ring
    }
    component Strip: ShaderEffect {
        property real x0; property real y0; property real x1; property real y1
        property real span: Math.max(1, Math.hypot(x1 - x0, y1 - y0))
        readonly property real turn: Math.atan2(y1 - y0, x1 - x0)
        property vector2d slope: Qt.vector2d(Math.cos(turn), Math.sin(turn))
        property real level: y0
        property real t: me.t
        property real flow: Math.min(1, me.flow + me.burst)
        x: x0; y: y0 - height / 2; width: span; height: 44; transformOrigin: Item.Left; rotation: turn * 180 / Math.PI
    }
    component Link: Strip {
        fragmentShader: "shaders/link.frag.qsb"
        property real thick: 1
        property real strength: 1
        property real seed: 0
        property real wave: -1
        property real lit: 0
    }
    Strip {
        x0: me.cable[0][0]; y0: me.cable[0][1]; x1: me.cable[1][0]; y1: me.cable[1][1]; height: 120; fragmentShader: "shaders/cable.frag.qsb"
        property real travel: me.travel
        property real wave: me.front < 0 || me.ringAge < 4 ? -1 : (me.front - (me.reach.m ?? 0)) * 1.6
    }
    Repeater {
        model: me.edges
        Link {
            required property var modelData
            required property int index
            readonly property bool turned: (me.reach[modelData[1]] ?? 0) < (me.reach[modelData[0]] ?? 0)   // the wave enters at the nearer end
            readonly property string a: modelData[turned ? 1 : 0]
            readonly property string b: modelData[turned ? 0 : 1]
            x0: me.at[a][0]; y0: me.at[a][1]; x1: me.at[b][0]; y1: me.at[b][1]
            thick: modelData[2]; strength: modelData[3]; seed: (index * .618) % 1
            wave: me.front < 0 ? -1 : me.front - (me.reach[a] ?? 1e9)
            lit: me.near * Math.exp(-Math.hypot((x0 + x1) / 2 - me.pointer.x, (y0 + y1) / 2 - me.pointer.y) / 220)
        }
    }
    // the pointer becomes a node of its own
    Repeater {
        model: 4
        Link {
            required property int index
            readonly property var to: me.close[index]
            readonly property real k: to ? me.near * Math.max(0, 1 - to[1] / 420) : 0
            visible: k > .01
            x0: to ? me.at[to[0]][0] : 0; y0: to ? me.at[to[0]][1] : 0; x1: me.pointer.x; y1: me.pointer.y; thick: 1.8; strength: Math.min(1, k * 1.8); seed: index * .23 + .1; flow: 1; lit: k; opacity: Math.min(1, k * 4)
        }
    }
    Repeater {
        model: me.keys
        Item {
            id: node
            required property string modelData
            readonly property real since: me.front < 0 ? 9 : (me.front - (me.reach[modelData] ?? 1e9)) / me.speed
            readonly property bool first: me.close.length > 0 && me.close[0][0] === modelData && me.close[0][1] < 170
            x: me.at[modelData][0]; y: me.at[modelData][1]
            Rectangle { readonly property real s: 7 + (node.since > 0 && node.since < .5 ? 7 * (1 - node.since * 2) : 0) + (node.first ? 3 : 0); x: -s / 2; y: -s / 2; width: s; height: s; radius: node.first ? 0 : s / 2; color: node.first || node.since > 0 && node.since < .3 ? "white" : "#18a8ee" }
            Rectangle { readonly property real u: node.since / .7; visible: u > 0 && u < 1; readonly property real s: 12 + 90 * (1 - Math.pow(1 - u, 3)); x: -s / 2; y: -s / 2; width: s; height: s; radius: s / 2; color: "transparent"; border.width: 2; border.color: "#12c8f4"; opacity: visible ? 1 - u : 0 }
        }
    }
    Image { anchors.fill: parent; source: me.art + "network-ink.png"; asynchronous: true }
    // the node that is being broken into: brackets close in, then it is open
    Item {
        id: target; readonly property real a: me.victimAge; readonly property bool open: a > 1; visible: me.victim !== "" && a < 3.6; opacity: a > 3 ? (3.6 - a) / .6 : a < .12 ? .4 : 1
        x: me.victim ? me.at[me.victim][0] : 0; y: me.victim ? me.at[me.victim][1] : 0; readonly property real r: 24 + 150 * Math.pow(1 - Math.min(1, a / .8), 3)
        Repeater { model: 4; Item { required property int index; readonly property int sx: index % 2 ? 1 : -1; readonly property int sy: index > 1 ? 1 : -1
            Rectangle { color: target.open ? "#12c8f4" : "white"; width: 14; height: 3; x: parent.sx * target.r - (parent.sx > 0 ? width : 0); y: parent.sy * target.r - (parent.sy > 0 ? height : 0) }
            Rectangle { color: target.open ? "#12c8f4" : "white"; width: 3; height: 14; x: parent.sx * target.r - (parent.sx > 0 ? width : 0); y: parent.sy * target.r - (parent.sy > 0 ? height : 0) } } }
        Rectangle { readonly property real f: target.a - 1; visible: f > 0 && f < .8; width: 48 + 260 * f; height: width; x: -width / 2; y: -width / 2; color: "transparent"; border.width: 2; border.color: "#12c8f4"; opacity: 1 - f / .8 }
        Row { readonly property bool leftward: target.x > 1450; visible: target.a > .3; x: leftward ? -width - 34 : 34; y: -16
            Rectangle { color: "white"; height: 32; width: who.implicitWidth + 18; Text { id: who; anchors.centerIn: parent; text: me.settle(me.victim === "c" ? "PLASMA" : me.names[me.victim] || "NODE " + me.victim.toUpperCase() + "7", (target.a - .3) / .4); color: "#050708"; font { family: "Hack"; bold: true; pixelSize: 19 } } }
            Rectangle { color: target.open ? "#12c8f4" : "#0b1216"; height: 32; width: say.implicitWidth + 18; Text { id: say; anchors.centerIn: parent; text: target.open ? me.settle("LINKED", (target.a - 1) / .25) : Math.round(100 * Math.min(1, target.a)) + "%"; color: target.open ? "#050708" : "white"; font { family: "Hack"; bold: true; pixelSize: 17 } } } }
    }
    Title { id: title; scene: me; kind: "network" }
    Repeater { id: bolts; model: 4; Bolt { scene: me } }
    // brackets and a label on the node that has been caught, above the title
    Item {
        id: caught
        readonly property string key: me.close.length && me.close[0][1] < 170 ? me.close[0][0] : ""
        property string last: ""
        property real age: 0
        readonly property string name: !last ? "" : last === "c" ? String(me.words.title || "PLASMA").toUpperCase() : me.names[last] || "NODE 0x" + (last.charCodeAt(0) * 37 % 256).toString(16).toUpperCase().padStart(2, "0")
        readonly property string value: last === "i" ? me.readings.size(me.readings.down) + "/s" : last === "n" ? "CPU " + Math.round(me.readings.cpu * 100) + "%" : last === "k" ? "MEM " + Math.round(me.readings.memory * 100) + "%" : "LINKED"
        readonly property bool leftward: last ? me.at[last][0] > 1560 : false
        readonly property bool below: last ? me.at[last][1] < 190 : false
        onKeyChanged: if (key) { last = key; age = 0 }
        Connections { target: me; function onTick(step) { caught.age += step } }
        visible: !!last && (!!key || opacity > .02); opacity: key ? me.near : 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
        x: last ? me.at[last][0] : 0; y: last ? me.at[last][1] : 0
        readonly property real open: 1 - Math.pow(1 - Math.min(1, age / .22), 3)
        Repeater { model: 4
            Item { required property int index; readonly property real r: 46 - 26 * caught.open; readonly property int sx: index % 2 ? 1 : -1; readonly property int sy: index > 1 ? 1 : -1
                Rectangle { color: "white"; width: 9; height: 2.5; x: parent.sx * parent.r - (parent.sx > 0 ? width : 0); y: parent.sy * parent.r - (parent.sy > 0 ? height : 0) }
                Rectangle { color: "white"; width: 2.5; height: 9; x: parent.sx * parent.r - (parent.sx > 0 ? width : 0); y: parent.sy * parent.r - (parent.sy > 0 ? height : 0) } } }
        Row {
            x: caught.leftward ? -width - 30 : 30; y: caught.below ? 14 : -40; layoutDirection: caught.leftward ? Qt.RightToLeft : Qt.LeftToRight
            Rectangle { color: "white"; height: 26; width: tag.implicitWidth + 16; Text { id: tag; anchors.centerIn: parent; text: me.settle(caught.name, caught.age / .28); color: "#050708"; font { family: "Hack"; bold: true; pixelSize: 17 } } }
            Rectangle { color: "#12c8f4"; height: 26; width: state.implicitWidth + 14; visible: caught.age > .16; Text { id: state; anchors.centerIn: parent; text: caught.value; color: "#050708"; font { family: "Hack"; bold: true; pixelSize: 13 } } }
        }
    }
    // text that settles from random characters
    function settle(s, k) { return k >= 1 ? s : [...s].map((h, i) => i < s.length * k ? h : "01#/<>X%A7E_KRV"[Math.floor(Math.random() * 15)]).join("") }

}
