import QtQuick
import QtQuick.Window
import "splash.js" as Splash
// Draws one splash screen at the moment its clock shows
Item {
    id: view
    required property string kind
    required property SplashClock clock
    // The canvas is painted by the CPU, so a 4K screen would stutter: draw at most this many pixels across (thin lines are cheap) and let the GPU enlarge it
    property int sharpness: kind === "sequence" ? 2560 : kind === "network" ? 1280 : 1440
    readonly property real zoom: Math.max(1, width * Screen.devicePixelRatio / sharpness)
    signal painted()
    opacity: clock.fade
    onKindChanged: canvas.requestPaint()
    Connections { target: view.clock; function onTicked() { canvas.requestPaint() } }
    Canvas {
        id: canvas
        width: Math.ceil(view.width / view.zoom); height: Math.ceil(view.height / view.zoom)
        scale: view.zoom; transformOrigin: Item.TopLeft; smooth: true
        // not Threaded: that queues frames, so a busy machine shows ever older ones and the ending is never seen
        renderStrategy: Canvas.Cooperative
        onPaint: Splash.draw(getContext("2d"), width, height, view.kind, view.clock.time, view.clock.progress, view.clock.step, view.clock.end)
        onPainted: view.painted()
    }
}
