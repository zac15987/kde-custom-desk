.pragma library
// All launcher icons, drawn on a Canvas. Shared by the panel and the settings app, so the preview is the real thing.
// Icons live in a 100 x 100 box. State s: a = idle angle in degrees, k = turns added by pulses, b = heartbeat 0..1,
// q = squeeze-and-rebound scale (1 at rest), f = flash 0..1, u = seconds since the last pulse.
const C = "#12c8f4", W = "#ffffff", K = "#0a0c0e", R = Math.PI / 180
const sin = Math.sin, cos = Math.cos
let x = null   // the context being drawn on

const pg = (n, r, a = 0, cx = 50, cy = 50) => Array.from({ length: n }, (_, i) => { const t = a * R + 2 * Math.PI * i / n; return [cx + r * sin(t), cy - r * cos(t)] })
const mid = (p, q, t) => [p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t]
function trace(p, open) { x.beginPath(); p.forEach((v, i) => i ? x.lineTo(v[0], v[1]) : x.moveTo(v[0], v[1])); if (!open) x.closePath() }
function ink(o) { x.globalAlpha = Math.max(0, Math.min(1, o)) }
function L(p, w = 6, open = false, o = 1, c = W) { trace(p, open); ink(o); x.lineWidth = w; x.strokeStyle = c; x.stroke() }
function F(p, o = 1, c = W) { trace(p); ink(o); x.fillStyle = c; x.fill() }
function arc(r, a, b, w, cy = 50) { x.beginPath(); x.arc(50, cy, r, (a - 90) * R, (b - 90) * R, false); ink(1); x.lineWidth = w; x.strokeStyle = W; x.stroke() }
function disc(r, c) { x.beginPath(); x.arc(50, 50, r, 0, 2 * Math.PI, false); ink(1); x.fillStyle = c; x.fill() }
function at(dx, dy, fn) { x.save(); x.translate(dx, dy); fn(); x.restore() }
const push = (deg, d, fn) => at(sin(deg * R) * d, -cos(deg * R) * d, fn)

const H = pg(6, 46), O = [50, 50]
// a triangle that turns inside a hexagon of radius r with its corners always on the hexagon
function inscribed(r, deg) { return pg(3, 1, deg).map((p, i) => { const t = (((deg + i * 120) % 60) + 60) % 60, l = r * cos(30 * R) / cos((t - 30) * R); return [50 + (p[0] - 50) * l, 50 + (p[1] - 50) * l] }) }
function heart(r, s) { L(pg(6, r), 4.5); const t = inscribed(r, s.a * .6 + s.k * 240); L(s.q === 1 ? t : t.map(p => mid(O, p, Math.min(1, s.q))), 4.5) }

