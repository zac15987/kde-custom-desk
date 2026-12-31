#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// Tears the title: strips jump sideways and leave a blue copy behind. power 0 shows it untouched. pointer: in units of the picture, near: 0..1
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float power; float near; vec2 pointer; vec2 size; };
layout(binding = 1) uniform sampler2D words;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void main() {
    vec2 p = qt_TexCoord0 * size; float slot = floor(t * 18.), row = floor(p.y / 5.), group = floor(p.y / 23.);
    float local = near * smoothstep(60., 0., abs(p.y - pointer.y)) * smoothstep(260., 40., abs(p.x - pointer.x)), k = max(power, local * .55);
    float jump = (step(.62, hash(vec2(group, slot))) * (hash(vec2(slot, group)) - .5) * 90. + step(.8, hash(vec2(row, slot + 9.))) * (hash(vec2(slot, row)) - .5) * 50.) * k;
    vec4 c = texture(words, (p + vec2(jump, 0.)) / size), g = texture(words, (p + vec2(jump * 1.5 + 9. * k, 0.)) / size);
    fragColor = (c + vec4(.07, .78, .96, 1.) * g.a * (1. - c.a) * step(.02, k) * .85) * qt_Opacity;
}
