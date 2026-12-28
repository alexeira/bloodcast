/* The heart of GitHub Sponsors, of the same stuff as the drop. */
uniform vec2 u_lean;
uniform float u_near;
uniform float u_beat;
/* A ball pulled up on both sides of its middle: one round surface, with a soft point. */
float body(vec3 p) {
    float big = 0.6 * (1.0 + 0.05 * u_near + 0.13 * u_beat);
    p.y = -p.y;
    float yaw = -u_lean.x * 1.1, pitch = u_lean.y * 0.7;
    p.xz = mat2(cos(yaw), sin(yaw), -sin(yaw), cos(yaw)) * p.xz;
    p.yz = mat2(cos(pitch), sin(pitch), -sin(pitch), cos(pitch)) * p.yz;
    p = p / big + vec3(0, 0.2, 0);
    /* The fold is sharp at the top and fades on the way down. */
    float side = sqrt(p.x * p.x + mix(0.07, 0.006, smoothstep(-0.3, 0.9, p.y)));
    vec3 q = vec3(p.x, 1.08 * p.y - 1.1 * side + 0.5 * p.x * p.x, 1.4 * p.z);
    float far = length(q);
    vec3 slope = vec3(q.x - q.y * p.x * (1.1 / side - 1.0), 1.08 * q.y, 1.4 * q.z) / far;
    return (far - 1.0) / max(length(slope), 0.4) * big;
}
void main() {
    vec2 px = here();
    float small = min(u_size.x, u_size.y);
    vec3 ro = vec3((px * 2.0 - u_size) / small * 1.12, 0.95), rd = vec3(0, 0, -1);
    float depth = 0.0, closest = 9.0;
    bool hit = false;
    for (int i = 0; i < 72; i++) {
        float s = body(ro + rd * depth);
        closest = min(closest, s);
        if (s < 0.002) { hit = true; break; }
        depth += min(s, 0.2) * 0.85;
        if (depth > 1.9) break;
    }
    float alpha = hit ? 1.0 : sat(1.0 - (closest - 0.002) / (1.6 / (small * u_scale)));
    vec3 c = RED * 0.35;
    if (hit) {
        vec3 p = ro + rd * depth;
        vec2 e = vec2(0.006, 0);
        vec3 n = normalize(vec3(body(p + e.xyy) - body(p - e.xyy), body(p + e.yxy) - body(p - e.yxy), body(p + e.yyx) - body(p - e.yyx)));
        vec3 key = normalize(vec3(-0.55, -0.70, 0.62));
        float lit = max(dot(n, key), 0.0), wrap = max((dot(n, key) + 0.35) / 1.35, 0.0);
        float gloss = pow(max(dot(n, normalize(key + vec3(0, 0, 1))), 0.0), 60.0);
        float sheen = pow(max(dot(n, normalize(vec3(0.72, 0.42, 0.55))), 0.0), 20.0);
        float rim = pow(1.0 - max(n.z, 0.0), 2.6);
        c = mix(RED * 0.22, RED * 1.08, wrap * wrap * 0.55 + lit * 0.45);
        c += vec3(1.0, 0.86, 0.84) * gloss * 0.95 + RED * sheen * 0.35 + RED * rim * 0.42;
    }
    out_color = vec4(sat(c) * alpha, alpha);
}
