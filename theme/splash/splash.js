.pragma library
.import "emblems.js" as Emblems
.import "scenes.js" as Scenes
.import "lettering.js" as Letters
// The five splash screens, drawn on a Canvas. Shared by Plasma's own splash, our player and the settings app.
// Each draws one frame from: t = seconds since the start, p = how far the login is (0..1), n = login steps done (3, 4, 5).
// Space is 1600 x 1000 with the centre at 0,0, or for the ones with `art` the wallpaper's sheet, 1920 x 1080. Everything must look right at any moment, because Plasma can end it at any time.
const C = '#12c8f4', W = '#fff', S = '#8fa3af', K = '#050708', TAU = Math.PI * 2
const { sin, cos, min, max, floor, abs, exp, PI } = Math
let c, words = {}   // words: what the user chose, see lettering.js
const cl = v => max(0, min(1, v)), seg = (t, a, b) => cl((t - a) / (b - a)), out = v => 1 - (1 - cl(v)) ** 3, io = v => (v = cl(v)) < .5 ? 4 * v ** 3 : 1 - (-2 * v + 2) ** 3 / 2
const rnd = i => { const v = sin(i * 127.1 + 311.7) * 43758.5453; return v - floor(v) }
const mix = (a, b, v) => a + (b - a) * v, P = (r, a) => [r * sin(a), -r * cos(a)]
const poly = (n, r, a = 0) => Array.from({ length: n }, (_, i) => P(r, a + TAU * i / n))
function path(q, open) { c.beginPath(); q.forEach((v, i) => i ? c.lineTo(v[0], v[1]) : c.moveTo(v[0], v[1])); if (!open) c.closePath() }
function line(q, w = 3, o = 1, col = W, open = true) { if (o <= 0) return; path(q, open); c.globalAlpha = cl(o); c.lineWidth = w; c.strokeStyle = col; c.stroke() }
function fill(q, o = 1, col = W) { if (o <= 0) return; path(q); c.globalAlpha = cl(o); c.fillStyle = col; c.fill() }
const box = (x, y, w, h, o = 1, col = W) => { if (o > 0 && w > 0) { c.globalAlpha = cl(o); c.fillStyle = col; c.fillRect(x, y, w, h) } }
function arc(r, a, b, w, o = 1, col = W) { if (r <= 0 || o <= 0) return; c.beginPath(); c.arc(0, 0, r, a - PI / 2, b - PI / 2, false); c.globalAlpha = cl(o); c.lineWidth = w; c.strokeStyle = col; c.stroke() }
const G = '01#/<>X%A7E_KRV'
// text that settles from random characters, left to right, as k goes 0..1
const dec = (s, k, t) => [...s].map((h, i) => i < s.length * k - .001 || h === ' ' ? h : i < s.length * k * 1.6 + 2 ? G[floor(rnd(i * 7 + floor(t * 24)) * G.length)] : '').join('')
function text(s, x, y, px, o = 1, col = W, al = 'left', mono = true) { c.globalAlpha = cl(o); c.fillStyle = col; c.font = `bold ${px}px ${mono ? '"Hack"' : '"Liberation Sans"'}`; c.textAlign = al; c.textBaseline = 'middle'; c.fillText(s, x, y) }
function glow(r, o) { if (o <= 0) return; const g = c.createRadialGradient(0, 0, 0, 0, 0, r); g.addColorStop(0, C); g.addColorStop(1, '#0012c8f4'); c.globalAlpha = cl(o); c.fillStyle = g; c.fillRect(-r, -r, 2 * r, 2 * r) }
const at = (x, y, f, s = 1, a = 0) => { c.save(); c.translate(x, y); c.rotate(a); c.scale(s, s); f(); c.restore() }
const STEP = ['', '', '', 'SESSION', 'KWIN', 'PLASMA'], NAME = ['WORKSPACE', 'WINDOWS', 'DESKTOP']
function emblem(id, size, t, g, pulse) { c.save(); c.translate(-size / 2, -size / 2); c.scale(size / 100, size / 100); Emblems.paint(c, id, Emblems.state(t * 60, t * 3.3, floor(t / pulse), t % pulse), g); c.restore() }

// simple 3D: turn a point about y, then x; cam() puts it on screen, z > 0 is further away
const turn = (v, a, b) => { const x = v[0] * cos(a) + v[2] * sin(a), z = v[2] * cos(a) - v[0] * sin(a); return [x, v[1] * cos(b) - z * sin(b), v[1] * sin(b) + z * cos(b)] }
const cam = v => { const k = 1500 / (1500 + v[2]); return [v[0] * k, v[1] * k, v[2]] }
// the 20-sided crystal: corners on a unit ball, faces as corner numbers
const gem = (() => { const g = (1 + Math.sqrt(5)) / 2, l = Math.hypot(1, g), V = [], T = []; for (const a of [-1, 1]) for (const b of [-g, g]) V.push([0, a / l, b / l], [a / l, b / l, 0], [b / l, 0, a / l])
    const near = (a, b) => Math.hypot(V[a][0] - V[b][0], V[a][1] - V[b][1], V[a][2] - V[b][2]) < 1.1
    for (let i = 0; i < 12; i++) for (let j = i + 1; j < 12; j++) for (let k = j + 1; k < 12; k++) if (near(i, j) && near(j, k) && near(i, k)) T.push([i, j, k])
    return { V: V, T: T } })()
function crystal(size, a, b, solid, wire) {
    const V = gem.V.map(v => cam(turn(v.map(x => x * size), a, b)))
    for (const f of gem.T) { const q = f.map(i => V[i]), z = (q[0][2] + q[1][2] + q[2][2]) / size / 2.4, front = z < 0; if (solid && front) { const m = (q[0][0] + q[1][0] + q[2][0] - q[0][1] - q[1][1] - q[2][1]) / size / 5; fill(q, solid * cl(.25 + .5 * -z + m), m > .22 ? W : C) } if (wire) line(q, front ? 3 : 1.5, wire * (front ? 1 : .3), W, false) }
}
// a white label with a pointer, as on the wallpapers; n = letters it will have
function tag(x, y, s, n, px, blue) { const w = n * px * .602 + px * .9, h = px * 1.32, b = y - px * .75; box(x, b - h, w, h, 1, blue ? C : W); fill([[x, b - 1], [x + px * .85, b - 1], [x, y]], 1, blue ? C : W); text(s, x + px * .45, b - h / 2, px, 1, K) }
// the faint grid of squares and diagonals, in the 1600 x 1000 space; o fades it in from the middle
function grid(o) { if (o <= 0) return; const g = 50, r = 1150 * o; c.beginPath(); for (let i = -23; i <= 23; i++) { const v = i * g, h = Math.sqrt(max(0, r * r - v * v)); c.moveTo(v, -h); c.lineTo(v, h); c.moveTo(-h, v); c.lineTo(h, v) }
    c.globalAlpha = .13; c.lineWidth = 1.2; c.strokeStyle = W; c.stroke(); c.beginPath(); for (let i = -36; i <= 36; i++) { const v = i * g; c.moveTo(v - 700, -700); c.lineTo(v + 700, 700); c.moveTo(v + 700, -700); c.lineTo(v - 700, 700) } c.globalAlpha = .06 * o; c.lineWidth = 1; c.stroke() }
