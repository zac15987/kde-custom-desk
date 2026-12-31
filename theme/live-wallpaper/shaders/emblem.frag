#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// The mark in the middle, in units of the sheet: 900 x 900 round its centre. Everything in it runs all the time; since = seconds since the last pulse.
// The triangles turn inside the hexagon with their corners on it, as in the icon of the panel. turn: white triangle, second triangle, ring of text, arcs.
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float squeeze; float flash; float since; float beat; float charge; float intake; float power; float heading; vec4 turn; };
layout(binding = 1) uniform sampler2D ink;
const float PI = 3.14159265, TAU = 6.2831853; const vec3 cyan = vec3(.07, .78, .96), white = vec3(.95, .97, .98);
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float stroke(float d, float w) { return smoothstep(w * .5 + .7, w * .5 - .6, abs(d)); }
float ngon(vec2 p, float n, float a, float r) { float s = TAU / n; return length(p) * cos(mod(atan(p.x, -p.y) - a, s) - s * .5) - r * cos(s * .5); }
float gate(float a, float mid, float half_) { return step(abs(mod(a - mid + PI, TAU) - PI), half_); }
float inscribed(float a, float r) { return r * cos(PI / 6.) / cos(mod(a, PI / 3.) - PI / 6.); }   // radius of a triangle turned by a inside a hexagon
float mesh(vec2 p, float a, float gap) { float l = 9.; for (int i = 0; i < 3; i++) { float g = a + PI / 3. + float(i) * TAU / 3.; l = min(l, abs(fract(dot(p, vec2(sin(g), -cos(g))) / gap) - .5) * gap); } return smoothstep(1.1, .2, l); }
vec3 over(vec3 c, vec3 v, float o) { return mix(c, v, clamp(o, 0., 1.)); }
void main() {
    vec2 p = (qt_TexCoord0 - .5) * 900.; float r = length(p), a = atan(p.x, -p.y), q = squeeze; vec3 c = vec3(0.);   // a: 0 at the top, clockwise
    // light in the machine
    c += cyan * exp(-r / (46. + 30. * flash)) * (.35 + .4 * beat + 1.2 * flash) + cyan * .10 * smoothstep(232., 60., r) * (.5 + .5 * beat + flash);
    // what is drawn in: sparks fall towards the core
    { float n = floor((a + PI) / TAU * 96.), h = hash(vec2(n, 1.)), u = fract(t * (.16 + .3 * h) * (1. + 1.6 * intake) + h * 7.), at = mix(430., 48., u * u), mid = abs(fract((a + PI) / TAU * 96.) - .5) * TAU / 96. * r;
      float d = r - at; c += mix(cyan, white, h) * step(1. - .3 - .6 * intake, hash(vec2(n, 5.))) * step(0., d) * exp(-d / (10. + 40. * intake)) * smoothstep(1.7, .5, mid) * smoothstep(0., .2, u) * (.45 + .55 * intake); }
    // facets and the two triangles
    float ra = inscribed(turn.x, 158.) * q, rb = inscribed(turn.y, 158.) * mix(1., q, .5), A = ngon(p, 3., turn.x, ra), B = ngon(p, 3., turn.y, rb);
    c += cyan * mesh(p, turn.y, rb * .1875) * step(B, 0.) * (.26 + .3 * beat + .5 * flash) * (.45 + .55 * sin(r * .05 - t * 3.));
    c += white * mesh(p, turn.x, ra * .1875) * step(A, 0.) * .13;
    c = over(c, vec3(.55, .6, .63), stroke(B + 3., 6.)); c = over(c, white, stroke(A + 4.5, 9.)); c = over(c, white, step(A, 0.) * flash * .5);
    // hexagon: light runs along its edge against the ring
    float X = ngon(p, 6., 0., 167. * mix(1., q, .12)), run = exp(-mod(a + t * 1.7, TAU / 2.) * 2.6);
    c = over(c, mix(white, cyan, run), stroke(X, 9.)); c += cyan * exp(-abs(X) / 9.) * run * .45;
    // the white ring, with three blue lights running in it
    float w = exp(-mod(t * 1.25 - a, TAU / 3.) * 2.4); c = over(c, mix(white, cyan, w), stroke(r - 232., 9. + 3. * flash)); c += (cyan * w * .55 + white * flash * .4) * exp(-abs(r - 232.) / 11.);
    c = over(c, white, .45 * stroke(r - 196., 1.)); c = over(c, white, .3 * stroke(r - 219., 1.));
    for (int i = 0; i < 3; i++) { float g = -t * (.7 + .23 * float(i)) + float(i) * 2.1; vec2 e = p - 196. * vec2(sin(g), -cos(g)); c = over(c, i == 0 ? cyan : white, step(max(abs(e.x), abs(e.y)), 4.)); }
    // the ring of text, from the picture
    if (r > 199. && r < 217.) { float s = sin(turn.z), k = cos(turn.z); vec4 x = texture(ink, (vec2(960., 392.) + mat2(k, -s, s, k) * p) / vec2(1920., 1080.)); c = c * (1. - x.a) + x.rgb; }
    // two rings that swing round the mark in space
    for (int i = 0; i < 2; i++) { float g = t * (i == 0 ? .19 : -.14) + float(i) * 1.3, k = cos(t * (i == 0 ? .43 : .31) + float(i) * 1.1 + 2.5 * flash), s = sin(g), o = cos(g); k = sign(k) * max(abs(k), .06); vec2 e = vec2(o * p.x + s * p.y, (-s * p.x + o * p.y) / k); float R = 268. + 40. * float(i), l = length(e), d = (l - R) / max(length(vec2(e.x, e.y / k)) / l, 1e-3), h = atan(e.x, -e.y), z = exp(-mod(t * (1.1 + .5 * float(i)) - h, TAU) * 1.5);
        float hide = mix(1., smoothstep(228., 240., r), step(e.y * k, 0.)); c += (cyan * (.22 + z) + white * z * .5) * smoothstep(1.5, .3, abs(d)) * hide + cyan * z * exp(-abs(d) / 6.) * .3 * hide; }
    // the scale: it fills until the next event
    { float n = floor((a < 0. ? a + TAU : a) / TAU * 90.), m = abs(fract(a / TAU * 90.) - .5) * TAU / 90. * r, on = step(n / 90., charge), big = step(mod(n, 5.), .5), lead = on * step(charge - .045, n / 90.);
      float bar = step(252., r) * step(r, 262. + 8. * big + 5. * lead) * smoothstep(mix(1.2, 2.1, on), .5, m); c = over(c, mix(white * .32, mix(cyan, white, lead), on), bar); }
    // arcs: the blue one looks for the pointer
    float s1 = stroke(r - 286., 4.); c = over(c, cyan, s1 * gate(a, heading, .42)); c = over(c, white, s1 * gate(a, turn.w, .24)); c = over(c, white, .35 * stroke(r - 286., 1.)); c = over(c, white, .5 * stroke(r - 300., 1.4) * gate(a, -turn.w * 1.4, 1.1));
    c += cyan * exp(-abs(r - 286.) / 8.) * gate(a, heading, .42) * .3;
    // the core
    float g = t * .9 + 4. * flash; vec2 e = vec2(cos(g) * p.x + sin(g) * p.y, -sin(g) * p.x + cos(g) * p.y); float core = 8. + 4. * beat + 16. * flash;
    c = over(c, vec3(.01, .03, .04), .75 * smoothstep(35., 33., r)); c = over(c, cyan, stroke(r - 34. - 5. * flash, 3.)); c = over(c, white, stroke(r - 25., 2.) * gate(a, -t * 2., 1.)); c = over(c, white, stroke(r - 45., 1.6) * gate(a, t * 1.4, 1.5));
    c = over(c, mix(cyan, white, .3 + .7 * flash), step(max(abs(e.x), abs(e.y)), core)); c += cyan * exp(-r / 14.) * (.3 + .5 * beat);
    // shock waves after a pulse
    for (int i = 0; i < 3; i++) { float u = (since - .3 - .14 * float(i)) / 1.05; if (u > 0. && u < 1.) { float z = 60. + 380. * (1. - pow(1. - u, 3.)), d = i == 2 ? r - z : ngon(p, 6., .3 * u * float(i), z); c += (i == 1 ? cyan : white) * (stroke(d, 5. * (1. - u) + 1.) + .35 * step(d, 0.) * exp(d / 26.)) * (1. - u); } }
    c *= smoothstep(450., 400., r); c = min(c * power, vec3(1.)); fragColor = vec4(c, max(c.r, max(c.g, c.b))) * qt_Opacity;
}
