#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// The scanned city. It breathes a little, a scan runs across it, and around the pointer it is read more clearly.
// beam: x of a scan event. dark: 1 = all districts without power.
// Everything is in units of the sheet, 1920 x 1080. ring: x, y, radius, strength of the wave a click makes.
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float near; float beam; float dark; vec2 pointer; vec4 ring; };
layout(binding = 1) uniform sampler2D city;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + 1.), f.x), f.y); }
void main() {
    vec2 p = qt_TexCoord0 * vec2(1920., 1080.), cell = floor(p / 12.) * 12. + 6.; const vec3 cyan = vec3(.07, .78, .96);
    // now and then a few rows slip sideways, as in a poor recording
    float slot = floor(t * 14.), row = floor(p.y / 7.), burst = step(.9, hash(vec2(floor(t * .7), 5.))) * step(fract(t * .7), .3);
    float slip = burst * step(.86, hash(vec2(row, slot))) * (hash(vec2(slot, row)) - .5) * 40.;
    vec3 c = texture(city, (p + vec2(slip, 0.)) / vec2(1920., 1080.)).rgb; float l = max(c.r, max(c.g, c.b));
    c *= .78 + .44 * noise(p / 190. + vec2(t * .06, t * .03));
    float x = p.x - (mod(t, 16.) / 16. * 3000. - 500.), scan = x > 0. ? exp(-x / 6.) : exp(x / 170.);
    c += l * scan * (cyan * .9 + .35);
    float d = distance(cell, pointer) + 90. * (hash(cell) - .5), k = near * smoothstep(290., 40., d);
    c += l * k * (cyan * 1.7 + .5) + cyan * k * .012;
    float e = distance(cell, ring.xy) - ring.z, front = ring.w * (smoothstep(16., 0., abs(e)) * step(.35, hash(cell + 3.)) + .55 * smoothstep(-260., 0., e) * step(e, 0.));
    c += (l * 2.2 + .035) * front * cyan;
    float b = beam - p.x, light = step(0., b) * exp(-b / 200.); c += l * light * (cyan * 2.2 + .7);
    // no power: districts go out and come back one by one
    vec2 block = floor(p / vec2(120., 90.)); float off = step(hash(block), dark * 1.15) * step(.001, dark), edge = step(abs(hash(block) - dark * 1.15), .05) * step(.001, dark);
    c = mix(c, c * .13, off) + l * edge * cyan * 1.6;
    fragColor = vec4(c, 1.) * qt_Opacity;
}
