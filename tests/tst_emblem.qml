import QtQuick
import QtTest
import "../theme/plasmoid/contents/ui"
import "../theme/plasmoid/contents/ui/emblems.js" as Emblems
// qmltestrunner -platform offscreen -input tests
Item {
    width: 200; height: 200
    MouseArea { id: launcher; property int clicks: 0; width: 62; height: 62; hoverEnabled: true; onClicked: clicks++
        Emblem { id: em; anchors.centerIn: parent; size: 50 } }
    TestCase {
        name: "Emblem"; when: windowShown
        function test_clicks_reach_the_launcher() { mouseMove(launcher, 30, 30); verify(launcher.containsMouse); mouseClick(launcher, 30, 30); compare(launcher.clicks, 1) }
        function test_idle_runs_and_stops() {
            em.idle = true; const a = em.angle; wait(200); verify(em.angle !== a)
            em.idle = false; em.since = 99; const b = em.angle; wait(150); compare(em.angle, b); verify(!em.moving)
            em.play(); wait(100); verify(em.moving); verify(em.since < 1)
        }
        function test_every_icon_draws_data() { return Emblems.icons.map(i => ({ tag: i.id, id: i.id })) }
        function test_every_icon_draws(d) { em.idle = true; em.icon = d.id; em.play(); wait(500); const im = grabImage(em); let lit = 0; for (let x = 0; x < 50; x += 2) for (let y = 0; y < 50; y += 2) if (im.red(x, y) > 200) lit++; verify(lit > 10, "lit " + lit) }
    }
}
