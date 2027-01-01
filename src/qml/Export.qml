import QtQuick
import local.custompanel.config
// Writes one wallpaper with the words of the settings to a file: custom-panel-config --wallpaper <kind> <file>
Window {
    id: win
    visible: true; width: 3840; height: 2160
    property var job: JSON.parse(backend.job())
    Backend { id: backend }
    Poster { id: poster; anchors.fill: parent; pixels: 3840; kind: win.job.kind; words: JSON.parse(backend.words())
        picture: win.job.base || backend.dataDir() + "/wallpapers/WatchDogs-" + kind.charAt(0).toUpperCase() + kind.slice(1) + ".png"
        art: win.job.art || backend.dataDir() + "/plasma/look-and-feel/local.custompanel.splash." + kind + "/contents/splash/art/" }
    // two more frames after the last piece is there
    Timer { running: poster.ready; interval: 120; onTriggered: poster.grabToImage(r => Qt.exit(r.saveToFile(win.job.file) ? 0 : 1)) }
    Timer { running: true; interval: 30000; onTriggered: Qt.exit(1) }
}
