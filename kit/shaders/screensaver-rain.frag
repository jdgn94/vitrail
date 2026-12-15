// Vitrail's rain-puddle screensaver shader: top-down capillary ripples over a snapshot.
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
    float intensity;
    vec2 resolution;
    vec4 tint;
} ubuf;

layout(binding = 1) uniform sampler2D source;

vec2 hash2(vec2 p) {
    return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float hash1(float n) {
    return fract(sin(n * 127.1 + 31.7) * 43758.5453123);
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 res = max(ubuf.resolution, vec2(1.0));
    float aspect = res.x / res.y;
    float spd = max(ubuf.speed, 0.05);
    float inten = clamp(ubuf.intensity, 0.0, 2.0);
    float t = ubuf.time * spd;

    vec2 grad = vec2(0.0);

    for (int i = 0; i < 10; i++) {
        float fi = float(i);
        float cycle = 2.6 + hash1(fi * 17.3) * 1.4;
        float phase = t / cycle + fi * 0.173 + hash1(fi * 7.1) * 0.31;
        float id = floor(phase);
        float age = fract(phase);

        vec2 center = 0.08 + 0.84 * hash2(vec2(fi + 1.0, id + 1.0));
        vec2 delta = (uv - center) * vec2(aspect, 1.0);
        float d = length(delta) + 1e-4;
        float r = age * 0.42;
        float diff = d - r;

        float env = exp(-pow(diff * 14.0, 2.0)) * (1.0 - age) * exp(-d * 2.2);
        // Normalized analytic derivative of sin(diff * 52.0) * env along radial dir.
        float dH = (cos(diff * 52.0) - (28.0 / 52.0) * (diff * 14.0) * sin(diff * 52.0)) * env;
        vec2 dir = delta / d;
        grad += dir * dH;
    }

    vec2 refractedUv = clamp(uv + grad * 0.035 * inten, vec2(0.001), vec2(0.999));
    vec3 puddle = texture(source, refractedUv).rgb;

    // Moody wet-puddle darkening and subtle depth vignette.
    vec2 centered = uv - 0.5;
    float vignette = 1.0 - dot(centered, centered) * 0.35;
    vec3 color = puddle * mix(0.62, 0.78, vignette);
    color = mix(color, color * ubuf.tint.rgb, 0.15);

    // Subtle specular glint along bright wave crests.
    vec3 normal = normalize(vec3(-grad.x * 1.8 * inten, -grad.y * 1.8 * inten, 1.0));
    vec3 lightDir = normalize(vec3(0.32, -0.45, 0.84));
    float spec = pow(max(dot(normal, lightDir), 0.0), 28.0);
    float baseSpec = pow(lightDir.z, 28.0);
    float crest = max(spec - baseSpec, 0.0) + smoothstep(0.18, 0.75, length(grad)) * 0.16;
    vec3 glintColor = mix(vec3(0.86, 0.93, 1.0), ubuf.tint.rgb, 0.45);
    color += glintColor * crest * 0.45 * inten;

    fragColor = vec4(clamp(color, 0.0, 1.0), 1.0) * ubuf.qt_Opacity;
}
