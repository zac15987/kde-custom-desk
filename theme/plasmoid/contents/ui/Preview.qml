import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg
// A whole panel in miniature for the settings app, built from the panel's own parts.
// Loaded from the installed plasmoid, next to the generated images.
Item {
    id: p
    property string variant: "network"
    property var cfg: ({})       // this theme's settings
    property int fps: 30
    property bool running: true  // idle loop on
    property url dataDir         // the folder that holds plasma/ and wallpapers/
    property real wave: -999
    readonly property real pad: 10
    implicitWidth: left.width + right.width + 90; implicitHeight: 76
    clip: true
    function pulse() { em.play(); plateL.packets.play(); plateR.packets.play(); mon.pulse(); clock.pulse(); for (const d of [decoL, decoR]) if (d.visible) d.pulse(); sweep.restart() }
    NumberAnimation { id: sweep; target: p; property: "wave"; from: -60; to: p.width + 130; duration: 1900; easing.type: Easing.InOutSine; onFinished: p.wave = -999 }

    Image { anchors.fill: parent; source: p.dataDir + "/wallpapers/WatchDogs-" + p.variant.charAt(0).toUpperCase() + p.variant.slice(1) + ".png"; sourceSize.width: 1600; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignBottom; asynchronous: true }
    Island { id: plateL; variant: p.variant; opaque: p.cfg.opacity; wave: p.wave; span: p.width; x: 6; y: 10; width: left.width + 2 * p.pad; height: 56 }
    Island { id: plateR; variant: p.variant; opaque: p.cfg.opacity; wave: p.wave; span: p.width; mirror: true; x: p.width - width - 6; y: 10; width: right.width + 2 * p.pad; height: 56 }
    Row { id: left; x: 6 + p.pad; height: p.height; spacing: 8
        Deco { id: decoL; visible: p.variant === "boot"; variant: p.variant; anchors.verticalCenter: parent.verticalCenter }
        Emblem { id: em; size: 50; icon: p.cfg.icon; speed: p.cfg.speed; glow: p.cfg.glow; fps: p.fps; idle: p.running; anchors.verticalCenter: parent.verticalCenter }
        Repeater { model: ["system-file-manager", "internet-web-browser", "accessories-text-editor", "utilities-terminal"]
            KSvg.FrameSvgItem { required property string modelData; required property int index
                width: 62; height: 62; anchors.verticalCenter: parent.verticalCenter
                imagePath: String(p.dataDir).replace("file://", "") + "/plasma/desktoptheme/watchdogs-" + p.variant + "/widgets/tasks.svg"; prefix: index === 3 ? "focus" : index ? "normal" : "launcher"
                Kirigami.Icon { anchors.centerIn: parent; width: 32; height: 32; source: parent.modelData } } }
    }
    Row { id: right; x: p.width - width - 6 - p.pad; height: p.height; spacing: 8
        Deco { id: decoR; visible: p.variant === "target"; variant: p.variant; anchors.verticalCenter: parent.verticalCenter }
        Monitor { id: mon; variant: p.variant; compact: true; anchors.verticalCenter: parent.verticalCenter }
        Rectangle { width: tray.width + 20; height: 46; anchors.verticalCenter: parent.verticalCenter; color: p.variant === "boot" ? "transparent" : "#b00a0c0e"; border.width: p.variant === "boot" ? 0 : 2; border.color: "#56636d"
            Row { id: tray; anchors.centerIn: parent; spacing: 10
                Repeater { model: ["audio-volume-high-symbolic", "network-wireless-symbolic", "arrow-up-symbolic"]
                    Kirigami.Icon { required property string modelData; source: modelData; isMask: true; color: "white"; width: 18; height: 18 } } } }
        Clock { id: clock; variant: p.variant; anchors.verticalCenter: parent.verticalCenter }
    }
}
