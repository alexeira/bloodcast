/* The pointer of the icon, alive: an arrow of blood that leans to where you are, and drips. */
uniform vec2 u_lean;
uniform float u_press;
const int N = 7;
const vec2 ARROW[N] = vec2[N](vec2(-0.737, -0.963), vec2(0.763, -0.121), vec2(0.274, 0.116), vec2(0.711, 0.747),
                              vec2(0.447, 0.958), vec2(-0.042, 0.379), vec2(-0.368, 0.721));
float arrow(vec2 p) {
    float d = dot(p - ARROW[0], p - ARROW[0]), s = 1.0;
    for (int i = 0, j = N - 1; i < N; j = i, i++) {
        vec2 e = ARROW[j] - ARROW[i], w = p - ARROW[i];
        vec2 b = w - e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
        d = min(d, dot(b, b));
        bvec3 c = bvec3(p.y >= ARROW[i].y, p.y < ARROW[j].y, e.x * w.y > e.y * w.x);
        if (all(c) || all(not(c))) s = -s;
    }
    return s * sqrt(d);
}
mat3 turn;
float fall;
float body(vec3 w) {
    vec3 p = turn * w;
    float t = u_time;
    p.xy += 0.022 * vec2(sin(p.y * 4.2 + t * 1.1), sin(p.x * 3.8 - t * 0.9)) + 0.010 * vec2(sin(p.y * 9.0 - t * 1.4), sin(p.x * 8.0 + t));
    float flat_d = arrow(p.xy);
    float s = length(max(vec2(flat_d + 0.17, abs(p.z) - 0.01), 0.0)) + min(max(flat_d + 0.17, abs(p.z) - 0.01), 0.0) - 0.25;
    s += 0.020 * sin(p.x * 5.2 + p.y * 2.0 + t * 0.9) * sin(p.y * 6.1 - p.x * 1.7 - t * 0.7);
    float grow = smoothstep(0.0, 0.42, fall), gone = max(fall - 0.46, 0.0);
    float y = 0.83 + 0.12 * grow + 13.0 * gone * gone;
    vec3 at = p - vec3(-0.37, y, 0.0);
    at.y *= at.y < 0.0 ? 0.62 : 1.0;
    float bead = length(at) - 0.085 * grow * (1.0 - smoothstep(0.80, 0.90, fall));
    return (grow > 0.01 ? fuse(s, bead, 0.13 * (1.0 - smoothstep(0.0, 0.05, gone)) + 0.001) : s) * 0.80;
}
/* What the wet surface mirrors: a tall window, a thin lamp and the red it stands on. */
vec3 room(vec3 r) {
    float a = dot(r, normalize(vec3(-0.60, -0.66, 0.42)));
    float window = smoothstep(0.80, 0.88, a) * (1.0 - 0.75 * smoothstep(0.945, 0.965, a));
    float lamp = smoothstep(0.935, 0.965, dot(r, normalize(vec3(0.78, -0.40, 0.46))));
    float low = smoothstep(0.90, 0.97, dot(r, normalize(vec3(-0.30, 0.86, 0.38))));
    return vec3(1.0, 0.91, 0.90) * (window * 0.78 + lamp * 0.55 + low * 0.26);
}
void main() {
    float a = u_lean.x * 0.50 + 0.10 * sin(u_time * 0.50), b = u_lean.y * 0.42 + 0.08 * sin(u_time * 0.37 + 1.0);
    turn = mat3(cos(a), 0, sin(a), 0, 1, 0, -sin(a), 0, cos(a)) * mat3(1, 0, 0, 0, cos(b), -sin(b), 0, sin(b), cos(b));
    fall = fract(u_time / 5.2);
    float small = min(u_size.x, u_size.y);
    vec2 uv = (here() * 2.0 - u_size) / small * 1.34 * (1.0 + 0.10 * u_press);
    vec3 ro = vec3(uv, 1.7), rd = vec3(0, 0, -1);
    float depth = 0.0, closest = 9.0;
    bool hit = false;
    for (int i = 0; i < 52; i++) {
        float s = body(ro + rd * depth);
        closest = min(closest, s);
        if (s < 0.0025) { hit = true; break; }
        depth += s;
        if (depth > 3.2) break;
    }
    vec3 glow = RED * exp(-max(closest, 0.0) * 4.5) * 0.13 * smoothstep(1.34, 0.9, max(abs(uv.x), abs(uv.y)));
    float alpha = hit ? 1.0 : sat(1.0 - (closest - 0.0025) * small * u_scale / 2.7);
    vec3 c = RED * 0.22;
    if (hit) {
        vec3 p = ro + rd * depth;
        const vec2 e = vec2(1.0, -1.0) * 0.004;
        vec3 n = normalize(e.xyy * body(p + e.xyy) + e.yyx * body(p + e.yyx) + e.yxy * body(p + e.yxy) + e.xxx * body(p + e.xxx));
        vec3 q = turn * p, key = normalize(vec3(-0.55, -0.70, 0.62));
        float t = u_time;
        /* The surface ripples finer than the shape does. */
        vec2 w = q.xy * 3.4 + vec2(t * 0.10, -t * 0.08);
        n = normalize(n + 0.42 * vec3(noise(w + vec2(0.2, 0)) - noise(w - vec2(0.2, 0)), noise(w + vec2(0, 0.2)) - noise(w - vec2(0, 0.2)), 0.0));
        float edge = 1.0 - sat(n.z);
        /* Light bends going in, so what is inside moves against the surface. */
        vec2 deep = q.xy - n.xy * 0.55;
        vec2 bend = vec2(noise(deep * 1.6 + 4.0 + t * 0.05), noise(deep * 1.6 + 11.0 - t * 0.04));
        float cloud = noise(deep * 1.5 + bend * 2.4) * 0.64 + noise(deep * 3.7 - bend * 1.8 + 7.0) * 0.36;
        float veins = 1.0 - smoothstep(0.0, 0.10, abs(cloud - 0.56));
        c = mix(vec3(0.115, 0.004, 0.012), vec3(0.66, 0.028, 0.070), smoothstep(0.38, 0.86, cloud));
        c += vec3(0.55, 0.05, 0.08) * veins * 0.30;
        /* Light that came in by the key side leaves by the other. */
        float through = sat(dot(n.xy, normalize(vec2(0.55, 0.75))));
        c += vec3(1.0, 0.13, 0.17) * through * through * smoothstep(0.08, 0.5, edge) * 0.60;
        c *= 1.0 - 0.80 * smoothstep(0.55, 0.97, edge);
        c += room(reflect(rd, n)) * (0.42 + 0.58 * edge);
        c += vec3(1.0, 0.92, 0.90) * pow(sat(dot(n, normalize(key + vec3(0, 0, 1)))), 220.0) * 0.7;
        vec2 cell = floor(q.xy * 9.0), spot = fract(q.xy * 9.0) - 0.5;
        float born = hash(cell + 3.0);
        float bubble = length(spot - 0.5 * (vec2(hash(cell), hash(cell + 9.0)) - 0.5)) - 0.05 - 0.08 * fract(born * 17.0);
        c += vec3(1.0, 0.36, 0.38) * step(0.80, born) * smoothstep(0.035, 0.0, abs(bubble)) * 0.34 * sat(n.z);
    }
    out_color = vec4(sat(c) * alpha + glow * (1.0 - alpha), max(alpha, sat(max(glow.r, max(glow.g, glow.b)))));
}
