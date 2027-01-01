import QtQuick
import QtWebEngine
// Finds the zoom at which the content of a page fills the screen. The content is what can be seen (text, pictures, boxes), without the empty sides
// and without backgrounds as wide as the page. A page that fits on the screen is held to its height too, a longer one only to its width.
// A page may lay itself out differently once it is zoomed, so the result is measured again and made smaller until it fits.
Item {
    id: me
    required property var view         // the WebEngineView
    property bool wanted: false
    property bool held: false        // not now: the page must not move under the pointer
    property bool missed: false
    onHeldChanged: if (!held && missed) start()
    property real room: height       // the part above the panel
    property real zoom: 1
    readonly property real most: 3
    readonly property real mostLong: 2   // a long page with narrow text would get huge letters

    property string step             // "" | wait: until the page stands still, at zoom 1 | check: after zooming | watch: something may still arrive
    property int ticks: 0
    property int calm: 0
    property int turn: 0             // answers from before a restart do not count
    property string before
    property bool isLong: false
    function start() { if (held) { missed = true; return } missed = false; turn++; ticks = calm = 0; before = ""; zoom = 1; step = wanted ? "wait" : "" }
    onWantedChanged: start()
    onWidthChanged: start()
    onRoomChanged: start()

    readonly property string ruler: `(() => {
        const W = innerWidth, H = innerHeight; let l = 1e9, r = -1e9, b = 0, ink = 0, n = 0
        const add = (q, c) => { const x = Math.max(q.left, c.l), X = Math.min(q.right, c.r), y = Math.max(q.top + scrollY, c.t), Y = Math.min(q.bottom + scrollY, c.b); if (X - x < 2 || Y - y < 2) return; l = Math.min(l, x); r = Math.max(r, X); b = Math.max(b, Y); ink += (X - x) * (Y - y) }
        const walk = (e, c) => {
            if (++n > 6000) return
            const s = getComputedStyle(e); if (s.display === "none" || s.position === "fixed" || +s.opacity < .05) return
            const q = e.getBoundingClientRect(), seen = s.visibility === "visible"
            const box = s.backgroundImage !== "none" || !/, 0\\)$|^transparent$/.test(s.backgroundColor) || parseFloat(s.borderTopWidth) > 0
            if (seen && (/^(img|svg|canvas|video|iframe|input|button|select|textarea|object|embed)$/i.test(e.tagName) || box && q.width < W * .98)) add(q, c)
            if (/^svg$/i.test(e.tagName)) return
            if (s.overflowX !== "visible" || s.overflowY !== "visible") if (e !== document.body) c = { l: Math.max(c.l, q.left), r: Math.min(c.r, q.right), t: Math.max(c.t, q.top + scrollY), b: Math.min(c.b, q.bottom + scrollY) }
            for (const k of (e.shadowRoot ?? e).childNodes) if (k.nodeType === 1) walk(k, c); else if (seen && k.nodeType === 3 && k.data.trim()) { const g = document.createRange(); g.selectNodeContents(k); add(g.getBoundingClientRect(), c) }
        }
        if (document.body) walk(document.body, { l: 0, r: W, t: 0, b: 1e9 })
        return [W, H, Math.round(l), Math.round(r), Math.round(b), ink / (W * H), document.documentElement.scrollWidth] })()`
    function set(z) { zoom = Math.max(1, Math.min(most, Math.floor(z * 100) / 100)) }
    function measured(m) {
        const [W, H, l, r, b, ink, wide] = m, space = room / zoom   // all in the pixels of the page
        if (step === "wait") {
            const now = [l, r, b].join(); calm = ink > .03 && now === before ? calm + 1 : 0; before = now
            if (calm < 2 && ticks < 40 || r <= l) return
            isLong = b > space
            const across = W / (2 * Math.max(W / 2 - l, r - W / 2, 1))   // a column in the middle stays in the middle
            set(isLong ? Math.min(mostLong, across) : Math.min(across, space / b)); step = "check"; ticks = 0
        } else if (step === "check" || step === "watch") {
            if (zoom > 1 && (wide > W + 1 || !isLong && b > space + 2)) { set(zoom * .94); step = "check"; ticks = 0 }
            else if (step === "check") { step = "watch"; ticks = 0 }
            else if (ticks > 40) step = ""
        }
    }
    Timer { interval: me.step === "watch" ? 1500 : me.step === "check" ? 150 : 400; repeat: true; running: me.wanted && !me.held && me.step !== "" && me.view.visible && !me.view.loading
        onTriggered: { me.ticks++; const turn = me.turn; me.view.runJavaScript(me.ruler, WebEngineScript.ApplicationWorld, m => { if (m && turn === me.turn) me.measured(m) }) } }
}
