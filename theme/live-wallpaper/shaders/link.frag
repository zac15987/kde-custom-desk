#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// One line of the mesh, drawn on a turned strip `span` long and 44 high. Data runs along it; `wave` is how far a click has come (from the start of the line).
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float span; float thick; float strength; float seed; float flow; float wave; float lit; vec2 slope; float level; };
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void main() {
    float x = qt_TexCoord0.x * span, y = (qt_TexCoord0.y - .5) * 44., a = abs(y), w = thick * .5; const vec3 blue = vec3(.07, .62, .92);
    float core = smoothstep(w + .8, w - .4, a), glow = exp(-a / 6.) * .24;
    float rows = mod(floor((level + x * slope.y + y * slope.x) / 1.6), 2.) * .4 + .6;   // the scan lines of the picture stay level
    float round = t * (170. + 130. * seed) / (span + 260.) + seed * 7., x0 = fract(round) * (span + 260.) - 60., back = x0 - x;
    float runs = step(hash(vec2(floor(round), seed * 91.)), .3 + .7 * flow), packet = runs * step(0., back) * exp(-back / 46.);
    float w0 = wave - x, pass = step(0., w0) * exp(-w0 / 90.);
    float s = strength * (.62 + .9 * lit), wide = smoothstep(w + 2.4, w + .6, a);
    vec3 c = blue * (core * rows * s + glow * s) + mix(blue, vec3(1.), .75) * packet * (wide * .9 + glow) + vec3(.8, .96, 1.) * pass * (wide + glow * 1.6);
    fragColor = vec4(c, clamp(max(c.r, max(c.g, c.b)), 0., 1.)) * qt_Opacity; fragColor.rgb = min(fragColor.rgb, vec3(fragColor.a));
}
