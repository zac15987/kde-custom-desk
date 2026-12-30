import QtQuick
import QtTest
import "../theme/splash"
import "../theme/splash/splash.js" as Splash
Item {
    id: all
    width: 320; height: 200
    Rectangle { anchors.fill: parent; color: "#ff0000" }   // stands for the desktop
    SplashClock { id: ck; running: false }
    SplashView { id: view; anchors.fill: parent; clock: ck; kind: "network" }
    SignalSpy { id: painted; target: view; signalName: "painted" }
    SignalSpy { id: over; target: ck; signalName: "finished" }
    TestCase {
        name: "Splash"; when: windowShown
        function init() { ck.stage = 3; ck.ready = false; ck.full = true; ck.restart(); over.clear() }
        function run(seconds) { for (let i = 0; i < Math.round(seconds * 20); i++) ck.advance(.05) }
        function red() { painted.clear(); ck.ticked(); painted.wait(); wait(50); const im = grabImage(all); let n = 0; for (let x = 4; x < 320; x += 8) for (let y = 4; y < 200; y += 8) if (im.red(x, y) > 200 && im.green(x, y) < 60) n++; return n / 1000 }
        function test_draws_and_uncovers_data() { return Splash.splashes.map(s => ({ tag: s.id })) }
        function test_draws_and_uncovers(d) {
            view.kind = d.tag; ck.ready = true; run(3); compare(red(), 0)
            run(2.7); verify(red() > .2, "nothing uncovered"); run(.3); compare(red(), 1); verify(over.count > 0)
        }
        function test_full_waits_for_the_desktop() { run(8); compare(ck.leaving, -1); ck.ready = true; run(.1); verify(ck.leaving > 0) }
        function test_full_plays_to_the_end() { ck.ready = true; run(4.8); compare(ck.leaving, -1); run(.4); verify(ck.leaving > 0) }
        function test_pictures_fit_a_narrower_screen() {   // a 16:10 screen cuts 96 off both sides; only the lines that run off the edge may go there
            for (const id of ["network", "target", "daylight", "boot", "reactor"]) for (const q of Splash.scene(id).tiles) if (q[0] > 0) verify(q[0] >= 95 && q[0] + q[2] <= 1826, id + " " + q)
        }
        function test_every_part_appears() {
            for (const id of ["network", "target", "daylight", "boot", "reactor"]) Splash.scene(id).tiles.forEach((q, i) => { compare(Splash.shown(q, Splash.length(id), 1, 0, i), 1, id + " " + q); compare(Splash.shown(q, 6, 1, .9, i), 0) })
        }
        function test_wave_returns_to_the_middle() { let last = 2; for (let e = 0; e <= 1.001; e += .05) { const r = Splash.back(Math.min(1, e)); verify(r <= last); last = r } verify(Splash.back(0) > .49); verify(last < 0) }
        function test_skip() { ck.skip = true; run(1); compare(ck.leaving, -1); ck.ready = true; run(.1); verify(ck.leaving > 0) }
        function test_not_full_leaves_at_once() { ck.full = false; run(1); ck.ready = true; run(.7); verify(over.count > 0); verify(ck.time < 2) }
        function test_never_stays() { run(21.5); verify(over.count > 0) }
    }
}
