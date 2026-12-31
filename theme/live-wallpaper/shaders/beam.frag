#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// The light of a scan that crosses the picture: a sharp front on the right, a long tail behind it
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; vec2 size; };
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void main() {
    vec2 p = qt_TexCoord0 * size; float d = size.x - 12. - p.x; const vec3 cyan = vec3(.07, .78, .96);
    float front = exp(-d * d / 5.), tail = step(0., d) * exp(-d / 95.), row = floor(p.y / 4.);
    float rows = .55 + .45 * hash(vec2(row, floor(t * 20.))), bits = step(.93, hash(floor(p / vec2(9., 9.)) + floor(t * 12.))) * step(0., d) * exp(-d / 130.);
    vec3 c = vec3(.85, .97, 1.) * front + cyan * (tail * .3 * rows + bits * .5) + cyan * exp(-abs(d) / 14.) * .4;
    fragColor = vec4(c, max(c.r, max(c.g, c.b)) * .6) * qt_Opacity;
}
