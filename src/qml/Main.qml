import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami
import local.custompanel.config
import "emblems.js" as Emblems

Kirigami.ApplicationWindow {
    id: win
    title: "KDE Custom Desk"
    width: 1160; height: 820
    minimumWidth: 800; minimumHeight: 600
    readonly property var names: ({ network: "入侵網路", target: "目標檔案", boot: "開機序列" })
    property var cfg: JSON.parse(backend.load())
    property string edit: "network"
    readonly property var t: cfg.themes[edit]
    property var draft: cfg.words            // words being typed, saved with the button
    readonly property var words: ({ title: draft.title.trim(), system: draft.system.trim() || backend.systemName() })
    function type(key, text) { const d = Object.assign({}, draft); d[key] = text; draft = d }
    function useWords() { const c = JSON.parse(JSON.stringify(cfg)), d = draft; c.words = { title: d.title.trim(), system: d.system.trim() }; later.stop(); cfg = c; draft = c.words; backend.save(JSON.stringify(c)); backend.useWords() }
    readonly property bool live: backend.current === edit
    readonly property bool idling: t.animate && t.idle
    onEditChanged: if (!backend.busy && !backend.failed) backend.message = ""

    // every change goes through here: update, then save once things settle
    function set(key, value) { if (t[key] === value) return; const c = JSON.parse(JSON.stringify(cfg)); c.themes[edit][key] = value; cfg = c; later.restart() }
    function setAll(key, value) { if (cfg[key] === value) return; const c = JSON.parse(JSON.stringify(cfg)); c[key] = value; cfg = c; later.restart() }
    function setSplash(key, value) { if (cfg.splash[key] === value) return; const c = JSON.parse(JSON.stringify(cfg)); c.splash[key] = value; cfg = c; later.restart() }
    function saveNow() { if (later.running) { later.stop(); backend.save(JSON.stringify(cfg)) } }
    function reset() { const c = JSON.parse(JSON.stringify(cfg)); c.themes[edit] = JSON.parse(backend.defaults()).themes[edit]; cfg = c; later.restart() }
    function pulse() { hero.play(); for (let i = 0; i < cards.count; i++) cards.itemAt(i).play(); for (let i = 0; i < looks.count; i++) looks.itemAt(i).play() }

    Backend { id: backend; property bool known: false; onCurrentChanged: { if (!known && current in win.names) win.edit = current; known = true } }
    Timer { id: later; interval: 150; onTriggered: backend.save(JSON.stringify(win.cfg)) }
    onClosing: { saveNow(); livePage.saveNow() }
    Timer { interval: Math.max(3, win.t.pulse) * 1000; repeat: true; running: win.active && win.t.animate && win.t.pulse > 0; onTriggered: win.pulse() }

    component Head: Controls.Label { font.bold: true; Layout.topMargin: Kirigami.Units.largeSpacing }
    component Line: RowLayout {
        id: line
        property alias label: name.text
        property alias from: sl.from
        property alias to: sl.to
        property alias step: sl.stepSize
        property real value
        property string shown
        signal picked(real v)
        Layout.fillWidth: true
        Controls.Label { id: name; Layout.preferredWidth: Kirigami.Units.gridUnit * 5 }
        Controls.Slider { id: sl; Layout.fillWidth: true; value: line.value; onMoved: line.picked(Math.round(value * 100) / 100); Accessible.name: line.label }
        Controls.Label { text: line.shown; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: Kirigami.Units.gridUnit * 3.2 }
    }

    // the three panels, drawn live with their current settings
    header: Rectangle {
        color: Kirigami.Theme.backgroundColor
        implicitHeight: tabs.height + (list.visible ? list.implicitHeight + Kirigami.Units.largeSpacing * 2 : 0)
        Controls.TabBar {
            id: tabs
            anchors { left: parent.left; right: parent.right; top: parent.top }
            onCurrentIndexChanged: if (!backend.busy && !backend.failed) backend.message = ""
            Controls.TabButton { text: "面板"; Accessible.onPressAction: tabs.currentIndex = 0 }
            Controls.TabButton { text: "啟動畫面"; Accessible.onPressAction: tabs.currentIndex = 1 }
            Controls.TabButton { text: "桌布"; Accessible.onPressAction: tabs.currentIndex = 2 }
            Controls.TabButton { text: "動態桌布"; Accessible.onPressAction: tabs.currentIndex = 3 }
        }
        ColumnLayout {
            id: list
            visible: tabs.currentIndex === 0
            anchors { left: parent.left; right: parent.right; top: tabs.bottom; margins: Kirigami.Units.largeSpacing }
            spacing: Kirigami.Units.smallSpacing
            Repeater {
                id: looks
                model: ["network", "target", "boot"]
                Controls.ItemDelegate {
                    id: look
                    required property string modelData
                    readonly property var own: win.cfg.themes[modelData]
                    readonly property bool using: backend.current === modelData
                    function play() { if (strip.item && own.animate) strip.item.pulse() }
                    Layout.fillWidth: true
                    highlighted: win.edit === modelData; text: win.names[modelData]
                    Accessible.description: using ? "使用中" : ""
                    onClicked: win.edit = modelData
                    contentItem: RowLayout {
                        spacing: Kirigami.Units.largeSpacing
                        Controls.Label { text: look.text; font.bold: true; Layout.preferredWidth: Kirigami.Units.gridUnit * 4.5; color: look.highlighted ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
                        Item {
                            id: frame
                            // drawn at real size, scaled down when the window is narrower than a panel
                            readonly property real natural: strip.item ? strip.item.implicitWidth : 1100
                            readonly property real zoom: Math.min(1, width / natural)
                            Layout.fillWidth: true; Layout.preferredHeight: 76 * zoom; clip: true
                            Loader {
                                id: strip
                                source: backend.dataDir() + "/plasma/plasmoids/local.custompanel/contents/ui/Preview.qml"
                                scale: frame.zoom; transformOrigin: Item.TopLeft
                                onLoaded: {
                                    item.variant = look.modelData; item.dataDir = backend.dataDir()
                                    item.cfg = Qt.binding(() => look.own); item.fps = Qt.binding(() => win.cfg.fps)
                                    item.running = Qt.binding(() => look.own.animate && look.own.idle); item.width = Qt.binding(() => frame.width / frame.zoom); item.height = 76
                                }
                            }
                            // the preview only shows; a click anywhere on it picks the panel
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: look.clicked() }
                            Controls.Label { anchors.centerIn: parent; visible: strip.status === Loader.Error; text: "無法顯示預覽：找不到已安裝的面板元件，請執行 install.fish" }
                        }
                        Controls.Button { text: look.using ? "使用中" : "套用"; icon.name: "dialog-ok-apply"; enabled: !look.using && !backend.busy; Layout.preferredWidth: Kirigami.Units.gridUnit * 5; onClicked: { win.edit = look.modelData; backend.apply(look.modelData) } }
                    }
                }
            }
        }
        Kirigami.Separator { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
    }
    Kirigami.PromptDialog {
        id: undo
        title: "還原原本的面板？"; subtitle: "會換回套用 KDE Custom Desk 之前的面板。這裡的設定會留著，之後可以再套用。"
        standardButtons: Kirigami.Dialog.Ok | Kirigami.Dialog.Cancel
        onAccepted: backend.apply("off")
    }

    readonly property bool wordy: draft.title.trim() !== cfg.words.title || draft.system.trim() !== cfg.words.system
    WallpaperPage { anchors.fill: parent; visible: tabs.currentIndex === 2; backend: backend
        draft: win.draft; found: backend.systemName(); changed: win.wordy; words: win.words; onTyped: (k, t) => win.type(k, t); onApplied: win.useWords() }
    LivePage { id: livePage; anchors.fill: parent; visible: tabs.currentIndex === 3; shown: visible && win.active; backend: backend; words: win.words }
    SplashPage { anchors.fill: parent; visible: tabs.currentIndex === 1; shown: visible && win.active && !backend.trying; backend: backend
        draft: win.draft; found: backend.systemName(); changed: win.wordy; words: win.words; onTyped: (k, t) => win.type(k, t); onApplied: win.useWords()
        sound: win.cfg.splash; onSoundPicked: (k, v) => win.setSplash(k, v); onTrying: win.saveNow() }
    RowLayout {
        anchors.fill: parent; spacing: 0; visible: tabs.currentIndex === 0
        Controls.ScrollView {
            id: side
            Layout.fillHeight: true; Layout.preferredWidth: Kirigami.Units.gridUnit * 20
            contentWidth: availableWidth
            ColumnLayout {
                width: side.availableWidth
                ColumnLayout {
                    Layout.margins: Kirigami.Units.largeSpacing; Layout.fillWidth: true
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 230; color: "#101518"; clip: true
                        Emblem { id: hero; anchors.centerIn: parent; size: 150; icon: win.t.icon; speed: win.t.speed; glow: win.t.glow; fps: win.cfg.fps; idle: win.idling }
                        Emblem { id: tiny; anchors { right: parent.right; bottom: parent.bottom; margins: 14 } size: 50; icon: win.t.icon; speed: win.t.speed; glow: win.t.glow; fps: win.cfg.fps; idle: win.idling
                            Connections { target: hero; function onTurnsChanged() { tiny.play() } } }
                    }
                    Controls.Label { text: Emblems.find(win.t.icon).name + "：" + Emblems.find(win.t.icon).idle; wrapMode: Text.Wrap; Layout.fillWidth: true }

                    Head { text: "「" + win.names[win.edit] + "」的設定" }
                    Controls.Switch { text: "播放動畫"; checked: win.t.animate; onToggled: win.set("animate", checked) }
                    Controls.Switch { text: "平時持續運轉"; enabled: win.t.animate; checked: win.t.idle; onToggled: win.set("idle", checked) }
                    Line { label: "運轉速度"; enabled: win.idling; from: .2; to: 3; step: .1; value: win.t.speed; shown: win.t.speed.toFixed(1) + " 倍"; onPicked: v => win.set("speed", v) }
                    Line { label: "爐心藍光"; from: 0; to: 1; step: .05; value: win.t.glow; shown: win.t.glow > 0 ? Math.round(win.t.glow * 100) + "%" : "關閉"; onPicked: v => win.set("glow", v) }
                    Line { label: "脈衝間隔"; enabled: win.t.animate; from: 2; to: 30; step: 1; value: win.t.pulse || 2; shown: win.t.pulse ? win.t.pulse + " 秒" : "關閉"; onPicked: v => win.set("pulse", v < 3 ? 0 : Math.round(v)) }
                    Line { label: "背景濃度"; from: .2; to: 1; step: .02; value: win.t.opacity; shown: Math.round(win.t.opacity * 100) + "%"; onPicked: v => win.set("opacity", v) }
                    RowLayout {
                        Controls.Button { text: "預覽脈衝"; icon.name: "media-playback-start"; onClicked: win.pulse() }
                        Controls.Button { text: "恢復預設"; icon.name: "edit-reset"; onClicked: win.reset() }
                    }

                    Head { text: "三款共用" }
                    Controls.Switch { text: "用電池時停止平時運轉，只留脈衝"; checked: win.cfg.battery_saver; onToggled: win.setAll("battery_saver", checked) }
                    RowLayout {
                        Controls.Label { text: "圖示更新率"; Layout.preferredWidth: Kirigami.Units.gridUnit * 5 }
                        Controls.ComboBox {
                            readonly property var rates: [15, 20, 30, 60]
                            model: rates.map(r => "每秒 " + r + " 格"); currentIndex: rates.indexOf(win.cfg.fps); onActivated: i => win.setAll("fps", rates[i])
                        }
                    }
                }
            }
        }
        Kirigami.Separator { Layout.fillHeight: true }
        Controls.ScrollView {
            id: right
            Layout.fillWidth: true; Layout.fillHeight: true
            contentWidth: availableWidth
            GridLayout {
                id: grid
                width: right.availableWidth
                columns: Math.max(2, Math.floor(width / 170)); rowSpacing: 0; columnSpacing: 0
                Repeater {
                    id: cards
                    model: Emblems.icons.map(i => i.id)
                    Controls.ItemDelegate {
                        id: card
                        required property string modelData
                        readonly property bool chosen: win.t.icon === modelData
                        function play() { em.play() }
                        Layout.fillWidth: true; Layout.preferredHeight: 176; Layout.margins: Kirigami.Units.smallSpacing
                        highlighted: chosen; text: Emblems.find(modelData).name
                        onClicked: { win.set("icon", modelData); em.play() }
                        contentItem: ColumnLayout {
                            Rectangle { Layout.fillWidth: true; Layout.fillHeight: true; color: "#101518"; clip: true
                                Emblem { id: em; anchors.centerIn: parent; size: 84; icon: card.modelData; speed: win.t.speed; glow: win.t.glow; fps: win.cfg.fps; idle: win.idling } }
                            Controls.Label { text: card.text; Layout.alignment: Qt.AlignHCenter; font.bold: card.chosen; color: card.chosen ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
                        }
                    }
                }
            }
        }
    }

    footer: Controls.ToolBar {
        contentItem: RowLayout {
            Kirigami.Icon { source: "dialog-error"; visible: backend.failed; Layout.preferredWidth: Kirigami.Units.iconSizes.small; Layout.preferredHeight: width }
            Controls.Label {
                Layout.fillWidth: true; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
                color: backend.failed ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
                text: backend.message || (tabs.currentIndex === 1 ? "啟動畫面在登入時出現，套用後下次登入生效。" : tabs.currentIndex === 2 ? "先選一張，再決定用在哪裡。原本的桌布會記住，隨時可以換回來。" : tabs.currentIndex === 3 ? "調整會直接存起來，使用中的動態桌布立刻跟著變。和桌面右鍵的桌布設定是同一份。" : win.live ? "調整會直接出現在面板上。" : "這款目前沒有使用，調整會先存起來，套用後生效。")
            }
            Controls.BusyIndicator { running: backend.busy; visible: running; implicitHeight: Kirigami.Units.iconSizes.medium; implicitWidth: implicitHeight }
            Controls.Button { text: "還原原本的面板"; icon.name: "edit-undo"; visible: tabs.currentIndex === 0 && backend.current in win.names; enabled: !backend.busy; onClicked: undo.open() }
        }
    }
}
