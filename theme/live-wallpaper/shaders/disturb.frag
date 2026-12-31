#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// The whole picture for a moment when the signal breaks: blocks slip, the colours come apart, lines drop out. power 1..0
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float power; };
layout(binding = 1) uniform sampler2D source;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void main() {
    vec2 uv = qt_TexCoord0; float slot = floor(t * 15.), k = power * power * (.45 + .55 * hash(vec2(slot, 3.)));
    float slab = floor(uv.y * 11. + 3. * hash(vec2(slot, 1.))), line = floor(uv.y * 150.);
    float slip = (step(.6, hash(vec2(slab, slot))) * (hash(vec2(slot, slab)) - .5) * .12 + step(.88, hash(vec2(line, slot))) * (hash(vec2(slot, line)) - .5) * .09) * k;
    vec2 cell = floor(uv * vec2(24., 13.)); if (hash(cell + slot * .37) > 1. - .07 * k) uv += (vec2(hash(cell + slot), hash(cell - slot)) - .5) * .16;
    float apart = .0045 * k + abs(slip) * .12; uv.x += slip;
    vec4 m = texture(source, uv); float r = texture(source, uv + vec2(apart, 0.)).r, b = texture(source, uv - vec2(apart, 0.)).b;
    vec3 c = vec3(r, m.g, b); c *= 1. - .35 * k * step(.93, hash(vec2(line, slot + 5.))); c += vec3(.07, .78, .96) * .16 * k * step(.94, hash(vec2(slab, slot + 2.)));
    fragColor = vec4(min(c, vec3(1.)), 1.) * qt_Opacity;
}
