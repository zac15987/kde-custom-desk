import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5
// All settings live in the settings app, so there is only one place to change them
KCM.SimpleKCM {
    property string cfg_part
    property string cfg_variant
    Kirigami.FormLayout { QQC2.Button { text: "開啟 KDE Custom Desk"; icon.name: "configure"; onClicked: run.connectSource("sh -c 'PATH=\\"$HOME/.local/bin:$PATH\\" exec custom-panel gui'") } }
    P5.DataSource { id: run; engine: "executable"; onNewData: source => disconnectSource(source) }
}
