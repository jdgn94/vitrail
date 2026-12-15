// Vitrail's aurora borealis screensaver shader: layered fluid ribbons over starlight.
//
// Baked for the QML scene graph with `scripts/build-shaders.sh`.
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float speed;
    vec2 resolution;
    vec4 bgColor;
    vec4 colorA;
    vec4 colorB;
    vec4 colorC;
} ubuf;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
        u.y
    );
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    mat2 rot = mat2(0.80, -0.60, 0.60, 0.80);
    for (int i = 0; i < 4; i++) {
        v += a * noise(p);
        p = rot * p * 2.04 + vec2(1.7, 9.2);
        a *= 0.5;
    }
    return v;
}

float ribbon(vec2 p, float t, float offset, float freq) {
    float warp = fbm(vec2(p.x * freq + t * 0.14 + offset, p.y * 0.8 - t * 0.08));
    float wave = sin(p.x * (freq * 2.1) + warp * 4.2 + t * 0.35 + offset * 3.1) * 0.16
               + sin(p.x * (freq * 4.3) - t * 0.22 + offset) * 0.06;
    float dist = abs(p.y - (0.36 + offset * 0.12 + wave));
    float core = exp(-dist * 10.5);
    float rays = 0.55 + 0.45 * fbm(vec2(p.x * 16.0 + warp * 3.5 + t * 0.2, p.y * 1.4));
    float verticalFade = smoothstep(0.05, 0.35, p.y) * smoothstep(0.98, 0.28, p.y);
    return core * rays * verticalFade;
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 res = max(ubuf.resolution, vec2(1.0));
    float aspect = res.x / res.y;
    float t = ubuf.time * max(ubuf.speed, 0.05);

    // Deep night sky gradient anchored on bgColor.
    vec3 sky = ubuf.bgColor.rgb * mix(0.75, 1.15, 1.0 - uv.y * 0.7);

    // Subtle twinkling star specks in the upper sky.
    vec2 starGrid = vec2(uv.x * aspect, uv.y) * 95.0;
    vec2 cell = floor(starGrid);
    vec2 f = fract(starGrid) - 0.5;
    float starRnd = hash(cell);
    float starMask = step(0.988, starRnd);
    float starShape = smoothstep(0.28, 0.02, length(f));
    float twinkle = 0.55 + 0.45 * sin(t * (1.5 + starRnd * 3.0) + starRnd * 40.0);
    float stars = starMask * starShape * twinkle * smoothstep(0.95, 0.15, uv.y);

    // Domain-warped coordinates for three overlapping aurora curtains.
    vec2 p = vec2(uv.x * aspect * 0.75, 1.0 - uv.y);
    float r1 = ribbon(p, t, 0.0, 1.15);
    float r2 = ribbon(p, t * 1.12, 1.1, 1.45);
    float r3 = ribbon(p, t * 0.85, -0.7, 0.90);

    vec3 aurora = ubuf.colorA.rgb * r1 * 1.05
                + ubuf.colorB.rgb * r2 * 0.95
                + ubuf.colorC.rgb * r3 * 0.80;

    float auroraLum = clamp(r1 + r2 + r3, 0.0, 1.0);
    vec3 color = sky + vec3(0.88, 0.93, 1.0) * stars * (1.0 - auroraLum * 0.85) * 0.55;
    color += aurora * 0.85;

    fragColor = vec4(clamp(color, 0.0, 1.0), 1.0) * ubuf.qt_Opacity;
}
