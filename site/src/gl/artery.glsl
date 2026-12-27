/* The timeline of src/mac/living.blood, in GLSL, with what the page needs of it. */
uniform float u_duration, u_from, u_to, u_head, u_beat, u_flow, u_margin, u_pin, u_bare;
uniform vec4 u_zooms[8];
uniform float u_clicks[24];
uniform vec2 u_gone;
const float ARTERY = 34.0;
const float LANE = 84.0;

float to_x(float t) { return u_margin + t / u_duration * (u_size.x - 2.0 * u_margin); }
float girth(float x) {
    float near = (x - to_x(u_head)) / 15.0;
    return (8.5 + 3.4 * u_beat * exp(-near * near)) * (0.95 + 0.13 * noise(vec2(x * 0.045 - u_time * 0.35, u_time * 0.22)));
}
float spine(float x) { return ARTERY + 5.2 * (noise(vec2(x * 0.011, u_time * 0.13)) - 0.5); }

vec2 vessel(vec2 p) {
    float x = clamp(p.x, u_margin, u_size.x - u_margin);
    float r = girth(x), d = length(p - vec2(x, spine(x))) - r, thick = r;
    for (int i = 0; i < 24; i++) {
        if (u_clicks[i] < 0.0) break;
        float cx = to_x(u_clicks[i]);
        if (abs(p.x - cx) > 26.0) continue;
        float low = spine(cx) + girth(cx), sway = 0.8 * sin(u_time * 1.3 + cx);
        vec2 at = vec2(cx + sway, low + 9.0);
        float drip = length(p - at) - 4.1;
        float k = clamp((p.y - low + 3.0) / 11.0, 0.0, 1.0);
        float neck = max(abs(p.x - cx - sway * k) - mix(2.6, 1.3, k), max(low - 4.0 - p.y, p.y - at.y));
        float e = fuse(drip, neck, 3.0);
        if (e < d) thick = mix(thick, 4.1, smoothstep(low - 2.0, low + 4.0, p.y));
        d = fuse(d, e, 7.0);
    }
    return vec2(d, thick);
}
vec3 wet(vec2 slope, float k, float tone) {
    vec3 n = vec3(slope * k, sqrt(max(1.0 - k * k, 0.0)));
    float lit = max(dot(n, normalize(vec3(-0.35, -0.72, 0.6))), 0.0);
    float gloss = pow(max(dot(n, normalize(vec3(-0.22, -0.62, 0.95))), 0.0), 46.0);
    float rim = pow(1.0 - n.z, 3.0) * max(n.y, 0.0);
    return mix(RED * 0.20, RED * 1.06, smoothstep(0.02, 0.92, lit)) * tone + vec3(1.0, 0.80, 0.78) * gloss * 0.72 + RED * rim * 0.35;
}
vec2 cell(vec4 z, vec2 p) {
    float a = to_x(z.x) + 1.0, b = to_x(z.y) - 1.0;
    float r = min(clamp(10.5 + (z.z - 1.0) * 2.2, 11.0, 17.0), max((b - a) * 0.5, 3.0));
    float x = clamp(p.x, a + r, max(b - r, a + r));
    return vec2(length(p - vec2(x, LANE)) - r * (0.97 + 0.07 * noise(vec2(p.x * 0.05 + z.x * 7.0, u_time * 0.25))), r);
}
vec3 bar_across(vec3 c, vec2 p, float at_x) {
    vec2 q = abs(p - vec2(at_x, ARTERY)) - vec2(1.4, 14.0);
    return mix(c, vec3(0.62), sat(0.5 - (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 1.0) * u_scale));
}
void main() {
    vec2 p = here();
    vec3 c = VOID;
    float wide = u_size.x - 2.0 * u_margin, t = (p.x - u_margin) / wide * u_duration, at = clamp(t, 0.0, u_duration);
    float tick = u_bare > 0.5 ? 9.0 : abs(fract(t + 0.5) - 0.5) / u_duration * wide;
    if (t > -0.01 && t < u_duration + 0.01) c += 0.16 * smoothstep(0.9, 0.3, tick) * step(u_size.y - 7.0, p.y);

    vec2 f = vessel(p);
    bool gone = at >= u_gone.x && at < u_gone.y;
    bool alive = at >= u_from && at <= u_to && !gone;
    float lit_by = alive ? 1.0 : 0.0;
    if (gone) lit_by = sat(1.0 - min(p.x - to_x(u_gone.x), to_x(u_gone.y) - p.x) / 14.0);
    c += RED * exp(-max(f.x, 0.0) / 11.0) * 0.16 * lit_by;

    float lane = step(0.5, u_zooms[0].w + u_pin - u_bare);
    c = mix(c, vec3(0.15), lane * step(u_margin, p.x) * step(p.x, u_size.x - u_margin) * sat(1.0 - abs(p.y - LANE) * u_scale + 0.25));
    for (int i = 0; i < 8; i++) {
        vec4 z = u_zooms[i];
        if (z.w < 0.5) break;
        if (p.x < to_x(z.x) - 30.0 || p.x > to_x(z.y) + 30.0 || p.y < LANE - 40.0) continue;
        vec2 g = cell(z, p);
        c += RED * exp(-max(g.x, 0.0) / 8.0) * 0.10;
        float skin = sat(0.5 - g.x * u_scale);
        if (skin > 0.0) {
            const vec2 e = vec2(0.75, 0);
            vec2 s = vec2(cell(z, p + e).x - cell(z, p - e).x, cell(z, p + e.yx).x - cell(z, p - e.yx).x);
            s /= max(length(s), 0.0001);
            c = mix(c, wet(s, clamp(1.0 + g.x / g.y, 0.0, 1.0), (0.80 + 0.34 * noise(p * vec2(0.07, 0.15) + z.x * 3.0)) * 0.92), skin);
        }
    }
    float cover = sat(0.5 - f.x * u_scale);
    if (cover > 0.0) {
        vec3 inside;
        if (alive) {
            const vec2 e = vec2(0.75, 0);
            vec2 slope = vec2(vessel(p + e).x - vessel(p - e).x, vessel(p + e.yx).x - vessel(p - e.yx).x);
            slope /= max(length(slope), 0.0001);
            float k = clamp(1.0 + f.x / f.y, 0.0, 1.0);
            vec2 q = vec2(p.x - u_flow * 34.0 * (1.0 - 0.45 * k), p.y);
            float cells = noise(q * vec2(0.075, 0.17)) * 0.65 + noise(q * vec2(0.19, 0.33) + 9.0) * 0.35;
            inside = wet(slope, k, (0.72 + 0.52 * cells) * (at <= u_head ? 1.0 : 0.62));
        } else {
            inside = mix(VOID, vec3(0.17), smoothstep(0.30, 0.42, abs(fract((p.x + p.y) / 5.0) - 0.5)));
            inside = mix(inside, vec3(0.36), smoothstep(-1.5, -0.6, f.x));
        }
        c = mix(c, inside, cover);
    }
    c = bar_across(c, p, to_x(u_from) - 1.0);
    c = bar_across(c, p, to_x(u_to) + 1.0);
    if (u_pin > 0.5) {
        float hx = to_x(u_head);
        c = mix(c, BONE, sat(1.25 - abs(p.x - hx) * u_scale) * step(9.0, p.y) * step(p.y, u_size.y - 9.0));
        vec2 tip = p - vec2(hx, 7.0);
        float taper = abs(tip.x) - 4.0 * (1.0 - clamp((tip.y - 1.0) / 8.0, 0.0, 1.0));
        float pin = min(length(tip) - 4.6, max(taper, max(1.0 - tip.y, tip.y - 9.0)));
        c = mix(c, BONE, sat(0.5 - pin * u_scale));
    }
    c += (hash(gl_FragCoord.xy + fract(u_time) * 91.0) - 0.5) * 0.028;
    out_color = vec4(sat(c), 1.0);
}
