import QtQuick
import org.kde.taskmanager as TaskManager
import org.kde.kwindowsystem
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.workspace.dbus as DBus
// When the wallpaper rests. The situations and the choices follow Wallpaper Engine: run, mute, pause (the picture stands still), stop (frees the memory).
// If several apply, the strongest wins. Only windows on this screen count, unless AllScreens is set.
Item {
    id: me
    required property var cfg
    required property rect screen
    readonly property var wishes: [focused && cfg.OnFocused, maximized && cfg.OnMaximized, fullscreen && cfg.OnFullscreen, sound && cfg.OnSound, locked && cfg.OnLocked, battery && cfg.OnBattery]
    readonly property string state: wishes.includes("stop") ? "stop" : wishes.includes("pause") ? "pause" : "run"
    readonly property bool mute: wishes.includes("mute")

    readonly property bool shown: !KWindowSystem.showingDesktop
    property var windows: []         // [active, maximized, fullscreen] of every window that is not minimized
    readonly property bool focused: shown && windows.some(w => w[0])
    readonly property bool maximized: shown && windows.some(w => w[1] && !w[2])
    readonly property bool fullscreen: shown && windows.some(w => w[2])
    TaskManager.ActivityInfo { id: activity }
    TaskManager.TasksModel {
        id: tasks
        filterByCurrentVirtualDesktop: true; filterByActivity: true; filterByScreen: !me.cfg.AllScreens; filterMinimized: true; filterHidden: true
        screenGeometry: me.screen; activity: activity.currentActivity; groupMode: TaskManager.TasksModel.GroupDisabled
        onDataChanged: look.restart(); onRowsInserted: look.restart(); onRowsRemoved: look.restart(); onModelReset: look.restart(); onLayoutChanged: look.restart()
    }
    Timer { id: look; interval: 60; running: true
        onTriggered: { const R = TaskManager.AbstractTasksModel, all = []; for (let i = 0; i < tasks.rowCount(); i++) { const at = tasks.index(i, 0), is = role => tasks.data(at, role) === true; if (is(R.IsWindow)) all.push([is(R.IsActive), is(R.IsMaximized), is(R.IsFullScreen)]) } me.windows = all } }

    P5.DataSource { id: power; engine: "powermanagement"; connectedSources: ["AC Adapter"] }
    readonly property bool battery: { const d = power.data["AC Adapter"]; return d ? d["Plugged in"] === false : false }

    property bool locked: false
    DBus.SignalWatcher { enabled: true; busType: DBus.BusType.Session; service: "org.freedesktop.ScreenSaver"; path: "/ScreenSaver"; iface: "org.freedesktop.ScreenSaver"
        function dbusActiveChanged(active) { me.locked = active } }

    // needs the module of the volume widget, so it is only loaded when asked for
    readonly property bool sound: hearing.item?.playing ?? false
    Loader { id: hearing; active: me.cfg.OnSound !== "run"; source: "Hearing.qml" }
}
