#version 440
// A small living sky: gradient, stars, sun or moon, two layers of drifting
// cloud, and whatever is falling. Everything falls along the shell's lean.
// Build: /usr/lib/qt6/bin/qsb --qt6 -o sky.frag.qsb sky.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float aspect;
    float night;     // 0 day .. 1 night
    float cloud;     // 0 .. 1
    float rain;
    float snow;
    float fog;
    float flash;
    float zoom;     // size of the details, 1 = a 240 px tall pane
    vec2 orb;        // where the sun or moon is, 0..1
    vec4 skyTop;
    vec4 skyBottom;
    vec4 puff;       // cloud colour
    vec4 orbCol;
};

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + vec2(17.1, 9.2); a *= 0.5; }
    return v;
}
float drops(vec2 p, float cols, float speed, float len) {
    p.x += p.y * 0.32;
    vec2 g = vec2(p.x * cols, p.y * cols * 0.16 - time * speed);
    float c = floor(g.x), h = hash(vec2(c, 3.7));
    g.y -= h * 9.0;
    float cell = floor(g.y), n = hash(vec2(c, cell));
    float y = fract(g.y), x = abs(fract(g.x) - 0.5);
    return step(0.45, n) * smoothstep(0.10, 0.0, x) * smoothstep(1.0 - len, 1.0, y) * smoothstep(1.0, 0.985, y);
}
float flakes(vec2 p, float cells, float speed) {
    p = vec2(p.x + p.y * 0.18 + sin(time * 0.5 + p.y * 3.0) * 0.03, p.y - time * speed) * cells;
    vec2 i = floor(p), f = fract(p) - 0.5;
    float h = hash(i);
    f += (vec2(h, hash(i + 7.0)) - 0.5) * 0.6;
    return step(0.55, h) * smoothstep(0.10 + 0.06 * h, 0.02, length(f));
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 p = vec2(uv.x * aspect, uv.y) * zoom;
    vec3 col = mix(skyTop.rgb, skyBottom.rgb, smoothstep(0.0, 1.0, uv.y));

    // stars
    vec2 sg = p * 26.0;
    vec2 si = floor(sg);
    float s = hash(si);
    float twinkle = 0.55 + 0.45 * sin(time * (0.6 + s) + s * 40.0);
    float star = step(0.93, s) * smoothstep(0.16, 0.0, length(fract(sg) - 0.5)) * twinkle;
    col += star * night * (1.0 - smoothstep(0.1, 0.8, cloud)) * (1.0 - uv.y) * 0.9;

    // sun / moon
    vec2 o = vec2(orb.x * aspect, orb.y) * zoom;
    float d = length(p - o);
    float clear = 1.0 - cloud * 0.72;
    col += orbCol.rgb * exp(-d * mix(3.2, 5.5, night)) * mix(0.42, 0.24, night) * clear;
    float disc = smoothstep(0.105, 0.099, d);
    float bite = night * smoothstep(0.098, 0.104, length(p - o - vec2(0.045, -0.03)));
    col = mix(col, orbCol.rgb, disc * mix(1.0, bite, night) * mix(1.0, 0.25, smoothstep(0.75, 1.0, cloud)));

    // clouds: far and near
    float t = time * 0.012;
    float far = fbm(vec2(p.x * 1.5 + t, p.y * 2.9 + 3.0));
    float near = fbm(vec2(p.x * 1.05 + t * 1.9 + 20.0, p.y * 2.3 + t * 0.4));
    float need = mix(0.78, 0.30, cloud);
    float cf = smoothstep(need, need + 0.26, far) * (1.0 - uv.y * 0.55);
    float cn = smoothstep(need + 0.03, need + 0.30, near) * (1.0 - uv.y * 0.35);
    float shade = fbm(vec2(p.x * 2.1 + t * 1.9 + 21.0, p.y * 4.4));
    col = mix(col, mix(puff.rgb, skyBottom.rgb, 0.35), cf * 0.55 * smoothstep(0.0, 0.12, cloud));
    col = mix(col, puff.rgb * (0.52 + 0.78 * shade), cn * 0.86 * smoothstep(0.0, 0.12, cloud));

    // fog rolls low
    float fg = fbm(vec2(p.x * 0.9 - time * 0.03, p.y * 3.2)) * smoothstep(0.1, 0.9, uv.y);
    col = mix(col, puff.rgb, clamp(fg * 1.4, 0.0, 0.85) * fog);

    if (rain > 0.0) {
        float r = drops(p, 34.0, 1.9, 0.34) * 0.55 + drops(p + 3.1, 58.0, 2.5, 0.28) * 0.34 + drops(p + 7.7, 92.0, 3.0, 0.22) * 0.2;
        col += vec3(0.80, 0.86, 0.95) * r * rain * 0.75;
    }
    if (snow > 0.0)
        col = mix(col, vec3(0.96, 0.96, 1.0), clamp(flakes(p, 7.0, 0.10) + flakes(p + 5.0, 12.0, 0.07) * 0.7 + flakes(p + 9.0, 19.0, 0.05) * 0.45, 0.0, 1.0) * snow);
    col += flash * vec3(0.75, 0.78, 0.95) * (0.35 + 0.65 * near);
    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0) * qt_Opacity;
}
