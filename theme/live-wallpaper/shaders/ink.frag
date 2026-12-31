#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
// The lettering of the boot picture. Rings turn, the wave of a click lights what it passes, and the places where live values go are kept empty.
// dark*: x, y, width, height of holes inside a panel; clear*: holes on the open ground; hot: the panel under the pointer. turn: angles of the text ring, the ticks and the arcs.
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float beat; float hotness; vec3 turn; vec4 ring; vec4 hot; vec4 dark0; vec4 dark1; vec4 dark2; vec4 dark3; vec4 dark4; vec4 clear0; vec4 clear1; vec4 clear2; vec4 clear3; };
layout(binding = 1) uniform sampler2D ink;
float within(vec2 p, vec4 r) { vec2 a = step(r.xy, p) * step(p, r.xy + r.zw); return a.x * a.y; }
float band(float r, float a, float b) { return step(a, r) * step(r, b); }
void main() {
    const vec2 mid = vec2(960., 392.); const vec3 cyan = vec3(.07, .78, .96); vec2 p = qt_TexCoord0 * vec2(1920., 1080.), v = p - mid; float r = length(v);
    float a = band(r, 198., 217.) * turn.x + band(r, 240., 280.) * turn.y + band(r, 281., 302.) * turn.z, s = sin(a), c = cos(a);
    vec4 q = texture(ink, (mid + mat2(c, -s, s, c) * v) / vec2(1920., 1080.));
    q.rgb *= 1. + .5 * beat * smoothstep(240., 60., r); q.rgb += cyan * q.a * beat * .25 * step(r, 60.);
    float e = distance(p, ring.xy) - ring.z, front = ring.w * (smoothstep(-190., 0., e) * step(e, 0.)), l = max(q.r, max(q.g, q.b));
    q.rgb = mix(q.rgb, cyan * l * 1.25, front * .85);
    q.rgb = mix(q.rgb, q.rgb * vec3(.09, .8, .97), hotness * within(p, vec4(hot.xy, hot.z, 19.5)));
    float hole = max(max(max(within(p, dark0), within(p, dark1)), max(within(p, dark2), within(p, dark3))), within(p, dark4)), gap = max(max(within(p, clear0), within(p, clear1)), max(within(p, clear2), within(p, clear3)));
    q = mix(q, vec4(0., 0., 0., .94), hole) * (1. - gap); q.rgb = min(q.rgb, vec3(q.a)); fragColor = q * qt_Opacity;
}
