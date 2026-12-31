import QtQuick
// Sees the mouse on the desktop without taking anything from the icons.
// Presses: a handler above everything, which only looks (a passive grab). Movement cannot be watched from there, it would take the highlight away
// from the icons, and not from the window either, because the icon layer keeps it. So the handler for it sits on the icon layer itself.
Item {
    id: me
    signal moved(real x, real y)
    signal gone()
    signal pressed(real x, real y)
    signal released(real x, real y)
    property Item icons: null        // the item of the folder view that listens to the mouse; none in the layout without icons
    property point last: Qt.point(-1, -1)
    function at(p) { if (p.x === last.x && p.y === last.y) return; last = Qt.point(p.x, p.y); moved(p.x, p.y) }   // handlers also report when only the picture below has changed
    function find(item, depth) {
        if (item.hoverEnabled === true && item.hoveredItem !== undefined && item.pressX !== undefined) return item
        if (depth < 24) for (const c of item.children) { const found = c === me ? null : find(c, depth + 1); if (found) return found }
        return null
    }
    // the icons may come later than the wallpaper, or be replaced when the layout changes
    Timer { interval: 1500; repeat: true; running: me.visible && !me.icons; triggeredOnStart: true; onTriggered: if (me.parent) me.icons = me.find(me.parent, 0) }
    HoverHandler { id: hover; parent: me.icons ?? me.parent; enabled: me.visible
        onPointChanged: if (hovered) me.at(parent.mapToItem(me, point.position))
        onHoveredChanged: if (!hovered) { me.last = Qt.point(-1, -1); me.gone() } }
    PointHandler { acceptedButtons: Qt.LeftButton
        onActiveChanged: if (active) me.pressed(point.position.x, point.position.y); else me.released(point.position.x, point.position.y)
        onPointChanged: if (active) me.at(point.position) }
}