const icons = [
    { id: "dial", name: "刻度圓環", idle: "三角形在六角形裡轉動，外圈刻度環繞", ring: "circle", glow: 38,
      base: () => disc(39, K),
      draw: s => { for (let i = 0; i < 40; i++) { if (i > 3 && i < 10) continue; const t = (i * 9 + s.a * .4 + s.k * 360) * R; L([[50 + 43 * cos(t), 50 + 43 * sin(t)], [50 + 48 * cos(t), 50 + 48 * sin(t)]], 2.2, true, 1, C) }
          arc(39, 0, 360, 3); heart(32, s) } },
    { id: "crosshair", name: "四向準星", idle: "三角形轉動，四個箭頭跟著呼吸", ring: "sq", glow: 50,
      base: () => F([[0, 0], [100, 0], [100, 100], [16, 100], [0, 84]], 1, K),
      draw: s => { for (let i = 0; i < 4; i++) push(i * 90, -2.5 * s.b + 3 * s.f, () => L([[[37, 14], [50, 4], [63, 14]], [[86, 37], [96, 50], [86, 63]], [[63, 86], [50, 96], [37, 86]], [[14, 63], [4, 50], [14, 37]]][i], 5, true)); heart(33 - 2 * s.b, s) } },
    { id: "diamond", name: "菱形框", idle: "三角形在菱形框裡轉動", ring: "dia", glow: 38,
      base: () => F(pg(4, 46), 1, "#050607"),
      draw: s => { L(pg(4, 46), 2.5, false, .55 + .45 * s.b, "#dbe9f0"); heart(30, s) } },
    { id: "triangles", name: "旋轉三角", idle: "三層三角形各自以不同速度轉動", ring: "tri",
      draw: s => { L(pg(3, 54, 0, 50, 61)); L(pg(3, 25 * s.q, s.a + s.k * 360, 50, 61), 5); F(pg(3, (8 + 3 * s.b) * s.q, -s.a * 1.6 - s.k * 360, 50, 61)) } },
    { id: "cube", name: "空間立方", idle: "三個面像燃料棒輪流亮起", ring: "hex",
      draw: s => [[5, 0, 1], [1, 2, 3], [3, 4, 5]].forEach((f, i) => { const l = .5 + .5 * cos((s.a * 2 - i * 120) * R), p = f.map(j => H[j]).concat([O]); push(i * 120, 1.5 + 9 * s.f, () => { F(p, Math.max(l * l, s.f)); L(p, 4) }) }) },
    { id: "impossible", name: "無限三角", idle: "光沿著三條邊循環流動", ring: "tri",
      draw: s => { const g = s.k * 120, A = pg(3, 54, g, 50, 59), B = pg(3, 33, g, 50, 59)
          for (let i = 0; i < 3; i++) { const j = (i + 1) % 3, l = .5 + .5 * cos((s.a * 2 - i * 120) * R); push(g + 60 + i * 120, 2 + 8 * s.f, () => F([mid(A[i], A[j], .2), A[j], B[j], mid(B[i], B[j], -.02)], Math.max(.22 + .78 * l, s.f))) }
          F(pg(3, (6 + 4 * s.b) * s.q, 180, 50, 59)) } },
    { id: "aperture", name: "六角光圈", idle: "光圈緩慢旋轉，跟著呼吸開合", ring: "hex",
      draw: s => { const t = s.a * .35 + s.k * 60, g = pg(6, 46, t), q = pg(6, (13 + 9 * s.b) * s.q, t + 30); L(g); g.forEach((p, i) => L([p, q[(i + 1) % 6]], 4.5, true)); L(q, 4.5); F(q, s.f) } },
    { id: "crystal", name: "切面晶體", idle: "六個切面依序點亮，像掃描一圈", ring: "hex",
      draw: s => { H.forEach((p, i) => { const l = Math.max(0, cos((s.a * 1.4 - i * 60) * R)); push(i * 60 + 30, 1 + 8 * s.f, () => F([p, H[(i + 1) % 6], O], Math.max(.1 + .9 * l, s.f))) }); L(H, 4.5) } },
    { id: "rings", name: "破碎圓環", idle: "內外兩圈反向旋轉，爐心持續脈動", ring: "circle",
      draw: s => { const o = s.a * .8 + s.k * 360, n = -s.a * 1.3 - s.k * 360, r = 29 * (1 + (s.q - 1) * .5); arc(44, o + 20, o + 150, 7); arc(44, o + 170, o + 290, 7); arc(44, o + 310, o + 360, 7); arc(r, n, n + 110, 6); arc(r, n + 140, n + 300, 6); F(pg(3, (13 + 5 * s.b) * s.q, s.k * 120)) } },
    { id: "orbit", name: "三角穿圓", idle: "圓環繞著爐心轉，菱形爐心脈動", ring: "tri",
      draw: s => { const n = s.a * 1.2, r = 29 * (1 + (s.q - 1) * .6); L(pg(3, 52, s.k * 120, 50, 58)); arc(r, n, n + 150, 6, 58); arc(r, n + 180, n + 330, 6, 58); F(pg(4, (9 + 5 * s.b) * s.q, s.a * .5, 50, 58)) } },
    { id: "split", name: "錯位六角", idle: "左右兩半緩慢錯開又合攏，爐心轉動", ring: "hex",
      draw: s => { const d = (2 + 4 * s.b) * s.q + 6 * s.f, e = 3 * sin(s.a * 9 / 7 * R); at(-d, e, () => L([[47, 7], H[5], H[4], [47, 93]], 6, true)); at(d - 1, -e, () => F([[53, 2], H[1], H[2], [53, 98], [53, 74], [70, 62], [70, 38], [53, 26]])); F(pg(4, (9 + 3 * s.b) * s.q, s.a + s.k * 180)) } },
    { id: "squares", name: "雙方交錯", idle: "兩個方框反向轉動，不斷交錯", ring: "sq",
      draw: s => { L(pg(4, 46, 45 + s.a * .5 + s.k * 180)); L(pg(4, 46, -s.a * .5 - s.k * 180)); F(pg(4, (11 + 6 * s.b) * s.q)) } },
    { id: "hourglass", name: "對向三角", idle: "上下三角輪流充能，箭頭往中間送", ring: "sq",
      draw: s => { const d = (1 - s.q) * 10 - 5 * s.f, y = 8 + 34 * (1 - s.b), z = 92 - 34 * s.b, w = (47 - y) * 37 / 39, v = (z - 53) * 37 / 39
          at(0, d, () => { L([[13, 8], [87, 8], [50, 47]], 5); F([[50, 47], [50 + w, y], [50 - w, y]]) }); at(0, -d, () => { L([[13, 92], [87, 92], [50, 53]], 5); F([[50, 53], [50 + v, z], [50 - v, z]]) })
          for (const i of [0, .5]) { const t = (s.a / 90 + i) % 1, c = t * 16, o = sin(Math.PI * t); L([[4 + c, 34], [18 + c, 50], [4 + c, 66]], 5, true, o); L([[96 - c, 34], [82 - c, 50], [96 - c, 66]], 5, true, o) } } },
    { id: "vortex", name: "方形漩渦", idle: "內層方框持續扭轉，像往中心吸", ring: "sq",
      draw: s => { let r = 60; for (let i = 0; i < 4; i++) { const t = 45 + (i ? i * (14 + 16 * sin(s.a * 1.2 * R)) + s.k * 90 * i : 0); if (i < 3) L(pg(4, r, t), 5); else F(pg(4, r * (.8 + .35 * s.b) * s.q, t)); r *= .66 * (i ? 1 + (s.q - 1) * .3 : 1) } } },
    { id: "star", name: "多邊星網", idle: "兩個三角形反向轉動，織出變化的星網", ring: "hex",
      draw: s => { L(H, 5); L(pg(3, 38, s.a * .5 + s.k * 120), 4); L(pg(3, 38, 180 - s.a * .5 - s.k * 120), 4); F(pg(6, (9 + 5 * s.b) * s.q, 30)) } }
]
function find(id) { return icons.find(i => i.id === id) || icons[0] }

