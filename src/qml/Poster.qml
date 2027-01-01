import QtQuick
import "lettering.js" as Letters
// A wallpaper with the words of the moment: the clean piece of background goes over the old words, the new ones on top
Item {
    id: me
    required property string kind
    required property url picture
    required property url art        // folder with the layers of the splash screen of the same name
    property var words: ({})
    property real detail: width / 1920
    property int pixels: 1920        // width the picture is loaded at
    property bool wait: true
    readonly property alias status: ground.status
    readonly property bool ready: ground.status === Image.Ready && [...Array(pieces.count).keys()].every(i => pieces.itemAt(i)?.ready)
    Image { id: ground; anchors.fill: parent; source: me.picture; sourceSize.width: me.pixels; asynchronous: !me.wait; retainWhileLoading: true }
    Item {
        width: 1920; height: 1080; scale: me.width / 1920; transformOrigin: Item.TopLeft; visible: ground.status === Image.Ready
        Repeater {
            id: pieces
            model: Letters.parts(me.kind)
            Item {
                required property string modelData
                readonly property bool ready: clean.status === Image.Ready && words.drawn
                Image { id: clean; x: words.x; y: words.y; width: words.width; height: words.height; source: me.art + me.kind + "-" + modelData + ".png"; asynchronous: !me.wait; mipmap: me.pixels < 3840 }
                Lettering { id: words; kind: me.kind; part: modelData; words: me.words; art: me.art; detail: me.pixels < 3840 ? Math.max(.25, Math.min(2, me.detail * 2)) : me.detail; film: true; visible: clean.status === Image.Ready }
            }
        }
    }
}
