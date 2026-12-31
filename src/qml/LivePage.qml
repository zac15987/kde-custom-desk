import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

// The live wallpaper: what it shows, how lively it is, when it rests. The settings are those of the desktop's own page for it (theme/live-wallpaper).
RowLayout {
    id: page
    required property var backend
    required property bool shown              // the preview only plays while someone can see it
    required property var words
    readonly property string home: backend.dataDir() + "/plasma/wallpapers/local.customdesk.livewallpaper/contents/ui/"
    readonly property var names: ({ network: "入侵網路", boot: "開機序列", video: "影片", web: "網頁" })
    readonly property var icons: ({ video: "video-x-generic", web: "internet-web-browser" })
    readonly property var kinds: [["pulse", "衝擊波"], ["surge", "放電"], ["scan", "掃描"], ["intake", "資料暴增"], ["glitch", "訊號錯亂"], ["blackout", "斷電"]]
    readonly property var now: { try { return JSON.parse(backend.live) } catch (e) { return { on: false } } }
    property var own: ({})                    // the settings as shown
    property var unsaved: ({})
    property string pick: "network"
    property bool known: false
    readonly property bool scene: pick === "network" || pick === "boot"
    readonly property bool loaded: own.Content !== undefined
    readonly property bool using: now.on && own.Content === pick
    readonly property string missing: pick === "video" && !own.VideoFile ? "先選一個影片檔" : pick === "web" && !own.WebAddress ? "先填網址或選 HTML 檔" : ""
    readonly property var sites: { try { return JSON.parse(own.WebSites ?? "[]") } catch (e) { return [] } }
    readonly property bool saved: sites.some(s => s.address === own.WebAddress)
    function ask(...args) { backend.askLive(JSON.stringify(args), take()) }
    readonly property var events: (own.Events ?? "").split(",").filter(k => k)
    onNowChanged: if (now.settings) { own = Object.assign({}, now.settings, unsaved); if (!known) { known = true; pick = own.Content } }
    onVisibleChanged: if (visible) backend.readLive()
    function set(key, value) { if (own[key] === value) return; own = Object.assign({}, own, { [key]: value }); unsaved = Object.assign({}, unsaved, { [key]: value }); later.restart() }
    function take() { later.stop(); const json = JSON.stringify(unsaved); unsaved = {}; return json }
    function saveNow() { if (later.running) backend.writeLive(take()) }
    function path(url) { return decodeURIComponent(url.toString().replace(/^file:\/\//, "")) }
    Timer { id: later; interval: 400; onTriggered: if ("WebAddress" in page.unsaved) page.ask(); else page.backend.writeLive(page.take()) }
    spacing: 0

    component Head: Controls.Label { font.bold: true; Layout.topMargin: Kirigami.Units.largeSpacing }
    component Name: Controls.Label { Layout.preferredWidth: Kirigami.Units.gridUnit * 7; elide: Text.ElideRight }
    component Line: RowLayout {
        id: line
        property alias label: name.text
        property alias from: slider.from
        property alias to: slider.to
        property alias step: slider.stepSize
        property real value
        property string says
        signal picked(int v)
        Layout.fillWidth: true
        Name { id: name; Layout.preferredWidth: Kirigami.Units.gridUnit * 5 }
        Controls.Slider { id: slider; Layout.fillWidth: true; value: line.value; onMoved: line.picked(Math.round(value)); Accessible.name: line.label }
        Controls.Label { text: line.says; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: Kirigami.Units.gridUnit * 5 }
    }
    component Rule: RowLayout {
        id: rule
        required property string key
        property alias label: ruleName.text
        Layout.fillWidth: true
        Name { id: ruleName }
        Controls.ComboBox { Layout.fillWidth: true; textRole: "text"; valueRole: "value"; Accessible.name: rule.label
            model: [{ value: "run", text: "繼續播放" }, { value: "mute", text: "靜音" }, { value: "pause", text: "暫停" }, { value: "stop", text: "停止（釋放記憶體）" }]
            currentIndex: Math.max(0, model.findIndex(m => m.value === page.own[rule.key])); onActivated: page.set(rule.key, currentValue) }
    }
    component Address: RowLayout {
        id: address
        required property string key
        property alias hint: field.placeholderText
        property var filters: []
        Layout.fillWidth: true
        Controls.TextField { id: field; Layout.fillWidth: true; text: page.own[address.key] ?? ""; onEditingFinished: page.set(address.key, text.trim()) }
        Controls.Button { icon.name: "document-open"; text: "選擇…"; onClicked: dialog.open() }
        FileDialog { id: dialog; nameFilters: address.filters.concat("全部檔案 (*)"); onAccepted: page.set(address.key, page.path(selectedFile)) }
    }

    ColumnLayout {
        Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: Kirigami.Units.largeSpacing; spacing: Kirigami.Units.largeSpacing
        RowLayout {
            Layout.fillWidth: true; spacing: Kirigami.Units.smallSpacing
            Repeater {
                model: ["network", "boot", "video", "web"]
                Controls.ItemDelegate {
                    id: card
                    required property string modelData
                    readonly property bool lit: page.pick === modelData
                    Layout.fillWidth: true; Layout.preferredWidth: 100; Layout.maximumWidth: 200; padding: Kirigami.Units.smallSpacing; highlighted: lit; text: page.names[modelData]
                    Accessible.description: page.now.on && page.own.Content === modelData ? "使用中" : ""
                    Accessible.onPressAction: clicked()
                    onClicked: page.pick = modelData
                    contentItem: ColumnLayout {
                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: width * 9 / 16; color: "#101518"
                            Loader { anchors.fill: parent; active: !(card.modelData in page.icons)
                                sourceComponent: Poster { kind: card.modelData; words: page.words; pixels: 440; wait: false
                                    picture: page.backend.dataDir() + "/wallpapers/WatchDogs-" + (kind === "boot" ? "Boot" : "Network") + ".png"
                                    art: page.backend.dataDir() + "/plasma/look-and-feel/local.custompanel.splash." + kind + "/contents/splash/art/" } }
                            Kirigami.Icon { anchors.centerIn: parent; visible: card.modelData in page.icons; source: page.icons[card.modelData] ?? ""; width: Kirigami.Units.iconSizes.large; height: width } }
                        Controls.Label { text: card.text + (card.Accessible.description ? "（使用中）" : ""); horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; Layout.fillWidth: true; font.bold: card.lit; color: card.lit ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
                    }
                }
            }
        }
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            Rectangle {
                anchors.centerIn: parent; width: Math.min(parent.width, parent.height * 16 / 9); height: width * 9 / 16; color: "#050708"; clip: true
                Loader {
                    id: view
                    anchors.fill: parent; active: page.visible && page.loaded && page.pick !== "web"
                    source: page.pick === "web" ? "" : page.home + ({ network: "NetworkScene.qml", boot: "BootScene.qml", video: "VideoContent.qml" })[page.pick]
                    function give(key, value) { if (item && item[key] !== undefined) item[key] = Qt.binding(value) }
                    onLoaded: {
                        give("running", () => page.shown); give("fps", () => page.own.Fps); give("pace", () => page.own.EventPace); give("allowed", () => page.events); give("programs", () => page.own.ShowPrograms)
                        give("words", () => page.words); give("file", () => page.own.VideoFile); give("fit", () => page.own.VideoFit); give("muted", () => true)
                    }
                }
                HoverHandler { id: over; enabled: page.scene; onPointChanged: if (hovered) view.item?.pointAt(point.position.x, point.position.y); onHoveredChanged: if (!hovered) view.item?.pointAway() }
                PointHandler { enabled: page.scene; onActiveChanged: if (active) view.item?.press(point.position.x, point.position.y) }
                Controls.Label { anchors.centerIn: parent; width: parent.width * .8; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: "#dbe9f0"
                    visible: text !== ""; text: view.status === Loader.Error ? "找不到動態桌布的檔案，請執行 install.fish" : page.pick === "web" ? "網頁不在這裡預覽，套用後直接看桌面。\n" + (page.own.WebAddress ?? "") : "" }
            }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter; visible: page.scene; spacing: Kirigami.Units.smallSpacing
            Controls.Label { text: "試看事件" }
            Repeater { model: page.kinds; Controls.Button { required property var modelData; text: modelData[1]; Accessible.name: "試看" + text; onClicked: view.item?.fire(modelData[0]) } }
        }
        Kirigami.Separator { Layout.fillWidth: true }
        RowLayout {
            Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing
            Kirigami.Icon { source: "preferences-desktop-wallpaper"; Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium; Layout.preferredHeight: width }
            Controls.Label { Layout.fillWidth: true; elide: Text.ElideRight; opacity: .8
                text: page.missing || (page.now.on ? "目前：動態桌布「" + page.names[page.own.Content] + "」" : "目前沒有使用動態桌布") + "。所有螢幕，立刻生效" }
            Controls.Button { text: "換回原本的"; icon.name: "edit-undo"; visible: page.now.on; enabled: !page.backend.busy; onClicked: page.backend.useLive("off", page.take()) }
            Controls.Button { text: page.using ? "使用中" : "套用"; icon.name: "dialog-ok-apply"; enabled: page.loaded && !page.using && !page.missing && !page.backend.busy; Layout.preferredWidth: Kirigami.Units.gridUnit * 5; onClicked: page.backend.useLive(page.pick, page.take()) }
        }
    }
    Kirigami.Separator { Layout.fillHeight: true }
    Controls.ScrollView {
        id: side
        Layout.fillHeight: true; Layout.preferredWidth: Kirigami.Units.gridUnit * 19; contentWidth: availableWidth; enabled: page.loaded
        ColumnLayout {
            width: side.availableWidth
            ColumnLayout {
                Layout.margins: Kirigami.Units.largeSpacing; Layout.fillWidth: true
                Head { text: "「" + page.names[page.pick] + "」的設定"; Layout.topMargin: 0 }
                Line { visible: page.scene; label: "事件間隔"; from: 0; to: 60; step: 1; value: page.own.EventPace ?? 9; says: value ? "平均 " + value + " 秒" : "關閉"; onPicked: v => page.set("EventPace", v) }
                Line { visible: page.scene; label: "更新率"; from: 10; to: 60; step: 5; value: page.own.Fps ?? 30; says: "每秒 " + value + " 格"; onPicked: v => page.set("Fps", v) }
                Controls.Label { visible: page.scene; text: "會自動發生的事件" }
                GridLayout { visible: page.scene; enabled: page.own.EventPace > 0; columns: 3; Layout.fillWidth: true
                    Repeater { model: page.kinds
                        Controls.CheckBox { required property var modelData; text: modelData[1]; checked: page.events.includes(modelData[0]); Layout.fillWidth: true
                            onToggled: page.set("Events", page.kinds.map(k => k[0]).filter(k => k === modelData[0] ? checked : page.events.includes(k)).join(",")) } } }
                Controls.Switch { visible: page.pick === "boot"; text: "顯示程式名稱"; checked: page.own.ShowPrograms ?? true; onToggled: page.set("ShowPrograms", checked) }
                Controls.Label { visible: page.pick === "boot"; text: "截圖或分享螢幕時，別人看得到正在執行的程式。"; opacity: .75; wrapMode: Text.Wrap; Layout.fillWidth: true }

                Address { visible: page.pick === "video"; key: "VideoFile"; hint: "影片檔"; filters: ["影片 (*.mp4 *.webm *.mkv *.mov *.avi *.m4v)"] }
                Controls.Switch { visible: page.pick === "video"; text: "顯示完整畫面（可能有黑邊）"; checked: page.own.VideoFit ?? false; onToggled: page.set("VideoFit", checked) }
                Address { visible: page.pick === "web"; key: "WebAddress"; hint: "網址或 HTML 檔"; filters: ["網頁 (*.html *.htm)"] }
                RowLayout { visible: page.pick === "web"; Layout.fillWidth: true
                    Controls.TextField { id: siteName; Layout.fillWidth: true; maximumLength: 30; placeholderText: page.saved ? "新的名稱" : "名稱（可不填）"; Accessible.name: "網站名稱"; onAccepted: if (keep.enabled) keep.clicked() }
                    Controls.Button { id: keep; icon.name: page.saved ? "edit-rename" : "bookmark-new"; text: page.saved ? "改名" : "儲存網站"; enabled: !!page.own.WebAddress && (!page.saved || siteName.text.trim() !== "")
                        onClicked: { const name = siteName.text.trim(); if (name) page.ask("save", name); else page.ask("save"); siteName.clear() } } }
                Repeater { model: page.pick === "web" ? page.sites : []
                    RowLayout { id: site; required property var modelData; Layout.fillWidth: true; spacing: 0
                        Controls.ItemDelegate { Layout.fillWidth: true; text: site.modelData.name; icon.name: "internet-web-browser"; highlighted: page.own.WebAddress === site.modelData.address; Accessible.onPressAction: clicked()
                            Controls.ToolTip.visible: hovered; Controls.ToolTip.delay: 600; Controls.ToolTip.text: site.modelData.address
                            onClicked: page.ask("site", site.modelData.name) }
                        Controls.ToolButton { icon.name: "edit-delete"; display: Controls.AbstractButton.IconOnly; text: "刪除「" + site.modelData.name + "」"; Controls.ToolTip.visible: hovered; Controls.ToolTip.text: text; onClicked: page.ask("forget", site.modelData.name) } } }
                Controls.Switch { visible: page.pick === "web"; text: "隱藏頁首和頁尾"; checked: page.own.WebTrim ?? false; onToggled: page.set("WebTrim", checked) }
                Controls.Switch { visible: page.pick === "web"; text: "自動填滿（依內容決定縮放）"; checked: page.own.WebFill ?? false; onToggled: page.set("WebFill", checked) }
                Line { visible: page.pick === "web"; enabled: !page.own.WebFill; label: "縮放"; from: 50; to: 300; step: 10; value: page.own.WebZoom ?? 100; says: page.own.WebFill ? "自動" : value + "%"; onPicked: v => page.set("WebZoom", v) }
                Controls.TextField { visible: page.pick === "web"; Layout.fillWidth: true; text: page.own.WebHide ?? ""; placeholderText: "另外隱藏（CSS 選擇器，用逗號分開）"; Accessible.name: "另外隱藏的部分"; onEditingFinished: page.set("WebHide", text.trim()) }
                Controls.Switch { visible: page.pick === "web"; text: "一直可以操作（會蓋住桌面圖示）"; checked: page.own.WebFront ?? false; onToggled: page.set("WebFront", checked) }
                Controls.Label { visible: page.pick === "web"; opacity: .75; wrapMode: Text.Wrap; Layout.fillWidth: true
                    text: "關閉時網頁在圖示後面，仍收得到滑鼠移動和點擊。要打字或捲動，在桌面按右鍵選「操作網頁」，結束時把滑鼠移到螢幕上緣。右鍵選單也能切換儲存的網站，或用「點選隱藏」直接點掉不要的部分。" }
                Controls.Switch { visible: !page.scene; text: "靜音"; checked: page.own.Muted ?? true; onToggled: page.set("Muted", checked) }
                Line { visible: page.pick === "video"; enabled: !page.own.Muted; label: "音量"; from: 0; to: 100; step: 5; value: page.own.Volume ?? 60; says: value + "%"; onPicked: v => page.set("Volume", v) }

                Head { text: "什麼時候休息（四種共用）" }
                Rule { key: "OnFocused"; label: "正在使用其他視窗" }
                Rule { key: "OnMaximized"; label: "有視窗最大化" }
                Rule { key: "OnFullscreen"; label: "有視窗全螢幕" }
                Rule { key: "OnSound"; label: "其他程式有聲音" }
                Rule { key: "OnLocked"; label: "鎖定畫面" }
                Rule { key: "OnBattery"; label: "使用電池" }
                Controls.Switch { text: "其他螢幕上的視窗也算"; checked: page.own.AllScreens ?? false; onToggled: page.set("AllScreens", checked) }
            }
        }
    }
}