// ---- pieces that build themselves (docs/animation-study.md says where these habits come from)
// the first part of a line through the points q, k = 0..1
function trace(q, k, w = 2, o = 1, col = W) { if (k <= 0) return; const d = q.slice(1).map((v, i) => Math.hypot(v[0] - q[i][0], v[1] - q[i][1])); let left = d.reduce((a, b) => a + b, 0) * cl(k); const r = [q[0]]
    for (let i = 0; i < d.length && left > 0; i++) { const u = min(1, left / (d[i] || 1)); r.push([mix(q[i][0], q[i + 1][0], u), mix(q[i][1], q[i + 1][1], u)]); left -= d[i] } line(r, w, o, col) }
// a frame grows out of two opposite corners until the ends meet
function frame(x, y, w, h, k, o = 1, col = W) { trace([[x, y], [x + w, y], [x + w, y + h]], k, 2, o, col); trace([[x + w, y + h], [x, y + h], [x, y]], k, 2, o, col) }
// new parts flicker once when they arrive: on, off, on
const arrive = u => u <= 0 ? 0 : u < .3 ? .75 : u < .5 ? .15 : u < .72 ? 1 : u < .86 ? .4 : 1
// a flat ring segment between two radii
function slab(r0, r1, a, b, o = 1, col = W) { if (o <= 0 || r1 <= r0) return; c.beginPath(); c.arc(0, 0, r1, a - PI / 2, b - PI / 2, false); c.arc(0, 0, r0, b - PI / 2, a - PI / 2, true); c.closePath(); c.globalAlpha = cl(o); c.fillStyle = col; c.fill() }
const PANEL = q => q[4] === 'build'
// the point d pixels along the line q, or nothing beyond its end
function along(q, d) { for (let i = 1; i < q.length; i++) { const l = Math.hypot(q[i][0] - q[i - 1][0], q[i][1] - q[i - 1][1]); if (d <= l) return [mix(q[i - 1][0], q[i][0], d / l), mix(q[i - 1][1], q[i][1], d / l)]; d -= l } }
// the mesh as the signal sees it: how far every node is from the tap (at m), and every line from its nearer end
const NODES = { k: 'SESSION', r: 'PIPEWIRE', d: 'KWIN', m: 'POLKIT', e: 'DBUS', c: 'PLASMA', i: 'NETWORK', n: 'SYSTEMD' }, nodeName = k => k === 'c' ? Letters.upper('network', words) : NODES[k]
let taken
function mesh() { if (taken) return taken; const { nodes: N, edges: E } = Scenes.network, D = { m: 0 }, len = (a, b) => Math.hypot(N[a][0] - N[b][0], N[a][1] - N[b][1])
    for (let k = 0; k < 20; k++) for (const [a, b] of E) for (const [x, y] of [[a, b], [b, a]]) if (x in D && !(D[y] <= D[x] + len(x, y))) D[y] = D[x] + len(x, y)
    return taken = { dist: D, edges: E.map(([a, b, w, o]) => { const [x, y] = D[a] <= D[b] ? [a, b] : [b, a]; return [x, y, D[x], len(a, b), w, o] }) } }
