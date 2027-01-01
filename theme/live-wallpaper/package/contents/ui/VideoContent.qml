import QtQuick
import QtMultimedia
Item {
    id: me
    property bool running: true
    property bool muted: true
    property real volume: .6
    property string file
    property bool fit: false         // show all of it, with black borders, instead of filling the screen
    readonly property alias state: player.playbackState
    readonly property url location: !file ? "" : file.startsWith("/") ? "file://" + file.split("/").map(encodeURIComponent).join("/") : file
    function pointAt(x, y) {} function pointAway() {} function press(x, y) {} function release(x, y) {}
    function apply() { if (!player.source.toString()) return; if (running) player.play(); else player.pause() }
    onRunningChanged: apply()
    MediaPlayer { id: player; source: me.location; loops: MediaPlayer.Infinite; videoOutput: picture; onSourceChanged: me.apply()
        audioOutput: AudioOutput { muted: me.muted; volume: me.volume }
        onErrorOccurred: (error, text) => console.warn("live wallpaper, video:", text) }
    Component.onCompleted: apply()
    VideoOutput { id: picture; anchors.fill: parent; fillMode: me.fit ? VideoOutput.PreserveAspectFit : VideoOutput.PreserveAspectCrop }
    Text { anchors.centerIn: parent; visible: !me.file || player.error !== MediaPlayer.NoError; color: "#8fa3af"; font.pixelSize: 20; text: me.file ? "影片播放失敗：" + player.errorString : "還沒選影片" }
}
