/* The backdrops of src/mac/shader.blood, in GLSL. Only the drift with u_time is new. */
uniform float u_kind;
float fbm(vec2 p) {
    float s = 0.0, a = 0.5;
    for (int i = 0; i < 5; i++) { s += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p; a *= 0.5; }
    return s;
}
float halftone(vec2 px, float pitch, float tone) {
    vec2 g = mat2(0.866, 0.5, -0.5, 0.866) * px / pitch;
    float r = sqrt(clamp(tone, 0.0, 1.0)) * 0.72;
    return smoothstep(r + 0.09, r - 0.09, length(fract(g) - 0.5));
}
vec3 backdrop(vec2 px, vec2 size, int kind) {
    float unit = min(size.x, size.y) / 1080.0;
    vec2 p = px / unit, uv = px / size, c = (px - 0.5 * size) / min(size.x, size.y);
    float grain = hash(floor(p) + 7.0) - 0.5;
    if (kind == 0) {
        float glow = exp(-6.0 * dot2(uv - vec2(0.02, 0.12))) + 0.35 * exp(-9.0 * dot2(uv - vec2(0.95, 1.0)));
        return VOID + RED * glow * 0.30 * (0.75 + 0.5 * fbm(c * 3.0)) + grain * 0.012;
    }
    if (kind == 1) {
        float t = u_time * 0.035;
        vec2 q = vec2(fbm(c * 1.7 + 3.1 + t), fbm(c * 1.7 + 9.7 - t * 0.8));
        float h = fbm(c * 1.5 + 2.6 * q), e = 0.012;
        float hx = fbm((c + vec2(e, 0)) * 1.5 + 2.6 * q) - h, hy = fbm((c + vec2(0, e)) * 1.5 + 2.6 * q) - h;
        vec3 n = normalize(vec3(-hx * 26.0, -hy * 26.0, 1.0));
        float lit = max(dot(n, normalize(vec3(-0.5, -0.65, 0.6))), 0.0);
        float gloss = pow(max(dot(n, normalize(vec3(-0.35, -0.5, 1.0))), 0.0), 42.0);
        return mix(DEEP * 0.55, RED * 0.92, smoothstep(0.15, 0.95, lit)) + vec3(1.0, 0.78, 0.76) * gloss * 0.42 + grain * 0.015;
    }
    if (kind == 2) {
        float tone = smoothstep(1.15, 0.0, length((uv - vec2(0.12, 1.05)) * vec2(0.9, 1.1))) * (0.72 + 0.5 * fbm(c * 2.4 + 5.0));
        return mix(VOID, RED, halftone(p, 11.0, tone * 0.86));
    }
    if (kind == 3) {
        float fibre = fbm(c * vec2(40.0, 9.0)) - 0.5;
        float speck = step(0.9985, hash(floor(p / 2.0) + 31.0));
        return BONE + fibre * 0.030 + grain * 0.022 - speck * vec3(0.10, 0.42, 0.38);
    }
    if (kind == 4) {
        float k = clamp(0.5 + dot(c, vec2(0.55, 0.62)), 0.0, 1.0);
        return mix(RED * 1.02, DEEP, smoothstep(0.0, 1.0, k + 0.16 * (fbm(c * 2.0) - 0.5))) + grain * 0.016;
    }
    if (kind == 7) {
        /* Not of the app: its halftone in the other corner, on bone. */
        float tone = smoothstep(1.0, 0.0, length((uv - vec2(1.0, 0.0)) * vec2(1.0, 1.05))) * (0.70 + 0.5 * fbm(c * 1.6 + 5.0));
        return mix(BONE, RED, halftone(px, 11.0, tone * 0.9));
    }
    float stripe = smoothstep(0.34, 0.46, abs(fract((p.x + p.y) / 13.0) - 0.5) * 2.0 * 0.62);
    return mix(VOID, vec3(0.175), stripe * (0.55 + 0.45 * smoothstep(0.9, 0.0, length(c))));
}
void main() { out_color = vec4(sat(backdrop(here(), u_size, int(u_kind + 0.5))), 1.0); }
