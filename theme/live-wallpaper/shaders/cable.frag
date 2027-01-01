#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// The heavy cable: four strands and blocks of data. More traffic, more and faster blocks.
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float span; float flow; float travel; float wave; vec2 slope; float level; };
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float strand(float y, float at, float w) { return smoothstep(w * .5 + .8, w * .5 - .4, abs(y - at)); }
float blocks(float x, float lane, float size, float speed, float full) { float u = x - travel * speed + lane * 700., n = floor(u / size); return step(hash(vec2(n, lane)), full) * step(fract(u / size), .25 + .65 * hash(vec2(lane, n))); }
void main() {
    float x = qt_TexCoord0.x * span, y = (qt_TexCoord0.y - .5) * 120., k = mix(1.6, 1., qt_TexCoord0.x) * slope.x; const vec3 blue = vec3(.07, .62, .92);
    float rows = mod(floor((level + x * slope.y + y * slope.x) / 1.6), 2.) * .4 + .6, main_ = strand(y, 0., 15.);
    float c = (main_ + strand(y, -13. * k, 2.5)) * .8 + strand(y, 15. * k, 1.6) * .6 + strand(y, 24. * k, 1.) * .4, glow = exp(-max(0., abs(y) - 8.) / 9.) * .2;
    float lane = floor((y + 7.5) / 5.), data = main_ * blocks(x, lane, 90. + 50. * lane, .8 + .3 * lane, .1 + .5 * flow);
    float thin = strand(y, -13. * k, 3.4) * blocks(x, 7., 260., 1.7, .3 + .5 * flow) + strand(y, 15. * k, 2.6) * blocks(x, 8., 340., 1.3, .3 + .4 * flow);
    float d = wave - x, pass = step(0., d) * exp(-d / 160.);
    vec3 v = blue * (c * rows * .88 + glow) + vec3(.35, .75, .9) * data * rows * .8 + vec3(.85, .97, 1.) * thin * .8 + vec3(.8, .96, 1.) * pass * (main_ + glow);
    fragColor = vec4(v, clamp(max(v.r, max(v.g, v.b)), 0., 1.)); fragColor.rgb = min(fragColor.rgb, vec3(fragColor.a)); fragColor *= qt_Opacity;
}
