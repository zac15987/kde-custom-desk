import QtQuick
import org.kde.plasma.private.volume
// Is another program playing sound?
Item {
    id: me
    property int count: 0
    readonly property bool playing: count > 0
    Instantiator {
        model: SinkInputModel {}
        delegate: QtObject {
            required property var model
            readonly property var stream: model.PulseObject
            readonly property string who: stream?.client?.name ?? ""
            readonly property bool other: !!stream && !stream.corked && !stream.muted && !stream.virtualStream && !/plasmashell|QtWebEngine/i.test(who)
            property bool counted: false
            onOtherChanged: count()
            Component.onCompleted: count()
            Component.onDestruction: if (counted) me.count--
            function count() { if (other !== counted) { counted = other; me.count += other ? 1 : -1 } }
        }
    }
}
