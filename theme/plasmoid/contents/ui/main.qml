import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.workspace.calendar as PlasmaCalendar
PlasmoidItem {
    id: root
    readonly property string part: Plasmoid.configuration.part
    readonly property string variant: Plasmoid.configuration.variant
    readonly property bool animate: Plasmoid.configuration.animate
    readonly property string panelPart: part
    property bool animateAll: true   // follows the monitor's setting
    property bool compact: false     // set on narrow screens: numbers only, no small charts
    signal panelPulse()
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: compactRepresentation
    toolTipMainText: part === "clock" ? Qt.formatDate(new Date(), Qt.locale(), Locale.LongFormat) : part === "monitor" ? "系統監控" : ""
    toolTipSubText: part === "clock" ? "點一下開啟月曆" : part === "monitor" ? "點一下開啟系統監視器" : ""
    compactRepresentation: Item {
        id: box
        readonly property bool gap: root.part === "gap"
        Layout.minimumWidth: view.item ? view.item.implicitWidth + 6 : 10
        Layout.maximumWidth: gap ? Infinity : Layout.minimumWidth
        Layout.fillWidth: gap
        Connections { target: root; function onPanelPulse() { if (view.item && view.item.pulse && root.animateAll) view.item.pulse() } }
        Layout.fillHeight: true
        Loader {
            id: view
            anchors.centerIn: parent
            sourceComponent: root.part === "clock" ? clock : root.part === "deco" ? deco : root.part === "gap" ? null : monitor
            width: item ? item.implicitWidth : 0; height: item ? item.implicitHeight : 0
        }
        Component { id: monitor; Monitor { variant: root.variant; compact: root.compact } }
        Component { id: clock; Clock { variant: root.variant; onClicked: root.expanded = !root.expanded } }
        Component { id: deco; Deco { variant: root.variant } }
        Loader { active: root.part === "monitor"; sourceComponent: Overlay { start: box; variant: root.variant; animate: root.animate; cfg: Plasmoid.configuration; screen: Plasmoid.containment.screenGeometry } }
    }
    fullRepresentation: PlasmaCalendar.MonthView {
        Layout.minimumWidth: 340; Layout.minimumHeight: 340
        today: new Date()
        firstDayOfWeek: Qt.locale().firstDayOfWeek
    }
}
