import QtQuick
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.plasma5support as P5
// Live values of this computer. `past` keeps the last minute of each, one value a second.
Item {
    id: me
    property bool running: true
    property bool full: false        // everything for the boot scene; otherwise only processor, memory and network
    readonly property real cpu: num(cpuS.value) / 100
    readonly property real memory: num(memS.value) / 100
    readonly property real down: num(downS.value)
    readonly property real up: num(upS.value)
    readonly property real traffic: scale(down + up)
    readonly property alias heat: heatS.value
    readonly property alias clock: clockS.value
    readonly property alias load: loadS.value
    readonly property alias used: usedS.value
    readonly property alias cache: cacheS.value
    readonly property alias total: totalS.value
    readonly property alias swap: swapS.value
    readonly property alias swapTotal: swapTotalS.value
    readonly property alias diskUsed: diskUsedS.value
    readonly property alias diskTotal: diskTotalS.value
    readonly property alias read: readS.value
    readonly property alias write: writeS.value
    readonly property alias kernel: kernelS.value
    readonly property real uptime: num(upt.value)
    property string processor        // its name
    property int threads: 0
    property var each: []            // load of every thread, 0..1
    property var graphics: []        // [{ name, asleep, usage 0..1, heat, used, total }]
    property var processes: []       // the busiest: [{ name, share }], share of the whole processor
    property int running_: 0         // how many processes there are
    property var past: ({ cpu: [], down: [], up: [], read: [], write: [], gpu0: [], gpu1: [] })
    property real age: 0             // seconds since the last value in `past`; the scene counts it
    signal updated()
    signal surged(string what)       // cpu | network: a sudden jump
    function num(v) { const n = Number(v); return isFinite(n) ? n : 0 }
    function scale(v) { return Math.max(0, Math.min(1, Math.log10(1 + v / 2000) / 4.3)) }   // 0 at rest, .4 at 100 KiB/s, 1 at 40 MB/s
    function split(v) { v = num(v); const u = ["B", "KiB", "MiB", "GiB", "TiB"]; let i = 0; while (v >= 1000 && i < 4) { v /= 1024; i++ } return [v < 10 && i > 1 ? v.toFixed(1) : String(Math.round(v)), u[i]] }
    function size(v) { return split(v).join(" ") }
    component S: Sensors.Sensor { updateRateLimit: 1000; enabled: me.running }
    component F: S { enabled: me.running && me.full }
    S { id: cpuS; sensorId: "cpu/all/usage" }
    S { id: memS; sensorId: "memory/physical/usedPercent" }
    S { id: downS; sensorId: "network/all/download" }
    S { id: upS; sensorId: "network/all/upload" }
    F { id: heatS; sensorId: "cpu/all/averageTemperature" }
    F { id: clockS; sensorId: "cpu/all/averageFrequency" }
    F { id: loadS; sensorId: "cpu/loadaverages/loadaverage1" }
    F { id: usedS; sensorId: "memory/physical/used" }
    F { id: cacheS; sensorId: "memory/physical/cache" }
    F { id: totalS; sensorId: "memory/physical/total" }
    F { id: swapS; sensorId: "memory/swap/used" }
    F { id: swapTotalS; sensorId: "memory/swap/total" }
    F { id: diskUsedS; sensorId: "disk/all/used" }
    F { id: diskTotalS; sensorId: "disk/all/total" }
    F { id: readS; sensorId: "disk/all/read" }
    F { id: writeS; sensorId: "disk/all/write" }
    F { id: upt; sensorId: "os/system/uptime" }
    F { id: kernelS; sensorId: "os/kernel/version" }
    Instantiator { id: cores; model: me.full ? me.threads : 0; delegate: S { required property int index; sensorId: "cpu/cpu" + index + "/usage" } }
    // Reading an NVIDIA card keeps it awake, and that costs battery. So it is only read when a screen hangs on it and it is awake anyway.
    property bool nvidia: false
    Instantiator { id: cards; model: me.full ? 2 : 0
        delegate: QtObject {
            required property int index
            readonly property string path: "gpu/gpu" + index + "/"
            readonly property string name: String(nameS.value ?? "")
            readonly property bool asleep: /nvidia|geforce/i.test(name) && !me.nvidia
            readonly property bool ask: me.running && !!name && !asleep
            property S nameS: S { sensorId: path + "name" }
            property S usage: S { sensorId: path + "usage"; enabled: ask }
            property S heat: S { sensorId: path + "temperature"; enabled: ask }
            property S used: S { sensorId: path + "usedVram"; enabled: ask }
            property S total: S { sensorId: path + "totalVram"; enabled: ask }
        } }
    P5.DataSource {
        id: shell; engine: "executable"
        readonly property string about: "nproc; sed -n 's/^model name[^:]*: //p' /proc/cpuinfo | head -n 1; for s in /sys/class/drm/card*-*/status; do grep -qx connected \"$s\" && basename \"$(readlink -f \"${s%/*}/device/device/driver\")\"; done"
        readonly property string list: "cat /proc/[0-9]*/stat 2>/dev/null | awk '{ i = index($0, \"(\"); match($0, /\\)[^)]*$/); n = substr($0, i + 1, RSTART - i - 1); split(substr($0, RSTART + 2), f, \" \"); print f[12] + f[13] \"\\t\" $1 \"\\t\" n }'"
        property var before: ({})
        property real when: 0
        onNewData: (source, data) => { disconnectSource(source); const rows = String(data.stdout).trim().split("\n")
            if (source === about) { me.threads = Math.min(64, parseInt(rows[0]) || 0); me.processor = (rows[1] || "").replace(/\((R|TM)\)/gi, "").replace(/ (w\/|with|@|\d+-Core|CPU).*/i, "").trim(); me.nvidia = rows.slice(2).includes("nvidia"); return }
            const now = {}, sum = {}, at = Date.now(), room = (at - when) / 1000 * 100 * Math.max(1, me.threads)
            for (const r of rows) { const [ticks, pid, name] = r.split("\t"); now[pid] = +ticks; if (pid in before) sum[name] = (sum[name] || 0) + Math.max(0, ticks - before[pid]) }
            if (when && at - when < 10000) me.processes = Object.keys(sum).map(name => ({ name, share: sum[name] / room })).sort((a, b) => b.share - a.share).slice(0, 6)
            me.running_ = rows.length; before = now; when = at }
    }
    Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: me.running && me.full; onTriggered: shell.connectSource(shell.about) }
    Timer { interval: 3000; repeat: true; triggeredOnStart: true; running: me.running && me.full; onTriggered: shell.connectSource(shell.list) }
    Timer { interval: 1000; repeat: true; running: me.running; triggeredOnStart: true
        onTriggered: {
            const before = me.past, g = []
            for (let i = 0; i < cards.count; i++) { const c = cards.objectAt(i); if (c && c.name) g.push({ name: (/\[(.*)\]/.exec(c.name)?.[1] ?? c.name).replace(/NVIDIA |AMD |Intel |Laptop GPU|Graphics|\((R|TM)\)/g, "").trim(), asleep: c.asleep, usage: me.num(c.usage.value) / 100, heat: c.heat.value, used: c.used.value, total: c.total.value }) }
            const now = { cpu: me.cpu, down: me.down, up: me.up, read: me.num(me.read), write: me.num(me.write), gpu0: g[0]?.usage ?? 0, gpu1: g[1]?.usage ?? 0 }, next = {}
            for (const k in now) next[k] = before[k].concat(now[k]).slice(-62)
            if (me.full) { me.graphics = g; me.each = Array.from({ length: cores.count }, (_, i) => me.num(cores.objectAt(i)?.value) / 100) }
            me.age = 0; me.past = next; me.updated()
            const mean = q => { const v = q.slice(-9, -1); return v.length < 8 ? 1e18 : v.reduce((a, b) => a + b, 0) / v.length }
            if (now.cpu > .3 && now.cpu > mean(next.cpu) + .25) me.surged("cpu"); else if (now.down > 1.5e6 && now.down > 4 * mean(next.down)) me.surged("network")
        } }
}
