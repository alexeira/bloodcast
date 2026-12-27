/* The click splashes of src/mac/shader.blood, in GLSL. */
const float SPLASH_STRENGTH = 0.90;

float ss(float a, float b, float x) { return smoothstep(a, b, x); }
float eo3(float x) { float y = 1.0 - clamp(x, 0.0, 1.0); return 1.0 - y * y * y; }
float eo7(float x) { float y = 1.0 - clamp(x, 0.0, 1.0); float y2 = y * y; return 1.0 - y2 * y2 * y2 * y; }
float splash_noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash(i), b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0)), d = hash(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float kindDur(int k) {
    if (k == 0) return 0.95;
    if (k == 1) return 1.10;
    if (k == 2) return 0.72;
    if (k == 3) return 0.66;
    return 1.05;
}
float reachOf(int k) {
    if (k == 0) return 1.22;
    if (k == 1) return 1.16;
    if (k == 2) return 1.55;
    if (k == 3) return 1.36;
    return 1.36;
}
float ringEnv(float p)   { return 1.0 - ss(0.50, 0.94, p); }
float rippleEnv(float p) { return ss(0.0, 0.06, p) * (1.0 - ss(0.55, 0.98, p)); }
float pulseEnv(float p)  { return ss(0.0, 0.06, p) * (1.0 - ss(0.45, 0.97, p)); }
float streakEnv(float p) { return ss(0.0, 0.05, p) * (1.0 - ss(0.56, 0.96, p)); }
float splatEnv(float p)  { return ss(0.0, 0.04, p) * (1.0 - ss(0.55, 0.96, p)); }
vec2 packH(float d, float bevel) {
    float u = clamp(-d / bevel, 0.0, 1.0);
    float k = 1.0 - u;
    return vec2(bevel * sqrt(max(1.0 - k * k, 0.0)), d);
}
vec3 lip(vec3 n, vec3 col, float tone, float specMul) {
    vec3 key = normalize(vec3(-0.35, -0.72, 0.60));
    float lit = max(dot(n, key), 0.0);
    float gloss = pow(max(dot(n, normalize(key + vec3(0.0, 0.0, 1.0))), 0.0), 46.0);
    float hot = pow(max(dot(n, normalize(key + vec3(0.0, 0.0, 1.0))), 0.0), 120.0);
    float rim = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.6);
    vec3 c = mix(col * 0.18, col * 1.06, smoothstep(0.02, 0.92, lit)) * tone;
    c += vec3(1.0, 0.82, 0.80) * (gloss * 0.78 + hot * 0.42) * specMul;
    c += col * rim * 0.40;
    return c;
}
vec2 fieldRing(vec2 q, float p) {
    float r = length(q);
    float invr = 1.0 / max(r, 0.0001);
    vec2 cs = q * invr;
    float s3 = cs.y * (3.0 - 4.0 * cs.y * cs.y);
    float c3 = cs.x * (4.0 * cs.x * cs.x - 3.0);
    float ph = 1.3 + p * 1.6;
    float R = 0.14 + 0.74 * eo3(p);
    float Rt = R + 0.016 * (s3 * cos(ph) + c3 * sin(ph)) * ss(0.05, 0.30, p);
    float wt = 0.092 * ss(0.0, 0.09, p) * (1.0 - ss(0.26, 0.74, p));
    wt *= 0.70 + 0.60 * splash_noise(cs * 2.3 + vec2(7.1, 3.4));
    float d = 1e3;
    if (wt > 0.004) d = abs(r - Rt) - wt;
    float Rbead = R;
    {
        float br = 0.088483 * ss(0.03, 0.24, p) * (1.0 - ss(0.58, 0.92, p));
        if (br >= 0.002) {
            vec2 bc = vec2(0.883779, 0.467905) * Rbead;
            float db = length(q - bc) - br;
            d = (d < 500.0) ? fuse(d, db, 0.052) : min(d, db);
        }
    }
    {
        float br = 0.067339 * ss(0.03, 0.24, p) * (1.0 - ss(0.58, 0.92, p));
        if (br >= 0.002) {
            vec2 bc = vec2(0.260140, 0.965571) * Rbead;
            float db = length(q - bc) - br;
            d = (d < 500.0) ? fuse(d, db, 0.052) : min(d, db);
        }
    }
    {
        float br = 0.065717 * ss(0.03, 0.24, p) * (1.0 - ss(0.58, 0.92, p));
        if (br >= 0.002) {
            vec2 bc = vec2(-0.587959, 0.808891) * Rbead;
            float db = length(q - bc) - br;
            d = (d < 500.0) ? fuse(d, db, 0.052) : min(d, db);
        }
    }
    {
        float br = 0.074704 * ss(0.03, 0.24, p) * (1.0 - ss(0.58, 0.92, p));
        if (br >= 0.002) {
            vec2 bc = vec2(-0.999928, 0.011985) * Rbead;
            float db = length(q - bc) - br;
            d = (d < 500.0) ? fuse(d, db, 0.052) : min(d, db);
        }
    }
    {
        float br = 0.085624 * ss(0.03, 0.24, p) * (1.0 - ss(0.58, 0.92, p));
        if (br >= 0.002) {
            vec2 bc = vec2(-0.601576, -0.798815) * Rbead;
            float db = length(q - bc) - br;
            d = (d < 500.0) ? fuse(d, db, 0.052) : min(d, db);
        }
    }
    {
        float br = 0.090042 * ss(0.03, 0.24, p) * (1.0 - ss(0.58, 0.92, p));
        if (br >= 0.002) {
            vec2 bc = vec2(0.264986, -0.964252) * Rbead;
            float db = length(q - bc) - br;
            d = (d < 500.0) ? fuse(d, db, 0.052) : min(d, db);
        }
    }
    {
        float br = 0.079759 * ss(0.03, 0.24, p) * (1.0 - ss(0.58, 0.92, p));
        if (br >= 0.002) {
            vec2 bc = vec2(0.903726, -0.428111) * Rbead;
            float db = length(q - bc) - br;
            d = (d < 500.0) ? fuse(d, db, 0.052) : min(d, db);
        }
    }
    return packH(d, 0.066);
}
vec3 rippleGrad(vec2 q, float p) {
    float env = rippleEnv(p);
    if (env <= 0.0005) return vec3(0.0, 0.0, 0.0);
    float r = length(q);
    float R0 = 0.18 + 0.78 * eo7(p);
    float d = r - R0;
    float behind = 0.075;
    float ahead = 0.13 + 0.04 * p;
    float inv = 1.0 / (d < 0.0 ? behind : ahead);
    float t = d * inv;
    float expo = exp(-t * t);
    float c11 = cos(d * 11.0), s11 = sin(d * 11.0);
    float ring = expo * c11;
    float calm = ss(-0.17, -0.025, d);
    float h = 0.052 * ring * calm * env;
    float ringd = expo * (-2.0 * t * inv * c11 - 11.0 * s11);
    float calmd = 0.0;
    if (d > -0.17 && d < -0.025) {
        float s = (d + 0.17) / 0.145;
        calmd = 6.0 * s * (1.0 - s) / 0.145;
    }
    float gd = ringd * calm + ring * calmd;
    float dhdr = 0.052 * env * gd;
    float invr = r > 0.0001 ? 1.0 / r : 0.0;
    vec2 g = vec2(dhdr * q.x, dhdr * q.y) * invr;
    return vec3(h, g.x, g.y);
}
vec3 pulseGrad(vec2 q, float p) {
    float env = pulseEnv(p);
    if (env <= 0.0005) return vec3(0.0, 0.0, 0.0);
    float r = length(q);
    float R = 0.14 + 0.74 * eo3(p);
    float sig = 0.15 + 0.06 * p;
    float a = (r - R) / sig;
    float e1 = exp(-a * a);
    float D = R * 0.55 + 0.16;
    float da = r / D;
    float e2 = exp(-da * da);
    float h = env * (0.052 * e1 + 0.014 * e2);
    float dhdr = env * (0.052 * e1 * (-2.0 * a / sig) + 0.014 * e2 * (-2.0 * da / D));
    float invr = r > 0.0001 ? 1.0 / r : 0.0;
    return vec3(h, dhdr * q.x * invr, dhdr * q.y * invr);
}
vec2 rippleDisp(vec2 q, float p, float far) {
    vec3 rg = rippleGrad(q, p);
    return -vec2(rg.y, rg.z) * min(far, 72.0) * 0.20 * SPLASH_STRENGTH;
}
vec2 pulseDisp(vec2 q, float p, float far) {
    vec3 pg = pulseGrad(q, p);
    return -vec2(pg.y, pg.z) * min(far, 70.0) * 0.36 * SPLASH_STRENGTH;
}
vec2 fieldStreaks(vec2 q, float p) {
    float d = 1e3;
    if (p > 0.022413) {
        float qd = clamp((p - 0.022413) / 0.977587, 0.0, 1.0);
        float head = 0.159233 + 0.909188 * eo3(qd);
        float len = 0.565119 * ss(0.0, 0.26, qd) * (1.0 - 0.08 * qd);
        if (len >= 0.004) {
            vec2 rel = q - vec2(0.902243, 0.431227) * (head - len);
            float u = dot(rel, vec2(0.902243, 0.431227)) / len;
                float uc = clamp(u, 0.0, 1.0);
                float parab = 4.0 * uc * (1.0 - uc);
                float ac = dot(rel, vec2(-0.431227, 0.902243)) - -0.051913 * len * parab;
                float thick = 0.076220 * sqrt(max(parab, 0.0)) * (1.0 - ss(0.80, 1.0, qd));
                float endD = (abs(u - 0.5) - 0.5) * len;
                float di = max(abs(ac) - thick, endD);
                d = fuse(d, di, 0.032);
        }
    }
    if (p > 0.117895) {
        float qd = clamp((p - 0.117895) / 0.882105, 0.0, 1.0);
        float head = 0.126013 + 0.921249 * eo3(qd);
        float len = 0.828508 * ss(0.0, 0.26, qd) * (1.0 - 0.08 * qd);
        if (len >= 0.004) {
            vec2 rel = q - vec2(0.607343, 0.794439) * (head - len);
            float u = dot(rel, vec2(0.607343, 0.794439)) / len;
                float uc = clamp(u, 0.0, 1.0);
                float parab = 4.0 * uc * (1.0 - uc);
                float ac = dot(rel, vec2(-0.794439, 0.607343)) - 0.052249 * len * parab;
                float thick = 0.074297 * sqrt(max(parab, 0.0)) * (1.0 - ss(0.80, 1.0, qd));
                float endD = (abs(u - 0.5) - 0.5) * len;
                float di = max(abs(ac) - thick, endD);
                d = fuse(d, di, 0.032);
        }
    }
    if (p > 0.059385) {
        float qd = clamp((p - 0.059385) / 0.940615, 0.0, 1.0);
        float head = 0.161603 + 0.760035 * eo3(qd);
        float len = 0.554157 * ss(0.0, 0.26, qd) * (1.0 - 0.08 * qd);
        if (len >= 0.004) {
            vec2 rel = q - vec2(-0.283489, 0.958975) * (head - len);
            float u = dot(rel, vec2(-0.283489, 0.958975)) / len;
                float uc = clamp(u, 0.0, 1.0);
                float parab = 4.0 * uc * (1.0 - uc);
                float ac = dot(rel, vec2(-0.958975, -0.283489)) - -0.011580 * len * parab;
                float thick = 0.062876 * sqrt(max(parab, 0.0)) * (1.0 - ss(0.80, 1.0, qd));
                float endD = (abs(u - 0.5) - 0.5) * len;
                float di = max(abs(ac) - thick, endD);
                d = fuse(d, di, 0.032);
        }
    }
    if (p > 0.044661) {
        float qd = clamp((p - 0.044661) / 0.955339, 0.0, 1.0);
        float head = 0.157664 + 0.816412 * eo3(qd);
        float len = 0.560293 * ss(0.0, 0.26, qd) * (1.0 - 0.08 * qd);
        if (len >= 0.004) {
            vec2 rel = q - vec2(-0.818491, 0.574519) * (head - len);
            float u = dot(rel, vec2(-0.818491, 0.574519)) / len;
                float uc = clamp(u, 0.0, 1.0);
                float parab = 4.0 * uc * (1.0 - uc);
                float ac = dot(rel, vec2(-0.574519, -0.818491)) - -0.027642 * len * parab;
                float thick = 0.067643 * sqrt(max(parab, 0.0)) * (1.0 - ss(0.80, 1.0, qd));
                float endD = (abs(u - 0.5) - 0.5) * len;
                float di = max(abs(ac) - thick, endD);
                d = fuse(d, di, 0.032);
        }
    }
    if (p > 0.052098) {
        float qd = clamp((p - 0.052098) / 0.947902, 0.0, 1.0);
        float head = 0.156129 + 0.703554 * eo3(qd);
        float len = 0.498062 * ss(0.0, 0.26, qd) * (1.0 - 0.08 * qd);
        if (len >= 0.004) {
            vec2 rel = q - vec2(-0.997138, -0.075605) * (head - len);
            float u = dot(rel, vec2(-0.997138, -0.075605)) / len;
                float uc = clamp(u, 0.0, 1.0);
                float parab = 4.0 * uc * (1.0 - uc);
                float ac = dot(rel, vec2(0.075605, -0.997138)) - -0.019529 * len * parab;
                float thick = 0.057244 * sqrt(max(parab, 0.0)) * (1.0 - ss(0.80, 1.0, qd));
                float endD = (abs(u - 0.5) - 0.5) * len;
                float di = max(abs(ac) - thick, endD);
                d = fuse(d, di, 0.032);
        }
    }
    if (p > 0.060668) {
        float qd = clamp((p - 0.060668) / 0.939332, 0.0, 1.0);
        float head = 0.149201 + 0.826231 * eo3(qd);
        float len = 0.605506 * ss(0.0, 0.26, qd) * (1.0 - 0.08 * qd);
        if (len >= 0.004) {
            vec2 rel = q - vec2(-0.747372, -0.664405) * (head - len);
            float u = dot(rel, vec2(-0.747372, -0.664405)) / len;
                float uc = clamp(u, 0.0, 1.0);
                float parab = 4.0 * uc * (1.0 - uc);
                float ac = dot(rel, vec2(0.664405, -0.747372)) - -0.010180 * len * parab;
                float thick = 0.067767 * sqrt(max(parab, 0.0)) * (1.0 - ss(0.80, 1.0, qd));
                float endD = (abs(u - 0.5) - 0.5) * len;
                float di = max(abs(ac) - thick, endD);
                d = fuse(d, di, 0.032);
        }
    }
    if (p > 0.049938) {
        float qd = clamp((p - 0.049938) / 0.950062, 0.0, 1.0);
        float head = 0.129354 + 0.669040 * eo3(qd);
        float len = 0.469425 * ss(0.0, 0.26, qd) * (1.0 - 0.08 * qd);
        if (len >= 0.004) {
            vec2 rel = q - vec2(-0.277244, -0.960800) * (head - len);
            float u = dot(rel, vec2(-0.277244, -0.960800)) / len;
                float uc = clamp(u, 0.0, 1.0);
                float parab = 4.0 * uc * (1.0 - uc);
                float ac = dot(rel, vec2(0.960800, -0.277244)) - -0.021885 * len * parab;
                float thick = 0.051672 * sqrt(max(parab, 0.0)) * (1.0 - ss(0.80, 1.0, qd));
                float endD = (abs(u - 0.5) - 0.5) * len;
                float di = max(abs(ac) - thick, endD);
                d = fuse(d, di, 0.032);
        }
    }
    if (p > 0.110074) {
        float qd = clamp((p - 0.110074) / 0.889926, 0.0, 1.0);
        float head = 0.139335 + 0.988693 * eo3(qd);
        float len = 0.866668 * ss(0.0, 0.26, qd) * (1.0 - 0.08 * qd);
        if (len >= 0.004) {
            vec2 rel = q - vec2(0.466273, -0.884641) * (head - len);
            float u = dot(rel, vec2(0.466273, -0.884641)) / len;
                float uc = clamp(u, 0.0, 1.0);
                float parab = 4.0 * uc * (1.0 - uc);
                float ac = dot(rel, vec2(0.884641, 0.466273)) - 0.043717 * len * parab;
                float thick = 0.081639 * sqrt(max(parab, 0.0)) * (1.0 - ss(0.80, 1.0, qd));
                float endD = (abs(u - 0.5) - 0.5) * len;
                float di = max(abs(ac) - thick, endD);
                d = fuse(d, di, 0.032);
        }
    }
    if (p > 0.111836) {
        float qd = clamp((p - 0.111836) / 0.888164, 0.0, 1.0);
        float head = 0.122159 + 0.884017 * eo3(qd);
        float len = 0.779443 * ss(0.0, 0.26, qd) * (1.0 - 0.08 * qd);
        if (len >= 0.004) {
            vec2 rel = q - vec2(0.875471, -0.483271) * (head - len);
            float u = dot(rel, vec2(0.875471, -0.483271)) / len;
                float uc = clamp(u, 0.0, 1.0);
                float parab = 4.0 * uc * (1.0 - uc);
                float ac = dot(rel, vec2(0.483271, 0.875471)) - 0.045640 * len * parab;
                float thick = 0.070561 * sqrt(max(parab, 0.0)) * (1.0 - ss(0.80, 1.0, qd));
                float endD = (abs(u - 0.5) - 0.5) * len;
                float di = max(abs(ac) - thick, endD);
                d = fuse(d, di, 0.032);
        }
    }
    return packH(d, 0.050);
}
vec2 fieldSplatter(vec2 q, float p) {
    float d = 1e3;
    float coreFade = 1.0 - ss(0.06, 0.24, p);
    if (coreFade > 0.001) {
        float r = length(q);
        float Rc = 0.12 + 0.08 * eo3(p);
        float wc = 0.042 * coreFade;
        d = fuse(d, abs(r - Rc) - wc, 0.045);
    }
    if (p > 0.012907) {
        float qd = clamp((p - 0.012907) / 0.987093, 0.0, 1.0);
        float fly = clamp(qd / 0.539199, 0.0, 1.0);
        float rem = 1.0 - fly;
        float dist = 0.221090 + 0.665978 * (1.0 - rem * rem * sqrt(rem));
        float st = 1.0 + 0.169333 * (1.0 - ss(0.439199, 0.559199, qd));
        float grow = 1.0 + 0.12 * ss(0.479199, 0.659199, qd);
        float rad = 0.103188 * grow * (1.0 - ss(0.72, 0.98, qd));
        if (rad >= 0.002) {
            vec2 pos = vec2(0.921048, 0.389448) * dist + vec2(0.0, 0.025) * (dist - 0.221090) * 1.118196;
            float a = rad * st;
            float b = rad * inversesqrt(st);
            vec2 lp = q - pos;
            float along = dot(lp, vec2(0.921048, 0.389448));
            float across = dot(lp, vec2(-0.389448, 0.921048));
            float ed = (length(vec2(along / a, across / b)) - 1.0) * min(a, b);
            d = fuse(d, ed, 0.036);
        }
    }
    if (p > 0.024159) {
        float qd = clamp((p - 0.024159) / 0.975841, 0.0, 1.0);
        float fly = clamp(qd / 0.635645, 0.0, 1.0);
        float rem = 1.0 - fly;
        float dist = 0.233447 + 0.708540 * (1.0 - rem * rem * sqrt(rem));
        float st = 1.0 + 0.249704 * (1.0 - ss(0.535645, 0.655645, qd));
        float grow = 1.0 + 0.12 * ss(0.575645, 0.755645, qd);
        float rad = 0.071594 * grow * (1.0 - ss(0.72, 0.98, qd));
        if (rad >= 0.002) {
            vec2 pos = vec2(0.388559, 0.921424) * dist + vec2(0.0, 0.025) * (dist - 0.233447) * 1.036086;
            float a = rad * st;
            float b = rad * inversesqrt(st);
            vec2 lp = q - pos;
            float along = dot(lp, vec2(0.388559, 0.921424));
            float across = dot(lp, vec2(-0.921424, 0.388559));
            float ed = (length(vec2(along / a, across / b)) - 1.0) * min(a, b);
            d = fuse(d, ed, 0.036);
        }
    }
    if (p > 0.021371) {
        float qd = clamp((p - 0.021371) / 0.978629, 0.0, 1.0);
        float fly = clamp(qd / 0.611752, 0.0, 1.0);
        float rem = 1.0 - fly;
        float dist = 0.221223 + 0.666435 * (1.0 - rem * rem * sqrt(rem));
        float st = 1.0 + 0.229793 * (1.0 - ss(0.511752, 0.631752, qd));
        float grow = 1.0 + 0.12 * ss(0.551752, 0.731752, qd);
        float rad = 0.047403 * grow * (1.0 - ss(0.72, 0.98, qd));
        if (rad >= 0.002) {
            vec2 pos = vec2(-0.465106, 0.885255) * dist + vec2(0.0, 0.025) * (dist - 0.221223) * 1.026450;
            float a = rad * st;
            float b = rad * inversesqrt(st);
            vec2 lp = q - pos;
            float along = dot(lp, vec2(-0.465106, 0.885255));
            float across = dot(lp, vec2(-0.885255, -0.465106));
            float ed = (length(vec2(along / a, across / b)) - 1.0) * min(a, b);
            d = fuse(d, ed, 0.036);
        }
    }
    if (p > 0.026979) {
        float qd = clamp((p - 0.026979) / 0.973021, 0.0, 1.0);
        float fly = clamp(qd / 0.659819, 0.0, 1.0);
        float rem = 1.0 - fly;
        float dist = 0.208076 + 0.621151 * (1.0 - rem * rem * sqrt(rem));
        float st = 1.0 + 0.269849 * (1.0 - ss(0.559819, 0.679819, qd));
        float grow = 1.0 + 0.12 * ss(0.599819, 0.779819, qd);
        float rad = 0.059472 * grow * (1.0 - ss(0.72, 0.98, qd));
        if (rad >= 0.002) {
            vec2 pos = vec2(-0.983251, 0.182257) * dist + vec2(0.0, 0.025) * (dist - 0.208076) * 1.030468;
            float a = rad * st;
            float b = rad * inversesqrt(st);
            vec2 lp = q - pos;
            float along = dot(lp, vec2(-0.983251, 0.182257));
            float across = dot(lp, vec2(-0.182257, -0.983251));
            float ed = (length(vec2(along / a, across / b)) - 1.0) * min(a, b);
            d = fuse(d, ed, 0.036);
        }
    }
    if (p > 0.007569) {
        float qd = clamp((p - 0.007569) / 0.992431, 0.0, 1.0);
        float fly = clamp(qd / 0.493448, 0.0, 1.0);
        float rem = 1.0 - fly;
        float dist = 0.177873 + 0.517119 * (1.0 - rem * rem * sqrt(rem));
        float st = 1.0 + 0.131207 * (1.0 - ss(0.393448, 0.513448, qd));
        float grow = 1.0 + 0.12 * ss(0.433448, 0.613448, qd);
        float rad = 0.073896 * grow * (1.0 - ss(0.72, 0.98, qd));
        if (rad >= 0.002) {
            vec2 pos = vec2(-0.441324, -0.897348) * dist + vec2(0.0, 0.025) * (dist - 0.177873) * 1.290951;
            float a = rad * st;
            float b = rad * inversesqrt(st);
            vec2 lp = q - pos;
            float along = dot(lp, vec2(-0.441324, -0.897348));
            float across = dot(lp, vec2(0.897348, -0.441324));
            float ed = (length(vec2(along / a, across / b)) - 1.0) * min(a, b);
            d = fuse(d, ed, 0.036);
        }
    }
    if (p > 0.013880) {
        float qd = clamp((p - 0.013880) / 0.986120, 0.0, 1.0);
        float fly = clamp(qd / 0.547541, 0.0, 1.0);
        float rem = 1.0 - fly;
        float dist = 0.204969 + 0.610449 * (1.0 - rem * rem * sqrt(rem));
        float st = 1.0 + 0.176284 * (1.0 - ss(0.447541, 0.567541, qd));
        float grow = 1.0 + 0.12 * ss(0.487541, 0.667541, qd);
        float rad = 0.041805 * grow * (1.0 - ss(0.72, 0.98, qd));
        if (rad >= 0.002) {
            vec2 pos = vec2(0.226009, -0.974125) * dist + vec2(0.0, 0.025) * (dist - 0.204969) * 1.152334;
            float a = rad * st;
            float b = rad * inversesqrt(st);
            vec2 lp = q - pos;
            float along = dot(lp, vec2(0.226009, -0.974125));
            float across = dot(lp, vec2(0.974125, 0.226009));
            float ed = (length(vec2(along / a, across / b)) - 1.0) * min(a, b);
            d = fuse(d, ed, 0.036);
        }
    }
    if (p > 0.012802) {
        float qd = clamp((p - 0.012802) / 0.987198, 0.0, 1.0);
        float fly = clamp(qd / 0.538301, 0.0, 1.0);
        float rem = 1.0 - fly;
        float dist = 0.184207 + 0.538934 * (1.0 - rem * rem * sqrt(rem));
        float st = 1.0 + 0.168584 * (1.0 - ss(0.438301, 0.558301, qd));
        float grow = 1.0 + 0.12 * ss(0.478301, 0.658301, qd);
        float rad = 0.048068 * grow * (1.0 - ss(0.72, 0.98, qd));
        if (rad >= 0.002) {
            vec2 pos = vec2(0.907953, -0.419072) * dist + vec2(0.0, 0.025) * (dist - 0.184207) * 1.160680;
            float a = rad * st;
            float b = rad * inversesqrt(st);
            vec2 lp = q - pos;
            float along = dot(lp, vec2(0.907953, -0.419072));
            float across = dot(lp, vec2(0.419072, 0.907953));
            float ed = (length(vec2(along / a, across / b)) - 1.0) * min(a, b);
            d = fuse(d, ed, 0.036);
        }
    }
    return packH(d, 0.046);
}
vec2 fieldOf(int kind, vec2 q, float p) {
    if (kind == 0) return fieldRing(q, p);
    if (kind == 3) return fieldStreaks(q, p);
    return fieldSplatter(q, p);
}
vec3 liquidLayer(int kind, vec2 q, float p, float env, vec3 col, float far, vec3 scene) {
    vec2 f0 = fieldOf(kind, q, p);
    float h0 = f0.x;
    float d0 = f0.y;
    float eps = max(0.008, 1.25 / far);
    vec2 fx = fieldOf(kind, q + vec2(eps, 0.0), p);
    vec2 fy = fieldOf(kind, q + vec2(0.0, eps), p);
    float bump = (kind == 0) ? 1.9 : ((kind == 3) ? 2.1 : 1.8);
    vec3 n = normalize(vec3(-(fx.x - h0) / eps * bump, -(fy.x - h0) / eps * bump, 1.0));
    vec2 soff = (kind == 3) ? vec2(0.035, 0.055) : vec2(0.050, 0.075);
    vec2 gd = vec2(fx.y - d0, fy.y - d0) / eps;
    float ds = d0 - dot(gd, soff);
    float shBlur = (kind == 3) ? 0.055 : 0.075;
    float shStr = (kind == 3) ? 0.24 : 0.34;
    if (kind == 3 && ds < shBlur + 0.12) {
        ds = fieldOf(kind, q - soff, p).y;
    }
    float sh = ss(shBlur, -0.005, ds) * env;
    scene *= 1.0 - shStr * sh;
    float gl = exp(-max(d0, 0.0) / 0.12) * env * 0.065;
    scene += col * gl;
    float aa = 1.15 / far;
    float alpha = ss(aa, -aa, d0) * env;
    if (alpha > 0.001) {
        float tone = 0.94 + 0.12 * splash_noise(q * vec2(3.1, 2.7) + vec2(p * 2.0, 1.7));
        vec3 c = lip(n, col, tone, 1.0);
        scene = mix(scene, clamp(c, 0.0, 1.0), alpha);
    }
    return scene;
}
vec3 rippleLayer(vec2 q, float p, vec3 col, float far, vec3 scene) {
    float env = rippleEnv(p);
    if (env <= 0.0005) return scene;
    vec3 rg = rippleGrad(q, p);
    float h0 = rg.x;
    vec2 g = vec2(rg.y, rg.z);
    float mask = ss(0.0015, 0.012, abs(h0));
    vec3 n = normalize(vec3(-g.x * 2.6, -g.y * 2.6, 1.0));
    vec3 key = normalize(vec3(-0.35, -0.72, 0.60));
    float spec = pow(max(dot(n, normalize(key + vec3(0.0, 0.0, 1.0))), 0.0), 30.0);
    float hot = pow(max(dot(n, normalize(key + vec3(0.0, 0.0, 1.0))), 0.0), 80.0);
    float crest = clamp(h0 / 0.042, 0.0, 1.0);
    float trough = clamp(-h0 / 0.042, 0.0, 1.0);
    float gx = (h0 - 0.030) / 0.011;
    float glint = exp(-gx * gx);
    float bgL = dot(scene, vec3(0.2126, 0.7152, 0.0722));
    float darkBg = 1.0 - ss(0.22, 0.62, bgL);
    scene *= 1.0 + (0.14 * crest - 0.13 * trough) * SPLASH_STRENGTH;
    vec3 sheen = mix(mix(col, vec3(0.05, 0.04, 0.04), 0.25), vec3(1.0, 0.93, 0.91), 0.30 + 0.55 * darkBg);
    float lineA = clamp(glint * 0.68 + spec * 0.34, 0.0, 0.88) * env * mask * SPLASH_STRENGTH;
    scene = mix(scene, mix(scene, sheen, 0.65), lineA);
    vec3 hi = mix(col * 0.72, vec3(1.0, 0.92, 0.90), darkBg);
    scene += hi * (spec * 0.44 + hot * 0.88 + glint * 0.15) * env * mask * SPLASH_STRENGTH;
    scene = mix(scene, col, clamp(glint * 0.16 + crest * 0.035, 0.0, 0.20) * env * mask * SPLASH_STRENGTH);
    return scene;
}
vec3 pulseLayer(vec2 q, float p, vec3 col, float far, vec3 scene) {
    float env = pulseEnv(p);
    if (env <= 0.0005) return scene;
    vec3 pg = pulseGrad(q, p);
    float h0 = pg.x;
    vec2 g = vec2(pg.y, pg.z);
    float r = length(q);
    float R = 0.14 + 0.74 * eo3(p);
    float sig = 0.17 + 0.06 * p;
    float rt = (r - R) / sig;
    float ring = exp(-rt * rt);
    float halo = exp(-rt * rt * 0.16);
    float innerA = r / (R * 0.62 + 0.14);
    float inner = exp(-innerA * innerA);
    vec3 n = normalize(vec3(-g.x * 1.5, -g.y * 1.5, 1.0));
    vec3 key = normalize(vec3(-0.35, -0.72, 0.60));
    float spec = pow(max(dot(n, normalize(key + vec3(0.0, 0.0, 1.0))), 0.0), 36.0);
    float hot = pow(max(dot(n, normalize(key + vec3(0.0, 0.0, 1.0))), 0.0), 90.0);
    float mask = ss(0.0025, 0.018, h0);
    float glowA = clamp((0.31 * ring + 0.16 * halo + 0.10 * inner) * env * SPLASH_STRENGTH, 0.0, 0.80);
    vec3 glowCol = mix(col * 1.10, vec3(1.0, 0.87, 0.83), clamp(0.18 * ring + 0.40 * spec, 0.0, 0.80));
    scene = mix(scene, glowCol, glowA);
    vec3 c = lip(n, col, 1.0, 0.9);
    float mx = (r - R) / (0.030 + 0.010 * p);
    float men = exp(-mx * mx) * env;
    scene = mix(scene, clamp(c, 0.0, 1.0), 0.24 * men * SPLASH_STRENGTH);
    scene += vec3(1.0, 0.89, 0.86) * (spec * 0.28 + hot * 0.44) * env * mask * SPLASH_STRENGTH;
    return scene;
}

uniform float u_kind;
uniform float u_far;
uniform vec3 u_ink;
vec3 splash_on(vec3 scene, vec2 q, int kind, float p) {
    if (kind == 1) return rippleLayer(q, p, u_ink, u_far, scene);
    if (kind == 2) return pulseLayer(q, p, u_ink, u_far, scene);
    float env = kind == 0 ? ringEnv(p) : (kind == 3 ? streakEnv(p) : splatEnv(p));
    return env > 0.0 ? liquidLayer(kind, q, p, env, u_ink, u_far, scene) : scene;
}
/* The app paints over the picture it has. A page cannot read what is behind, so the splash is
   painted over black and over white, and the difference is how much of it lets through. */
void main() {
    int kind = int(u_kind + 0.5);
    vec2 q = (here() - 0.5 * u_size) / u_far;
    float p = sat(u_time / kindDur(kind));
    vec3 dark = sat(splash_on(vec3(0.0), q, kind, p)), light = sat(splash_on(vec3(1.0), q, kind, p));
    vec3 through = sat(light - dark);
    float alpha = 1.0 - min(through.r, min(through.g, through.b));
    out_color = vec4(min(dark, vec3(alpha)), alpha);
}
