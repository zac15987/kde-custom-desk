import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami

// Pick one of the wallpapers and say where to use it: desktop, lock screen, login screen
ColumnLayout {
    id: page
    required property var backend
    property string pick: "network"
    readonly property var names: ({ network: "入侵網路", target: "目標檔案", boot: "開機序列" })
    readonly property var about: ({
        network: "掃描線構成的城市，青色光纜斜穿畫面，中央是撕裂的 PLASMA 字樣。",
        target: "俯視的半透明城市地圖，標出系統服務，鎖定框鎖住目標。",
        boot: "三角網格上的駭客介面：大型標誌、CACHYOS 字樣與八塊資訊面板。" })
    readonly property var used: { try { return JSON.parse(backend.walls) } catch (e) { return {} } }
    readonly property var places: [
        { id: "desktop", name: "桌面", icon: "preferences-desktop-wallpaper", note: "所有螢幕，立刻生效" },
        { id: "lock", name: "鎖定畫面", icon: "system-lock-screen", note: "下次鎖定時出現" },
        { id: "login", name: "登入畫面", icon: "system-log-out", note: "需要輸入密碼，下次登入時出現" }]
    function file(id) { return backend.dataDir() + "/wallpapers/WatchDogs-" + id.charAt(0).toUpperCase() + id.slice(1) + ".png" }
    spacing: Kirigami.Units.largeSpacing
    // start from what is really in use
    onUsedChanged: if (!known && used.desktop !== undefined) { known = true; for (const p of ["desktop", "lock", "login"]) if (used[p] in names) { pick = used[p]; break } }
    property bool known: false

    Item {
        Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: Kirigami.Units.largeSpacing; Layout.bottomMargin: 0
        Image {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height * 16 / 9); height: width * 9 / 16
            source: page.file(page.pick); sourceSize.width: 1920; asynchronous: true; retainWhileLoading: true
            Accessible.name: "桌布預覽"; Accessible.role: Accessible.Graphic
            Controls.Label { anchors.centerIn: parent; visible: parent.status === Image.Error; text: "找不到桌布檔案，請執行 install.fish" }
        }
    }
    RowLayout {
        Layout.alignment: Qt.AlignHCenter; Layout.leftMargin: Kirigami.Units.largeSpacing; Layout.rightMargin: Kirigami.Units.largeSpacing
        Repeater {
            model: ["network", "target", "boot"]
            Controls.ItemDelegate {
                id: card
                required property string modelData
                Layout.preferredWidth: 220; highlighted: page.pick === modelData; text: page.names[modelData]
                Accessible.onPressAction: clicked()
                onClicked: page.pick = modelData
                contentItem: ColumnLayout {
                    Image { Layout.fillWidth: true; Layout.preferredHeight: width * 9 / 16; source: page.file(card.modelData); sourceSize.width: 440; asynchronous: true }
                    Controls.Label { text: card.text; horizontalAlignment: Text.AlignHCenter; Layout.fillWidth: true; font.bold: card.highlighted; color: card.highlighted ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
                }
            }
        }
    }
    Controls.Label { text: page.about[page.pick]; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; Layout.fillWidth: true; Layout.leftMargin: Kirigami.Units.largeSpacing; Layout.rightMargin: Kirigami.Units.largeSpacing }
    Kirigami.Separator { Layout.fillWidth: true }
    ColumnLayout {
        Layout.fillWidth: true; Layout.margins: Kirigami.Units.largeSpacing; Layout.topMargin: 0
        spacing: Kirigami.Units.smallSpacing
        Repeater {
            model: page.places
            RowLayout {
                id: row
                required property var modelData
                readonly property string now: page.used[modelData.id] || ""
                Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing
                Kirigami.Icon { source: row.modelData.icon; Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium; Layout.preferredHeight: width }
                Controls.Label { text: row.modelData.name; font.bold: true; Layout.preferredWidth: Kirigami.Units.gridUnit * 5 }
                Controls.Label { text: row.now === "none" ? "這台電腦不是用 Plasma Login Manager，無法設定" : (row.now in page.names ? "目前：" + page.names[row.now] : "目前：其他桌布") + "。" + row.modelData.note; opacity: .8; elide: Text.ElideRight; Layout.fillWidth: true }
                Controls.Button { text: "換回原本的"; icon.name: "edit-undo"; visible: row.now in page.names; enabled: !page.backend.busy; Accessible.name: row.modelData.name + "換回原本的"; onClicked: page.backend.useWallpaper("off", row.modelData.id) }
                Controls.Button { text: row.now === page.pick ? "使用中" : "套用"; icon.name: "dialog-ok-apply"; enabled: row.now !== page.pick && row.now !== "none" && !page.backend.busy; Layout.preferredWidth: Kirigami.Units.gridUnit * 5; Accessible.name: row.modelData.name + text; onClicked: page.backend.useWallpaper(page.pick, row.modelData.id) }
            }
        }
    }
}
