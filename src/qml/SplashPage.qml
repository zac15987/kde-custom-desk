import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami
import "splash.js" as Splash

// Pick the splash screen shown at login. Everything here plays to the very end, whatever the switch says: that only counts at login.
ColumnLayout {
    id: page
    required property var backend
    property bool shown: true                // on the visible tab of an active window
    property string pick: "sequence"
    property bool full: false
    readonly property bool using: backend.splash === pick && backend.splashFull === full
    readonly property var about: ({
        sequence: "細白線圖形快速閃切：亂碼收斂成 Login，游標打出 Plasma，接著是 X 矩陣、故障橫條和疊加的幾何圖形。",
        network: "穿過網格構成的立體隧道，光波往深處推進，沿途鎖定一個個節點。",
        target: "鎖定框四處搜尋後鎖住目標，掃描立體晶體、比對檔案，最後放行。",
        boot: "滿版橫條縮成等化器，開機紀錄、記憶體格、示波器和進度一起推進。",
        reactor: "立體陀螺環繞著晶體爐心翻轉，吸進能量，充滿時全部對齊。" })
    function choose(id) { pick = id; timeline.restart() }
    spacing: Kirigami.Units.largeSpacing

    // start from what is really in use
    Connections { target: page.backend; function onSplashChanged() { if (page.backend.splash in page.about) page.choose(page.backend.splash) } function onSplashFullChanged() { page.full = page.backend.splashFull } }
    SplashClock { id: timeline; demo: true; full: true; length: Splash.length(page.pick); running: page.shown; onFinished: rest.start() }
    Timer { id: rest; interval: 1200; onTriggered: timeline.restart() }
    SplashClock { id: small; demo: true; full: true; fps: 20; running: page.shown; length: Math.max(...Splash.splashes.map(s => Splash.length(s.id))); onFinished: restart() }

    Item {
        Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: Kirigami.Units.largeSpacing; Layout.bottomMargin: 0
        Rectangle {
            id: big
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height * 1.6); height: width / 1.6; color: "black"; clip: true
            Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 1280
                source: { const v = page.backend.current in ({ network: 1, target: 1, boot: 1 }) ? page.backend.current : "network"; return page.backend.dataDir() + "/wallpapers/WatchDogs-" + v.charAt(0).toUpperCase() + v.slice(1) + ".png" } }
            SplashView { anchors.fill: parent; kind: page.pick; clock: timeline; Accessible.name: "啟動畫面預覽"; Accessible.role: Accessible.Graphic }
        }
    }
    RowLayout {
        Layout.fillWidth: true; Layout.leftMargin: Kirigami.Units.largeSpacing; Layout.rightMargin: Kirigami.Units.largeSpacing
        Repeater {
            model: Splash.splashes.map(s => s.id)
            Controls.ItemDelegate {
                id: card
                required property string modelData
                readonly property bool chosen: page.pick === modelData
                Layout.fillWidth: true; Layout.preferredWidth: 100
                highlighted: chosen; text: Splash.find(modelData).name
                Accessible.description: page.backend.splash === modelData ? "使用中" : ""
                Accessible.onPressAction: clicked()
                onClicked: page.choose(modelData)
                contentItem: ColumnLayout {
                    SplashView { Layout.fillWidth: true; Layout.preferredHeight: width / 1.6; kind: card.modelData; clock: small }
                    Controls.Label { text: card.text + (page.backend.splash === card.modelData ? "（使用中）" : ""); elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter; Layout.fillWidth: true; font.bold: card.chosen; color: card.chosen ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true; Layout.margins: Kirigami.Units.largeSpacing; Layout.topMargin: 0
        spacing: Kirigami.Units.largeSpacing
        ColumnLayout {
            Layout.fillWidth: true; spacing: Kirigami.Units.smallSpacing
            Controls.Label { text: page.about[page.pick]; wrapMode: Text.Wrap; Layout.fillWidth: true }
            Controls.Switch { text: "播完再進入桌面"; checked: page.full; onToggled: page.full = checked }
            Controls.Label { text: page.full ? "整段約 6～7 秒，最後揭開桌面。按任意鍵或點一下可以提早進入。" : "登入時桌面準備好就淡出，不等動畫播完。這裡的預覽和試播一律播到底。"; wrapMode: Text.Wrap; Layout.fillWidth: true; opacity: .75 }
        }
        Controls.Button { text: "全螢幕試播"; icon.name: "view-fullscreen"; onClicked: page.backend.trySplash(page.pick, true) }
        Controls.Button { text: "換回原本的"; icon.name: "edit-undo"; visible: page.backend.splash in page.about; enabled: !page.backend.busy; onClicked: page.backend.useSplash("off", false) }
        Controls.Button { text: page.using ? "使用中" : "套用"; icon.name: "dialog-ok-apply"; enabled: !page.using && !page.backend.busy; onClicked: page.backend.useSplash(page.pick, page.full) }
    }
}
