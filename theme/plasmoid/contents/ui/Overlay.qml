import QtQuick
import org.kde.ksvg as KSvg
import org.kde.kwindowsystem
import org.kde.taskmanager as TaskManager
import org.kde.plasma.plasma5support as P5
// Draws the two plates behind the whole panel, tells KWin where to blur, and runs the signal wave.
// Everything here is decoration: if a Plasma update moves things around, the applets still work without it.
Item {
    id: o
    property Item start
    property string variant
    property bool animate
    property var cfg             // the applet's configuration
    property rect screen
    property Item pview          // Plasma's panel view (the item that owns panelMask)
    property var parts: []     // our own applets
    property Item taskList
    property int tries: 0
    visible: false
    Theme { id: th }

    // ---- find our neighbours ----
    function walk(item, test, out) { if (!item) return out; if (test(item)) { out.push(item); return out } const c = item.children || []; for (let i = 0; i < c.length; i++) walk(c[i], test, out); return out }
    function applet(name) { return walk(pview, i => i.plasmoid && i.plasmoid.pluginName === name, [])[0] || null }
    Timer { interval: 250; repeat: true; running: true; onTriggered: {
        let t = o.start; while (t && t.panelMask === undefined) t = t.parent
        if (t) {
            o.pview = t
            const k = o.applet("org.kde.plasma.kickoff"), tr = o.applet("org.kde.plasma.systemtray"), ic = o.applet("org.kde.plasma.icontasks")
            o.parts = o.walk(t, i => i.wdPart !== undefined, [])
            const g = o.parts.find(i => i.wdPart === "gap")
            const list = ic ? o.walk(ic, i => String(i).startsWith("TaskList"), [])[0] : null
            if (k && tr && g && list) {
                running = false
                emblem.parent = k; emblem.visible = true; o.stock = o.walk(k, i => String(i).startsWith("Icon"), [])[0] || null
                tray.parent = tr; tray.visible = o.variant !== "c"
                o.taskList = list; list.childrenChanged.connect(o.dress); o.dress()
                for (let p = g; p && p !== t; p = p.parent) { p.xChanged.connect(o.measure); p.widthChanged.connect(o.measure) }
                o.gap = g; o.measure(); stage.parent = t; stage.visible = true; o.ready = true; grow.start()
                return
            } }
        if (++o.tries > 60) running = false } }
    function dress() { for (const c of taskList.children) { if (!c.model || c.highlighted === undefined) continue
        let fx = null; for (const x of c.children) if (x.wdFx) fx = x
        if (!fx) fx = fxC.createObject(c, { task: c })
        const f = fx; const place = () => { if (f && c && o.pview) f.cx = c.mapToItem(o.pview, c.width / 2, 0).x }; c.xChanged.connect(place); place() } }
    Component { id: fxC; TaskFx { wave: o.wave; animate: o.animate } }

    // our emblem replaces the launcher's own icon; if this overlay ever fails to load, the static one is still there
    property Item stock
    Binding { target: o.stock; property: "opacity"; value: 0; when: o.stock !== null }
    P5.DataSource { id: power; engine: "powermanagement"; connectedSources: ["AC Adapter"] }
    readonly property bool onBattery: { const d = power.data["AC Adapter"]; return d ? d["Plugged in"] === false : false }

    // ---- islands or one bar ----
    property Item gap
    property bool ready: false
    property real gapL: 0
    property real gapR: 0
    function measure() { if (!gap || !pview) return; for (const p of parts) p.compact = pview.width < 1600; const l = gap.mapToItem(pview, 0, 0).x; o.gapL = l + 6; o.gapR = l + gap.width - 6 }
    TaskManager.VirtualDesktopInfo { id: vd }
    TaskManager.ActivityInfo { id: act }
    TaskManager.TasksModel { id: maxed
        filterByCurrentVirtualDesktop: true; filterByActivity: true; filterByScreen: true; filterMinimized: true; filterNotMaximized: true; filterHidden: true
        screenGeometry: o.screen; activity: act.currentActivity; groupMode: TaskManager.TasksModel.GroupDisabled }
    readonly property bool bar: (maxed.count > 0 && !KWindowSystem.showingDesktop) || (ready && gapR - gapL < 40)
    property real merged: bar ? 1 : 0
    Behavior on merged { NumberAnimation { duration: 420; easing.type: Easing.InOutCubic } }
    property real open: 0
    NumberAnimation { id: grow; target: o; property: "open"; from: 0; to: 1; duration: o.animate ? 700 : 1; easing.type: Easing.OutExpo; onFinished: o.pulse() }
    Behavior on gapL { enabled: o.open === 1; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on gapR { enabled: o.open === 1; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    onBarChanged: if (ready && animate) pulse()

    Item { id: stage; visible: false; z: -1; anchors.fill: parent; enabled: false
        readonly property real edge: 6 * (1 - o.merged)
        readonly property real lift: 3 * (1 - o.merged)
        readonly property real mid: (o.gapL + o.gapR) / 2
        Island { id: plateL; variant: o.variant; opaque: o.cfg.opacity; wave: o.wave; span: stage.width; merged: o.merged; cut: 12 * (1 - o.merged)
            x: stage.edge; y: stage.lift; height: stage.height - 2 * stage.lift
            width: o.merged === 1 ? stage.width : Math.max(30, (o.gapL + (stage.mid - o.gapL) * o.merged - x) * o.open) }
        Island { id: plateR; mirror: true; opaque: o.cfg.opacity; visible: o.merged < 1; variant: o.variant; wave: o.wave; span: stage.width; merged: o.merged; cut: plateL.cut
            y: plateL.y; height: plateL.height; width: Math.max(30, (stage.width - stage.edge - (o.gapR + (stage.mid - o.gapR) * o.merged)) * o.open)
            x: stage.width - stage.edge - width } }

    // ---- blur only behind the plates: Plasma takes the region from a frame's mask, so describe the plates as a frame ----
    readonly property string plan: !ready || !stage.width || !hole.length ? "" : [Math.round(stage.width), Math.round(stage.height), hole[0], hole[1], bar ? 1 : 0].join("-")
    property var hole: []
    Connections { target: o.gap; function onWidthChanged() { settle.restart() } function onXChanged() { settle.restart() } }
    onReadyChanged: settle.restart()
    onMergedChanged: if (merged === 0 || merged === 1) settle.restart()
    Timer { id: settle; interval: 300; onTriggered: { const l = o.gap.mapToItem(o.pview, 0, 0).x; o.hole = [Math.round(l + 6), Math.round(l + o.gap.width - 6)] } }
    onPlanChanged: if (plan) { const wait = bar && open === 1; wait ? late.restart() : cut() }
    Timer { id: late; interval: 430; onTriggered: o.cut() }
    function cut() {
        const v = plan.split("-").map(Number), W = v[0], H = v[1], L = v[2], R = W - v[3], one = v[4]
        const poly = (id, x, w, pts) => `<g id="${id}"><rect x="${x}" width="${w}" height="${H}" fill="#000" fill-opacity="0"/><path d="M${pts.map(p => (x + p[0]) + " " + p[1]).join("L")}Z"/></g>`
        const svg = one ? `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}"><rect id="center" width="${W}" height="${H}"/></svg>`
            : `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}">`
              + poly("left", 0, L, [[6, 3], [L - 12, 3], [L, 15], [L, H - 3], [18, H - 3], [6, H - 15]])
              + `<rect id="center" x="${L}" width="${W - L - R}" height="${H}" fill="#000" fill-opacity="0"/>`
              + poly("right", W - R, R, [[R - 6, 3], [12, 3], [0, 15], [0, H - 3], [R - 18, H - 3], [R - 6, H - 15]]) + `</svg>`
        file.connectSource(`d="$XDG_RUNTIME_DIR/wd-panel"; f="$d/blur2-${plan}.svg"; mkdir -p "$d" && { [ -s "$f" ] || { printf '%s' '${svg}' > "$f.tmp" && mv "$f.tmp" "$f"; }; } && printf '%s' "$f"`)
    }
    P5.DataSource { id: file; engine: "executable"; onNewData: (source, data) => { disconnectSource(source); if (data["exit code"] === 0 && data.stdout) shape.imagePath = data.stdout.trim() } }
    KSvg.FrameSvgItem { id: shape; parent: stage; visible: false; width: stage.width; height: stage.height }
    Binding { target: o.pview; property: "panelMask"; value: shape.mask; when: o.pview !== null && shape.imagePath !== "" }

    // ---- the signal wave ----
    property real wave: -999
    signal beat()
    function pulse() { if (!animate || !ready || o.cfg.pulse < 1) return; emblem.play(); plateL.packets.play(); plateR.packets.play(); sweep.restart() }
    NumberAnimation { id: sweep; target: o; property: "wave"; from: -60; to: stage.width + 130; duration: 1900; easing.type: Easing.InOutSine; onFinished: o.wave = -999 }
    Timer { interval: Math.max(3, o.cfg.pulse) * 1000; repeat: true; running: o.animate && o.ready && o.cfg.pulse > 0; onTriggered: o.pulse() }
    property int passed: 0
    onWaveChanged: { if (wave < 0) { passed = 0; return }
        for (let i = 0; i < parts.length; i++) if (!(passed & (1 << i)) && parts[i] && wave > parts[i].mapToItem(pview, 0, 0).x) { passed |= 1 << i; parts[i].wdPulse() } }
    onAnimateChanged: { for (const p of parts) p.animateAll = animate }

    Emblem { id: emblem; visible: false; z: 50; icon: o.cfg.icon || "orig-" + o.variant; speed: o.cfg.speed; glow: o.cfg.glow; fps: o.cfg.fps
        idle: o.animate && o.cfg.idle && !(o.cfg.battery_saver && o.onBattery)
        size: parent ? Math.min(parent.width, parent.height) : 40; anchors.centerIn: parent }
    Rectangle { id: tray; visible: false; z: -1; anchors.centerIn: parent; width: parent ? parent.width + 4 : 0; height: 46; color: "#b00a0c0e"; border.width: 2; border.color: th.line }
}