const ease = t => t < .5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2
// angle (deg), beat (rad), n = pulses so far, u = seconds since the last one
function state(angle, beat, n, u) {
    const v = Math.max(0, u - .3), rest = u > 3
    return { a: angle, k: n + ease(Math.min(1, u / 1.7)), b: .5 + .5 * sin(beat) * (.8 + .2 * sin(beat * 2.7)), u: u,
        q: rest ? 1 : u < .3 ? 1 - .45 * u / .3 : 1 - .45 * Math.exp(-4.5 * v) * cos(13 * v), f: rest || u < .3 ? 0 : Math.exp(-3.2 * v) }
}
function wave(kind, s, delay, c) {
    const t = (s.u - delay) / .95; if (t <= 0 || t >= 1) return
    const z = 50 * (.45 + 1.05 * (1 - Math.pow(1 - t, 3))), o = .9 * (1 - t)
    if (kind === "circle") { x.beginPath(); x.arc(50, 50, z, 0, 2 * Math.PI, false); ink(o); x.lineWidth = 3; x.strokeStyle = c; x.stroke() }
    else L(pg({ tri: 3, hex: 6, sq: 4, dia: 4 }[kind], z, kind === "sq" ? 45 : 0, 50, kind === "tri" ? 57 : 50), 3, false, o, c)
}
// size = side of the icon in px, pad = free room around it for the shock waves
function draw(ctx, size, pad, id, s, glow) { ctx.reset(); ctx.translate(pad, pad); ctx.scale(size / 100, size / 100); paint(ctx, id, s, glow) }
// the same on whatever is already set up on ctx, in the 100 x 100 box
function paint(ctx, id, s, glow) {
    const m = find(id); x = ctx; x.lineJoin = "miter"; x.miterLimit = 10
    m.base ? m.base() : F([[0, 0], [100, 0], [100, 100], [16, 100], [0, 84]], 1, K)
    if (glow > 0) {
        const r = m.glow || 50, g = x.createRadialGradient(50, 50, 0, 50, 50, r)
        g.addColorStop(0, C); g.addColorStop(1, "#0012c8f4"); ink(glow * (.4 + .45 * s.b + .3 * s.f)); x.fillStyle = g; x.beginPath(); x.arc(50, 50, r, 0, 2 * Math.PI, false); x.fill()
    }
    if (m.base) m.draw(s); else { x.save(); x.translate(9, 9); x.scale(.82, .82); m.draw(s); x.restore() }
    wave(m.ring, s, .3, C); wave(m.ring, s, .52, W); x = null
}
