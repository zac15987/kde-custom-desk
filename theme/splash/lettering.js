.pragma library
// The words people can change: the big title and the name of the system. Lettering.qml draws them on top of the pictures, which are
// kept without them (theme/art/compose.py). Positions are on the wallpaper's sheet, 1920 x 1080.
const INK = '#040506'
let WHITE, BLUE, LABEL
// where words may go: x, y, width, height. The wallpaper has a clean piece of background for each, <picture>-<part>.png
const PARTS = {
    network: { title: [330, 440, 1260, 226] },
    boot: { title: [500, 700, 920, 176] },
    target: { host: [1230, 456, 502, 76], profile: [186, 78, 204, 34] }
}
const parts = kind => Object.keys(PARTS[kind] || {})
const system = w => w && w.system || 'CachyOS'
// what the big title says; without a choice every design keeps its own word
const title = (kind, w) => w && w.title || (kind === 'boot' ? system(w) : 'Plasma')
const upper = (kind, w) => title(kind, w).toUpperCase()
const under = w => upper('network', w) === system(w).toUpperCase() ? 'KDE  PLASMA' : system(w).toUpperCase() + '  /  KDE'
// The texts to measure before drawing: [text, font, size, most it may take]
const SANS = 'Liberation Sans', MONO = 'Adwaita Mono'
function lines(kind, part, w, face) {
    if (kind === 'network') return [[upper(kind, w) + '_', face, 176, 1080], [under(w), SANS + ' bold', 15, 600]]
    if (kind === 'boot') return [[upper(kind, w) + '_', face, 158, 700]]
    return part === 'host' ? [[system(w).toLowerCase(), SANS, 52, 460]] : []
}
// the part of the sheet the words really cover, for the splash screens; wide = measured widths in the order of lines()
function box(kind, part, wide) {
    if (kind === 'network') return [960 - wide[0] / 2 - 60, 452, Math.max(wide[0] + 150, wide[1] + 260), 196]
    if (kind === 'boot') return [960 - wide[0] / 2 - 60, 712, wide[0] + 170, 162]
    return part === 'host' ? [1730 - wide[0] - 34, 456, wide[0] + 34, 76] : PARTS[kind][part]
}
// which words belong to a tile of the splash screen (scenes.js)
function of(kind, q) {
    if (kind === 'network') return q[2] > 600 ? 'title' : ''
    if (kind === 'boot') return q[3] === 162 && q[2] > 600 ? 'title' : ''
    return kind !== 'target' ? '' : q[3] === 76 && q[1] === 456 ? 'host' : q[3] > 280 && q[0] < 300 ? 'profile' : ''
}
let c, z
function put(t, x, y, px, font, col, dx = 0) {   // y: baseline. Drawn from a large font, so that sizes need not be whole numbers
    c.save(); c.translate((x + dx) * z, y * z); c.scale(px * z / 200, px * z / 200); const bold = / bold$/.test(font)
    c.font = `${bold ? 'bold ' : ''}200px "${font.replace(/ bold$/, '')}"`; c.fillStyle = col; c.textBaseline = 'alphabetic'; c.fillText(t, 0, 0); c.restore()
}
function rect(x, y, w, h, col) { c.fillStyle = col; c.fillRect(x * z, y * z, w * z, h * z) }
// a big title whose lower half is torn into shifted strips; the same word always tears the same way
function glitch(t, x, y, px, w, font, seed) {
    let s = seed; const r = () => (s = (s * 48271) % 2147483647) / 2147483647, pick = q => q[Math.floor(r() * q.length)], snap = v => Math.max(1, Math.round(v * z)) / z
    for (const h of t) s = (s * 31 + h.charCodeAt(0)) % 2147483646 + 1; for (let i = 0; i < 5; i++) r()
    const u = snap(px * .022), y0 = Math.round((y - px * .73) * z) / z, y1 = y + px * .17
    const strip = (a, b, k, n, dx) => { c.save(); c.beginPath(); c.rect(a * z, b * z, k * z, n * z); c.clip(); put(t, x, y, px, font, WHITE, dx); c.restore() }
    strip(x - 40, y0 - px * .4, w + 80, px * .4, 0)   // accents
    for (let b = y0; b < y1;) { const n = u * pick([1, 1, 2, 2, 3]), v = (b - y0) / (y1 - y0)
        if (v > .5 && r() < .8) { for (let a = Math.round((x - 40) * z) / z; a < x + w + 40;) { const k = snap(px * (.25 + 1.05 * r())); strip(a, b, k, n, pick([0, 0, 0, 1, -1, 2, -2, 3]) * u * 2); a += k } }
        else strip(x - 40, b, w + 80, n, v < .4 && r() < .1 ? pick([-2, 2, 4]) * u : 0)
        b += n }
    for (let i = 0; i < 9; i++) { const k = px * (.1 + .3 * r()), a = x + (w - k) * r(), b = Math.round((y0 + (y1 - y0) * (.55 + .4 * r())) * z) / z; if (r() < .5) rect(a, b, k, u, WHITE); else c.clearRect(a * z, b * z, k * z, u * z) }
}
// detail: pixels per unit of the sheet. film: as on the wallpaper, brighter and, at its full size of 3840, with faint scan lines 3 pixels high
function draw(ctx, kind, part, w, face, size, wide, detail, film) {
    [WHITE, BLUE, LABEL] = film ? ['#ffffff', '#18dcff', '#18cbf6'] : ['#f0f2f4', '#18c6f0', '#18c6f0']   // the wallpaper glows a little
    c = ctx; z = detail; const [X, Y, W, H] = PARTS[kind][part]; c.reset(); c.translate(-X * z, -Y * z)
    const all = lines(kind, part, w, face), left = 960 - wide[0] / 2
    if (kind === 'network') { glitch(all[0][0], left, 602, size[0], wide[0], face, 6); put(all[1][0], left + 6, 637.6, size[1], all[1][1], WHITE); rect(left + 18 + wide[1], 626, 150, 13, LABEL); put('SESSION  CONNECTED', left + 24 + wide[1], 636, 10, SANS + ' bold', INK) }
    else if (kind === 'boot') glitch(all[0][0], left, 838, size[0], wide[0], face, 9)
    else if (part === 'host') { rect(1730 - wide[0] - 34, 456, wide[0] + 34, 75, BLUE); put(all[0][0], 1715 - wide[0], 511.3, size[0], SANS, INK) }
    else { put(system(w).toLowerCase().replace(/ /g, '-'), 188, 92, 10.5, MONO + ' bold', WHITE); put(system(w) + ' x86_64', 188, 109, 10.5, MONO + ' bold', WHITE) }
    if (film && z === 2) { c.globalCompositeOperation = 'source-atop'; c.fillStyle = 'rgba(0,0,0,.05)'; const first = Y * z; for (let b = Math.floor(first / 3) * 3; b < first + H * z; b += 3) if (b / 3 % 2) c.fillRect(X * z, b, W * z, 3) }
}
