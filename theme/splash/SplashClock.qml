import QtQuick
// The timeline of a splash screen. Set stage and ready from the real login, or demo to play a made-up one.
Item {
    id: k
    property int stage: 3             // 1..6, as Plasma counts them
    property bool ready: false        // the desktop is there
    property bool full: false         // true: play it all, then uncover the desktop. false: leave as soon as the desktop is ready
    property bool skip: false         // the user does not want to wait for the rest
    property bool demo: false
    property bool running: true
    property int fps: 60
    property real length: 5           // seconds before the ending of a full play
    property real ending: .9          // seconds the ending of a full play takes
    readonly property real limit: 20  // never cover the desktop longer than this

    property real time: 0
    property real progress: 0
    property real leaving: -1            // when the ending began
    readonly property bool there: demo ? time >= 2 : ready
    readonly property int step: demo ? (time < .7 ? 3 : time < 1.4 ? 4 : 5) : stage
    readonly property real end: full && leaving >= 0 ? Math.min(1, (time - leaving) / ending) : 0
    readonly property real fade: !full && leaving >= 0 ? Math.max(0, 1 - (time - leaving) / .5) : 1
    signal ticked()
    signal finished()
    function restart() { time = 0; progress = 0; leaving = -1; skip = false; ticked() }
    function advance(dt) {
        time += dt
        const goal = there ? 1 : step / 6
        progress = full ? Math.max(progress, Math.min(time / length, there ? 1 : .92)) : progress + (goal - progress) * Math.min(1, dt * 4)
        if (leaving < 0 && (time >= limit || there && (!full || skip || time >= length))) leaving = time
        ticked()
        if (leaving >= 0 && time - leaving >= (full ? ending : .5)) finished()
    }
    FrameAnimation { property real due: 0; running: k.running; onTriggered: { due += frameTime; if (due >= .8 / k.fps) { const d = Math.min(due, .1); due = 0; k.advance(d) } } }
}
