#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// The faint grid behind the boot picture: it lights up around the pointer, where a wave is, and here and there by itself. beam: x of a scan. dark: 1 = no power
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float near; float beam; float dark; vec2 pointer; vec4 ring; };
layout(binding = 1) uniform sampler2D grid;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void main() {
    vec2 p = qt_TexCoord0 * vec2(1920., 1080.); vec3 c = texture(grid, qt_TexCoord0).rgb; const vec3 cyan = vec3(.07, .78, .96); float l = max(0., max(c.r, max(c.g, c.b)) - .03);
    float far = distance(p, ring.xy), e = far - ring.z, front = ring.w * (smoothstep(-300., 0., e) * step(e, 0.)), k = near * smoothstep(330., 0., distance(p, pointer));
    float idle = .7 * smoothstep(120., 0., abs(distance(p, vec2(960., 392.)) - mod(t, 7.) * 280.)), b = beam - p.x, scan = step(0., b) * exp(-b / 190.);
    // triangles of the grid come up and fade
    vec2 n = floor(p / 60.), f = fract(p / 60.) - .5; float side = abs(f.x) > abs(f.y) ? (f.x > 0. ? 1. : 2.) : (f.y > 0. ? 3. : 4.), when = t * .45 + hash(n + side) * 9., h = hash(n * 1.3 + side * 7. + floor(when)), lit = step(.965, h) * pow(1. - fract(when), 2.);
    float inside = step(f.x * f.x + f.y * f.y, .5); c += (h > .985 ? cyan : vec3(.6)) * lit * inside * .26;
    c += cyan * step(.55, hash(n + side + floor(ring.x))) * front * .13;
    fragColor = vec4((c + cyan * l * (3.6 * k + 5. * front + idle + 6. * scan) + vec3(.5, .9, 1.) * ring.w * exp(-abs(e) / 2.2) * .5) * (1. - .85 * dark), 1.) * qt_Opacity;
}
