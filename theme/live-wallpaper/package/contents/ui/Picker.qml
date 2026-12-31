import QtQuick
import QtWebEngine
// Points at a part of the page and names it with a CSS selector. A clear sheet over the page catches the mouse, so nothing in the page reacts.
// Everything runs in a world of its own: the page can neither see it nor pretend that something was picked.
Item {
    id: me
    required property var view
    property bool wanted: false
    property bool low: false         // the pointer is in the lower half; the bar goes where it is not
    signal picked(string selector)
    signal ended()
    signal undone()
    readonly property string begin: `(() => {
        globalThis.livePick?.stop()
        const root = document.documentElement, sheet = document.createElement("div"), frame = document.createElement("div"), found = []
        Object.assign(sheet.style, { position: "fixed", inset: "0", zIndex: "2147483647", cursor: "crosshair", background: "transparent", display: "block" })
        Object.assign(frame.style, { position: "fixed", boxSizing: "border-box", border: "2px solid #12c8f4", background: "rgba(18,200,244,.22)", pointerEvents: "none", display: "none" })
        sheet.append(frame); root.append(sheet)
        let now = null, up = 0, x = -1, y = -1, wx = 0, wy = 0, end = false, undo = 0
        const good = s => /^[A-Za-z_-][A-Za-z0-9_-]*$/.test(s) && !/[0-9]{4}/.test(s)
        const alone = s => { try { return document.querySelectorAll(s).length === 1 } catch (e) { return false } }
        const own = e => {
            if (e.id && good(e.id) && alone("#" + e.id)) return "#" + e.id
            const tag = e.localName, names = [...e.classList].filter(good)
            for (const c of names) if (alone("." + c)) return "." + c
            if (/^[a-z][a-z0-9-]*$/.test(tag) && alone(tag)) return tag
            for (const a of names) for (const b of names) if (a < b && alone("." + a + "." + b)) return "." + a + "." + b
            return ""
        }
        const name = e => {
            const path = []
            for (; e && e !== document.body && e !== root; e = e.parentElement) {
                const s = own(e); if (s) { path.unshift(s); return path.join(" > ") }
                path.unshift(e.localName + ":nth-of-type(" + ([...e.parentElement.children].filter(k => k.localName === e.localName).indexOf(e) + 1) + ")")
            }
            return "body > " + path.join(" > ")
        }
        const look = () => {
            let e = document.elementsFromPoint(x, y).find(k => k !== sheet && k !== frame)
            for (let i = 0; i < up && e?.parentElement && e.parentElement !== document.body; i++) e = e.parentElement
            now = e && e !== document.body && e !== root ? e : null; frame.style.display = now ? "block" : "none"
            if (now) { const q = now.getBoundingClientRect(); Object.assign(frame.style, { left: q.left + "px", top: q.top + "px", width: q.width + "px", height: q.height + "px" }) }
        }
        const stop = e => { e.preventDefault(); e.stopImmediatePropagation() }
        const on = {
            mousemove: e => { stop(e); if (Math.hypot(e.clientX - wx, e.clientY - wy) > 25) up = 0; x = e.clientX; y = e.clientY; look() },
            wheel: e => { stop(e); wx = x = e.clientX; wy = y = e.clientY; up = Math.max(0, Math.min(12, up + (e.deltaY < 0 ? 1 : -1))); look() },
            click: e => { stop(e); x = e.clientX; y = e.clientY; look(); if (now) found.push(name(now)); now = null; up = 0; frame.style.display = "none" },
            keydown: e => { if (e.key === "Escape") { stop(e); end = true } else if (e.key === "z" && e.ctrlKey) { stop(e); undo++ } },
            mousedown: stop, mouseup: stop, pointerdown: stop, pointerup: stop, contextmenu: stop }
        for (const k in on) addEventListener(k, on[k], { capture: true, passive: false })
        globalThis.livePick = { ask: () => { const o = { found: found.splice(0), low: y > innerHeight / 2, end, undo }; undo = 0; return JSON.stringify(o) },
            stop: () => { for (const k in on) removeEventListener(k, on[k], { capture: true }); sheet.remove(); delete globalThis.livePick } }
    })()`
    function run(code, back) { view.runJavaScript(code, WebEngineScript.ApplicationWorld, back ?? (() => {})) }
    onWantedChanged: { low = false; run(wanted ? begin : "globalThis.livePick?.stop()") }
    Connections { target: me.view; function onLoadingChanged(info) { if (me.wanted && info.status === WebEngineView.LoadSucceededStatus) me.run(me.begin) } }
    Timer { interval: 120; repeat: true; running: me.wanted
        onTriggered: me.run("globalThis.livePick?.ask()", text => { if (!text || !me.wanted) return; const o = JSON.parse(text); me.low = o.low; for (const s of o.found) me.picked(s); for (let i = 0; i < o.undo; i++) me.undone(); if (o.end) me.ended() }) }
}
