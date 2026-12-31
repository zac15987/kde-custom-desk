import QtQuick
import QtQuick.Window
import "splash.js" as Splash
import "lettering.js" as Letters
// Draws one splash screen at the moment its clock shows. From back to front: the wallpaper's picture, moving light on a canvas, the lettering in tiles.
Item {
    id: view
    required property string kind
    required property SplashClock clock
    property var words: ({})                     // { title, system }, see lettering.js
    property url art: Qt.resolvedUrl("art/")     // the folder with the layers
    // The canvas is painted by the CPU, so a 4K screen would stutter: draw at most this many pixels across (thin lines are cheap) and let the GPU enlarge it
    property int sharpness: 1920
    readonly property real zoom: Math.max(1, width * Screen.devicePixelRatio / sharpness)
    readonly property var look: Splash.find(kind)
    readonly property var scene: Splash.scene(kind)
    readonly property real t: clock.time
    readonly property bool wave: !!look.art && !!look.art.wave   // the wave uncovers the desktop, other pictures fade so that the wallpaper takes over
    readonly property bool whole: wave && clock.leaving >= clock.length - .01   // played to the end: the wallpaper's labels are all there
    readonly property real cover: wave ? 1 : Math.max(0, 1 - clock.end * 1.5)
    readonly property bool film: !!look.film && GraphicsInfo.api !== GraphicsInfo.Software   // the machine and its light come from reactor.frag, canvas and tiles are its instruments
    readonly property real end: film ? 0 : clock.end               // ... and the light takes them away
    signal painted()
    opacity: clock.fade; clip: true
    onKindChanged: canvas.requestPaint()
    onWordsChanged: canvas.requestPaint()
    Connections { target: view.clock; function onTicked() { canvas.requestPaint() } }

    // a layer covers the sheet the wallpaper is drawn on, 1920 x 1080
    component Layer: Image { width: 1920; height: 1080; asynchronous: true; smooth: true; mipmap: false; sourceSize.width: Math.min(2560, Math.max(320, Math.ceil(view.width * Screen.devicePixelRatio * 1.1))) }
    component Sheet: Item { width: 1920; height: 1080; anchors.centerIn: parent; scale: Math.max(view.width / 1920, view.height / 1080) }

    Rectangle { anchors.fill: parent; color: "#050708"; visible: !!view.look.art && !(view.wave && view.clock.end > 0); opacity: view.cover }
    Rectangle { anchors.fill: parent; color: "black"; visible: !!view.look.film && !(exposure.item && exposure.item.ready && view.film); opacity: view.film ? (view.clock.end > 0 ? 0 : 1) : view.cover }
    Sheet {
        id: ground
        visible: !!view.look.art; opacity: view.cover * (view.look.art && view.look.art.first ? 1 : Math.min(1, view.t / .35))
        Loader {
            active: !!view.look.art && !view.look.art.wave; anchors.fill: parent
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
    // two readings of one city, and the wave that turns one into the other (wave.frag)
    Sheet {
        visible: view.wave
        Loader {
            active: parent.visible; anchors.fill: parent
            sourceComponent: ShaderEffect {
                property real seen: Splash.cl((view.t - .1) / 1.1) * 1.05
                property real wave: Splash.dawn(view.clock.progress)
                property real back: view.clock.end > 0 ? Splash.back(view.clock.end) : 2
                property real ink: view.whole ? 1 : 0
                property var lettering: Layer { source: view.art + view.kind + "-ink.png"; visible: false }
                property var day: Layer { source: view.art + view.kind + ".jpg"; visible: false }
                property var night: Layer { source: view.art + view.kind + "-first.jpg"; visible: false }
                property var when: Image { source: view.art + view.kind + "-when.png"; visible: false; asynchronous: true; smooth: false }
                visible: day.status === Image.Ready && night.status === Image.Ready && when.status === Image.Ready && lettering.status === Image.Ready
                fragmentShader: view.art + "wave.qsb"
            }
        }
    }
    Item {
        id: front; anchors.fill: parent; opacity: view.look.film && !view.film ? view.cover : 1   // without a GPU: only the instruments
        Canvas {
            id: canvas
            width: Math.ceil(view.width / view.zoom); height: Math.ceil(view.height / view.zoom)
            scale: view.zoom; transformOrigin: Item.TopLeft; smooth: true
            // not Threaded: that queues frames, so a busy machine shows ever older ones and the ending is never seen
            renderStrategy: Canvas.Cooperative
            onPaint: Splash.draw(getContext("2d"), width, height, view.kind, view.clock.time, view.clock.progress, view.clock.step, view.end, view.words)
            onPainted: view.painted()
        }
        Sheet {
            Loader {
                active: !!view.scene; anchors.fill: parent; visible: !(view.whole && view.clock.end > 0)   // the wave carries them off
                sourceComponent: Item {
                    Layer { source: view.art + view.kind + "-rest.png"; opacity: (view.look.art && view.look.art.wave ? Splash.cl((view.clock.progress - .84) * 12) : 1) * Math.max(0, Math.min(1, (view.t - (view.look.art && view.look.art.rest || .9)) / .4)) * Math.max(0, 1 - view.end * 2) }
                    Repeater {
                        model: view.scene ? view.scene.tiles : []
                        Item {
                            id: tile
                            required property var modelData
                            required property int index
                            readonly property string part: Letters.of(view.kind, modelData)    // the words in here that people can change
                            readonly property var q: part && part !== "profile" && said.item ? said.item.box : modelData
                            readonly property string fx: modelData[4]
                            readonly property real k: Splash.shown(modelData, view.t, view.clock.progress, view.end, index)
                            readonly property real eased: 1 - Math.pow(1 - k, 3)
                            x: q[0]; y: q[1]; height: fx === "build" ? 28 + (q[3] - 28) * Math.max(0, (k - .4) / .6) : q[3]
                            width: q[2] * (fx === "wipe" || fx === "slide" ? eased : fx === "build" ? Math.min(1, k / .35) : 1)
                            visible: k > 0; clip: true; opacity: Splash.blink(modelData, k, view.t)
                            // "bar": a white block runs across and leaves the title behind
                            Item { width: tile.fx === "bar" ? tile.q[2] * Math.max(0, (tile.k - .45) / .55) : tile.width; height: tile.height; clip: tile.fx === "bar"
                                Layer { x: -tile.x; y: -tile.y; source: view.art + view.kind + "-ink.png" }
                                Loader { id: said; active: !!tile.part; x: -tile.x; y: -tile.y
                                    sourceComponent: Lettering { kind: view.kind; part: tile.part; words: view.words; art: view.art; detail: Math.max(.25, Math.min(2, view.width * Screen.devicePixelRatio / 1920)) } } }
                            Rectangle { visible: tile.fx === "bar" && tile.k < 1; y: tile.height > 180 ? 20 : tile.height > 112 ? 12 : 0; height: tile.height > 180 ? 140 : Math.min(112, tile.height); color: "white"
                                x: tile.q[2] * Math.max(0, (tile.k - .45) / .55); width: tile.q[2] * Math.min(1, tile.k / .4) - x }
                            // "build": the edge of the falling blind glows
                            Rectangle { visible: tile.fx === "build" && tile.k > .4 && tile.k < 1; x: 6; width: tile.width - 12; height: 3; y: tile.height - 3; color: "#12c8f4" }
                        }
                    }
                }
            }
        }
    }
    Loader {
        id: exposure
        active: view.film; anchors.fill: parent
        sourceComponent: ShaderEffect {
            component Lit: Image { visible: false; asynchronous: true; mipmap: true; sourceSize.width: Math.min(2560, Math.max(320, Math.ceil(view.width * Screen.devicePixelRatio * 1.1))) }
            readonly property bool ready: key.status === Image.Ready && coil.status === Image.Ready && cells.status === Image.Ready && core.status === Image.Ready
            readonly property var now: Splash.light(view.t, view.clock.progress, view.clock.end)
            property real time: view.t
            property real charge: now.charge
            property real feed: now.feed
            property real power: now.power
            property real flood: now.flood
            property real since: now.since
            property real room: now.room
            property real gone: now.gone
            property size span: { const z = Math.max(view.width / 1920, view.height / 1080) * 100; return Qt.size(view.width / z, view.height / z) }
            property var hud: ShaderEffectSource { sourceItem: front; hideSource: true; visible: false }
            property var key: Lit { source: view.art + "reactor-key.jpg" }
            property var coil: Lit { source: view.art + "reactor-coil.jpg" }
            property var cells: Lit { source: view.art + "reactor-cells.jpg" }
            property var core: Lit { source: view.art + "reactor-core.jpg" }
            visible: ready && view.clock.end < 1
            fragmentShader: view.art + "reactor.qsb"
        }
    }
}
