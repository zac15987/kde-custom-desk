import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
// The page in the desktop's settings
Kirigami.FormLayout {
    id: root
    property var configDialog
    property var wallpaperConfiguration
    property var parentLayout
    property string cfg_Content
    property alias cfg_Fps: fps.value
    property alias cfg_EventPace: pace.value
    property string cfg_Events
    property alias cfg_ShowPrograms: programs.checked
    property string cfg_WordsStamp
    property alias cfg_VideoFile: video.text
    property alias cfg_VideoFit: fit.checked
    property alias cfg_WebAddress: web.text
    property alias cfg_WebFront: front.checked
    property alias cfg_WebTrim: trim.checked
    property alias cfg_WebHide: hide.text
    property alias cfg_WebZoom: zoom.value
    property alias cfg_WebFill: fill.checked
    property string cfg_WebSites
    property alias cfg_Muted: muted.checked
    property alias cfg_Volume: volume.value
    property string cfg_OnFocused
    property string cfg_OnMaximized
    property string cfg_OnFullscreen
    property string cfg_OnSound
    property string cfg_OnLocked
    property string cfg_OnBattery
    property alias cfg_AllScreens: every.checked
    readonly property bool scene: cfg_Content === "network" || cfg_Content === "boot"
    twinFormLayouts: parentLayout ? [parentLayout] : []

    component Choice: Controls.ComboBox {
        id: box
        property string value
        signal chosen(string value)
        textRole: "text"; valueRole: "value"
        currentIndex: Math.max(0, model.findIndex(m => m.value === value))
        onActivated: chosen(currentValue)
    }
    component Rule: Choice { model: [{ value: "run", text: "繼續播放" }, { value: "mute", text: "靜音" }, { value: "pause", text: "暫停" }, { value: "stop", text: "停止（釋放記憶體）" }] }

    Choice { Kirigami.FormData.label: "內容："; value: root.cfg_Content; onChosen: v => root.cfg_Content = v
        model: [{ value: "network", text: "入侵網路" }, { value: "boot", text: "開機序列" }, { value: "video", text: "影片" }, { value: "web", text: "網頁" }] }
    Controls.SpinBox { id: fps; visible: root.scene; Kirigami.FormData.label: "每秒格數："; from: 10; to: 165; stepSize: 5; editable: true }
    Controls.SpinBox { id: pace; visible: root.scene; Kirigami.FormData.label: "隨機事件："; from: 0; to: 120; editable: true
        textFromValue: v => v ? "平均每 " + v + " 秒" : "關閉"; valueFromText: s => parseInt(s.replace(/\D/g, "")) || 0 }
    GridLayout { visible: root.scene; enabled: pace.value > 0; columns: 3; Kirigami.FormData.label: "會發生的事件："
        Repeater { model: [["pulse", "衝擊波"], ["surge", "放電"], ["scan", "掃描"], ["intake", "資料暴增"], ["glitch", "訊號錯亂"], ["blackout", "斷電"]]
            Controls.CheckBox { required property var modelData; text: modelData[1]; checked: root.cfg_Events.split(",").includes(modelData[0])
                onToggled: { const on = root.cfg_Events.split(",").filter(k => k && k !== modelData[0]); if (checked) on.push(modelData[0]); root.cfg_Events = on.join(",") } } } }
    Controls.CheckBox { id: programs; visible: root.cfg_Content === "boot"; text: "顯示程式名稱（截圖或分享螢幕時別人看得到）" }

    RowLayout { visible: root.cfg_Content === "video"; Kirigami.FormData.label: "影片檔："
        Controls.TextField { id: video; Layout.preferredWidth: Kirigami.Units.gridUnit * 18; placeholderText: "/home/…/影片.mp4" }
        Controls.Button { icon.name: "document-open"; text: "選擇…"; onClicked: pick.open() } }
    Controls.CheckBox { id: fit; visible: root.cfg_Content === "video"; text: "顯示完整畫面（比例不同時會有黑邊）" }

    RowLayout { visible: root.cfg_Content === "web"; Kirigami.FormData.label: "網址或 HTML 檔："
        Controls.TextField { id: web; Layout.preferredWidth: Kirigami.Units.gridUnit * 18; placeholderText: "https://… 或 /home/…/index.html" }
        Controls.Button { icon.name: "document-open"; text: "選擇…"; onClicked: page.open() } }
    Controls.CheckBox { id: trim; visible: root.cfg_Content === "web"; text: "隱藏頁首和頁尾" }
    Controls.CheckBox { id: fill; visible: root.cfg_Content === "web"; text: "自動填滿（依內容決定縮放）" }
    Controls.SpinBox { id: zoom; visible: root.cfg_Content === "web"; enabled: !fill.checked; Kirigami.FormData.label: "縮放："; from: 50; to: 300; stepSize: 10; editable: true
        textFromValue: v => v + "%"; valueFromText: s => parseInt(s.replace(/\D/g, "")) || 100 }
    Controls.TextField { id: hide; visible: root.cfg_Content === "web"; Kirigami.FormData.label: "另外隱藏："; Layout.preferredWidth: Kirigami.Units.gridUnit * 18; placeholderText: "CSS 選擇器，例如 .banner, #chat" }
    Controls.CheckBox { id: front; visible: root.cfg_Content === "web"; text: "一直可以操作（滑鼠和鍵盤都給網頁，會蓋住桌面圖示）" }
    Controls.Label { visible: root.cfg_Content === "web"; Layout.maximumWidth: Kirigami.Units.gridUnit * 26; wrapMode: Text.Wrap; opacity: .7
        text: "沒有勾選時，網頁在圖示後面，仍會收到滑鼠移動和點擊。要打字或捲動，在桌面按右鍵選「操作網頁」，結束時把滑鼠移到螢幕上緣。" }

    Controls.CheckBox { id: muted; visible: !root.scene; Kirigami.FormData.label: "聲音："; text: "靜音" }
    Controls.Slider { id: volume; visible: root.cfg_Content === "video"; enabled: !muted.checked; from: 0; to: 100; stepSize: 1; Layout.preferredWidth: Kirigami.Units.gridUnit * 12 }

    Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "什麼時候休息" }
    Rule { Kirigami.FormData.label: "正在使用其他視窗："; value: root.cfg_OnFocused; onChosen: v => root.cfg_OnFocused = v }
    Rule { Kirigami.FormData.label: "有視窗最大化："; value: root.cfg_OnMaximized; onChosen: v => root.cfg_OnMaximized = v }
    Rule { Kirigami.FormData.label: "有視窗全螢幕："; value: root.cfg_OnFullscreen; onChosen: v => root.cfg_OnFullscreen = v }
    Rule { Kirigami.FormData.label: "其他程式在播放聲音："; value: root.cfg_OnSound; onChosen: v => root.cfg_OnSound = v }
    Rule { Kirigami.FormData.label: "鎖定畫面："; value: root.cfg_OnLocked; onChosen: v => root.cfg_OnLocked = v }
    Rule { Kirigami.FormData.label: "使用電池："; value: root.cfg_OnBattery; onChosen: v => root.cfg_OnBattery = v }
    Controls.CheckBox { id: every; text: "其他螢幕上的視窗也算（全部螢幕一起休息）" }

    FileDialog { id: pick; nameFilters: ["影片 (*.mp4 *.webm *.mkv *.mov *.avi *.m4v)", "全部檔案 (*)"]; onAccepted: video.text = decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, "")) }
    FileDialog { id: page; nameFilters: ["網頁 (*.html *.htm)", "全部檔案 (*)"]; onAccepted: web.text = decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, "")) }
}
