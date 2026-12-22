#version 440
// What drifts over the empty desktop. One of rain, snow, petals or fireflies,
// drawn as a transparent layer; everything falls along the shell's lean.
// Build: /usr/lib/qt6/bin/qsb --qt6 -o air.frag.qsb air.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float aspect;
    int kind;        // 1 rain, 2 snow, 3 petals, 4 fireflies
    vec4 tint;
    vec4 tint2;
};
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 hash2(vec2 p) { float n = hash(p); return vec2(n, hash(p + n * 17.0 + 3.1)); }

float drops(vec2 p, float cols, float speed, float len) {
    p.x += p.y * 0.32;
    vec2 g = vec2(p.x * cols, p.y * cols * 0.075 - time * speed);
    float c = floor(g.x);
    g.y -= hash(vec2(c, 3.7)) * 9.0;
    float n = hash(vec2(c, floor(g.y))), y = fract(g.y), x = abs(fract(g.x) - 0.5);
    return step(0.62, n) * smoothstep(0.085, 0.0, x) * smoothstep(1.0 - len, 1.0, y) * smoothstep(1.0, 0.985, y);
}
float flakes(vec2 p, float cells, float speed, float soft) {
    p = vec2(p.x + p.y * 0.2 + sin(time * 0.45 + p.y * 3.0) * 0.03, p.y - time * speed) * cells;
    vec2 i = floor(p), f = fract(p) - 0.5, h = hash2(i);
    return step(0.62, h.x) * smoothstep(0.05 + 0.07 * h.y, 0.05 * (1.0 - soft), length(f + (h - 0.5) * 0.6));
}
// one petal per cell, tumbling: a pinched ellipse with a notch
vec2 petals(vec2 p, float cells, float speed) {
    p = vec2(p.x + p.y * 0.42 + sin(time * 0.35 + p.y * 2.2) * 0.05, p.y - time * speed) * cells;
    vec2 i = floor(p), h = hash2(i);
    if (h.x < 0.76) return vec2(0.0);
    vec2 f = fract(p) - 0.5 + (h.yx - 0.5) * 0.5;
    float a = h.y * 6.28 + time * (0.5 + h.y * 0.9) * (h.y > 0.5 ? 1.0 : -1.0);
    f = mat2(cos(a), -sin(a), sin(a), cos(a)) * f;
    f.y /= 0.30 + 0.70 * abs(sin(time * (0.7 + h.x) + h.y * 9.0));     // seen edge-on now and then
    float r = 0.095 + 0.04 * h.y, u = clamp(f.x / r, -1.0, 1.0);
    // a rounded teardrop: narrow at the stem, wide and notched at the tip
    float d = length(vec2(f.x, f.y / (0.40 + 0.22 * u))) - r;
    float notch = length(f - vec2(r * 1.06, 0.0)) - r * 0.26;
    float body = smoothstep(0.012, -0.012, max(d, -notch));
    return vec2(body, 0.90 + 0.10 * u - 0.08 * h.x);
}
float flies(vec2 p, float cells, float k) {
    float v = 0.0;
    vec2 g = p * cells, i = floor(g);
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
        vec2 c = i + vec2(x, y), h = hash2(c + k);
        if (h.x < 0.62) continue;
        vec2 o = c + 0.5 + 0.42 * vec2(sin(time * (0.22 + h.y * 0.3) + h.x * 40.0), cos(time * (0.17 + h.x * 0.25) + h.y * 40.0));
        float pulse = 0.5 + 0.5 * sin(time * (0.7 + h.y) + h.x * 60.0);
        float d = length(g - o);
        v += (exp(-d * 8.0) * 0.8 + smoothstep(0.06, 0.01, d)) * pulse * pulse;
    }
    return v;
}
void main() {
    vec2 p = vec2(qt_TexCoord0.x * aspect, qt_TexCoord0.y);
    vec4 c = vec4(0.0);
    if (kind == 1) {
        float r = drops(p, 26.0, 1.05, 0.24) * 0.42 + drops(p + 3.1, 48.0, 1.5, 0.20) * 0.30 + drops(p + 7.7, 84.0, 1.9, 0.18) * 0.20;
        c = vec4(mix(vec3(0.86, 0.90, 0.97), tint.rgb, 0.25), 1.0) * r;
    } else if (kind == 2) {
        float s = flakes(p, 5.0, 0.055, 0.9) * 0.75 + flakes(p + 5.0, 9.0, 0.042, 0.6) * 0.6 + flakes(p + 9.0, 16.0, 0.03, 0.4) * 0.42;
        c = vec4(0.97, 0.97, 1.0, 1.0) * clamp(s, 0.0, 0.9);
    } else if (kind == 3) {
        vec2 a = petals(p, 5.0, 0.060), b = petals(p + 4.3, 8.0, 0.045), d = petals(p + 8.9, 13.0, 0.033);
        c = vec4(tint2.rgb * d.y, 1.0) * d.x * 0.45;
        c = mix(c, vec4(mix(tint.rgb, tint2.rgb, 0.4) * b.y, 1.0), b.x * 0.7);
        c = mix(c, vec4(tint.rgb * a.y, 1.0), a.x * 0.88);
    } else if (kind == 4) {
        float f = flies(p, 5.0, 0.0) + flies(p + 2.0, 8.5, 9.0) * 0.55;
        c = vec4(mix(tint2.rgb, vec3(1.0, 0.95, 0.78), 0.55), 1.0) * clamp(f, 0.0, 1.0) * 0.95;
    }
    fragColor = c * qt_Opacity;
}
