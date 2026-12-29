.pragma library
.import "emblems.js" as Emblems
// The five splash screens, drawn on a Canvas. Shared by Plasma's own splash, our player and the settings app.
// Each draws one frame from: t = seconds since the start, p = how far the login is (0..1), n = login steps done (3, 4, 5).
// Space is 1600 x 1000 with the centre at 0,0. Everything must look right at any moment, because Plasma can end it at any time.
const C = '#12c8f4', W = '#fff', S = '#8fa3af', K = '#050708', TAU = Math.PI * 2
const { sin, cos, min, max, floor, abs, exp, PI } = Math
let c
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
// text cut into strips that jump sideways while g > 0
function glitch(s, x, y, px, g, t, col = W) {
    if (g <= 0) return text(s, x, y, px, 1, col, 'left', false)
    for (let i = 0; i < 6; i++) { const h = px * 1.2 / 6, d = (rnd(i + floor(t * 30) * 7) - .5) * 130 * g; c.save(); c.beginPath(); c.rect(-800, y - px * .6 + i * h, 1600, h); c.clip(); text(s, x + d + 9 * g, y, px, .8, C, 'left', false); text(s, x + d, y, px, 1, col, 'left', false); c.restore() }
}
const splashes = [
{ id: 'sequence', name: '幾何序列', length: 5.9, draw(t, p, n) {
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
    // ... and types Plasma
    if (during(1.97, 2.52)) { const k = min(6, floor((u - 2) * 17)); if (k > 0) text('Plasma'.slice(0, k), -190, 0, 104, 1, W, 'left', false); if (k < 6 || during(2.42, 2.5)) cursor(-184 + [0, 72, 101, 159, 217, 310, 368][max(0, k)], -34, 17) }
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
    if (during(5.42, 5.49) || during(5.53, 6.25)) { [74, 318, wide, 409].forEach((x, i) => box(-218, -152 + i * 72, x, 63, 1, i === 2 ? C : W)); if (u > 5.53) text(dec('PLASMA', seg(u, 5.53, 5.75), t), -200, 25, 52, 1, K, 'left', false) }
    for (let i = 0; i < 6; i++) box(-78 + i * 28, 390, 16, 16, i < n ? 1 : i === n ? .3 + .3 * sin(t * 9) : .2, i < n ? W : S)
} },
{ id: 'network', name: '入侵網路', draw(t, p, n) {
    // Flying through a tunnel made of the mesh. Ring k sits D * k ahead; even and odd rings are half a step apart, which gives the triangles.
    const M = 15, N = 14, D = 280, F = 620, far = N * D, go = t * 260 + 1500 * (1 - exp(-1.6 * t)), first = floor(go / D), off = go - first * D
    const roll = .22 * sin(t * .35), bx = 420 * sin(t * .5 + .6), by = 260 * cos(t * .41), front = far * (1 - out(t / 1.1))   // built from the far end towards the viewer
    const ring = []
    for (let k = 0; k <= N; k++) { const a = first + k, z = k * D - off + 150, q = z / far, V = []
        for (let i = 0; i < M; i++) { const s = (a % 512) * 31 + i, g = TAU * (i + (a % 2) / 2 + (rnd(s) - .5) * .4) / M + roll, r = 640 * (.82 + .36 * rnd(s + 7)) + 26 * sin(t * 1.3 + s), zz = max(60, z + (rnd(s + 3) - .5) * 90)
            V.push([(r * 1.25 * sin(g) + bx * q * q * 2) * F / zz, (-r * .9 * cos(g) + by * q * q * 2) * F / zz, zz]) }
        ring.push(V) }
    // the light sits at the far end: walls glow back there and fall into the dark towards the viewer, lines do the opposite
    const lit = z => cl((z - 130) / 420) * cl((z - front) / 420 + (front < 1 ? 1 : 0)), haze = z => exp(-z / 1300), deep = z => cl(z / far) ** .8
    // a pulse of light runs from the viewer into the depth
    const beat = (t + .35) % 1.7 / 1.05, hot = z => beat < 1 ? exp(-(((z - far * beat) / 260) ** 2)) * (1 - beat * .5) : 0
    at(bx * .3, by * .3, () => glow(620, .5 * cl(t * 3)))
    for (let k = N - 1; k >= 0; k--) { const A = ring[k], B = ring[k + 1], even = (first + k) % 2 === 0
        for (let i = 0; i < M; i++) { const h = (i + 1) % M, T = even ? [[A[i], A[h], B[i]], [B[i], B[h], A[h]]] : [[A[i], A[h], B[h]], [B[i], B[h], A[i]]], s = ((first + k) % 512) * 53 + i
            T.forEach((q, j) => { const z = (q[0][2] + q[1][2] + q[2][2]) / 3, o = lit(z), f = rnd(s + j * 401); if (o < .02) return; const b = hot(z)
                if (q.every(v => abs(v[0]) > 900) && q.every(v => v[0] > 0) || q.every(v => v[0] < -820) || q.every(v => v[1] > 520) || q.every(v => v[1] < -520)) return
                // filling is what costs time: one coat per face, and none on faces too dark to see
                const own = o * (f > .9 ? .3 + .4 * deep(z) : (.05 + .5 * deep(z)) * (.35 + .65 * f)), lamp = o * b * (.25 + .6 * f) * cl(z / 1100)
                if (lamp > own * .7) fill(q, own * .5 + lamp, f > .6 ? '#bff1ff' : C); else if (own > .05) fill(q, own + lamp * .6, f > .9 ? C : j ? '#0c6480' : '#1a93b5')
            })
            // every edge once: along the ring, and from this ring to the next
            const o = lit(A[i][2]), z = A[i][2], g = haze(z); if (o < .02) continue
            const near = even ? B[(i + M - 1) % M] : B[h]
            path([near, A[i], A[h]], true); c.moveTo(A[i][0], A[i][1]); c.lineTo(B[i][0], B[i][1])
            c.globalAlpha = cl(o * (.3 + .7 * g)); c.lineWidth = .5 + 3.4 * g; c.strokeStyle = rnd(s) > .65 ? W : '#7fd4ea'; c.stroke() }
        for (const v of A) { const o = lit(v[2]), e = .6 + 2300 / v[2]; if (o > .03) box(v[0] - e, v[1] - e, 2 * e, 2 * e, o * (.3 + haze(v[2]))) } }
    // hosts on the wall: brackets snap on, the name decodes, and they rush past
    for (let i = 0; i < 4; i++) { const life = 2.2, u = t / life + i / 4 + .3, k = floor(u), v = u % 1, a = floor((k - i / 4 - .3) * life * 260 / D) + 11 + i, z = a * D - go + 150; if (z < 420 || z > 1750) continue
        const g = TAU * ((i * .25 + .12) + (rnd(k * 9 + i) - .5) * .1) + roll, q = z / far, x = (560 * 1.25 * sin(g) + bx * q * q * 2) * F / z, y = (-560 * .9 * cos(g) + by * q * q * 2) * F / z, m = F / z, on = out(seg(z, 1750, 1500)), o = on * cl((z - 420) / 160), e = mix(150, 62, on) * m
        for (const [sx, sy] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) line([[x + sx * e, y + sy * e * .5], [x + sx * e, y + sy * e], [x + sx * e * .5, y + sy * e]], 1.5 + 5 * m, o, W)
        box(x - 12 * m, y - 12 * m, 24 * m, 24 * m, o, C)
        // the name sits on the side away from the middle
        const s = ['KWIN', 'PLASMA', 'DBUS', 'WAYLAND', 'SESSION', 'TRAY'][(k * 4 + i) % 6], px = 60 * m, w = s.length * px * .62 + px * .7, ty = y + (y < 0 ? -1 : 1) * (e + px)
        box(x - w / 2, ty - px * .7, w * out(seg(z, 1600, 1350)), px * 1.4, o, W); if (z < 1450) text(dec(s, seg(z, 1450, 1100), t), x - w / 2 + px * .35, ty + px * .04, px, o, K) }
    // data packets running along the walls, towards the viewer, with a tail that stretches as they get close
    for (let i = 0; i < 22; i++) { const u = (t * (.45 + .35 * rnd(i)) + rnd(i + 50)) % 1, z = mix(far * .75, 160, u), g = TAU * rnd(i + 9 + 13 * floor(t * (.45 + .35 * rnd(i)) + rnd(i + 50))) + roll, at3 = z => { const q = z / far; return [(520 * sin(g) + bx * q * q * 2) * F / z, (-400 * cos(g) + by * q * q * 2) * F / z] }
        const o = cl(lit(z) * 1.5); line([at3(z), at3(z + 230)], 1 + 1500 / z, o * .55, C); const v = at3(z), e = 1.5 + 1900 / z; box(v[0] - e, v[1] - e, 2 * e, 2 * e, o, i % 3 ? C : W) }
    // dust close to the eye streaks past
    for (let i = 0; i < 26; i++) { const u = (t * (.7 + .5 * rnd(i + 200)) + rnd(i + 300)) % 1, z = mix(1500, 90, u), g = TAU * rnd(i + 400 + floor(t * (.7 + .5 * rnd(i + 200)) + rnd(i + 300))), d = 130 + 260 * rnd(i + 500), at4 = z => [d * sin(g) * F / z, -d * cos(g) * F / z]; line([at4(z), at4(z + 60)], .6 + 260 / z, .5 * cl(u * 3) * cl((1 - u) * 6), W) }
    const z = out(t / .5); c.globalAlpha = .92; c.fillStyle = K; c.beginPath(); c.arc(0, 0, 112 * z, 0, TAU, false); c.fill(); at(0, 0, () => emblem('dial', 200, t + .2, .8, 2.4), z)
    box(-90, 150, 180, 40, .8 * seg(t, .3, .5), K); text(dec(STEP[n], p > .95 ? 1 : seg(t % 1.2, 0, .5), t), 0, 170, 26, seg(t, .3, .5), W, 'center')
} },
{ id: 'target', name: '目標檔案', draw(t, p, n) {
    // hunts over the screen, snaps on, scans the crystal, then lets you in
    const stops = [[-430, -170], [390, 130], [-210, 190], [0, 0]], i0 = min(3, floor(t / .24)), from = stops[max(0, i0 - 1)], to = stops[i0], h = i0 ? out((t - i0 * .24) / .13) : 1
    const X = mix(from[0], to[0], h), Y = mix(from[1], to[1], h), lock = t - .82, held = lock > 0, z = out(lock / .35), done = p > .86
    for (let x = -800; x <= 800; x += 80) line([[x, -500], [x, 500]], 1, .09, S); for (let y = -480; y <= 480; y += 80) line([[-800, y], [800, y]], 1, .09, S)
    for (let x = -760; x < 800; x += 160) for (let y = -400; y < 480; y += 160) { line([[x - 6, y], [x + 6, y]], 1.5, .35, S); line([[x, y - 6], [x, y + 6]], 1.5, .35, S) }
    // the crosshair spans the whole screen, with a ruler that follows it
    const gap = held ? 300 : 130; for (const s of [-1, 1]) { line([[X + s * gap, Y], [s * 800, Y]], 1.5, .6, S); line([[X, Y + s * gap], [X, s * 500]], 1.5, .6, S) }
    for (let i = -20; i <= 20; i++) { const l = i % 5 ? 8 : 18; line([[X + i * 40, -448], [X + i * 40, -448 + l]], 1.5, .55, S); line([[-770, Y + i * 40], [-770 + l, Y + i * 40]], 1.5, .55, S) }
    text('X' + ('000' + floor(X + 800)).slice(-4) + ' Y' + ('000' + floor(Y + 500)).slice(-4), X + 18, -412, 20, .8, C)
    // brackets: wide while hunting, tight once locked
    const e = held ? mix(330, 262, z) + 4 * sin(t * 2.4) : 170 + 14 * sin(t * 40), blink = held || floor(t * 24) % 3
    if (blink) for (const [x, y] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) line([[X + x * e, Y + y * (e - 70)], [X + x * e, Y + y * e], [X + x * (e - 70), Y + y * e]], 9, 1, held ? C : W)
    if (!held) { box(X - 9, Y - 9, 18, 18, 1, C); text(dec('SEARCHING', .3, t), X - 160, Y + 208, 26, 1, W); return }
    for (const d of [0, .1]) { const u = cl((lock - d) / .5); if (u < 1) line(poly(4, mix(370, 900, out(u)), PI / 4), 6 * (1 - u) + 1, 1 - u, d ? C : W, false) }
    // a ring of ticks, and the crystal: wire above the scan line, solid below it
    for (let i = 0; i < 72; i++) { const a = i * TAU / 72 + t * .25, big = i % 6 === 0; line([P(212, a), P(big ? 236 : 224, a)], big ? 4 : 2, z * (i / 72 < p ? 1 : .35), i / 72 < p ? C : S) }
    arc(200, -t * .8, -t * .8 + 1.9, 5, z); arc(200, -t * .8 + PI, -t * .8 + PI + 1.9, 5, z)
    const scan = done ? -190 : 185 * cos(lock * 2.6), g = 150 * z; glow(230, .3 + .3 * p)
    crystal(g, t * .9, .45 + .2 * sin(t * .7), 0, .9)
    c.save(); c.beginPath(); c.rect(-210, scan, 420, 400); c.clip(); crystal(g, t * .9, .45 + .2 * sin(t * .7), 1, 0); c.restore()
    if (!done) { box(-205, scan - 2, 410, 4, 1, W); box(-205, scan, 410, 26, .16, C) }
    // files: a white flash wipes in, then the text settles
    ;[[-1, -215], [1, -215], [-1, 75], [1, 75]].forEach(([s, y], i) => { const k = out(seg(lock, .1 + i * .16, .4 + i * .16)); if (!k) return
        const w = 320, x = s < 0 ? -700 : 380, ok = i === 3 ? done : n > i + 3 || p > .3 + i * .25, name = [...NAME, 'MATCH'][i], body = i === 3 ? floor(100 * min(1, p * 1.02)) + '%' : STEP[i + 3]
        line([[s * 270, y > 0 ? 150 : -150], [s * 325, y], [s < 0 ? x + w : x, y]], 2, k, W); box(s < 0 ? x + w - 5 : x - 5, y - 5, 10, 10, k, C)
        box(x, y - 74, 190 * k, 32, 1, C); text(dec(name, k * 1.1, t), x + 14, y - 57, 22, k, K)
        box(x, y - 42, w * k, 84, 1, W); if (k > .5) text(dec(body, seg(k, .5, 1) * 1.1, t), x + 16, y + 1, 42, 1, K, 'left', false)
        box(x + w - 58, y - 14, 28, 28, k * (ok ? 1 : .3 + .3 * sin(t * 12)), ok ? C : S)
        for (let b = 0; b < 20; b++) { const v = rnd(b + i * 31 + floor(t * 8 + rnd(b)) * 3); box(x + b * 16, y + 54, 11, 5 + 24 * v * k, .75, ok ? C : S) } })
    if (done) { const k = out((p - .86) / .05), on = floor(t * 12) % 4 || p > .97; box(-400 * k, 310, 800 * k, 78, 1, on ? C : W); if (k > .6) text(dec('PLASMA  ACCESS GRANTED', seg(p, .87, .93), t), 0, 351, 44, 1, K, 'center', false) }
} },
{ id: 'boot', name: '開機序列', draw(t, p, n) {
    const f = t * 7, k0 = floor(f), ease = out((f - k0) * 1.8), bad = t % 1.25 < .2 ? 1 - (t % 1.25) / .2 : 0
    for (let y = -480; y < 500; y += 32) for (let x = -784; x < 800; x += 64) box(x, y, 3, 3, .16, S)
    // full-width slabs shoot in and shrink to their place as the equaliser
    for (let i = 0; i < 16; i++) { const inn = out(seg(t, i * .018, .34 + i * .018)), v = mix(rnd(i * 13 + k0 * 7), rnd(i * 13 + (k0 + 1) * 7), ease), env = .35 + .65 * sin(PI * (i + .5) / 16), w = mix(1700, 70 + 480 * v * env, inn), x = mix(-800, 130, inn), y = -400 + i * 28, col = i % 5 === 2 ? C : W
        box(x, y, w, 20, 1, col); if (inn === 1) { box(x + w + 10, y, 20, 20, .9 * (v > .4), S); const u = (t * 1.6 + rnd(i)) % 1; box(x + w + 40 + 190 * u, y + 5, 10, 10, (1 - u) * (rnd(i + floor(t * 1.6 + rnd(i))) > .5), C) } }
    const z = seg(t, .2, .45); if (!z) return
    // the log
    const L = ['mount /home', 'load kernel modules', 'start user session', 'open message bus', 'init compositor', 'set up outputs', 'load theme', 'read panel layout', 'start plasmashell', 'connect tray', 'draw desktop']
    const m = min(L.length, floor(t * 6) + 1), top = max(0, m - 7); for (let i = top; i < m; i++) { const y = -386 + (i - top) * 38, now = i === m - 1; text(dec(L[i], now && m < L.length ? (t * 6) % 1 : 1, t), -690, y, 25, now ? 1 : .6, W); if (now) box(-690 + L[i].length * 15.1 + 10, y - 13, 14, 26, floor(t * 6) % 2, C); else { box(-262, y - 15, 52, 30, 1, C); text('OK', -236, y + 1, 22, 1, K, 'center') } }
    // the step, torn apart now and then
    at(-600, 0, () => emblem('diamond', 210, t + .2, .8, 2.4), out(z)); glitch(dec(STEP[n], p > .95 ? 1 : seg(t % 1.25, 0, .3), t), -478, -14, 112, bad, t); text('STEP ' + n + ' / 6', -472, 62, 28, 1, C)
    // memory fills up cell by cell
    for (let i = 0; i < 135; i++) { const x = -690 + i % 27 * 24, y = 118 + floor(i / 27) * 24, on = rnd(i * 3 + 1) < p * 1.08, fresh = abs(rnd(i * 3 + 1) - p * 1.08) < .035; box(x, y, 19, 19, on ? 1 : .16, fresh ? C : on ? rnd(i) > .8 ? S : W : S) }
    // the oscilloscope
    line([[130, 178], [690, 178]], 1.5, .4, S); for (let i = 0; i <= 14; i++) line([[130 + i * 40, 172], [130 + i * 40, 184]], 1.5, .5, S)
    const wave = q => { const o = []; for (let i = 0; i <= 80; i++) { const u = i / 80; o.push([130 + 560 * u, 178 + 56 * sin(PI * u) * (sin(u * 21 - t * 9 + q) * .55 + sin(u * 47 + t * 13) * .3 + (rnd(i + floor(t * 20) * 5) - .5) * (.25 + bad))]) } return o }
    line(wave(.9), 2, .7, C); line(wave(0), 4, 1, W)
    // progress
    box(-690, 280, 1130, 78, .14, S); for (let i = 0; i < 38; i++) if (i / 38 < p) box(-690 + i * 29.8, 280, 25, 78, 1, i / 38 > p - .06 ? C : W); box(-690, 370, 1130 * out(z), 4, 1, C)
    glitch(('00' + floor(100 * min(1, p * 1.01))).slice(-3) + '%', 470, 322, 96, bad * .4, t + 5)
} },
{ id: 'reactor', name: '反應爐', draw(t, p, n) {
    // gyroscope rings tumble around a crystal core, swallow energy, and line up as the login completes
    const z = out(t / .7), b = .5 + .5 * sin(t * 4.2), v = t * (1 + p) + t * t * .12, free = 1 - io((p - .1) / .82), full = cl((p - .9) * 10)
    glow(760, (.14 + .4 * p + .1 * b) * z)
    for (let i = 0; i < 24; i++) { const a = i * TAU / 24 + t * .05; line([P(520, a), P(980, a)], 2, .16 * z * (.4 + .6 * rnd(i + floor(t * 6))), C) }
    // energy spirals in along a tilted disc
    const lean = 1.05 + .12 * sin(t * .6), place = (i, u) => { const q = 1 - u, a = rnd(i) * TAU + u * u * 5 + t * .2; return cam(turn([(80 + 820 * q) * sin(a), (rnd(i + 60) - .5) * 300 * q, (80 + 820 * q) * cos(a)], .3, -lean * (.35 + .65 * free) - .25)) }
    const dust = back => { for (let i = 0; i < 64; i++) { const u = (t * (.35 + .3 * rnd(i + 90)) + rnd(i + 30)) % 1, q = place(i, u); if (q[2] > 0 !== back) continue; line([q, place(i, max(0, u - .035))], back ? 2 : 3.5, cl(u * 4) * (back ? .4 : .9) * z, i % 4 ? C : W) } }
    // each ring is split at the core: the far half is thin and dim, the near half is bright
    const R = [185, 250, 318, 390], ring = (i, back) => { const a = v * (1.1 - i * .2) * (i % 2 ? -1 : 1), ty = free * (1.1 * sin(v * .55 + i * 1.7)), tx = free * (1.15 * cos(v * .47 + i * 2.1)), grow = out(seg(t, i * .08, .5 + i * .08)), M = 60
        const pt = (j, d) => cam(turn([(R[i] + d) * grow * sin(j * TAU / M + a), -(R[i] + d) * grow * cos(j * TAU / M + a), 0], ty, tx))
        for (const [d, w] of [[0, [15, 7, 11, 6][i]], [16, 2]]) { c.beginPath(); for (let j = 0; j < M; j++) { if (d === 0 && (j % [20, 30, 12, 60][i]) >= [16, 22, 9, 48][i]) continue; const q = pt(j, d), e = pt(j + 1.05, d); if ((q[2] + e[2] > .01) !== back) continue; c.moveTo(q[0], q[1]); c.lineTo(e[0], e[1]) }
            c.globalAlpha = cl(grow * (back ? .35 : 1) * (d ? .6 : 1)); c.lineWidth = w * (back ? .6 : 1); c.strokeStyle = i === 1 || d ? C : W; c.stroke() } }
    dust(true); for (let i = 3; i >= 0; i--) ring(i, true)
    // sparks jump from the core to the inner ring
    for (let i = 0; i < 4; i++) { const k = floor(t * 14) * 5 + i; if (rnd(k) < .45) continue; const a = rnd(k + 3) * TAU, q = []; for (let j = 0; j <= 6; j++) q.push(P(mix(90, 180, j / 6), a + (rnd(k * 7 + j) - .5) * .32)); line(q, 3, z * .9, i % 2 ? W : C) }
    glow(210, (.5 + .4 * b) * z); crystal((92 + 10 * b + 14 * full) * z, v * .9, v * .6, 1, .85)
    for (let i = 0; i < 4; i++) ring(i, false); dust(false)
    // the gauge around it all
    for (let i = 0; i < 90; i++) { const a = i * TAU / 90, on = i / 90 < p; line([P(440, a), P(on ? 466 : 452, a)], on ? 5 : 3, z * (on ? 1 : .35), on ? i / 90 > p - .03 ? W : C : S) }
    for (const d of [0, .16]) { const u = (t - .55 - d) % 1.7; if (u > 0 && u < 1) arc(110 + 860 * out(u), 0, TAU, 5, .8 * (1 - u), d ? W : C) }
    if (full) arc(440, 0, TAU, 4 + 10 * b, full, C)
    const pc = floor(100 * min(1, p * 1.01)); text('OUTPUT', -740, 330, 26, z, C); text(('00' + pc).slice(-3) + '%', -745, 390, 96, z, W, 'left', false); text(full ? 'ONLINE' : 'CHARGING', 740, 330, 26, z, C, 'right'); text(dec(STEP[n], p > .95 ? 1 : seg(t % 1.2, 0, .4), t), 742, 390, 84, z, W, 'right', false)
} }]
// The ending: v goes 0..1 while the desktop is uncovered. cut() makes holes, rim() draws the edge of the opening.
const cut = f => { c.save(); c.globalCompositeOperation = 'destination-out'; f(); c.restore() }
const END = {
    sequence(v) { const r = 1250 * v ** 2.2 + 150 * out(v * 4), q = poly(6, r, v * PI / 3); cut(() => fill(q)); line(q, 8, 1 - v * .5, W, false); line(poly(6, r * 1.12, -v * PI / 3), 3, 1 - v, C, false) },
    network(v) { const g = 150, h = g * .866; for (let j = -5; j < 6; j++) for (let i = -13; i < 14; i++) { const x = i * g / 2, y = j * h, up = (i + j) % 2 === 0, k = cl(v * 2.3 - Math.hypot(x, y) / 950 - rnd(i * 17 + j) * .25), q = up ? [[x - g / 2, y + h / 2], [x + g / 2, y + h / 2], [x, y - h / 2]] : [[x - g / 2, y - h / 2], [x + g / 2, y - h / 2], [x, y + h / 2]]
        if (k > .35) cut(() => { path(q); c.globalAlpha = 1; c.fill(); c.lineWidth = 2; c.stroke() }); if (k > 0 && k < .75) fill(q, .85 * (1 - k / .75), rnd(i + j * 9) > .75 ? W : C) } },
    target(v) { const a = mix(150, 830, io(v)), b = mix(4, 530, io(v)); cut(() => box(-a, -b, 2 * a, 2 * b)); line([[-a, -b], [a, -b], [a, b], [-a, b]], 3, .8, W, false); for (const [x, y] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) line([[x * a, y * (b - min(b, 90))], [x * a, y * b], [x * (a - 90), y * b]], 14, 1, C) },
    boot(v) { for (let i = 0; i < 13; i++) { const y = -500 + i * 77, k = io(v * 1.6 - abs(i - 6) * .09), w = 1640 * k, d = i % 2 ? 1 : -1; if (!k) continue; cut(() => box(d > 0 ? -820 : 820 - w, y - 1, w, 79)); if (k < 1) box(d > 0 ? -820 + w : 820 - w - 90, y, 90, 77, 1, i % 3 ? W : C) } },
    reactor(v) { const r = 1050 * v ** 1.8 + 70 * out(v * 5); cut(() => { c.globalAlpha = 1; c.beginPath(); c.arc(0, 0, r, 0, TAU, false); c.fill() }); arc(r, 0, TAU, 26 * (1 - v) + 4, 1, C); arc(r * 1.14, 0, TAU, 5, 1 - v); arc(r * .86, 0, TAU, 3, .7 * (1 - v)) }
}
// seconds a full play takes before its ending
function length(id) { return find(id).length || 5 }
function find(id) { return splashes.find(s => s.id === id) || splashes[0] }
// one frame on a w x h canvas: t seconds, p = progress 0..1, step = Plasma's stage, end = 0..1 while the desktop is uncovered
function draw(ctx, w, h, id, t, p, step, end) {
    const s = find(id), z = max(w / 1600, h / 1000); c = ctx
    c.reset(); if (end >= 1) return
    c.fillStyle = K; c.fillRect(0, 0, w, h); c.translate(w / 2, h / 2); c.scale(z, z); c.lineJoin = 'miter'; s.draw(t, p, max(3, min(5, step))); if (end > 0) END[s.id](end)
}
