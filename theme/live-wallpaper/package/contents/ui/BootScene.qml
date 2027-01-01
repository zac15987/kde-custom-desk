import QtQuick
// The boot picture as a machine that runs: the mark in the middle never stands still, the panels show this computer in the way monitors usually do
// (label, one large figure with its unit, the last minute as a graph), and every event starts in the mark and reaches the panels along the lines.
Scene {
    id: me
    readonly property int wide: 470
    readonly property int leftX: 104
    readonly property int rightX: 1346
    readonly property color cyan: "#12c8f4"
    readonly property var r: readings
    readonly property var boxes: [cpuBox, memoryBox, listBox, gpuBox, netBox, diskBox]
    readings.full: true
    // ---- the mark
    property vector4d turn: Qt.vector4d(0, 1, 0, 0)
    property real heading: 1
    property real pulseAge: 99
    property int spins: 0
    property real shift: 0           // turns added by pulses, in thirds
    property real beat: 0
    property real squeeze: 1
    property real flash: 0
    property real intake: 0
    property real power: 1
    property real dark: 0            // 1..0 after a blackout
    property real spark: 1
    property real load: 0
    property var cores: []
    readonly property var kernels: ({ pulse: "PULSE", surge: "SURGE", scan: "SCAN", intake: "INTAKE", glitch: "SIGNAL LOST", blackout: "BLACKOUT" })
    property string told: "READY"
    function pulse() { pulseAge = 0; spins++; later.push([.3, () => { wave(960, 392); title.hit(.7) }]) }
    property var later: []           // [seconds, what]: things an event does a moment after it began
    onTapped: (x, y) => { for (const b of boxes) if (x > b.x && x < b.x + b.width && y > b.y && y < b.y + b.height) { strike(b); return } if (Math.hypot(x - 960, y - 392) < 300) pulse() }
    function strike(b) {   // the mark discharges into a panel
        const left = b.x < 960, x = left ? b.x + b.width : b.x, y = b.y + b.height * (.3 + .4 * Math.random()), g = Math.atan2(y - 392, x - 960); flash = Math.max(flash, .5)
        bolts.itemAt(0).strike(960 + 236 * Math.cos(g), 392 + 236 * Math.sin(g), x, y); later.push([.12, () => { b.hit(1); bolts.itemAt(1).strike(x, b.y + 20, left ? b.x : b.x + b.width, b.y + b.height - 20) }])
    }
    onHappened: kind => {
        told = kernels[kind]
        if (kind === "pulse") pulse()
        if (kind === "surge") { const q = boxes.slice().sort(() => Math.random() - .5); for (let i = 0; i < 3; i++) later.push([i * .24, () => strike(q[i])]); title.hit(.5) }
        if (kind === "intake") { intake = 1; boxes.forEach((b, i) => later.push([i * .11, () => b.hit(.5)])); later.push([1.5, pulse]) }
        if (kind === "scan") { later.push([.85, () => title.hit(.8)]); later.push([.8, () => { flash = Math.max(flash, .6) }]) }
        if (kind === "blackout") { dark = 1; boxes.map(b => [Math.random(), b]).sort((a, b) => a[0] - b[0]).forEach(([v, b], i) => b.restart(.75 + i * .17)); title.hit(1); later.push([1.7, pulse]) }
    }
    onTick: step => {
        const ease = k => 1 - Math.exp(-step * k), near_ = near > .3 && here
        if (later.length) { const now = []; later = later.filter(v => (v[0] -= step) > 0 || !now.push(v[1])); now.forEach(f => f()) }
        load += (r.cpu - load) * ease(2)
        // squeeze, rebound, flash: the same movement as the icon in the panel
        pulseAge += step; const u = pulseAge, v = u - .3
        squeeze = u > 3 ? 1 : u < .3 ? 1 - .45 * u / .3 : 1 - .45 * Math.exp(-4.5 * v) * Math.cos(13 * v)
        flash = Math.max(flash * Math.exp(-step * 3.2), u > .3 && u < .4 ? 1 : 0); if (flash < .004) flash = 0
        const e = Math.min(1, u / 1.7), third = spins - 1 + (e < .5 ? 4 * e * e * e : 1 - Math.pow(-2 * e + 2, 3) / 2), add = spins ? (third - shift) * 2 * Math.PI / 3 * 2 : 0; if (spins) shift = third
        const speed = .32 + .5 * load + 1.6 * intake, want = Math.atan2(pointer.x - 960, 392 - pointer.y); let d = (want - heading) % (2 * Math.PI); if (d > Math.PI) d -= 2 * Math.PI; if (d < -Math.PI) d += 2 * Math.PI
        heading += near_ ? d * ease(5) : step * (.55 + load)
        turn = Qt.vector4d(turn.x + step * speed + add, turn.y - step * speed * .7 - add * .5, turn.z - step * .12, turn.w - step * .8)
        const b = t % 1.9 / 1.9; beat = Math.exp(-b * 6) + .6 * Math.exp(-Math.max(0, b - .16) * 7) * (b > .16 ? 1 : 0)
        intake = Math.max(0, intake - step / 1.6); if (dark > 0) { dark = Math.max(0, dark - step / 1.9); power = dark > .62 ? .06 : dark > .58 ? .7 : dark > .52 ? .15 : 1 } else power = 1
        // small things in between
        if ((spark -= step) < 0 && lively) { spark = .5 + 1.4 * Math.random(); const k = Math.floor(Math.random() * 7); if (k < 6) boxes[k].hit(.32); else title.hit(.25) }
        const now = r.each; if (now.length) cores = now.map((v, i) => { const c = cores[i] ?? 0; return c + (v - c) * ease(6) })
    }

    ShaderEffect {
        anchors.fill: parent; fragmentShader: "shaders/grid.frag.qsb"
        property var grid: Image { source: me.art + "boot.jpg"; visible: false; asynchronous: true }
        property real t: me.t
        property real near: me.near
        property real beam: me.beamX
        property real dark: me.power < 1 ? 1 - me.power : 0
        property point pointer: me.pointer
        property vector4d ring: me.ring
    }
    // the lines between the mark and the panels, with what runs along them
    Repeater {
        model: [[574, 235, 604, 700, 300], [574, 549, 604, 712, 500], [1346, 235, 1316, 1220, 300], [1346, 549, 1316, 1208, 500]]
        Item { id: lead; opacity: me.power; required property var modelData; required property int index
            readonly property var m: modelData
            readonly property real flat: Math.abs(m[2] - m[0])
            readonly property real rest: Math.hypot(m[3] - m[2], m[4] - m[1])
            readonly property real busy: index === 3 ? me.r.traffic : index === 0 ? me.load : .25
            function at(k) { const s = k * (flat + rest); if (s < flat) return Qt.point(m[0] + (m[2] - m[0]) * s / flat, m[1]); const v = (s - flat) / rest; return Qt.point(m[2] + (m[3] - m[2]) * v, m[1] + (m[4] - m[1]) * v) }
            Rectangle { x: Math.min(lead.m[0], lead.m[2]); y: lead.m[1] - .75; width: lead.flat; height: 1.5; color: "#80ffffff" }
            Rectangle { x: lead.m[2]; y: lead.m[1] - .75; width: lead.rest; height: 1.5; color: "#80ffffff"; transformOrigin: Item.Left; rotation: Math.atan2(lead.m[4] - lead.m[1], lead.m[3] - lead.m[2]) * 180 / Math.PI }
            Rectangle { x: lead.m[2] - 4; y: lead.m[1] - 4; width: 8; height: 8; color: me.cyan }
            Repeater { model: 5; Rectangle { required property int index; readonly property bool out: index % 2 && me.intake <= 0; readonly property real k: (me.t * (.35 + .5 * lead.busy + 1.2 * me.intake) + index * .2 + lead.index * .13) % 1; readonly property point at: lead.at(out ? 1 - k : k)
                visible: index < 2 + 3 * Math.max(lead.busy, me.intake); x: at.x - width / 2; y: at.y - width / 2; width: 5 + 3 * me.intake; height: width; color: out ? me.cyan : "white" } } }
    }
    ShaderEffect {
        x: 510 + 6 * me.near * (me.pointer.x - 960) / 960; y: -58 + 6 * me.near * (me.pointer.y - 392) / 540; width: 900; height: 900; fragmentShader: "shaders/emblem.frag.qsb"
        property var ink: Image { source: me.art + "boot-ink.png"; visible: false; asynchronous: true }
        property real t: me.t
        property real squeeze: me.squeeze
        property real flash: me.flash
        property real since: me.pulseAge
        property real beat: me.beat
        property real charge: me.charge
        property real intake: me.intake
        property real power: me.power
        property real heading: me.heading
        property vector4d turn: me.turn
    }

    // ---- the panels
    component Box: Panel { scene: me; width: me.wide }
    component Level: Rectangle {   // says so when something is nearly used up; not by colour alone
        property real of: 0
        visible: of >= .8; width: word.implicitWidth + 14; height: 22; color: of >= .92 ? "#ff4b4b" : "#ffb020"
        Text { id: word; anchors.centerIn: parent; text: parent.of >= .92 ? "▲ FULL" : "▲ HIGH"; color: "#050607"; font { family: "Adwaita Mono"; bold: true; pixelSize: 14 } } }
    component Big: Row { id: big; property real of: 0; property var panel; property real px: 76; property bool known: true
        Figure { panel: big.panel; px: big.px; say: big.known ? String(Math.round(big.of * 100)) : "--"; font.letterSpacing: -2 } Text { anchors.baseline: parent.children[0].baseline; leftPadding: 6; text: "%"; color: "#b0ffffff"; font { family: "Adwaita Mono"; pixelSize: big.px * .42 } } }
    component Bar: Rectangle { id: bar; property real of: 0; property color ink: me.cyan; property bool runs: true; height: 14; color: "#24ffffff"; clip: true
        Rectangle { id: full; height: parent.height; width: parent.width * Math.max(0, Math.min(1, bar.of)); color: bar.ink; clip: true; Behavior on width { SmoothedAnimation { duration: 700; velocity: -1 } }
            Rectangle { visible: bar.runs; width: 46; height: parent.height; x: (me.t * 170) % (bar.width + 160) - 60; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#00ffffff" } GradientStop { position: 1; color: "#b0ffffff" } } } } }
    component Small: Text { color: "#8cffffff"; font { family: "Adwaita Mono"; pixelSize: 14 } }
    function known(v) { return v !== undefined && v !== null && isFinite(Number(v)) }
    function pair(a, b) { const t = r.split(b), k = Math.pow(1024, ["B", "KiB", "MiB", "GiB", "TiB"].indexOf(t[1])), v = r.num(a) / k; return (v < 100 ? v.toFixed(1) : Math.round(v)) + " / " + t.join(" ") }

    Box { id: cpuBox; x: me.leftX; y: 70; height: 330; title: "CPU"; note: me.r.processor
        Big { x: 16; y: 2; of: me.load; panel: cpuBox }
        Level { x: 190; y: 20; of: me.load }
        Column { x: 278; y: 12; width: 176
            Fact { width: parent.width; label: "TEMP"; say: me.known(me.r.heat) ? Math.round(me.r.heat) + " °C" : "--"; panel: cpuBox }
            Fact { width: parent.width; label: "CLOCK"; say: me.known(me.r.clock) ? (me.r.clock / 1000).toFixed(2) + " GHz" : "--"; panel: cpuBox }
            Fact { width: parent.width; label: "LOAD"; say: me.known(me.r.load) ? Number(me.r.load).toFixed(2) : "--"; panel: cpuBox } }
        Graph { x: 16; y: 100; width: 438; height: 96; scene: me; values: me.r.past.cpu }
        Small { x: 16; y: 198; text: "60 s" } Small { x: 454 - width; y: 198; text: "now" }
        Small { x: 16; y: 222; color: "#b0ffffff"; text: me.r.threads + " THREADS" }
        Row { id: bars; x: 16; y: 244; spacing: me.r.threads > 32 ? 2 : 4; Repeater { model: me.r.threads
            Rectangle { required property int index; readonly property real v: me.cores[index] ?? 0; width: (438 - (me.r.threads - 1) * bars.spacing) / me.r.threads; height: 44; color: "#24ffffff"
                Rectangle { width: parent.width; height: Math.max(2, 44 * parent.v); anchors.bottom: parent.bottom; color: parent.v > .8 ? "white" : me.cyan } } } }
    }
    Box { id: memoryBox; x: me.leftX; y: 424; height: 250; title: "MEMORY"; note: me.known(me.r.total) ? me.r.size(me.r.total) : ""
        readonly property real all: Math.max(1, me.r.num(me.r.total))
        Big { x: 16; y: 0; px: 64; of: me.r.memory; panel: memoryBox }
        Level { x: 160; y: 16; of: me.r.memory }
        Column { x: 254; y: 12; width: 200
            Fact { width: parent.width; label: "USED"; say: me.r.size(me.r.used); panel: memoryBox; mark: me.cyan }
            Fact { width: parent.width; label: "AVAILABLE"; say: me.r.size(memoryBox.all - me.r.num(me.r.used)); panel: memoryBox; mark: "#38ffffff" }   // cache counts as available, it is given back when needed
            Fact { width: parent.width; label: "CACHE"; say: me.r.size(me.r.cache); panel: memoryBox } }
        Bar { x: 16; y: 98; width: 438; height: 32; of: me.r.num(me.r.used) / memoryBox.all }
        Repeater { model: 39; Rectangle { required property int index; x: 16 + (index + 1) * 438 / 40 - 1; y: 98; width: 2; height: 32; color: "#050607" } }
        Fact { x: 16; y: 148; width: 438; label: "SWAP"; say: me.r.num(me.r.swapTotal) > 0 ? me.pair(me.r.swap, me.r.swapTotal) : "OFF"; panel: memoryBox }
        Bar { x: 16; y: 178; width: 438; of: me.r.num(me.r.swap) / Math.max(1, me.r.num(me.r.swapTotal)); ink: "white" }
    }
    Box { id: listBox; x: me.leftX; y: 698; height: 308; title: "TOP PROCESSES"; note: "CPU"
        readonly property real most: Math.max(.02, ...me.r.processes.map(p => p.share))
        Repeater { model: 6
            Item { id: line; required property int index; readonly property var p: me.r.processes[index]; visible: !!p; x: 16; y: 10 + index * 44; width: 438; height: 40
                Figure { panel: listBox; width: 330; elide: Text.ElideRight; px: 18; font.bold: line.index < 1; say: me.programs ? line.p?.name ?? "" : "PROCESS " + (line.index + 1) }
                Figure { panel: listBox; anchors.right: parent.right; px: 18; say: ((line.p?.share ?? 0) * 100).toFixed(1) + " %" }
                Bar { y: 27; width: 438; height: 6; of: (line.p?.share ?? 0) / listBox.most; ink: line.index ? "#8fa3ad" : me.cyan; runs: line.index === 0 } } }
    }
    Box { id: gpuBox; x: me.rightX; y: 70; height: 330; title: "GPU"; note: many ? me.r.graphics.length + " DEVICES" : me.r.graphics[0]?.name ?? "NOT FOUND"
        readonly property bool many: me.r.graphics.length > 1
        Repeater { model: me.r.graphics.length
            Item { id: card; required property int index; readonly property var g: me.r.graphics[index] ?? ({}); y: index * 150; width: me.wide; height: gpuBox.many ? 150 : 300
                Rectangle { visible: card.index > 0; x: 16; width: 438; height: 1; color: "#40ffffff" }
                Figure { id: cardName; visible: gpuBox.many; x: 16; y: 10; px: 16; width: 280; elide: Text.ElideRight; panel: gpuBox; say: card.g.name ?? "" }
                Big { x: 16; y: gpuBox.many ? 26 : 2; px: gpuBox.many ? 56 : 76; of: card.g.usage ?? 0; known: !card.g.asleep; panel: gpuBox }
                Small { visible: !!card.g.asleep; x: 200; y: 58; text: "ASLEEP, NOT READ" }
                Graph { visible: !card.g.asleep; x: gpuBox.many ? 170 : 16; y: gpuBox.many ? 38 : 100; width: gpuBox.many ? 284 : 438; height: gpuBox.many ? 60 : 130; scene: me; values: me.r.past["gpu" + card.index] ?? [] }
                Fact { visible: !card.g.asleep; x: 16; y: gpuBox.many ? 108 : 244; width: 276; label: "VRAM"; say: me.known(card.g.total) ? me.pair(card.g.used, card.g.total) : "--"; panel: gpuBox }
                Fact { visible: !card.g.asleep; x: 318; y: gpuBox.many ? 108 : 244; width: 136; label: "TEMP"; say: me.known(card.g.heat) ? Math.round(card.g.heat) + " °C" : "--"; panel: gpuBox } } }
    }
    function nice(v) { v = Math.max(10240, v); const k = Math.pow(1024, Math.floor(Math.log2(v) / 10)), n = v / k; for (const s of [1, 2, 5, 10, 20, 50, 100, 200, 500, 1024]) if (n <= s) return s * k; return v }
    Box { id: netBox; x: me.rightX; y: 424; height: 250; title: "NETWORK"; note: "SCALE " + me.r.size(most) + "/s"
        readonly property real most: me.nice(Math.max(...me.r.past.down, ...me.r.past.up, 0))
        Repeater { model: 2
            Item { id: way; required property int index; readonly property var v: me.r.split(index ? me.r.up : me.r.down); x: 16 + index * 226
                Row { y: 8; spacing: 7; Rectangle { width: 10; height: 10; y: 5; color: way.index ? "white" : me.cyan } Small { color: "#b0ffffff"; text: way.index ? "▲ UPLOAD" : "▼ DOWNLOAD" } }
                Row { y: 22; Figure { id: rate; panel: netBox; px: 44; say: way.v[0]; font.letterSpacing: -1 } Text { anchors.baseline: rate.baseline; leftPadding: 8; text: way.v[1] + "/s"; color: "#b0ffffff"; font { family: "Adwaita Mono"; pixelSize: 19 } } } } }
        Graph { x: 16; y: 88; width: 438; height: 104; scene: me; values: me.r.past.down; under: me.r.past.up; most: netBox.most }
        Small { x: 16; y: 196; text: "60 s" } Small { x: 454 - width; y: 196; text: "now" }
    }
    Box { id: diskBox; x: me.rightX; y: 698; height: 308; title: "STORAGE"; note: me.known(me.r.diskTotal) ? me.r.size(me.r.diskTotal) : ""
        readonly property real share: me.r.num(me.r.diskUsed) / Math.max(1, me.r.num(me.r.diskTotal))
        readonly property real most: me.nice(Math.max(...me.r.past.read, ...me.r.past.write, 0))
        Big { x: 16; y: 0; px: 64; of: diskBox.share; panel: diskBox }
        Level { x: 160; y: 16; of: diskBox.share }
        Column { x: 254; y: 16; width: 200
            Fact { width: parent.width; label: "USED"; say: me.r.size(me.r.diskUsed); panel: diskBox }
            Fact { width: parent.width; label: "FREE"; say: me.r.size(me.r.num(me.r.diskTotal) - me.r.num(me.r.diskUsed)); panel: diskBox } }
        Bar { x: 16; y: 88; width: 438; height: 18; of: diskBox.share }
        Repeater { model: 2
            Item { id: io; required property int index; y: 122 + index * 76
                Row { x: 16; spacing: 7; Rectangle { width: 10; height: 10; y: 5; color: io.index ? "white" : me.cyan } Small { color: "#b0ffffff"; text: io.index ? "WRITE" : "READ" } }
                Figure { x: 16; y: 20; panel: diskBox; px: 22; say: me.r.size(io.index ? me.r.write : me.r.read) + "/s" }
                Graph { x: 190; y: 0; width: 264; height: 56; scene: me; marks: false; values: io.index ? me.r.past.write : me.r.past.read; ink: io.index ? "#ffffff" : me.cyan; most: diskBox.most } } }
    }

    // ---- below the title: how far the next event is, and the plain facts
    Item { x: 620; y: 920; width: 680
        Row { spacing: 3; Repeater { model: 56; Rectangle { required property int index; readonly property bool on: index < 56 * me.charge; readonly property bool lead: on && index >= 56 * me.charge - 3; width: 7; height: 14; color: me.since < .5 ? "white" : lead ? "white" : on ? me.cyan : "#30ffffff" } } }
        Text { anchors.right: parent.right; y: -4; text: me.since < 2.5 ? me.told : me.lively ? "CHARGING" : "READY"; color: me.since < 2.5 ? me.cyan : "white"; font { family: "Adwaita Mono"; bold: true; pixelSize: 17 } }
        Repeater { model: [["UPTIME", me.span(me.r.uptime)], ["PROCESSES", String(me.r.running_ || "--")], ["KERNEL", String(me.r.kernel ?? "--").replace(/-.*/, "")]]
            Rectangle { required property var modelData; required property int index; x: index * 230; y: 30; width: 220; height: 56; color: "#cc030506"; border.color: "#66ffffff"
                Rectangle { width: 3; height: parent.height; color: index ? "white" : me.cyan }
                Small { x: 14; y: 5; color: "#b0ffffff"; text: modelData[0] } Figure { x: 14; y: 23; px: 22; say: modelData[1] } } }
    }
    function span(v) { const s = Math.floor(v), two = n => String(n).padStart(2, "0"), d = Math.floor(s / 86400); return (d ? d + "d " : "") + two(Math.floor(s / 3600) % 24) + ":" + two(Math.floor(s / 60) % 60) + ":" + two(s % 60) }
    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 872; text: "KDE PLASMA   /   WAYLAND SESSION"; color: "#e6ffffff"; font { family: "Liberation Sans"; bold: true; pixelSize: 17 } }
    Title { id: title; scene: me; kind: "boot" }
    Repeater { id: bolts; model: 2; Bolt { scene: me } }
}
