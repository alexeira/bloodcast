/* The drop you press to record, from src/mac/living.blood, in GLSL. */
uniform vec2 u_lean;
uniform float u_near;
float body(vec3 p) {
    float t = u_time;
    p.y = -p.y;
    float tip = clamp((p.y + 0.30) / 0.98, -0.4, 1.0);
    p.x += (u_lean.x * 0.55 + 0.035 * sin(t * 1.7)) * tip * tip;
    p.y += u_lean.y * 0.10;
    float r1 = 0.47 + 0.05 * u_near + 0.010 * sin(t * 2.4), r2 = 0.03, h = mix(1.0, 0.80, u_near) + 0.12 * u_lean.y;
    float b = (r1 - r2) / h, k = sqrt(1.0 - b * b);
    vec2 q = vec2(length(p.xz), p.y + 0.30);
    float c = dot(q, vec2(-b, k));
    float s = c < 0.0 ? length(q) - r1 : (c > k * h ? length(q - vec2(0.0, h)) - r2 : dot(q, vec2(k, b)) - r1);
    return s * 0.72;
}
void main() {
    vec2 px = here();
    float small = min(u_size.x, u_size.y);
    vec3 ro = vec3((px * 2.0 - u_size) / small * 1.12, 2.2), rd = vec3(0, 0, -1);
    float depth = 0.0, closest = 9.0;
    bool hit = false;
    for (int i = 0; i < 56; i++) {
        float s = body(ro + rd * depth);
        closest = min(closest, s);
        if (s < 0.0025) { hit = true; break; }
        depth += s * 0.86;
        if (depth > 4.2) break;
    }
    float alpha = hit ? 1.0 : sat(1.0 - (closest - 0.0025) / (1.6 / (small * u_scale)));
    vec3 c = RED * 0.35;
    if (hit) {
        vec3 p = ro + rd * depth;
        vec2 e = vec2(0.004, 0);
        vec3 n = normalize(vec3(body(p + e.xyy) - body(p - e.xyy), body(p + e.yxy) - body(p - e.yxy), body(p + e.yyx) - body(p - e.yyx)));
        vec3 key = normalize(vec3(-0.55, -0.70, 0.62));
        float lit = max(dot(n, key), 0.0), wrap = max((dot(n, key) + 0.35) / 1.35, 0.0);
        float gloss = pow(max(dot(n, normalize(key + vec3(0, 0, 1))), 0.0), 88.0);
        float sheen = pow(max(dot(n, normalize(vec3(0.72, 0.42, 0.55))), 0.0), 20.0);
        float rim = pow(1.0 - max(n.z, 0.0), 2.6);
        c = mix(RED * 0.10, RED * 1.02, wrap * wrap * 0.55 + lit * 0.45);
        c += vec3(1.0, 0.86, 0.84) * gloss * 0.95 + RED * sheen * 0.30 + RED * rim * 0.42;
        c *= 1.0 - 0.55 * step(lit * 1.5 + 0.16, hash(gl_FragCoord.xy + fract(u_time) * 57.0)) * (1.0 - gloss);
    }
    out_color = vec4(sat(c) * alpha, alpha);
}