const SCAN = [.6, 1.1], sweep = t => 1920 * io((t - SCAN[0]) / SCAN[1])   // how far the scan has come
const passes = x => { const v = cl(x / 1920); return SCAN[0] + SCAN[1] * (v < .5 ? Math.cbrt(v / 4) : 1 - Math.cbrt(2 * (1 - v)) / 2) }   // ... and when it reaches x
// daylight: the day comes between these two moments of the login, slow at first; reach() is when it gets to a distance
const DAWN = [.5, .8], dawn = p => 1.08 * seg(p, DAWN[0], DAWN[1]) ** 1.7, reach = d => DAWN[0] + (DAWN[1] - DAWN[0]) * (d / 1.08) ** (1 / 1.7)
const back = e => .53 * (1 - e) ** 1.25 - .02 * seg(e, .8, 1)   // and the way back, slower towards the middle
const join = t => seg(t, 3.7, 4.2)   // the drawn mesh hands over to the painted one
// a square of the city sharpens in steps: -1 dark, 0..2 ever finer blocks, 3 the picture
const focus = (i, t) => max(-1, min(3, floor((t - .22 - .34 * rnd(i * 3 + 7)) / .11)))
const splashes = [
{ id: 'sequence', name: '幾何序列', ground: '#000', length: 5.9, draw(t, p, n) {
    // A storyboard: shapes cut in and out like a console waking up. during(a, b) is true inside a scene, v is 0..1 through it.
    // Login comes first, because a login can be over in 2 s.
    const w = 3, u = t % 6.9, f = floor(u * 30), during = (a, b) => u >= a && u < b
    const spokes = (a, b, o = 1) => { for (let i = 0; i < 6; i++) line([P(a, i * PI / 3), P(b, i * PI / 3)], w, o) }
    const cross = (x, y, cy = 0, col = W) => { line([[-x, cy - y], [x, cy + y]], w, 1, col); line([[x, cy - y], [-x, cy + y]], w, 1, col) }
    const hex = (r, a = 0, o = 1) => line(poly(6, r, a), w, o, W, false), dia = (r, a = 0, cy = 0) => at(0, cy, () => line(poly(4, r, a), w, 1, W, false))
    const tri = (top, half, tip, col = W) => line([[-half, top], [half, top], [0, tip]], w, 1, col, false), ring = r => arc(r, 0, TAU, w)

    if (during(0, .1)) spokes(0, 185)
    if (during(.1, .2)) hex(mix(105, 210, seg(u, .1, .2)), PI / 6)
    // the hexagon spins to a stop while nonsense words grow and settle into Login
    if (during(.2, 1.1)) hex(230, PI / 6 + PI / 2 * out(seg(u, .2, 1.02)))
    if (during(.2, 1.13)) {
        const k = floor((u - .2) * 30), right = max(0, min(5, k - 8)), extra = k < 9 ? k + 1 : [8, 6, 6, 4, 3, 2, 2, 1][k - 9] || 0
        let word = 'Login'.slice(0, right); for (let i = 0; i < extra; i++) { const h = 'abcdefghjknoprsuvxyz'[floor(rnd(k * 13 + i * 7) * 20)]; word += word ? h : h.toUpperCase() }
        text(word, -172, 0, 62, 1, W, 'left', false)
    }
    if (during(1.13, 1.2) || during(1.23, 1.3)) hex(230)
    // spokes shoot out through the corners
    if (during(1.3, 1.5)) { const o = u > 1.46 ? .5 : 1; hex(230, 0, o); spokes(mix(18, 230, seg(u, 1.3, 1.47)), 303, o) }
    // three loose lines fall into a triangle
    if (during(1.53, 1.93)) { const z = 1 + 1.27 * exp(-(u - 1.53) * 24); for (const q of [[[-157, -139], [157, -139]], [[-180, -100], [-24, 183]], [[180, -100], [24, 183]]]) line(q.map(v => [v[0] * z, v[1] * z]), w) }
    // a cursor waits
    const cursor = (x, y, z) => { for (let i = 0; i < 4; i++) for (let k = 0; k < 4; k++) box(x + i * z, y + k * z, z - 2, z - 2, (i + k + f) % 2 ? .85 : .5) }
    // ... and types the title
    if (during(1.97, 2.52)) { const word = Letters.title('sequence', words), n = word.length, k = max(0, min(n, floor((u - 2) * 17 * max(1, n / 6)))); c.font = 'bold 104px "Liberation Sans"'; const wide = c.measureText(word).width, px = min(104, 104 * 520 / wide), x = -wide * px / 208, at = k ? c.measureText(word.slice(0, k)).width * px / 104 + 5 : 0
        if (k > 0) text(word.slice(0, k), x, 0, px, 1, W, 'left', false); if (k < n || during(2.42, 2.5)) cursor(x + 6 + at, -34, 17) }
    if (u > 6.3 && u % .3 < .14) cursor(198, 187, 11)
    // rows of x pile up, then bars wipe over them
    const wide = 476, bar = (i, x, len, col = W) => box(-218 + x, -81 + i * 72, len, 63, 1, col), xs = (from, count) => { for (let i = 0; i < 3; i++) for (let k = from; k < min(8, count[i]); k++) text('x', -190 + k * 58, -51 + i * 72, 58, 1, W, 'center', false) }
    if (during(2.55, 2.95)) { const k = floor((u - 2.55) * 30); if (k % 2 === 0) xs(0, [[2, 0, 0], [4, 1, 0], [6, 3, 0], [8, 5, 2], [8, 7, 4], [8, 8, 6]][min(5, k / 2)]) }
    if (during(2.95, 3.11)) { const v = seg(u, 2.95, 3.11), k = floor((u - 2.95) * 30); for (let i = 0; i < 3; i++) bar(i, 0, wide * v); if (k % 2) xs(Math.ceil(v * 8), [8, 8, 8]) }
    if (during(3.11, 3.33)) { const g = during(3.15, 3.19) ? 1 : during(3.19, 3.23) ? 2 : 0; [18, 88, 48].forEach((x, i) => bar(i, x * g, wide, g && i === 1 ? C : W)) }
    // a square turns and swells, struck through twice
    if (during(3.42, 3.95)) { const v = seg(u, 3.42, 3.88); dia(mix(144, 190, io(v)), -PI / 2 * (1 - v), 8); if (during(3.76, 3.83) || u > 3.87) cross(mix(124, 160, v), mix(158, 200, v), 8) }
    // overlays, each only a blink
    if (during(4.05, 4.12)) { dia(285); tri(-180, 255, 285) }
    if (during(4.2, 4.27)) { dia(285); ring(200) }
    if (during(4.35, 4.42)) { tri(-200, 257, 261); ring(200) }
    if (during(4.5, 4.57)) { tri(-200, 257, 261); ring(200); tri(25, 131, -200, C) }
    if (during(4.65, 4.72)) { dia(190, 0, 8); cross(160, 200, 8) }
    // the hexagon returns, is crossed out, and the bars have the last word
    if (during(4.82, 5.16)) hex(mix(142, 184, seg(u, 4.82, 5.16) ** 2.4))
    if (during(5.16, 5.23) || during(5.29, 5.36)) { hex(190); cross(208, 205, 0, C) }
    if (during(5.42, 5.49) || during(5.53, 6.25)) { [74, 318, wide, 409].forEach((x, i) => box(-218, -152 + i * 72, x, 63, 1, i === 2 ? C : W)); if (u > 5.53) { const word = Letters.upper('sequence', words); text(dec(word, seg(u, 5.53, 5.75), t), -200, 25, min(52, 440 / word.length / .602), 1, K, 'left', false) } }
} },
// These three are pictures: the wallpaper in layers (see SplashView.qml), with moving light drawn on top. Same 1920 x 1080 sheet as the wallpaper,
// so at the end of a full play the picture is the wallpaper, and the desktop takes over without a cut.
{ id: 'network', name: '入侵網路', art: { first: true, rest: 3.6 }, length: 5.4, draw(t, p, n) {
    // Breaking in: bars tear the dark open along the cable, the cable is tapped, and from there the signal takes over the mesh node by
    // node. Then one beat: a pulse comes down the cable, and the same wave runs through everything that was taken.
    const N = Scenes.network.nodes, M = mesh(), [A, Z] = Scenes.network.cable, on = (u, d = 0) => [A[0] + (Z[0] - A[0]) * u, A[1] + (Z[1] - A[1]) * u + d], T0 = 1.08, V = 1150
    const keep = 1 - join(t), done = seg(p, .9, .985), rest = 1 - seg(p, .94, 1), tapAt = (385 - A[0]) / (Z[0] - A[0]), tap = on(tapAt), tilt = Math.atan2(Z[1] - A[1], Z[0] - A[0])
    // the bars step across and step away again; what is left of them is the cable
    if (t < .95) at(tap[0], tap[1], () => { const step = v => floor(v / 90) * 90; let y = -330; for (let i = 0; y < 330; i++) { const h = 12 + 46 * rnd(i + 3) ** 2, a = .02 + .16 * rnd(i), far = abs(y + h / 2) / 330, x1 = step(2500 * out((t - a) / .24)), x0 = step(2500 * io((t - a - .2 - .18 * (1 - far)) / .34)); if (rnd(i + 20) > far * .75) box(-700 + x0, y, x1 - x0, h - 3, 1, i % 5 === 2 ? C : W); y += h } }, 1, tilt)
    const go = seg(t, .3, .7); for (const [d, w, o] of [[0, 15, .8], [-13, 2.5, .8], [15, 1.6, .6], [24, 1, .4]]) if (go > 0) line([on(0, d), on(io(go), d)], w, o * keep, C)
    // the tap: brackets close on the cable and a first line leaves it
    const hit = seg(t, .72, .98), r = mix(110, 24, out(hit)); if (hit > 0) at(tap[0], tap[1], () => { const o = arrive(hit * 1.4) * rest; for (const [i, j] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) line([[i * r, j * r * .5], [i * r, j * r], [i * r * .5, j * r]], 3.5, o); box(-7, -7, 14, 14, o * (hit < 1 ? floor(t * 16) % 2 : 1)); text(dec('UPLINK 0x2F', seg(t, .8, 1.05), t), 36, 14, 15, o) }, 1, 0)
    trace([tap, N.m], seg(t, .98, T0), 3, rest, C)
    // the spread: constant speed, a white head on every line, a node answers when it is reached
    const front = (t - T0) * V, B = 1.2, b = t - 2.95, wave = b > 0 ? (b - floor(b / B) * B) * 1900 : -1
    M.edges.forEach(([a, z, d, len, w, o]) => { const g = cl((front - d) / len); if (g <= 0) return; const P0 = N[a], P1 = N[z], q = u => [mix(P0[0], P1[0], u), mix(P0[1], P1[1], u)]
        line([P0, q(g)], w * 1.15, o * keep, C); if (g < 1) { line([q(max(0, g - 90 / len)), q(g)], w + 2, 1); box(q(g)[0] - 5, q(g)[1] - 5, 10, 10) }
        if (wave > d && wave < d + len + 170) line([q(cl((wave - 170 - d) / len)), q(cl((wave - d) / len))], w + 2, .95 * rest)
        if (done > 0) line([P0, P1], w + 2, (1 - done) * .9) })
    const gone = p > .87
    Object.keys(N).forEach((k, i) => { const [x, y] = N[k], age = t - T0 - M.dist[k] / V, again = (wave - M.dist[k]) / 1900; if (age < 0) return
        const e = 5 + 3 * (1 - cl(age / .3)); box(x - e, y - e, 2 * e, 2 * e, rest); for (const u of [age / .5, wave < 0 || again < 0 ? 1 : again / .4]) if (u < 1) at(x, y, () => arc(6 + 44 * out(u), 0, TAU, 2.5, (1 - u) * rest, C))
        const name = nodeName(k); if (gone && floor(t * 24 + i) % 2 || p > .9) return; if (arrive(age / .32) < .3) return
        if (name) { const w = age < .1 ? '' : dec(name, seg(age, .1, .3), t); tag(x, y - 5, w, name.length, k === 'c' ? min(23, 118 / (name.length * .602 + .9)) : 23, k === 'c') } else if (k !== 'h' && k !== 'l') { box(x + 14, y - 4, 7, 7, .8); text((100 + 800 * rnd(i + 2)).toFixed(2), x + 27, y, 13, .7 * rest) } })
    // each beat arrives through the cable
    if (b > -.35) { const u = (b - floor(b / B) * B - (B - .35)) / .35; if (u > 0 || b < 0) { const v = tapAt * (b < 0 ? 1 + b / .35 : u); line([on(max(0, v - .09)), on(v)], 15, rest); } }
    if (done > 0 && done < 1) line([on(0), on(1)], 15 * (1 - done), 1 - done)
    // how far the login is, under the title
    const z = seg(t, 2.35, 2.6) * rest, q = min(1, p / .9); box(613, 662, 694, 1.5, .25 * z); box(613, 661, 694 * q, 3, z, C); text(('00' + floor(100 * q)).slice(-3), 1307, 678, 14, z, W, 'right')
} },
{ id: 'target', name: '目標檔案', art: { first: true, scan: true, rest: 1.7 }, length: 5.8, draw(t, p, n) {
    // Finding someone: the scan makes the city readable, the sight tries one building after the other, and only after the lock does the
    // file open, one line of proof after the other. Then one beat: the target calls, the city answers.
    const { routes, tags, target } = Scenes.target, tiles = scene('target').tiles, scan = sweep(t), F = .58, lock = seg(p, F, F + .035), done = seg(p, .9, .985), rest = 1 - seg(p, .94, 1)
    const hunt = seg(t, 1.45, 1.75) * (1 - seg(p, F + .06, F + .16)); box(0, 0, 1920, 1080, hunt * (.3 + .3 * lock), K)
    if (scan > 0 && scan < 1920) { for (let i = 0; i < 14; i++) box(scan - i * 10 - 10, 0, 10, 1080, .2 * (1 - i / 14), C); box(scan - 2, 0, 4, 1080) }
    tiles.forEach(v => { if (!PANEL(v) || v[6]) return; const u = (t - v[5] + .12) / .3; if (u > 0 && u < 2.2) frame(v[0] + 1, v[1] + 1, v[2] - 2, v[3] - 2, io(u), 1 - seg(u, 1.5, 2.2)) })
    // the sight. It overshoots a little and swings back; the cross leads, the ring follows
    const stops = [[960, 540], ...['BALOO', 'PLASMASHELL', 'DBUS BROKER', 'SYSTEMD', 'KWIN'].map(s => tags.find(g => g[2] === s)), target], k = min(5.999, seg(p, .2, F) * 6), i = floor(k), f = k - i
    const swing = x => x <= 0 ? 0 : 1 - exp(-6.5 * x) * cos(7.5 * x), move = x => { const e = p >= F ? 1 : swing(x); return [mix(stops[i][0], stops[i + 1][0], e), mix(stops[i][1], stops[i + 1][1], e)] }
    const [x, y] = p < .2 ? stops[0] : move(f * 1.5), [X, Y] = p < .2 ? stops[0] : move(f * 1.5 - .16), open = seg(t, 0, .5), o = 1 - seg(p, F + .05, F + .1)
    if (o > 0) { const e = io(open); line([[x - 1920 * e, y], [x + 1920 * e, y]], 1.5, .55 * o); line([[x, y - 1080 * e], [x, y + 1080 * e]], 1.5, .55 * o); box(x - 4, y - 4, 8, 8, o, C)
        const s = seg(t, .35, .75); if (s > 0) at(X, Y, () => { const z = (.2 + .8 * swing(s * 1.2)) * mix(1, .72, out(lock)), found = p >= F, flash = 1 - seg(p, F, F + .05); c.scale(z, z)
            for (let j = 0; j < 72; j++) { const a = j * TAU / 72 + t * .25; line([P(138, a), P(j % 6 ? 150 : 158, a)], j % 6 ? 2.5 : 4, o * (found ? 1 : .85), C) } arc(134, 0, TAU, 2, o, C); arc(60, 0, TAU, 2.5, o, C); if (found) arc(146, 0, TAU, 26, flash)
            for (const [a, b] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) line([[a * 38, b * 22], [a * 38, b * 38], [a * 22, b * 38]], 3.5, o); if (!found && t % .28 < .14) box(-13, -13, 26, 26, o * .9) })
        if (p >= .2) { const ok = p >= F, say = ok ? 'MATCH' : f > .55 ? 'NO MATCH' : 'COMPARING', m = ok ? 98.6 : [12, 31, 8, 44, 67, 98][i] * cl(f * 2.2); const side = X > 1100, left = X + (side ? 170 : 118), top = side ? Y + 10 : Y - 128; box(left, top, 158, 44, .9 * o, ok ? C : K); text(say, left + 10, top + 14, 16, o, ok ? K : W); text(m.toFixed(1) + '%', left + 10, top + 32, 14, o, ok ? K : C) } }
    // locked: the line to the file, then the beat
    if (p > F + .03) trace([[976, 671], [1230, 671], [1258, 612], [1338, 612]], seg(p, F + .03, F + .08), 3, rest, C)
    const B = 1.15, b = t - 4.05, u = p > .66 && b > 0 ? b - floor(b / B) * B : -1, R = 1500 * u
    if (u >= 0) { at(target[0], target[1], () => { c.scale(1, .62); if (u < .6) arc(110 + 700 * out(u / .6), 0, TAU, 4, .8 * (1 - u / .6) * rest, C) })
        tiles.forEach(v => { if (v[4] !== 'flick' || v[2] > 240) return; const w = (R - Math.hypot(v[0] - target[0], (v[1] - target[1]) / .62)) / 450; if (w > 0 && w < 1) box(v[0], v[1] - 7, v[2] * out(w * 2), 3, (1 - seg(w, .5, 1)) * rest, C) })
        routes.forEach(q => { for (let m = 6; m >= 0; m--) { const d = R - m * 13; if (d < 0) continue; const v = along(q, d); if (v) box(v[0] - 4, v[1] - 4, 8, 8, (1 - m / 7) * rest, m ? C : W) } }) }
    if (done > 0 && done < 1) { at(target[0], target[1], () => { c.scale(1, .62); arc(1500 * out(done), 0, TAU, 7 * (1 - done) + 1, 1 - done) }); tiles.forEach(v => { if (PANEL(v)) frame(v[0] + 1, v[1] + 1, v[2] - 2, v[3] - 2, 1, 1 - done, C) }) }
    const z = seg(t, .5, .8) * rest, q = min(1, p / .9); box(750, 1012, 420, 1.5, .3 * z); box(750, 1011, 420 * q, 3, z, C); text(('00' + floor(100 * q)).slice(-3), 1170, 1000, 14, z, W, 'right')
} },
{ id: 'daylight', name: '白晝城市', art: { wave: true }, length: 5.6, ending: 1.4, draw(t, p, n) {
    // From night to day: the city shows as data, the services report in, then a wave runs from the middle through every street and leaves
    // the city in daylight. SplashView.qml draws the wave; here are the links and labels of the night, which hand over to the wallpaper's.
    const { points } = Scenes.daylight, [, hx, hy] = points[0], gone = 1 - seg(p, .93, 1)
    const start = i => i ? 1.15 + i * .11 : .75
    points.forEach(([, x, y, , d], i) => { const from = start(i), day = p >= reach(d), k = io((t - from) / .4), mx = (x + hx) / 2, my = min(y, hy) - 60
        if (i && k > 0) { const q = []; for (let j = 0; j <= 24; j++) { const u = j / 24, v = 1 - u; q.push([v * v * v * hx + 3 * v * u * mx + u * u * u * x, v * v * v * hy + 3 * v * u * my + u * u * u * y]) } trace(q, k, 2.6, gone, day ? '#008fc2' : C); if (k < 1) { const e = q[floor(k * 24)]; box(e[0] - 5, e[1] - 5, 10, 10) }
            const run = (t - 2.5 - i * .03) % 1.1 / .55; if (run >= 0 && run < 1 && !day) { const e = q[floor(run * 24)]; box(e[0] - 3.5, e[1] - 3.5, 7, 7) } } })
    points.forEach(([name, x, y, s, d], i) => { const u = t - start(i) - (i ? .36 : 0); if (u < 0 || p >= reach(d)) return
        if (arrive(u / .3) > .3) { box(x - 5, y - 5, 10, 10); const k = floor(u * 22); tag(x, y - 5, name.slice(0, k) + '*'.repeat(max(0, name.length - k)), name.length, s, !i) } })
    const h = seg(t, .6, .9); if (h > 0) { at(hx, hy, () => { arc(mix(110, 30, out(h)), 0, TAU, 3, arrive(h) * gone, p > .5 ? '#008fc2' : C); arc(mix(150, 48, out(h)), 0, TAU, 1.6, arrive(h) * gone, p > .5 ? '#0b0c0e' : W) }) }
    const ready = points.filter((q, i) => t > 1.6 + i * .11).length, say = 'STARTING SERVICES'; if (t > .5 && p < DAWN[0]) { const k = floor((t - .5) * 22); text(say.slice(0, k) + '*'.repeat(max(0, say.length - k)), 112, 846, 22, 1, W, 'left'); text(('0' + ready).slice(-2) + ' / ' + points.length, 112, 880, 22, 1, C, 'left') }
} },
{ id: 'boot', name: '開機序列', art: {}, draw(t, p, n) {
    // One thing leads to the next, from the middle outwards: a point, the ring, the mark, the lines to the sides, the panels, the title.
    // Once everything stands, a single beat drives all of it: the core beats, the wave reaches the panels, the arcs move on one step.
    const x = 960, y = 392, R = 232, tiles = scene('boot').tiles, q = min(1, p / .9), done = seg(p, .9, .985), rest = 1 - seg(p, .95, 1)   // rest: what is not on the wallpaper goes before the end
    at(x, y, () => {
        // the point opens into the core
        if (t < 1.25) { const o = 1 - seg(t, 1.05, 1.25), k = out(seg(t, 0, .3)); box(-5 * k, -5 * k, 10 * k, 10 * k, o, C); arc(33, 0, TAU * io(seg(t, .12, .5)), 3, o, C)
            // the ring closes from the top down both sides, then hexagon and triangle run round it
            const g = io(seg(t, .25, .7)) * PI; if (g > 0) { arc(R, -g, g, 9, o); if (g < PI) for (const s of [-g, g]) { const e = P(R, s); box(e[0] - 7, e[1] - 7, 14, 14, 1, C) } }
            const hex = poly(6, R * .72); trace([...hex, hex[0]], io(seg(t, .5, .95)), 9, o); trace([hex[0], hex[2], hex[4], hex[0]], io(seg(t, .68, 1.08)), 9, o) }
        // the dial: a faint scale sweeps in, then fills with the login
        for (let i = 0; i < 90; i++) { const b = i * TAU / 90; if (i / 90 > out(seg(t, .6, 1.1))) break; const on = i / 90 < q; line([P(291, b), P(on ? i % 5 ? 299 : 304 : 295, b)], on ? 3 : 1.5, (on ? 1 : .3) * rest, on && i / 90 > q - .035 ? W : on ? C : W) }
    })
    // lines carry the signal from the ring to the sides
    for (const s of [-1, 1]) for (const [dy, from] of [[-189, 233], [78, 290]]) { const k = io(seg(t, .7, 1)), a = [x + s * from, y + dy + (dy < 0 ? 12 : -12)], b = [x + s * 405, y + dy], e = [x + s * 466, y + dy]; if (t < 1.4) trace([a, b, e], k, 2.5, 1 - seg(t, 1.2, 1.4), C) }
    // panels: the frame first, SplashView fills it in
    tiles.forEach(v => { if (!PANEL(v)) return; const u = (t - v[5] + .12) / .3; if (u <= 0 || u > 2.2) return; const o = 1 - seg(u, 1.5, 2.2); if (v[2] > 200) frame(v[0] + 6, v[1] + 6, v[2] - 12, v[3] - 12, io(u), o); else trace([[v[0] + 6, v[1] + 20], [v[0] + v[2] - 6, v[1] + 20]], io(u), 2, o) })
    // the beat
    const B = 1.15, b = t - 2.2, k = floor(b / B), u = b - k * B, pulse = (u, r0, r1, o) => { if (u > 0 && u < 1) at(x, y, () => arc(mix(r0, r1, out(u)), 0, TAU, 3, o * (1 - u), C)) }
    if (b > 0) {
        pulse(u / .7, 36, 226, .9 * rest)
        const a = (k + io(u / .45)) * PI / 6; at(x, y, () => { const o = seg(b, 0, .3) * rest; arc(246, a, a + .9, 5, o, C); arc(246, a + PI, a + PI + .9, 5, o) })
        // the panels answer when the wave gets to them
        tiles.forEach(v => { if (!PANEL(v)) return; const far = Math.hypot(v[0] + v[2] / 2 - x, v[1] + v[3] / 2 - y), w = (u - far / 2400) / .4; if (w <= 0 || w >= 1) return; const m = v[2] > 200 ? 6 : 6, hx = v[0] + m, hw = v[2] - 2 * m, hy = v[1] + (v[2] > 200 ? 28 : 21); box(hx + hw * max(0, 1.6 * w - .6), hy, hw * (min(1, 1.6 * w) - max(0, 1.6 * w - .6)), 3, rest, C) })
    }
    // login complete: one wave through the whole picture lights every frame it passes
    if (done > 0 && done < 1) { const r = 1150 * out(done); at(x, y, () => { arc(r, 0, TAU, 5 * (1 - done) + 1, 1 - done, W); arc(R, 0, TAU, 12, 1 - done, C) }); tiles.forEach(v => { if (!PANEL(v) || v[2] < 200) return; const far = Math.hypot(v[0] + v[2] / 2 - x, v[1] + v[3] / 2 - y); if (r > far) frame(v[0] + 6, v[1] + 6, v[2] - 12, v[3] - 12, 1, 1 - done, C) }) }
    // the bar fills block by block
    const [bx, by, bw, bh] = Scenes.boot.bar, o = seg(t, 1, 1.2); if (p < .9) { box(bx, by - 14, bw * out(seg(t, 1, 1.4)), 1.2, .4); [[0, 260, C], [264, 180, C], [448, 90, W], [542, 42, W], [588, 18, C]].forEach(([a, w, col]) => { box(bx + a, by, w, bh, .15 * o); box(bx + a, by, min(w, max(0, q * 606 - a)), bh, o, col) }); text(('00' + floor(100 * q)).slice(-3) + '%', bx + bw, by + 9, 18, o, W, 'right') }
} },
{ id: 'reactor', name: '反應爐', panels: true, length: 5.8, draw(t, p, n) {
    // A machine being started, with a cause for everything: the rings are lowered into place, the control panels come up and feed the
    // coils through the conduits, the gauge fills, the clamps lock, the core ignites and then burns steadily.
    const q = seg(p, .27, .78), fire = seg(p, .8, .87), dip = seg(p, .775, .8) * (1 - seg(p, .8, .805)), lit = fire > 0 ? out(fire * 1.6) : 0, breath = .5 + .5 * sin(t * 3.2)
    const since = max(0, t - 1.5), spin = since < 3 ? .1 * since * since : .9 + .6 * (since - 3), dim = 1 - .75 * dip
    grid(out(seg(t, 0, 1)))
    glow(640, (.06 + .16 * q + (.42 + .08 * breath) * lit) * seg(t, .9, 1.5) * dim)
    // a ring falls in from in front of the picture: large, thick and faint, then thin and sharp
    const ring = (i, f) => { const u = seg(t, .12 + i * .13, .42 + i * .13); if (u <= 0) return; const e = out(u), z = 1 + 2.2 * (1 - e) ** 1.5, land = 1 - seg(t, .42 + i * .13, .72 + i * .13); c.save(); c.scale(z, z); f((.12 + .88 * e ** 3) * dim, u < 1 ? 5 * (1 - e) : 0, u === 1 ? land : 0); c.restore() }
    // 0: outer blocks
    ring(0, (o, w, l) => { for (let i = 0; i < 48; i++) { if (i % 12 === 0 || i % 12 === 11) continue; const a = i * TAU / 48 + .02; slab(418, 434 + w, a, a + TAU / 48 - .04, o * (.16 + .7 * l + .5 * lit + (i / 48 < q ? .3 : 0)), i / 48 < q || l > .1 ? C : W) } arc(446, 0, TAU, 1.5 + w, .5 * o) })
    // 1: arcs that turn once the machine runs
    ring(1, (o, w, l) => { arc(388, 0, TAU, 1.5 + w, (.35 + l) * o); for (const [a, d, v, col] of [[0, .9, 1, C], [2.3, .5, 1, W], [PI, .9, 1, C], [5.4, .5, 1, W]]) arc(388, a + spin * v, a + d + spin * v, 7 + w, o, col) })
    // 2: scale, turning the other way
    ring(2, (o, w, l) => { for (let i = 0; i < 72; i++) { const a = i * TAU / 72 - spin * .5; line([P(346, a), P(i % 6 ? 354 : 364, a)], 2 + w * .5, o * (i % 6 ? .4 + l : .95)) } arc(338, 0, TAU, 1.5 + w, .6 * o) })
    // 3: the gauge. Fine cells fill up; at ignition they swell and melt into one band
    ring(3, (o, w, l) => { const N = 48, gap = mix(.38, 0, seg(fire, .15, .75)), r0 = mix(296, 268, lit), r1 = mix(308, 322, lit)
        for (let i = 0; i < N; i++) { const a = i * TAU / N, on = i / N < q; slab(r0, r1 + w, a, a + TAU / N * (1 - gap) + (fire > .75 ? .01 : 0), o * (on ? 1 : .2 + .6 * l), on ? i / N > q - .05 && !fire ? W : C : W) }
        if (lit) { arc(262, 0, TAU, 3, lit * o); arc(330, 0, TAU, 3, lit * o); arc(295, 0, TAU, 5, .9 * seg(fire, .6, 1) * o) } })
    // 4: twelve magnet coils around the core; they are switched on in turn
    ring(4, (o, w, l) => { for (let i = 0; i < 12; i++) { const a = i * TAU / 12 - TAU / 24, k = cl(q * 12.5 - i), A = a + .06, B = a + TAU / 12 - .06; slab(172, 236 + w, A, B, o * .1); slab(172, mix(172, 236, out(k)), A, B, o * (.55 + .45 * lit), C); slab(180, 228, A + .05, B - .05, o * (k >= 1 ? .55 + .45 * max(lit, 1 - seg(q * 12.5 - i, 1, 2.2)) : 0)); c.beginPath(); c.arc(0, 0, 236 + w, A - PI / 2, B - PI / 2, false); c.arc(0, 0, 172, B - PI / 2, A - PI / 2, true); c.closePath(); c.globalAlpha = cl(o * (.55 + l)); c.lineWidth = 2; c.strokeStyle = W; c.stroke() } })
    // 5: the core housing
    ring(5, (o, w, l) => { arc(150, 0, TAU, 3 + w, o); arc(142, 0, TAU, 1, .5 * o) })
    // four clamps slide in and lock, one by one, with the gauge
    for (let i = 0; i < 4; i++) { const u = seg(t, 1 + i * .06, 1.3 + i * .06), k = out(seg(q, .2 + i * .22, .27 + i * .22)), r = mix(492, 456, k); if (u > 0) at(0, 0, () => { const o = arrive(u) * dim; line([[-46, -r - 22], [-32, -r], [32, -r], [46, -r - 22]], 4, o); fill([[-14, -r - 10], [14, -r - 10], [0, -r + 10 * k]], o * (k ? 1 : .35), k ? C : W); if (k > 0 && k < 1) line([[-60, -r + 6], [60, -r + 6]], 3, 1 - k, W) }, 1, PI / 4 + i * PI / 2) }
    // conduits: from each panel to the ring; light runs inwards, faster as the charge grows
    const T = scene('reactor').tiles; T.forEach((v, i) => { const side = i < 3 ? -1 : 1, row = i % 3, py = v[1] + v[3] / 2 - 540, x0 = side * 514, a = [-.62, 0, .62][row], e = P(452, side * (PI / 2 + a)), Q = [[x0, py], [side * 490, py], [e[0], e[1]]], k = io(seg(t, v[5] + .5, v[5] + .8)); if (k <= 0) return
        trace(Q, k, 2, .6 * dim); if (k < 1) return; box(x0 - 4, py - 4, 8, 8, dim, C); const y0 = py, len = Math.hypot(e[0] - Q[1][0], e[1] - y0) + 24
        for (let j = 0; j < 2; j++) { const d = ((spin * 3.2 + t * .5 + j / 2 + row * .13) % 1) * len, w = d < 24 ? [x0 - side * d, y0] : [mix(Q[1][0], e[0], (d - 24) / (len - 24)), mix(y0, e[1], (d - 24) / (len - 24))]; box(w[0] - 4, w[1] - 4, 8, 8, dim, j ? W : C) } if (lit) line(Q, 5, lit, C) })
    // the core: three blades light up in turn, then drown in light
    const wake = seg(t, 1, 1.6); if (wake > 0) {
        for (let i = 0; i < 3; i++) { const a = i * TAU / 3 + TAU / 6 + spin * .35, u = (t - 1 - i * .16) / .3, k = cl(q * 3 - i); slab(38, 122, a - PI / 6, a + PI / 6, arrive(u) * (.22 + .5 * k + .28 * lit) * dim, k > 0 || lit ? C : W); if (u > 0) { const e = [P(38, a - PI / 6), P(122, a - PI / 6)], g = [P(122, a + PI / 6), P(38, a + PI / 6)]; line(e, 2.5, dim); line(g, 2.5, dim); arc(122, a - PI / 6, a + PI / 6, 2.5, dim) } }
        arc(24, 0, TAU, 4, wake * dim); arc(24 * (.3 + .2 * breath), 0, TAU, 10, wake * dim, C)
        glow(mix(70, 250, lit), (.3 + .4 * q * (.6 + .4 * breath) + .6 * lit) * wake * dim)
        if (lit) { const r = 58 + 5 * breath; c.beginPath(); c.arc(0, 0, r * lit, 0, TAU, false); c.globalAlpha = 1; c.fillStyle = W; c.fill(); arc(r * lit + 9, 0, TAU, 4, lit, C); for (let i = 0; i < 12; i++) { const a = i * TAU / 12; line([P(r + 22, a), P(mix(r + 22, 160, lit), a)], 4, .8 * lit) } } }
    // ignition: a flat flare and one shock wave
    if (fire > 0) { const u = seg(p, .8, .92); box(-960 * out(u), -2 - 5 * (1 - u), 1920 * out(u), 4 + 10 * (1 - u), .9 * (1 - u)); arc(150 + 950 * out(u), 0, TAU, 10 * (1 - u) + 1, 1 - u); if (fire < .25) glow(900, 1 - fire * 4) }
    // read-outs under the panels
    const s = seg(t, 1.5, 1.9), f = fire > 0; if (s > 0) { text(dec('OUTPUT', s, t), -856, 316, 20, dim, C); text(('00' + floor(100 * q)).slice(-3), -858, 372, 84, dim * s, W, 'left', false); text('%', -704, 388, 34, dim * s, W, 'left', false)
        const say = f ? 'ONLINE' : q > .85 ? 'READY' : q > 0 ? 'CHARGING' : 'STANDBY'; text(dec('CORE', s, t), 856, 316, 20, dim, C, 'right'); if (f) { const w = 226 * out(fire * 2); box(856 - w, 338, w, 64, 1, C) }; if (!f || fire > .3) text(say, f ? 838 : 856, 372, 50, dim * s, f ? K : W, 'right', false) }
} }]
// ---- when each part of a picture appears. The places come from scenes.js (made by theme/art/compose.py), the choreography is ours
const STAGE = {
    daylight([x, y, w, h], i) { return h === 73 ? ['bar', 0, y < 850 ? .8 : .845] : ['flick', 0, reach(Scenes.daylight.points[i][4])] },
    network([x, y, w]) { return w > 600 ? ['bar', 2.2, 0] : ['wipe', 2.6, 0] },
    target([x, y, w, h]) {
        if (w === 248) return ['flick', 1, .59]; if (h === 76) return ['bar', 1, [.67, .72, .77, .83][(y - 376) / 80]]
        if (w > 290) return x < 960 && y < 540 ? ['build', 1, .62] : ['build', y < 540 ? 1.6 : x < 960 ? 1.3 : 1.75, 0]
        return ['flick', passes(x + 20) + .06, 0] },
    // [x, y, w, h] -> [effect, seconds, progress]
    boot([x, y, w, h]) { const right = x > 960 ? .05 : 0
        if (h === 660) return ['flick', 1, 0]; if (h > 140 && w > 800) return ['bar', 1.6, 0]; if (w === 400) return ['wipe', 1.95, 0]
        if (w === 152) return ['build', 1 + (y > 400 ? .24 : y > 200 ? .12 : 0) + right, 0]
        if (w === 402) return ['build', 1.18 + (y > 800 ? .36 : y > 600 ? .24 : y > 300 ? .12 : 0) + right, 0]
        if (y === 910) return ['pop', 1, .9]; if (y === 958) return ['slide', 1.6 + (x - 559) / 116 * .05, 0]
        return ['wipe', y === 1016 ? 1.9 : w > 900 ? .85 : 1.1, 0] },
    reactor([x, y]) { return ['build', .95 + (y > 500 ? .5 : y > 300 ? .25 : 0), 0] }
}
const DONE = {}
function scene(id) { if (!STAGE[id]) return Scenes[id]; if (!DONE[id]) DONE[id] = Object.assign({}, Scenes[id], { tiles: Scenes[id].tiles.map((q, i) => [...q.slice(0, 4), ...STAGE[id](q, i)]) }); return DONE[id] }
// The ending: v goes 0..1 while the desktop is uncovered. cut() makes holes, rim() draws the edge of the opening.
const cut = f => { c.save(); c.globalCompositeOperation = 'destination-out'; f(); c.restore() }
const END = {
    sequence(v) { const r = 1250 * v ** 2.2 + 150 * out(v * 4), q = poly(6, r, v * PI / 3); cut(() => fill(q)); line(q, 8, 1 - v * .5, W, false); line(poly(6, r * 1.12, -v * PI / 3), 3, 1 - v, C, false) },
    reactor(v) { const r = 1050 * v ** 1.8 + 70 * out(v * 5); cut(() => { c.globalAlpha = 1; c.beginPath(); c.arc(0, 0, r, 0, TAU, false); c.fill() }); arc(r, 0, TAU, 26 * (1 - v) + 4, 1, C); arc(r * 1.14, 0, TAU, 5, 1 - v); arc(r * .86, 0, TAU, 3, .7 * (1 - v)) }
}
// seconds a full play takes before its ending
function length(id) { return find(id).length || 5 }
function ending(id) { return find(id).ending || .9 }
function find(id) { return splashes.find(s => s.id === id) || splashes[0] }
// ---- for SplashView.qml: the layers of a picture, in the wallpaper's coordinates
// 0..1 of a tile [x, y, w, h, effect, seconds, progress]; while the desktop is uncovered (end) they go out one by one
const TIME = { wipe: .35, slide: .22, pop: .16, fade: .35, build: .6, bar: .42, flick: .3 }
function shown(q, t, p, end, i) { if (p < q[6]) return 0; if (end > 0 && end > .1 + .7 * rnd(i * 3 + 1)) return 0; return min(cl((t - q[5]) / TIME[q[4]]), q[6] ? cl((p - q[6]) * 5.5 / TIME[q[4]]) : 1) }
const blink = (q, k, t) => q[4] === 'flick' ? arrive(k) : q[4] === 'build' ? k < .5 ? .45 : k < .8 ? .7 : arrive((k - .8) / .2) : q[4] === 'fade' ? k : k < 1 && q[4] === 'pop' ? floor(t * 30) % 2 : 1
// one frame on a w x h canvas: t seconds, p = progress 0..1, step = Plasma's stage, end = 0..1 while the desktop is uncovered
function draw(ctx, w, h, id, t, p, step, end, say) {
    words = say || {}
    const s = find(id), z = s.panels ? max(w / 1920, h / 1080) : max(w / 1600, h / 1000); c = ctx
    c.reset(); if (end >= 1) return
    if (s.art) { const z = max(w / 1920, h / 1080); c.translate(w / 2, h / 2); c.scale(z, z); c.translate(-960, -540); c.lineJoin = 'miter'; if (end > 0) c.globalAlpha = 0; else s.draw(t, p, max(3, min(5, step))); return }
    c.fillStyle = s.ground || K; c.fillRect(0, 0, w, h); c.translate(w / 2, h / 2); c.scale(z, z); c.lineJoin = 'miter'; s.draw(t, p, max(3, min(5, step))); if (end > 0) END[s.id](end)
}
