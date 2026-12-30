#version 440
// Two readings of one city, day and night. "when" says how far every pixel is from where the wave starts (0..1, 1 = sky).
// seen: how far the night city has appeared; wave: how far the day has come. The front is solid cyan, then a checkerboard, never transparent.
// back: the ending. The wave returns from the outside to where it started (2 = not yet, below 0 = all gone) and leaves the desktop behind;
// ink: 1 when the labels and links of the wallpaper go with it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float seen; float wave; float back; float ink; };
layout(binding = 1) uniform sampler2D day;
layout(binding = 2) uniform sampler2D night;
layout(binding = 3) uniform sampler2D when;
layout(binding = 4) uniform sampler2D lettering;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void main() {
    vec2 uv = qt_TexCoord0, c = floor(uv * vec2(384., 216.)); float m = texture(when, uv).r, check = mod(c.x + c.y, 2.), seed = hash(floor(uv * vec2(48., 27.)));
    vec3 dark = texture(night, uv).rgb, light = texture(day, uv).rgb, cyan = vec3(.071, .784, .957), col;
    if (m > .98) col = mix(dark * smoothstep(.6, 1., seen), light, smoothstep(.62, .98, wave));   // the sky has no front, it follows
    else {
        float a = seen - m, d = wave - m; col = dark * step(0., a) * (1. + 1.6 * (1. - smoothstep(0., .12, a)));
        col = mix(col, light, step(0., d) * step(.001, wave));
        float front = max(step(0., d) * step(d, .02), max(step(.02, d) * step(d, .075) * check * step(.3, seed), step(-.03, d) * step(d, 0.) * check * step(.6, seed)));
        col = mix(col, cyan, front * step(.001, wave) * (1. - step(1., wave)));
    }
    float keep = 1.;
    if (back < 2.) {
        vec4 l = texture(lettering, uv) * ink; col = col * (1. - l.a) + l.rgb;   // premultiplied
        vec2 o = uv - vec2(.5, .47); float rim = .24 * dot(o, o), far = rim + (m > .98 ? .36 : min(m, .2) + .2 * max(0., m - .2)), d = back - far, w = .4 + 2. * min(far, .3);   // the far city is pressed together and the borders of the screen are moved out, so that all sides close in together
        float front = max(step(0., d) * step(d, .014 * w), max(step(.014 * w, d) * step(d, .07 * w) * check * step(.3, seed), step(-.035 * w, d) * step(d, 0.) * check * step(.5, seed)));
        col = mix(col, cyan, front); keep = max(step(0., d), front) * step(0., back);
    }
    fragColor = vec4(col, 1.) * keep * qt_Opacity;
}
