#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// The faint grid behind the boot picture: it lights up around the pointer and where the wave of a click is.
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float near; vec2 pointer; vec4 ring; };
layout(binding = 1) uniform sampler2D grid;
void main() {
    vec2 p = qt_TexCoord0 * vec2(1920., 1080.); vec3 c = texture(grid, qt_TexCoord0).rgb; const vec3 cyan = vec3(.07, .78, .96); float l = max(0., max(c.r, max(c.g, c.b)) - .03);
    float k = near * smoothstep(330., 0., distance(p, pointer)), e = distance(p, ring.xy) - ring.z, front = ring.w * (smoothstep(-240., 0., e) * step(e, 0.));
    float idle = .5 * smoothstep(120., 0., abs(distance(p, vec2(960., 392.)) - mod(t, 9.) * 260.));
    fragColor = vec4(c + cyan * l * (3.6 * k + 4. * front + idle), 1.) * qt_Opacity;
}
