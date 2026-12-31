import QtQuick
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
// The wallpaper: one of four kinds of content, the rules for when it rests, and the pointer.
WallpaperItem {
    id: root
    readonly property var cfg: root.configuration
    readonly property bool web: cfg.Content === "web"
    readonly property bool scene: cfg.Content === "network" || cfg.Content === "boot"
    property var words: ({})
    property bool operate: false     // the web page is in front of the icons and has mouse and keyboard
    readonly property Item everything: Window.window ? Window.window.contentItem : null

    // Plasma keeps the desktop of a screen that is switched off, without a window. Nothing takes the pictures of a web page there, so they
    // pile up in memory (300 MB a second): such a desktop loads nothing at all.
    readonly property bool placed: Window.window !== null && Window.window.visible

    readonly property var free: root.parent?.availableScreenRect   // of the desktop: without the panels
    contextualActions: web ? [operateAction, pickAction, ...(cfg.WebHide ? [unhideAction] : []), reloadAction, ...siteActions] : []
    PlasmaCore.Action { id: pickAction; text: "點選隱藏"; icon.name: "edit-select"; onTriggered: { root.operate = true; root.picking = true } }
    PlasmaCore.Action { id: unhideAction; text: "復原上次隱藏"; icon.name: "edit-undo"; onTriggered: root.tell("unhide") }
    // the saved pages
    property bool picking: false     // clicking hides parts of the page
    readonly property var sites: { try { return JSON.parse(cfg.WebSites || "[]").slice(0, 10) } catch (e) { return [] } }
    property var siteActions: []
    onSitesChanged: { const old = siteActions; siteActions = sites.map(s => siteAction.createObject(root, { site: s })); for (const a of old) a.destroy() }
    Component { id: siteAction
        PlasmaCore.Action { property var site; text: "網站：" + site.name; icon.name: site.address === root.cfg.WebAddress ? "checkmark" : "internet-web-browser"; onTriggered: root.tell("site", site.name) } }
    // The settings are changed by the script, for all screens. Selectors come from a web page and this goes through a shell: after encoding only harmless signs are left.
    function tell(...words) { command.connectSource("PATH=\"$HOME/.local/bin:$PATH\" custom-panel live call '" + encodeURIComponent(JSON.stringify(words)).replace(/'/g, "%27") + "' # " + Date.now()) }
    P5.DataSource { id: command; engine: "executable"; onNewData: (source, data) => { disconnectSource(source); if (data["exit code"]) console.warn("live wallpaper:", data.stderr) } }
    PlasmaCore.Action { id: operateAction; text: "操作網頁"; icon.name: "input-mouse"; onTriggered: root.operate = true }
    PlasmaCore.Action { id: reloadAction; text: "重新載入網頁"; icon.name: "view-refresh"; onTriggered: content.item?.reload() }
    function stopPicking() { picking = false; operate = front }
    readonly property bool front: web && cfg.WebFront
    onFrontChanged: operate = front
    onWebChanged: if (!web) operate = picking = false
    onOperateChanged: if (!operate) picking = false
    Component.onCompleted: { operate = front; if (scene) exec.connectSource(exec.ask) }
    onSceneChanged: if (scene) exec.connectSource(exec.ask)
    readonly property string stamp: cfg.WordsStamp ?? ""
    onStampChanged: if (scene) exec.connectSource(exec.ask)
    // the title and the name of the system are those chosen in the settings app
    P5.DataSource { id: exec; engine: "executable"; readonly property string ask: "PATH=\"$HOME/.local/bin:$PATH\" custom-panel-config --words"
        onNewData: (source, data) => { disconnectSource(source); try { root.words = JSON.parse(data.stdout) } catch (e) { root.words = {} } } }

    Rules { id: rules; cfg: root.cfg; screen: root.everything ? Qt.rect(root.Screen.virtualX, root.Screen.virtualY, root.Screen.width, root.Screen.height) : Qt.rect(0, 0, 0, 0) }
    Rectangle { anchors.fill: parent; color: "#050708" }
    Item { id: place; anchors.fill: parent
        Loader {
            id: content
            parent: root.operate && root.everything ? root.everything : place
            anchors.fill: parent; z: root.operate ? 1000 : 0
            active: root.placed && rules.state !== "stop"
            source: root.cfg.Content === "video" ? "VideoContent.qml" : root.web ? "WebContent.qml" : root.cfg.Content === "boot" ? "BootScene.qml" : "NetworkScene.qml"
            Binding { target: content.item; property: "running"; value: rules.state !== "pause"; when: content.item?.running !== undefined }
            Binding { target: content.item; property: "fps"; value: root.cfg.Fps; when: content.item?.fps !== undefined }
            Binding { target: content.item; property: "pace"; value: root.cfg.EventPace; when: content.item?.pace !== undefined }
            Binding { target: content.item; property: "allowed"; value: root.cfg.Events.split(","); when: content.item?.allowed !== undefined }
            Binding { target: content.item; property: "programs"; value: root.cfg.ShowPrograms; when: content.item?.programs !== undefined }
            Binding { target: content.item; property: "words"; value: root.words; when: content.item?.words !== undefined }
            Binding { target: content.item; property: "muted"; value: root.cfg.Muted || rules.mute; when: content.item?.muted !== undefined }
            Binding { target: content.item; property: "volume"; value: root.cfg.Volume / 100; when: content.item?.volume !== undefined }
            Binding { target: content.item; property: "file"; value: root.cfg.VideoFile; when: content.item?.file !== undefined }
            Binding { target: content.item; property: "fit"; value: root.cfg.VideoFit; when: content.item?.fit !== undefined }
            Binding { target: content.item; property: "address"; value: root.cfg.WebAddress; when: content.item?.address !== undefined }
            Binding { target: content.item; property: "trim"; value: root.cfg.WebTrim ?? false; when: content.item?.trim !== undefined }
            Binding { target: content.item; property: "hide"; value: root.cfg.WebHide ?? ""; when: content.item?.hide !== undefined }
            Binding { target: content.item; property: "zoom"; value: (root.cfg.WebZoom || 100) / 100; when: root.web && content.item?.hide !== undefined }
            Binding { target: content.item; property: "fill"; value: root.cfg.WebFill ?? false; when: content.item?.fill !== undefined }
            Binding { target: content.item; property: "room"; value: root.free && root.free.height > 0 ? root.free.y + root.free.height : root.height; when: content.item?.room !== undefined }
            Binding { target: content.item; property: "picking"; value: root.picking; when: content.item?.picking !== undefined }
            Connections { target: root.web ? content.item : null; ignoreUnknownSignals: true
                function onPicked(selector) { root.tell("hide", selector) } function onUndone() { root.tell("unhide") } function onEnded() { root.stopPicking() } }
            Binding { target: content.item; property: "operate"; value: root.operate; when: content.item?.operate !== undefined }
            Binding { target: content.item; property: "store"; value: "live-wallpaper-" + root.Screen.name; when: content.item?.store !== undefined }
        }
        // stopped to free memory: a scene leaves its picture behind
        Image { anchors.fill: parent; visible: !content.active && root.scene; source: visible ? "art/" + (root.cfg.Content === "boot" ? "boot.jpg" : "network-first.jpg") : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    }
    Watcher {
        parent: root.everything ?? root; anchors.fill: parent; z: 2000
        visible: !root.operate && rules.state === "run" && root.cfg.Content !== "video"
        onMoved: (x, y) => content.item?.pointAt(x, y)
        onGone: content.item?.pointAway()
        onPressed: (x, y) => content.item?.press(x, y)
        onReleased: (x, y) => content.item?.release(x, y)
    }
    OperateBar { parent: root.everything ?? root; z: 3000; visible: root.operate; picking: root.picking; low: content.item?.low ?? false; onDone: if (root.picking) root.stopPicking(); else root.operate = false }
}
