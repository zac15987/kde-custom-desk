import QtQuick
import QtQuick.Window
import "splash.js" as Splash
// Draws one splash screen at the moment its clock shows. From back to front: the wallpaper's picture, moving light on a canvas, the lettering in tiles.
Item {
    id: view
    required property string kind
    required property SplashClock clock
    property url art: Qt.resolvedUrl("art/")     // the folder with the layers
    // The canvas is painted by the CPU, so a 4K screen would stutter: draw at most this many pixels across (thin lines are cheap) and let the GPU enlarge it
    property int sharpness: kind === "reactor" ? 1440 : 1920
    readonly property real zoom: Math.max(1, width * Screen.devicePixelRatio / sharpness)
    readonly property var look: Splash.find(kind)
    readonly property var scene: Splash.scene(kind)
    readonly property real t: clock.time
    readonly property real cover: Math.max(0, 1 - clock.end * 1.5)   // fades so that the wallpaper takes over
    signal painted()
    opacity: clock.fade; clip: true
    onKindChanged: canvas.requestPaint()
    Connections { target: view.clock; function onTicked() { canvas.requestPaint() } }

    // a layer covers the sheet the wallpaper is drawn on, 1920 x 1080
    component Layer: Image { width: 1920; height: 1080; asynchronous: true; smooth: true; mipmap: false; sourceSize.width: Math.min(2560, Math.max(320, Math.ceil(view.width * Screen.devicePixelRatio * 1.1))) }
    component Sheet: Item { width: 1920; height: 1080; anchors.centerIn: parent; scale: Math.max(view.width / 1920, view.height / 1080) }

    Rectangle { anchors.fill: parent; color: "#050708"; visible: !!view.look.art; opacity: view.cover }
    Sheet {
        id: ground
        visible: !!view.look.art; opacity: view.cover * (view.look.art && view.look.art.first ? 1 : Math.min(1, view.t / .35))
        Loader {
            active: !!view.look.art; anchors.fill: parent
            sourceComponent: Item {
                readonly property bool scan: !!view.look.art && !!view.look.art.scan
                Layer { source: view.look.art && view.look.art.first ? view.art + view.kind + "-first.jpg" : "" }
                // swept in by the scan, or faded in once the drawn lines are complete
                Item { clip: true; height: 1080; width: parent.scan ? Splash.sweep(view.t) : 1920; opacity: parent.scan || !(view.look.art && view.look.art.first) ? 1 : Splash.join(view.t); visible: width > 0 && opacity > 0
                    Layer { source: view.look.art ? view.art + view.kind + ".jpg" : "" } }
                // the city sharpens square by square, from coarse blocks to the picture
                Loader {
                    active: !!view.look.art && !!view.look.art.first && view.t < 1.1; anchors.fill: parent
                    sourceComponent: Item { Repeater {
                        model: 60
                        Rectangle {
                            id: square
                            required property int index
                            readonly property int stage: Splash.focus(index, view.t)
                            x: index % 10 * 192; y: Math.floor(index / 10) * 180; width: 192; height: 180; color: "#050708"; clip: true; visible: stage < 3
                            Repeater { model: [40, 100, 240]
                                Image { required property int modelData; required property int index; x: -square.x; y: -square.y; width: 1920; height: 1080; visible: square.stage === index; smooth: false; asynchronous: true; sourceSize.width: modelData; source: view.art + view.kind + "-first.jpg" } }
                        }
                    } }
                }
            }
        }
    }
    Canvas {
        id: canvas
        width: Math.ceil(view.width / view.zoom); height: Math.ceil(view.height / view.zoom)
        scale: view.zoom; transformOrigin: Item.TopLeft; smooth: true
        // not Threaded: that queues frames, so a busy machine shows ever older ones and the ending is never seen
        renderStrategy: Canvas.Cooperative
        onPaint: Splash.draw(getContext("2d"), width, height, view.kind, view.clock.time, view.clock.progress, view.clock.step, view.clock.end)
        onPainted: view.painted()
    }
    Sheet {
        Loader {
            active: !!view.scene; anchors.fill: parent
            sourceComponent: Item {
                Layer { source: view.art + view.kind + "-rest.png"; opacity: Math.max(0, Math.min(1, (view.t - (view.look.art && view.look.art.rest || .9)) / .4)) * Math.max(0, 1 - view.clock.end * 2) }
                Repeater {
                    model: view.scene ? view.scene.tiles : []
                    Item {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property string fx: modelData[4]
                        readonly property real k: Splash.shown(modelData, view.t, view.clock.progress, view.clock.end, index)
                        readonly property real eased: 1 - Math.pow(1 - k, 3)
                        x: modelData[0]; y: modelData[1]; height: fx === "build" ? 28 + (modelData[3] - 28) * Math.max(0, (k - .4) / .6) : modelData[3]
                        width: modelData[2] * (fx === "wipe" || fx === "slide" ? eased : fx === "build" ? Math.min(1, k / .35) : 1)
                        visible: k > 0; clip: true; opacity: Splash.blink(modelData, k, view.t)
                        // "bar": a white block runs across and leaves the title behind
                        Item { visible: tile.fx === "bar"; width: tile.modelData[2] * Math.max(0, (tile.k - .45) / .55); height: tile.height; clip: true
                            Layer { x: -tile.x; y: -tile.y; source: tile.fx === "bar" ? view.art + view.kind + "-ink.png" : "" } }
                        Rectangle { visible: tile.fx === "bar" && tile.k < 1; y: tile.height > 180 ? 20 : tile.height > 112 ? 12 : 0; height: tile.height > 180 ? 140 : Math.min(112, tile.height); color: "white"
                            x: tile.modelData[2] * Math.max(0, (tile.k - .45) / .55); width: tile.modelData[2] * Math.min(1, tile.k / .4) - x }
                        // "build": the edge of the falling blind glows
                        Layer { visible: tile.fx !== "bar"; x: -tile.x; y: -tile.y; source: view.art + view.kind + "-ink.png" }
                        Rectangle { visible: tile.fx === "build" && tile.k > .4 && tile.k < 1; x: 6; width: tile.width - 12; height: 3; y: tile.height - 3; color: "#12c8f4" }
                    }
                }
            }
        }
    }
}
