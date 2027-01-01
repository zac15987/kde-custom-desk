import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami
import "splash.js" as Splash

// Pick the splash screen shown at login. Everything here plays to the very end, whatever the switch says: that only counts at login.
ColumnLayout {
    id: page
    required property var backend
    required property var draft               // the words as typed, see WordsRow.qml
    required property string found
    required property bool changed
    required property var words               // ... and as they are drawn
    signal typed(string key, string text)
    signal applied()
    required property var sound              // { sound, volume } from the settings
    signal soundPicked(string key, var value)
    signal trying()                          // about to play full screen: save first
    property bool shown: true                // on the visible tab of an active window
    property string pick: "sequence"
    property bool full: false
    readonly property bool using: backend.splash === pick && backend.splashFull === full
    readonly property var about: ({
        sequence: "細白線圖形快速閃切：亂碼收斂成 Login，游標打出標題，接著是 X 矩陣、故障橫條和疊加的圖形，背景全黑。",
        daylight: "黑夜裡的線框城市，系統服務一個個連上線。青色的波從市中心掃過每條街，留下白天的城市，最後從外圍收回中心，揭開桌面。唯一由暗轉亮的一款。",
        network: "白色橫條劈開黑暗，留下一條光纜。從光纜接入後，訊號一個節點接一個節點佔領整張網，最後連成標題。",
        target: "掃描線把線框城市變成實體，準星逐棟比對，找到相符的才鎖定，接著打開檔案，一行行確認身分後放行。",
        boot: "從中心一點畫出標誌，訊號沿線傳到兩側，面板由上而下逐一組裝；之後全部跟著同一個節拍運轉。",
        reactor: "金屬圓環逐層降下就位，線圈一格格充能，光真的照亮周圍的金屬；爐心點火時強光淹沒鏡頭，最後光收回中心，露出桌面。" })
    function art(id) { return backend.dataDir() + "/plasma/look-and-feel/local.custompanel.splash." + id + "/contents/splash/art/" }
    function choose(id) { pick = id; timeline.restart() }
    spacing: Kirigami.Units.largeSpacing

    // start from what is really in use
    Connections { target: page.backend; function onSplashChanged() { if (page.backend.splash in page.about) page.choose(page.backend.splash) } function onSplashFullChanged() { page.full = page.backend.splashFull } }
    SplashClock { id: timeline; demo: true; full: true; length: Splash.length(page.pick); ending: Splash.ending(page.pick); running: page.shown; onFinished: rest.start() }
    Timer { id: rest; interval: 1200; onTriggered: timeline.restart() }
    SplashClock { id: small; demo: true; full: true; fps: 20; running: page.shown; length: Math.max(...Splash.splashes.map(s => Splash.length(s.id))); onFinished: restart() }

    Item {
        Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: Kirigami.Units.largeSpacing; Layout.bottomMargin: 0
        Rectangle {
            id: big
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height * 1.6); height: width / 1.6; color: "black"; clip: true
            Poster { width: parent.height * 16 / 9; height: parent.height; anchors.centerIn: parent; pixels: 1280; wait: false; words: page.words; art: page.art(kind)
                kind: page.backend.current in ({ network: 1, target: 1, boot: 1 }) ? page.backend.current : "network"; picture: page.backend.dataDir() + "/wallpapers/WatchDogs-" + kind.charAt(0).toUpperCase() + kind.slice(1) + ".png" }
            SplashView { anchors.fill: parent; kind: page.pick; art: page.art(kind); words: page.words; clock: timeline; Accessible.name: "啟動畫面預覽"; Accessible.role: Accessible.Graphic }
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
                    SplashView { Layout.fillWidth: true; Layout.preferredHeight: width / 1.6; kind: card.modelData; art: page.art(kind); words: page.words; clock: small }
                    Controls.Label { text: card.text + (page.backend.splash === card.modelData ? "（使用中）" : ""); elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter; Layout.fillWidth: true; font.bold: card.chosen; color: card.chosen ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
                }
            }
        }
    }
    WordsRow { Layout.fillWidth: true; Layout.leftMargin: Kirigami.Units.largeSpacing; Layout.rightMargin: Kirigami.Units.largeSpacing
        draft: page.draft; found: page.found; changed: page.changed; busy: page.backend.busy; onTyped: (k, t) => page.typed(k, t); onApplied: page.applied() }
    RowLayout {
        Layout.fillWidth: true; Layout.margins: Kirigami.Units.largeSpacing; Layout.topMargin: 0
        spacing: Kirigami.Units.largeSpacing
        ColumnLayout {
            Layout.fillWidth: true; spacing: Kirigami.Units.smallSpacing
            Controls.Label { text: page.about[page.pick]; wrapMode: Text.Wrap; Layout.fillWidth: true }
            Controls.Switch { text: "播完再進入桌面"; checked: page.full; onToggled: page.full = checked }
            Controls.Label { text: page.full ? "整段約 6～7 秒，最後揭開桌面。按任意鍵或點一下可以提早進入。" : "登入時桌面準備好就淡出，不等動畫播完。這裡的預覽和試播一律播到底。"; wrapMode: Text.Wrap; Layout.fillWidth: true; opacity: .75 }
            RowLayout {
                Controls.Switch { id: loud; text: "音效"; checked: page.sound.sound; onToggled: page.soundPicked("sound", checked) }
                Controls.Slider { from: 0; to: 1; stepSize: .05; enabled: page.sound.sound; value: page.sound.volume; onMoved: page.soundPicked("volume", Math.round(value * 100) / 100); Accessible.name: "音效音量"; Layout.preferredWidth: Kirigami.Units.gridUnit * 9 }
                Controls.Label { text: Math.round(page.sound.volume * 100) + "%"; enabled: page.sound.sound; Layout.preferredWidth: Kirigami.Units.gridUnit * 2.5 }
                Controls.Label { text: page.full ? "音量另外受系統音量影響。用「全螢幕試播」可以試聽。" : "登入時要開「播完再進入桌面」才有聲音。"; elide: Text.ElideRight; Layout.fillWidth: true; opacity: .75 }
            }
        }
        Controls.Button { text: "全螢幕試播"; icon.name: "view-fullscreen"; onClicked: { page.trying(); page.backend.trySplash(page.pick, true, JSON.stringify(page.words)) } }
        Controls.Button { text: "換回原本的"; icon.name: "edit-undo"; visible: page.backend.splash in page.about; enabled: !page.backend.busy; onClicked: page.backend.useSplash("off", false) }
        Controls.Button { text: page.using ? "使用中" : "套用"; icon.name: "dialog-ok-apply"; enabled: !page.using && !page.backend.busy; onClicked: page.backend.useSplash(page.pick, page.full) }
    }
}
