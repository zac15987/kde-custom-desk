#version 440
// The reactor, lit and exposed like a shot in a film. The machine is four pictures of the same thing under four kinds of light (theme/art/reactor.py);
// they are added in linear light, so whatever is switched on really lights the metal. Nothing here is drawn as an outline: a burst is light that
// floods the lens, and it ends when the exposure recovers (docs/animation-study.md says which films this was learned from).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// time: seconds; charge: 0..1; power: how bright the core burns; flood: light in the lens; since: seconds after the ignition, below 0 = not yet;
// feed: 1 = the magnets have power, less while everything is drawn into the core; room: the dim light of the room; gone: 1 once the desktop is behind the light instead of the machine; span: size of the view in units, 1 unit = 100 pixels of the sheet
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float time; float charge; float feed; float power; float flood; float since; float room; float gone; vec2 span; };
layout(binding = 1) uniform sampler2D hud;
layout(binding = 2) uniform sampler2D key;
layout(binding = 3) uniform sampler2D coil;
layout(binding = 4) uniform sampler2D cells;
layout(binding = 5) uniform sampler2D core;
const float TAU = 6.2831853;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(hash(i), hash(i + vec2(1., 0.)), f.x), mix(hash(i + vec2(0., 1.)), hash(i + vec2(1., 1.)), f.x), f.y); }
float cloud(vec2 p) { return .5 * noise(p) + .3 * noise(p * 2.1 + 7.) + .2 * noise(p * 4.3 + 19.); }
vec3 lin(vec3 c) { return c * c * (.3 + .7 * c); }   // close to sRGB, and cheap
mat2 turn(float a) { float s = sin(a), c = cos(a); return mat2(c, s, -s, c); }
// what one point of the machine looks like now; blur: how far out of focus
vec3 lit(vec2 v, float blur) {
    vec2 uv = v / vec2(19.2, 10.8) + .5; float r = length(v), a = fract(atan(v.x, -v.y) / TAU + 1.);
    float here = charge * 12.5 - a * 12., on = smoothstep(-.25, .6, here), fresh = on * (1. - smoothstep(.4, 2.2, here));   // a coil that has just come on is brighter
    float cell = smoothstep(0., .01, charge * 1.02 - floor(a * 48.) / 48.), near = smoothstep(1.62, 1.68, r) * (1. - smoothstep(3.3, 3.36, r)); on = mix(charge, on, near); fresh *= near; cell = mix(charge, cell, near);   // farther off the light of all of them has mixed
    float hot = feed * (1. + .35 * min(power, 2.));
    return lin(texture(key, uv, blur).rgb) * room * mix(1., .3, smoothstep(4.7, 8., r)) + lin(texture(coil, uv, blur).rgb) * (on * .8 + fresh * 2.) * hot
         + lin(texture(cells, uv, blur).rgb) * cell * (.4 + .5 * charge) * hot + lin(texture(core, uv, blur).rgb) * vec3(.8, .95, 1.) * power * mix(.5, .95, smoothstep(1.1, 1.8, r));
}
vec3 machine(vec2 v) {
    float r = length(v), spin = max(0., time - 1.5); spin = spin < 3. ? .035 * spin * spin : .315 + .21 * (spin - 3.);
    if (time > 1.5) {   // all in place: only the scale and the shutters turn
        if (r > 3.32 && r < 4.02) v = turn(spin * .5) * v; else if (r < 1.24) v = turn(-spin) * v;
        return lit(v, 0.);
    }
    // the rings are lowered from in front of the lens, the outer one first: large and out of focus, then small and sharp
    float edge[6]; edge[0] = 4.76; edge[1] = 4.03; edge[2] = 3.33; edge[3] = 2.47; edge[4] = 1.65; edge[5] = 0.; vec3 sum = vec3(0.); float left = 1.;
    for (int i = 4; i >= 0; i--) {
        float u = clamp((time - .08 - float(i) * .15) / .5, 0., 1.), e = 1. - pow(1. - u, 3.); if (u <= 0.) continue;
        float z = 1. + 1.5 * pow(1. - e, 1.4), q = r / z, soft = .015 + .5 * (1. - e), k = smoothstep(edge[i + 1] - (i == 4 ? 9. : soft), edge[i + 1] + soft * .2, q) * (1. - smoothstep(edge[i] - soft * .2, edge[i] + soft, q)) * smoothstep(0., .7, e);
        float land = u >= 1. ? 1.2 * exp(-(time - .58 - float(i) * .15) * 7.) : 0.;   // it catches the light as it locks
        sum += left * k * lit(v / z, 5. * (1. - e)) * (1. + land); left *= 1. - k;
    }
    return sum + left * lit(v, 0.) * smoothstep(4.74, 4.8, r) * smoothstep(0., .8, time);
}
void main() {
    vec2 v = (qt_TexCoord0 - .5) * span; float r = length(v), a = atan(v.y, v.x); vec2 dir = v / max(r, .001);
    vec3 col = vec3(0.); float shake = since > 0. ? exp(-since * 6.) : 0.;
    if (gone < 1.) {
        // the pressure wave is only seen by what it bends
        float front = r - 15. * since, push = since > 0. && since < 1. ? .3 * exp(-front * front * 1.6) * (1. - since) : 0.;
        vec2 w = v - dir * push + .05 * shake * vec2(sin(time * 71.), cos(time * 83.)); col = machine(w);
        // the core: slow fire behind the shutters, an ember while it charges
        float body = 1. - smoothstep(.3, .47, r), fire = cloud(w * 5. + vec2(time * .7, -time * .4) + 2. * cloud(w * 4. - time * .6));
        col += body * vec3(.35, .8, 1.) * (.15 + 1.7 * fire * fire) * (charge * charge * 1.6 + power * 7.) + body * power * 3.;
        // instruments: glass in front of the machine; the lens splits their colours at the moment of the burst
        vec2 h = w / span + .5, split = dir * (.0035 * shake + push * .006); vec4 g = texture(hud, h); if (shake > .02) { g.r = texture(hud, h + split).r; g.b = texture(hud, h - split).b; }
        col = col * (1. - g.a) + lin(g.rgb) * 2.6;
    }
    // light in the air: white in the middle, then pale cyan, then deep blue, because blue reaches furthest. Slow smoke makes it uneven
    float smoke = .72 + .56 * cloud(v * .55 + vec2(time * .12, time * .05)), rays = .8 + .4 * noise(vec2(a * 9., time * .5)) * noise(vec2(a * 23., 4. - time * .3)) * 2.;
    float ember = charge * charge * .16, glow = (power + ember) * (.96 + .04 * sin(time * 41.) * sin(time * 27.));
    vec3 air = vec3(.5, .8, 1.) / (1. + pow(vec3(r) / vec3(.42, .7, 1.), vec3(2.8, 2.5, 2.25)));
    col += air * glow * .8 * mix(1., smoke * rays, smoothstep(.5, 2.5, r));
    col += vec3(.003, .014, .036) * glow * smoke * exp(-r * .16);
    vec3 burst = flood * flood * vec3(1.1, 1.25, 1.4) / (1. + pow(vec3(r) / (vec3(.8, 1.5, 2.6) * (.25 + flood)), vec3(2.2, 1.9, 1.7)));
    col += burst * mix(1., smoke * rays, .55 * smoothstep(.5, 3., r));
    // the lens: one flat streak, and a trace of its coating at the rim
    float line = glow * .5 + flood * 1.1, streak = exp(-abs(v.y) * 26. / (1. + flood)) / (1. + r * r * .03) + .22 * exp(-abs(v.y) * 5.) / (1. + r * r * .09);
    col += vec3(.16, .5, 1.) * streak * line * .55 + vec3(.2, .03, .05) * exp(-pow((r - 7.6) * 1.3, 2.)) * min(flood, 1.6) * .22 * smoothstep(-.6, 1., sin(a + .7));
    // a few sparks, the only warm thing in the picture
    float fly = since - .1; if (fly > 0. && fly < 1.3) for (int i = 0; i < 26; i++) {
        float n = float(i), b = hash(vec2(n, 3.7)) * TAU, s = 2. + 14. * pow(hash(vec2(n, 9.1)), 2.), far = s * (1. - exp(-fly * 2.6)) * .55 + 3. * hash(vec2(n, 2.3)), life = smoothstep(.3 + hash(vec2(n, 5.3)), 0., fly) * smoothstep(0., .12, fly);
        vec2 d = vec2(cos(b), sin(b)), o = v - vec2(0., 1.4 * fly * fly); float along = dot(o, d), across = length(o - d * clamp(along, far - s * .05 * exp(-fly * 2.6) - .02, far));
        col += vec3(1., .48, .16) * life * (2.2 * exp(-across * across * 9000.) + .06 * exp(-across * across * 60.));
    }
    // film: exposure rolls off to white, the corners fall away, grain hides the steps between dark tones
    col *= 1. - .32 * smoothstep(4., 11.5, r) * (1. - gone) * (1. - min(1., flood)); col = 1. - exp(-col * 1.25); col = pow(col, vec3(1. / 2.2)); col = mix(col, col * col * (3. - 2. * col), .45);
    col += (hash(qt_TexCoord0 * 917. + fract(time) * 13.) - .5) * .022 * (1. - gone);
    // once the machine is gone the light is all there is, and the desktop shows through where it fades
    if (gone >= 1.) { col *= smoothstep(0., .22, max(col.g, col.b)); }
    col = clamp(col, 0., 1.); float cover = mix(1., max(col.r, max(col.g, col.b)), gone); fragColor = vec4(col, cover) * qt_Opacity;
}
