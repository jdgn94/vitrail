// Vitrail's wallpaper change: two pictures, one short animation.
//
// Baked for the QML scene graph with:
//   /usr/lib/qt6/bin/qsb --qt6 -o wallpaper-transition.frag.qsb wallpaper-transition.frag
// (or `scripts/build-shaders.sh`). Edit the .frag, never the .qsb.
//
// mode 0:  ink      organic blobs of the incoming picture grow from `origin`
// mode 1:  outline  the incoming contours are traced over the old picture, then
//                   the picture fills in
// mode 2:  fade     a plain crossfade
// mode 3:  stained  Voronoi stained-glass panes flip in a radial wave
// mode 4:  ripple   expanding damped water rings with refractive displacement
// mode 5:  swirl    fluid vortex twist around `origin`
// mode 6:  wave     sinusoidal diagonal wipe with glowing crest
// mode 7:  prism    prismatic cross-zoom with radial blur and RGB separation
// mode 8:  glitch   stepped digital glitch blocks and scanline jitter
// mode 9:  burn     organic ember burn with charred rim
// mode 10: blinds   angled geometric vanes opening in sequence
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float mode;
    vec2 origin;
    float seed;
    vec2 texel;
} ubuf;

layout(binding = 1) uniform sampler2D previous;
layout(binding = 2) uniform sampler2D incoming;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

vec2 hash2(vec2 p) {
    return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 5; i++) {
        v += a * noise(p);
        p *= 2.03;
        a *= 0.5;
    }
    return v;
}

