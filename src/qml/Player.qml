import QtQuick
import org.kde.layershell as LayerShell
import local.custompanel.config
import "splash.js" as Splash
// Shows a splash screen on every monitor. Used instead of ksplashqml when the animation should play to its end, and for trying one out.
Item {
    id: root
    readonly property var words: JSON.parse(backend.words())
    Player { id: player }
    Backend { id: backend }
    SplashClock {
        id: timeline
        stage: player.stage; ready: player.ready; full: player.full; demo: player.trying; length: Splash.length(player.style); ending: Splash.ending(player.style)
        onTicked: player.follow(time, leaving, length)
        onFinished: Qt.quit()
    }
    Component.onCompleted: player.listen()
    Instantiator {
        model: Qt.application.screens
        Window {
            id: win
            required property var modelData
            function leave() { timeline.skip = true }
            // without x and y the second window lands on the first monitor
            screen: modelData; x: modelData.virtualX; y: modelData.virtualY; width: modelData.width; height: modelData.height
            visible: true; color: "transparent"; title: "splash"
            flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
            LayerShell.Window.scope: "splash"
            LayerShell.Window.layer: LayerShell.Window.LayerOverlay
            LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
            LayerShell.Window.exclusionZone: -1
            LayerShell.Window.keyboardInteractivity: timeline.leaving < 0 ? LayerShell.Window.KeyboardInteractivityExclusive : LayerShell.Window.KeyboardInteractivityNone
            SplashView { anchors.fill: parent; clock: timeline; kind: player.style; words: root.words; art: backend.dataDir() + "/plasma/look-and-feel/local.custompanel.splash." + kind + "/contents/splash/art/"; focus: true; Keys.onPressed: win.leave() }
            MouseArea { anchors.fill: parent; cursorShape: Qt.BlankCursor; onClicked: win.leave() }
        }
    }
}
