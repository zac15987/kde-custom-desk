#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// Live contents of the boot panels. what: 0 signal, 1 key exchange, 2 spectrum, 3 threads. load: 0..1; in 3 the values are in a, b, c, d.
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float what; float load; float push; vec2 size; vec4 a; vec4 b; vec4 c; vec4 d; };
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
const vec3 cyan = vec3(.07, .78, .96);
float curve(float x, float am, float fr, float speed) { float i = x * .5; return am * sin(i * fr - t * speed + am) * sin(i * .016 + .3 + t * .11) + 2.4 * (hash(vec2(floor(x / 2.), floor(t * 12.))) - .5) * (1. + 3. * push); }
void main() {
    vec2 p = qt_TexCoord0 * size; vec3 v = vec3(0.); float al = 0.;
    if (what < .5) {
        vec2 g = abs(fract((p + vec2(4., -4.)) / vec2(40., 36.)) - .5); al = .1 * step(.4875, max(g.x, g.y)); v = vec3(al);
        for (int i = 0; i < 3; i++) { vec3 k = i == 0 ? vec3(20., .021, .5) : i == 1 ? vec3(38., .083, 2.6) : vec3(58., .045, 1.7); float w = i == 0 ? .6 : 1.1, m = k.x * (.75 + .3 * load + .25 * push), y = curve(p.x, m, k.y, k.z), slope = (curve(p.x + 2., m, k.y, k.z) - y) / 2.;
            float o = smoothstep(w + .9, w - .3, abs(p.y - size.y * .5 - y) / sqrt(1. + slope * slope)) * (i == 0 ? .45 : 1.); v = mix(v, i == 1 ? cyan : vec3(1.), o); al = max(al, o); }
    } else if (what < 1.5) {
        vec2 n = floor(p / vec2(9.4, 16.4)), f = p - n * vec2(9.4, 16.4); float seed = hash(n), when = floor(t * (.4 + 1.6 * hash(n + 7.)) * (1. + 3. * push) + seed * 9.), h = hash(n + when * 1.7);
        al = step(f.x, 7.4) * step(f.y, 12.5) * step(n.x, 23.) * step(n.y, 8.) * step(.38, h) * (h > .9 ? 1. : h > .72 ? .6 : h > .55 ? .25 : .1); v = (hash(n + when) < .09 + .2 * push ? cyan : vec3(1.)) * al;
    } else if (what < 2.5) {
        float n = floor(p.x / 4.1), f = p.x - n * 4.1, h = 8. + 112. * abs(sin(n * .21 + .4 + sin(t * .37) * .8)) * exp(-n * .03) * (.55 + .45 * hash(vec2(n, floor(t * 9.)))) * (.55 + .45 * load + .3 * push);
        al = .9 * step(f, 2.7) * step(size.y - p.y, h) * step(n, 34.); v = (n > 8. && n < 13. ? cyan : vec3(1.)) * al;
    } else {
        float n = floor(p.x / 8.7), f = p.x - n * 8.7, up = size.y - p.y, m = floor(up / 6.); int i = int(n); vec4 q = i < 4 ? a : i < 8 ? b : i < 12 ? c : d; float h = q[i % 4];
        al = step(f, 6.4) * step(up - m * 6., 4.) * step(m, 10.) * step(n, 15.) * (m / 11. < h ? .95 : .16); v = (i == 5 || i == 11 ? cyan : vec3(1.)) * al;
    }
    fragColor = vec4(v, al) * qt_Opacity;
}
