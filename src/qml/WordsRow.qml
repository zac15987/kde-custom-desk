import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami

// The words in the pictures. Typing changes the previews at once, the button puts them into the files.
RowLayout {
    id: row
    required property var draft      // { title, system } as typed
    required property string found   // the name of this system
    required property bool changed   // not in the files yet
    required property bool busy
    signal typed(string key, string text)
    signal applied()
    spacing: Kirigami.Units.smallSpacing
    component Field: Controls.TextField { onAccepted: if (row.changed && !row.busy) row.applied() }
    Controls.Label { text: "標題文字" }
    Field { text: row.draft.title; maximumLength: 16; placeholderText: "各款原本的字"; Accessible.name: "標題文字"; onTextEdited: row.typed("title", text); Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
    Controls.Label { text: "系統名稱"; Layout.leftMargin: Kirigami.Units.largeSpacing }
    Field { text: row.draft.system; maximumLength: 20; placeholderText: row.found; Accessible.name: "系統名稱"; onTextEdited: row.typed("system", text); Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
    Controls.Button { text: "套用文字"; icon.name: "dialog-ok-apply"; enabled: row.changed && !row.busy; onClicked: row.applied() }
    Controls.Label { text: row.changed ? "預覽已更新，按「套用文字」才會寫進啟動畫面和桌布。" : "留空就用原本的字和偵測到的系統名稱。"; opacity: .75; elide: Text.ElideRight; Layout.fillWidth: true }
}
