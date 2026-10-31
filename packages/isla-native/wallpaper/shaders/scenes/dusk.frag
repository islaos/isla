// Dusk: a low sun over still water, the sky in printed steps, its reflection breaking into stripes, in the wallpaper's four colors.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float aspect;
    vec4 c0;
    vec4 c1;
    vec4 c2;
    vec4 c3;
    vec2 size;
    float radius;
};

// The picker's tiles round their corners here, in the same pass, so a
// moving tile needs no clipping layer (one frame per step); radius 0 (the
// wallpaper) is the whole rectangle.
float cornerMask()
{
    if (radius <= 0.0)
        return 1.0;
    vec2 half_ = size * 0.5;
    vec2 q = abs(qt_TexCoord0 * size - half_) - (half_ - radius);
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    return clamp(0.5 - d, 0.0, 1.0);
}

float hash1(float n)
{
    n = fract(n * 0.1031);
    n *= n + 33.33;
    n *= n + n;
    return fract(n);
}

void main()
{
    vec2 p = vec2(qt_TexCoord0.x * aspect, 1.0 - qt_TexCoord0.y);
    float t = time * 0.06;
    const float horizon = 0.38;
    const float R = 0.15;

    // The sun sinks and rises over about an hour, never fully setting.
    vec2 sun = vec2(aspect * 0.62, horizon + 0.035 + 0.06 * sin(time * 0.0017));

    // Sky: a posterized glow, stepped in flat bands around the sun.
    float v = clamp((p.y - horizon) / (1.0 - horizon), 0.0, 1.0);
    vec2 sq = (p - sun) * vec2(0.55, 1.0);
    float glow = exp(-length(sq) * 2.6);
    float lv = clamp((1.0 - v) * 0.62 + glow * 0.55 - 0.08, 0.0, 1.0);
    float k = lv * 7.0;
    float st = floor(k) / 6.0;
    vec3 sky = mix(c0.rgb, c1.rgb, smoothstep(0.0, 0.55, st));
    sky = mix(sky, c2.rgb, smoothstep(0.5, 1.15, st));
    float kl = 1.0 - smoothstep(0.0, max(fwidth(k), 1e-4) * 1.2, 0.5 - abs(fract(k) - 0.5));
    sky = mix(sky, c2.rgb, kl * 0.10);

    // Sun disc.
    float sd = length(p - sun) - R;
    float disc = 1.0 - smoothstep(-fwidth(sd), fwidth(sd), sd);
    sky = mix(sky, c3.rgb, disc);

    // Two long thin clouds sweeping slowly to and fro, flat and in front of
    // the sun; each sweep takes over an hour and never leaves the frame.
    float cs = 0.0;
    for (int i = 0; i < 2; i++) {
        float fi = float(i);
        float cy = horizon + 0.10 + fi * 0.085;
        float cx = aspect * (0.5 + 0.36 * sin(t * (0.020 + fi * 0.007) + 0.6 + fi * 2.4));
        float len = 0.55 - fi * 0.17;
        float ax = abs(p.x - cx) / len;
        float th = (0.012 - fi * 0.004) * sqrt(max(1.0 - ax * ax, 0.0));
        float cd = abs(p.y - cy) - th;
        float c = 1.0 - smoothstep(0.0, fwidth(cd) * 1.2, cd);
        cs = max(cs, c * step(ax, 0.995));
    }
    sky = mix(sky, mix(c1.rgb, c2.rgb, 0.45), cs);

    // Water: stepped tones darkening toward us.
    float dz = max(horizon - p.y, 0.0);
    float wv = clamp(dz / horizon, 0.0, 1.0);
    float wst = floor(pow(wv, 0.7) * 4.0) / 3.0;
    vec3 water = mix(mix(c1.rgb, c2.rgb, 0.35), c0.rgb, clamp(wst, 0.0, 1.0));

    // Reflection: rows compress toward the horizon, each a stripe of light
    // whose width and offset shimmer slowly, row by row.
    float r = 2.4 / (dz + 0.03);
    float row = floor(r);
    float h1 = hash1(row * 1.37 + 3.1);
    float h2 = hash1(row * 2.71 + 7.9);
    float shim = 0.8 + 0.2 * sin(time * 0.4 + row * 1.9);
    float spread = mix(0.6, 1.1, smoothstep(0.0, 0.3, dz));
    float wdt = R * spread * (0.25 + 0.75 * h1) * shim;
    float xo = R * 0.3 * (h2 - 0.5) + 0.02 * sin(time * 0.3 + row * 2.3);
    float ex = abs(p.x - sun.x - xo) - wdt;
    float rw = fwidth(r);
    float inRow = smoothstep(0.58 - rw, 0.58 + rw, fract(r)) * (1.0 - smoothstep(1.0 - rw, 1.0, fract(r)));
    float refl = (1.0 - smoothstep(-fwidth(ex), fwidth(ex), ex)) * inRow;
    refl *= 1.0 - smoothstep(0.6, 1.4, rw);
    // The column thins out as it comes toward us, fading in two gentle steps.
    refl *= 1.0 - 0.12 * step(0.17, dz) - 0.1 * step(0.27, dz);
    vec3 rc = mix(c3.rgb, c2.rgb, smoothstep(0.0, 0.35, dz) * 0.15);
    water = mix(water, rc, refl * 0.9);

    vec3 col = mix(water, sky, step(horizon, p.y));
    float hl = 1.0 - smoothstep(0.0, fwidth(p.y) * 1.2, abs(p.y - horizon));
    col = mix(col, c2.rgb, hl * 0.5);

    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
