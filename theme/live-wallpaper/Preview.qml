import QtQuick
import QtQuick.Window
// A scene in an ordinary window: preview.sh network|boot. The keys 1 to 6 start the events: pulse, surge, scan, intake, glitch, blackout
Window {
    id: win
    readonly property string kind: Qt.application.arguments.includes("boot") ? "boot" : "network"
    width: 1600; height: 1000; visible: true; color: "black"; title: "動態桌布樣本：" + (kind === "boot" ? "開機序列" : "入侵網路") + "（F11 全螢幕，Esc 關閉，數字 1～6 觸發事件）"
    Loader { id: scene; anchors.fill: parent; source: win.kind === "boot" ? "contents/ui/BootScene.qml" : "contents/ui/NetworkScene.qml" }
    Watcher_ { anchors.fill: parent }
    component Watcher_: Item {
        HoverHandler { onPointChanged: if (hovered) scene.item.pointAt(point.position.x, point.position.y); onHoveredChanged: if (!hovered) scene.item.pointAway() }
        PointHandler { onActiveChanged: if (active) scene.item.press(point.position.x, point.position.y) }
    }
    Repeater { model: 6; Item { required property int index; Shortcut { sequence: String(index + 1); onActivated: scene.item.fire(scene.item.kinds[index]) } } }
    Shortcut { sequence: "F11"; onActivated: win.visibility = win.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen }
    Shortcut { sequence: "Esc"; onActivated: Qt.quit() }
}
