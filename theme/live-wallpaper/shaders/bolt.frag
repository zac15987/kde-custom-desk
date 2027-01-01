#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// A discharge along a strip `span` long and 150 high: one main channel and two thin ones that jump about
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float power; float span; float seed; };
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float bend(float x, float s) { float v = 0., a = 1., f = 1. / 90.; for (int i = 0; i < 4; i++) { float n = floor(x * f), u = fract(x * f); v += a * (mix(hash(vec2(n, s + float(i))), hash(vec2(n + 1., s + float(i))), u) - .5); a *= .52; f *= 2.3; } return v; }
void main() {
    float x = qt_TexCoord0.x * span, y = (qt_TexCoord0.y - .5) * 150., slot = floor(t * 17.) + seed, ends = smoothstep(0., .12, qt_TexCoord0.x) * smoothstep(1., .88, qt_TexCoord0.x);
    vec3 c = vec3(0.); const vec3 cyan = vec3(.07, .72, .96);
    for (int i = 0; i < 3; i++) { float w = i == 0 ? 1.5 : .7, d = abs(y - bend(x, slot + float(i) * 7.) * (i == 0 ? 62. : 105.) * ends), o = i == 0 ? 1. : .55 * step(.4, hash(vec2(slot, float(i)))); c += o * (vec3(.9, .98, 1.) * smoothstep(w + 1., w - .4, d) + cyan * (exp(-d / 5.) * .8 + exp(-d / 20.) * .22)); }
    float edge = smoothstep(75., 50., abs(y)), come = smoothstep(0., .05, (1. - power) * 6. - qt_TexCoord0.x);   // it reaches the other end first
    c *= edge * come * min(1., power * 1.6) * (.65 + .35 * hash(vec2(slot, 9.)));
    c = min(c, vec3(1.)); fragColor = vec4(c, max(c.r, max(c.g, c.b))) * qt_Opacity;
}
