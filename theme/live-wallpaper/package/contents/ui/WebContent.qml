import QtQuick
import QtWebEngine
// A web page. Behind the icons it is told where the mouse is and what is clicked; in front (operate) it is a normal page with mouse and keyboard.
Item {
    id: me
    property bool running: true
    property bool muted: true
    property bool operate: false
    property string address
    property string store: "live-wallpaper"
    readonly property url target: !address ? "about:blank" : address.startsWith("/") ? "file://" + address.split("/").map(encodeURIComponent).join("/") : /^[a-z]+:/i.test(address) ? address : "https://" + address
    function reload() { web.reload() }

    // Parts of the page to leave out. A header or footer belongs to the whole page only outside of these elements (HTML standard, "banner" and "contentinfo").
    property bool trim: false
    property string hide             // CSS selectors, separated by commas
    property real zoom: 1
    property bool fill: false        // find the zoom that fills the screen instead
    property real room: height       // where the panel begins
    readonly property real scaling: fill ? fitter.zoom : zoom
    Fitter { id: fitter; anchors.fill: parent; view: web; wanted: me.fill; room: me.room; held: me.picking }
    property bool picking: false
    signal picked(string selector)
    signal undone()
    signal ended()
    readonly property bool low: picker.low
    Picker { id: picker; view: web; wanted: me.picking; onPicked: s => me.picked(s); onUndone: me.undone(); onEnded: me.ended() }
    readonly property string style: (trim ? ":is(header, footer, nav):not(:is(main, article, section, aside, dialog) *), [role=banner], [role=contentinfo] { display: none !important }\n" : "")
        + hide.split("\n").join(" ").replace(/[{}]/g, "").split(/,(?![^(]*\))/).map(s => s.trim()).filter(s => s).map(s => s + " { display: none !important }").join("\n")
    // an adopted sheet needs no element in the page, so it works before the page is there and whatever rules the page has for inline styles
    readonly property string dress: `(() => { const sheet = globalThis.liveWallpaperSheet ??= new CSSStyleSheet(); sheet.replaceSync(${JSON.stringify(style)}); if (!document.adoptedStyleSheets.includes(sheet)) document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet] })()`
    // for the pages to come, and for the one that is open
    function wear() {
        const s = WebEngine.script(); s.name = "live-wallpaper"; s.sourceCode = dress; s.injectionPoint = WebEngineScript.DocumentCreation; s.worldId = WebEngineScript.ApplicationWorld
        web.userScripts.collection = [s]; web.runJavaScript(dress, WebEngineScript.ApplicationWorld)
    }
    onDressChanged: if (ready) { wear(); fitter.start() }
    property bool ready: false       // the page is opened after the script is in place
    Component.onCompleted: { wear(); ready = true }

    // events for the page while the icons are in front. One at a time, so that a slow page is not flooded.
    property bool busy: false
    property var next: null
    property bool down: false
    function tell(kinds, x, y) {
        if (operate || !running) return
        if (kinds !== "again") { x /= web.zoomFactor; y /= web.zoomFactor }   // the page counts in its own pixels
        else kinds = "move"
        if (busy && kinds === "move") { next = [x, y]; return }
        busy = true
        web.runJavaScript(`(() => { const x = ${x}, y = ${y}, e = document.elementFromPoint(x, y) || document.documentElement, o = { bubbles: true, cancelable: true, composed: true, view: window, clientX: x, clientY: y, screenX: x, screenY: y, button: 0, buttons: ${down ? 1 : 0}, pointerId: 1, pointerType: 'mouse', isPrimary: true };
            for (const k of ${JSON.stringify(kinds === "move" ? ["pointermove", "mousemove"] : kinds)}) e.dispatchEvent(k === 'click' || k.startsWith('mouse') ? new MouseEvent(k, o) : new PointerEvent(k, o)) })()`, () => { me.busy = false; if (me.next) { const n = me.next; me.next = null; me.tell("again", n[0], n[1]) } })
    }
    function pointAt(x, y) { tell("move", x, y) }
    function pointAway() { tell(["pointerleave", "mouseleave"], -1, -1) }
    function press(x, y) { down = true; tell(["pointerdown", "mousedown"], x, y) }
    function release(x, y) { down = false; tell(["pointerup", "mouseup", "click"], x, y) }

    // a page can only be frozen while it is hidden, so its last picture stands in for it
    onRunningChanged: if (running) { web.lifecycleState = WebEngineView.LifecycleState.Active; web.visible = true; still.source = "" }
        else if (!web.grabToImage(r => { if (me.running) return; still.source = r.url; still.shot = r; web.visible = false; web.lifecycleState = WebEngineView.LifecycleState.Frozen })) web.visible = false
    onOperateChanged: if (operate) web.forceActiveFocus()
    onPickingChanged: if (picking) web.forceActiveFocus()
    WebEngineView {
        id: web
        anchors.fill: parent; url: me.ready ? me.target : "about:blank"; audioMuted: me.muted; backgroundColor: "#050708"
        profile: WebEngineProfile { storageName: me.store; offTheRecord: false }
        zoomFactor: me.scaling
        settings.playbackRequiresUserGesture: false
        settings.showScrollBars: me.operate
        settings.localContentCanAccessFileUrls: true
        onNewWindowRequested: request => { if (me.operate && request.userInitiated) web.url = request.requestedUrl }
        onRenderProcessTerminated: (status, code) => { console.warn("live wallpaper, web page ended:", status, code); if (status !== WebEngineView.NormalTerminationStatus) again.start() }
        onLoadingChanged: info => { me.busy = false; web.zoomFactor = Qt.binding(() => me.scaling); if (info.status === WebEngineView.LoadSucceededStatus) { web.runJavaScript(me.dress, WebEngineScript.ApplicationWorld); fitter.start() } if (info.status === WebEngineView.LoadFailedStatus) console.warn("live wallpaper, web page:", info.errorString) }
    }
    Timer { id: again; interval: 5000; onTriggered: web.reload() }
    Image { id: still; property var shot; anchors.fill: parent; visible: !web.visible }
    Text { anchors.centerIn: parent; visible: !me.address; color: "#8fa3af"; font.pixelSize: 20; text: "還沒輸入網址" }
}
