#version 300 es
precision highp float;
uniform vec2 u_size;
uniform float u_scale;
uniform float u_time;
out vec4 out_color;

const vec3 VOID = vec3(0.0392);
const vec3 RED = vec3(0.8627, 0.1216, 0.2275);
const vec3 DEEP = vec3(0.227, 0.024, 0.055);
const vec3 BONE = vec3(0.929, 0.925, 0.906);

float sat(float x) { return clamp(x, 0.0, 1.0); }
vec3 sat(vec3 x) { return clamp(x, 0.0, 1.0); }
float dot2(vec2 v) { return dot(v, v); }
float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + 1.0), f.x), f.y);
}
float fuse(float a, float b, float k) {
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}
/* Points from the top left, as in the app. */
vec2 here() { return vec2(gl_FragCoord.x, u_size.y * u_scale - gl_FragCoord.y) / u_scale; }
