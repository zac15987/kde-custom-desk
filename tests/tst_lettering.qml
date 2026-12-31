import QtQuick
import QtTest
import "../theme/splash"
import "../theme/splash/lettering.js" as Letters
import "../theme/splash/splash.js" as Splash
Item {
    id: all
    width: 1260; height: 900
    Rectangle { anchors.fill: parent; color: "#ff0000" }
    Lettering { id: big; kind: "network"; part: "title"; art: Qt.resolvedUrl("../theme/splash/art/"); x: 0; y: 0 }
    TestCase {
        name: "Lettering"; when: windowShown
        function test_defaults() {
            compare(Letters.upper("network", {}), "PLASMA"); compare(Letters.upper("boot", {}), "CACHYOS"); compare(Letters.title("sequence", undefined), "Plasma")
            compare(Letters.upper("boot", { title: "", system: "Arch" }), "ARCH"); compare(Letters.upper("boot", { title: "Neo", system: "Arch" }), "NEO")
        }
        function test_no_word_twice() { compare(Letters.under({ title: "", system: "Arch" }), "ARCH  /  KDE"); compare(Letters.under({ title: "arch", system: "Arch" }), "KDE  PLASMA") }
        function test_every_part_has_its_tile() {   // scenes.js may be made anew: each word must still find its place
            for (const kind of ["network", "boot", "target"]) for (const part of Letters.parts(kind)) compare(Splash.scene(kind).tiles.filter(q => Letters.of(kind, q) === part).length, 1, kind + " " + part)
            for (const kind of ["daylight", "reactor"]) for (const q of Splash.scene(kind).tiles) compare(Letters.of(kind, q), "")
        }
        function test_words_stay_in_their_place_data() { return ["", "A", "CACHYOS", "WWWWWWWWWWWWWWWW", "一二三四五六七八九十一二三四五六"].map(t => ({ tag: t || "default", title: t })) }
        function test_words_stay_in_their_place(d) {
            for (const [kind, part] of [["network", "title"], ["boot", "title"], ["target", "host"]]) {
                big.kind = "network"; big.part = "title"; big.words = { title: d.title, system: "WWWWWWWWWWWWWWWWWWWW" }
                const l = createTemporaryObject(one, all, { kind: kind, part: part, words: big.words }); tryVerify(() => l.drawn)
                const [x, y, w, h] = Letters.PARTS[kind][part], b = l.box
                verify(b[0] >= x && b[0] + b[2] <= x + w && b[1] >= y && b[1] + b[3] <= y + h, kind + " " + b)
            }
        }
        function test_draws() { big.words = { title: "ARCH", system: "Arch" }; tryVerify(() => big.drawn); wait(100); const im = grabImage(all); let n = 0; for (let x = 300; x < 960; x += 4) for (let y = 20; y < 160; y += 4) if (im.green(x, y) > 200) n++; verify(n > 300, n) }
    }
    Component { id: one; Lettering { art: Qt.resolvedUrl("../theme/splash/art/") } }
}