float luma(vec3 c) {
    return dot(c, vec3(0.299, 0.587, 0.114));
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec3 before = texture(previous, uv).rgb;
    vec3 after = texture(incoming, uv).rgb;

    if (ubuf.mode < 0.5) {
        // The field leans towards the origin, so the blobs grow from it; the
        // noise breaks the front into separate drops.
        float field = fbm(uv * 4.0 + vec2(ubuf.seed * 37.0, ubuf.seed * 19.0)) * 1.25
                      - length((uv - ubuf.origin) * vec2(1.0, 1.15)) * 0.55;
        // The threshold falls: at progress 0 no field is high enough, at 1
        // every field passes. The band above it is the bright rim.
        float threshold = mix(1.30, -0.75, ubuf.progress);
        float inside = smoothstep(threshold, threshold + 0.06, field);
        float rim = smoothstep(threshold, threshold + 0.04, field)
                    * (1.0 - smoothstep(threshold + 0.04, threshold + 0.12, field));
        vec3 glow = clamp(after * 1.55 + 0.12, 0.0, 1.0);
        vec3 color = mix(before, after, inside);
        color += glow * rim * 0.75 * (1.0 - smoothstep(0.85, 1.0, ubuf.progress));
        fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
        return;
    }

    if (ubuf.mode < 1.5) {
        // Sobel over the incoming picture: its own colours become the ink.
        vec2 px = ubuf.texel;
        float tl = luma(texture(incoming, uv + px * vec2(-1.0, -1.0)).rgb);
        float tc = luma(texture(incoming, uv + px * vec2(0.0, -1.0)).rgb);
        float tr = luma(texture(incoming, uv + px * vec2(1.0, -1.0)).rgb);
        float ml = luma(texture(incoming, uv + px * vec2(-1.0, 0.0)).rgb);
        float mr = luma(texture(incoming, uv + px * vec2(1.0, 0.0)).rgb);
        float bl = luma(texture(incoming, uv + px * vec2(-1.0, 1.0)).rgb);
        float bc = luma(texture(incoming, uv + px * vec2(0.0, 1.0)).rgb);
        float br = luma(texture(incoming, uv + px * vec2(1.0, 1.0)).rgb);

        float gx = -tl - 2.0 * ml - bl + tr + 2.0 * mr + br;
        float gy = -tl - 2.0 * tc - tr + bl + 2.0 * bc + br;
        float edge = smoothstep(0.045, 0.22, length(vec2(gx, gy)));

        // The line travels across the picture before the fill arrives.
        float draw = smoothstep(0.0, 0.42, ubuf.progress);
        float sweep = smoothstep(uv.x - 0.28, uv.x + 0.08, draw * 1.30);
        float line = edge * sweep * (1.0 - smoothstep(0.82, 0.98, ubuf.progress));

        float fill = smoothstep(0.38, 0.92, ubuf.progress);
        vec3 ink = clamp(after * 1.45 + 0.16, 0.0, 1.0);
        vec3 color = mix(before, after, fill);
        color = mix(color, ink, line);
        color += ink * line * 0.35;
        fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
        return;
    }

    if (ubuf.mode < 2.5) {
        float fade = smoothstep(0.0, 1.0, ubuf.progress);
        fragColor = vec4(mix(before, after, fade), 1.0) * ubuf.qt_Opacity;
        return;
    }

    float aspect = ubuf.texel.y / max(ubuf.texel.x, 1e-6);
    vec2 aspectVec = vec2(aspect, 1.0);

    if (ubuf.mode < 3.5) {
        // Mode 3: Voronoi stained glass panes flipping in a staggered radial wave.
        float scale = 5.0;
        vec2 g = uv * aspectVec * scale;
        vec2 ip = floor(g);
        vec2 fp = fract(g);

        vec2 mr = vec2(0.0);
        vec2 mb = vec2(0.0);
        vec2 bestCell = ip;
        vec2 bestCenter = g;
        float md = 8.0;

        for (int j = -1; j <= 1; j++) {
            for (int i = -1; i <= 1; i++) {
                vec2 b = vec2(float(i), float(j));
                vec2 cell = ip + b;
                vec2 rnd = hash2(cell + vec2(ubuf.seed * 19.0, ubuf.seed * 31.0));
                vec2 o = 0.15 + 0.70 * rnd;
                vec2 r = b + o - fp;
                float d = dot(r, r);
                if (d < md) {
                    md = d;
                    mr = r;
                    mb = b;
                    bestCell = cell;
                    bestCenter = cell + o;
                }
            }
        }

        float edgeDist = 8.0;
        for (int j = -1; j <= 1; j++) {
            for (int i = -1; i <= 1; i++) {
                vec2 b = mb + vec2(float(i), float(j));
                vec2 cell = ip + b;
                vec2 rnd = hash2(cell + vec2(ubuf.seed * 19.0, ubuf.seed * 31.0));
                vec2 o = 0.15 + 0.70 * rnd;
                vec2 r = b + o - fp;
                if (dot(mr - r, mr - r) > 1e-5) {
                    edgeDist = min(edgeDist, dot(0.5 * (mr + r), normalize(r - mr)));
                }
            }
        }

        float lead = 1.0 - smoothstep(0.025, 0.065, edgeDist);
        float activeEnv = smoothstep(0.0, 0.12, ubuf.progress) * (1.0 - smoothstep(0.86, 1.0, ubuf.progress));

        vec2 cellUv = bestCenter / (aspectVec * scale);
        float radial = length((cellUv - ubuf.origin) * aspectVec) / max(length(aspectVec), 1e-4);
        float cellRand = hash(bestCell + vec2(ubuf.seed * 17.0, 3.0));
        float cellT = clamp((ubuf.progress * 1.48 - radial * 0.32 - cellRand * 0.18) / 0.30, 0.0, 1.0);
        float flipCurve = sin(cellT * 3.14159265) * smoothstep(0.0, 0.03, cellT) * (1.0 - smoothstep(0.97, 1.0, cellT));

        vec2 localOffset = (uv - cellUv) * flipCurve * 0.18;
        vec3 cBefore = texture(previous, clamp(uv - localOffset, 0.0, 1.0)).rgb;
        vec3 cAfter = texture(incoming, clamp(uv + localOffset * 0.8, 0.0, 1.0)).rgb;

        vec3 color = mix(cBefore, cAfter, smoothstep(0.22, 0.78, cellT));
        vec3 leadColor = mix(vec3(0.08, 0.09, 0.12), clamp(cAfter * 1.35 + 0.15, 0.0, 1.0), 0.30 + 0.70 * flipCurve);
        color = mix(color, leadColor, lead * activeEnv * 0.88);
        color += clamp(cAfter * 1.4 + 0.1, 0.0, 1.0) * lead * flipCurve * activeEnv * 0.45;
        fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
        return;
    }

    if (ubuf.mode < 4.5) {
        // Mode 4: Liquid ripple expanding from origin with refractive displacement.
        vec2 delta = (uv - ubuf.origin) * aspectVec;
        float dist = length(delta);
        vec2 dir = dist > 1e-5 ? delta / dist : vec2(0.0);
        float maxR = length(aspectVec) + 0.25;
        float p = smoothstep(0.0, 1.0, ubuf.progress);
        float front = mix(-0.15, maxR, p);
        float d = dist - front;
        float env = smoothstep(0.0, 0.08, ubuf.progress) * (1.0 - smoothstep(0.86, 1.0, ubuf.progress));
        float band = exp(-d * d * 40.0) * env;
        float wave = sin(d * 34.0) * band;
        vec2 disp = (dir / aspectVec) * wave * 0.032;

        vec3 cBefore = texture(previous, clamp(uv + disp, 0.0, 1.0)).rgb;
        vec3 cAfter = texture(incoming, clamp(uv - disp * 0.85, 0.0, 1.0)).rgb;

        float reveal = 1.0 - smoothstep(front - 0.08, front + 0.05, dist);
        reveal = mix(reveal, 1.0, smoothstep(0.88, 1.0, ubuf.progress));
        reveal *= smoothstep(0.0, 0.04, ubuf.progress);

        float crest = max(wave, 0.0);
        vec3 color = mix(cBefore, cAfter, reveal) + vec3(0.85, 0.94, 1.0) * crest * 0.42;
        fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
        return;
    }

    if (ubuf.mode < 5.5) {
        // Mode 5: Fluid vortex swirl around origin.
        float p = smoothstep(0.0, 1.0, ubuf.progress);
        float twist = sin(p * 3.14159265) * smoothstep(0.0, 0.03, p) * (1.0 - smoothstep(0.97, 1.0, p));
        vec2 delta = (uv - ubuf.origin) * aspectVec;
        float dist = length(delta);
        float radius = 0.85 * length(aspectVec);
        float falloff = pow(clamp(1.0 - dist / max(radius, 1e-4), 0.0, 1.0), 1.6);
        float angle = twist * falloff * 5.2 * (ubuf.seed > 0.5 ? 1.0 : -1.0);
        float s = sin(angle);
        float c = cos(angle);
        vec2 swirledUv = clamp(vec2(delta.x * c - delta.y * s, delta.x * s + delta.y * c) / aspectVec + ubuf.origin, 0.0, 1.0);

        vec3 cBefore = texture(previous, swirledUv).rgb;
        vec3 cAfter = texture(incoming, swirledUv).rgb;
        vec3 color = mix(cBefore, cAfter, smoothstep(0.22, 0.78, p));
        fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
        return;
    }

    if (ubuf.mode < 6.5) {
        // Mode 6: Sinusoidal diagonal wipe with glowing crest.
        float ang = ubuf.seed * 6.2831853;
        vec2 dir = vec2(cos(ang), sin(ang));
        vec2 ortho = vec2(-dir.y, dir.x);
        float proj = dot(uv - 0.5, dir) + 0.5;
        float perp = dot(uv - 0.5, ortho);
        float waveOffset = sin(perp * 11.0 + ubuf.seed * 12.0) * 0.07
                         + sin(perp * 23.0 - ubuf.seed * 7.0) * 0.035;
        float val = proj + waveOffset;
        float thresh = mix(-0.38, 1.38, smoothstep(0.0, 1.0, ubuf.progress));
        float mask = 1.0 - smoothstep(thresh - 0.04, thresh + 0.04, val);
        float env = smoothstep(0.0, 0.10, ubuf.progress) * (1.0 - smoothstep(0.88, 1.0, ubuf.progress));
        float crest = exp(-pow((val - thresh) * 18.0, 2.0)) * env;
        vec3 glow = clamp(after * 1.45 + 0.15, 0.0, 1.0);
        vec3 color = mix(before, after, mask) + glow * crest * 0.55;
        fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
        return;
    }

    if (ubuf.mode < 7.5) {
        // Mode 7: Prismatic cross-zoom with 7-tap radial motion blur and RGB split.
        float p = smoothstep(0.0, 1.0, ubuf.progress);
        float peak = sin(p * 3.14159265) * smoothstep(0.0, 0.04, p) * (1.0 - smoothstep(0.96, 1.0, p));
        float strength = peak * 0.28;
        vec2 toOrigin = ubuf.origin - uv;
        vec2 chroma = toOrigin * peak * 0.018;
        float blend = smoothstep(0.25, 0.75, p);

        vec3 acc = vec3(0.0);
        for (int i = 0; i < 7; i++) {
            float t = float(i) / 6.0;
            vec2 sUv = uv + toOrigin * strength * t;
            vec2 uvR = clamp(sUv - chroma, 0.0, 1.0);
            vec2 uvG = clamp(sUv, 0.0, 1.0);
            vec2 uvB = clamp(sUv + chroma, 0.0, 1.0);
            vec3 bCol = vec3(texture(previous, uvR).r, texture(previous, uvG).g, texture(previous, uvB).b);
            vec3 aCol = vec3(texture(incoming, uvR).r, texture(incoming, uvG).g, texture(incoming, uvB).b);
            acc += mix(bCol, aCol, blend);
        }
        fragColor = vec4(acc / 7.0, 1.0) * ubuf.qt_Opacity;
        return;
    }

    if (ubuf.mode < 8.5) {
        // Mode 8: Digital glitch blocks, scanline jitter, and RGB separation.
        float p = ubuf.progress;
        float env = sin(p * 3.14159265) * smoothstep(0.0, 0.05, p) * (1.0 - smoothstep(0.95, 1.0, p));
        float tStep = floor(p * 18.0);
        float row = floor(uv.y * 22.0);
        float block = floor(uv.x * 10.0);
        float rowRand = hash(vec2(row, tStep + ubuf.seed * 13.0));
        float blockRand = hash(vec2(block + row * 7.0, tStep + ubuf.seed * 29.0));
        float jitter = (rowRand - 0.5) * 0.14 * env * step(0.55, rowRand);
        float scanJitter = (hash(vec2(floor(uv.y * 160.0), tStep)) - 0.5) * 0.025 * env;
        vec2 gUv = clamp(vec2(uv.x + jitter + scanJitter, uv.y), 0.0, 1.0);
        float chroma = 0.024 * env * (0.4 + 0.6 * blockRand);
        float reveal = smoothstep(0.0, 1.0, clamp((p - blockRand * 0.45) / 0.55, 0.0, 1.0));

        vec2 uvR = clamp(gUv - vec2(chroma, 0.0), 0.0, 1.0);
        vec2 uvB = clamp(gUv + vec2(chroma, 0.0), 0.0, 1.0);
        vec3 cBefore = vec3(texture(previous, uvR).r, texture(previous, gUv).g, texture(previous, uvB).b);
        vec3 cAfter = vec3(texture(incoming, uvR).r, texture(incoming, gUv).g, texture(incoming, uvB).b);
        fragColor = vec4(mix(cBefore, cAfter, reveal), 1.0) * ubuf.qt_Opacity;
        return;
    }

    if (ubuf.mode < 9.5) {
        // Mode 9: Organic ember burn with charred edge and glowing ember rim.
        float field = fbm(uv * 5.0 + vec2(ubuf.seed * 41.0, ubuf.seed * 23.0)) * 0.72
                    + (uv.x * 0.18 + uv.y * 0.10);
        float thresh = mix(-0.18, 1.18, ubuf.progress);
        float revealed = 1.0 - smoothstep(thresh - 0.04, thresh + 0.02, field);
        float ember = smoothstep(thresh - 0.05, thresh, field)
                    * (1.0 - smoothstep(thresh, thresh + 0.06, field));
        float charBand = smoothstep(thresh + 0.01, thresh + 0.07, field)
                       * (1.0 - smoothstep(thresh + 0.07, thresh + 0.14, field));
        float activeEnv = smoothstep(0.0, 0.06, ubuf.progress) * (1.0 - smoothstep(0.90, 1.0, ubuf.progress));

        vec3 emberColor = mix(vec3(1.0, 0.42, 0.06), vec3(1.0, 0.92, 0.55), ember);
        vec3 color = mix(before, after, revealed);
        color = mix(color, color * 0.18, charBand * activeEnv * 0.85);
        color += emberColor * ember * activeEnv * 1.35;
        fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
        return;
    }

    // Mode 10: Angled shutter / Venetian blinds opening in sequence.
    float ang = (ubuf.seed - 0.5) * 1.1;
    vec2 dir = vec2(cos(ang), sin(ang));
    float coord = dot(uv - 0.5, dir) + 0.5;
    float count = 10.0;
    float blade = floor(coord * count);
    float local = fract(coord * count);
    float waveDelay = clamp((blade + 2.0) / (count + 4.0), 0.0, 1.0);
    float bladeT = smoothstep(0.0, 1.0, clamp(ubuf.progress * 1.45 - waveDelay * 0.45, 0.0, 1.0));
    float open = 1.0 - smoothstep(bladeT - 0.03, bladeT + 0.03, local);
    open = mix(open, 1.0, step(0.999, bladeT));
    open *= step(0.001, bladeT);
    float edgeEnv = smoothstep(0.0, 0.03, bladeT) * (1.0 - smoothstep(0.97, 1.0, bladeT));
    float edge = exp(-pow((local - bladeT) * 28.0, 2.0)) * sin(bladeT * 3.14159265) * edgeEnv;
    vec3 color = mix(before, after, open) + clamp(after * 1.3 + 0.18, 0.0, 1.0) * edge * 0.45;
    fragColor = vec4(color, 1.0) * ubuf.qt_Opacity;
}
