// Agate: a polished agate slice, warped concentric bands in flat stone tones with a few thin bright veins, in the wallpaper's four colors.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf
{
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

float hash(vec2 p)
{
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void main()
{
    vec2 p = vec2(qt_TexCoord0.x * aspect, 1.0 - qt_TexCoord0.y);
    float t = time * 0.007;
    vec2 o1 = vec2(sin(t * 0.71), cos(t * 0.53)) * 0.9;
    vec2 o2 = vec2(cos(t * 0.47 + 1.0), sin(t * 0.61 + 2.0)) * 0.7;
    // Two-level domain warp of an off-centre, slightly flattened distance field.
    vec2 w = vec2(noise(p * 1.2 + o1), noise(p * 1.2 + vec2(5.2, 1.3) - o1)) - 0.5;
    vec2 w2 = vec2(noise(p * 2.9 + w * 1.6 + o2 + 3.0), noise(p * 2.9 + w * 1.6 - o2 + 7.0)) - 0.5;
    vec2 q = p - vec2(aspect * 0.64, 0.40);
    q = mat2(0.94, -0.34, 0.34, 0.94) * q * vec2(0.82, 1.0);
    float d = length(q + w * 0.42 + w2 * 0.10);
    // Uneven band spacing: a slow swell in the frequency plus the fine warp, so bands bunch and open.
    float k = d * 15.0 + 1.1 * sin(d * 6.0 - t * 0.6) + 0.6 * w2.x;

    float i = floor(k);
    float hb = hash(vec2(i, 3.1));
    // Stone tone steps from a pale quartz core out to the dark rind, with per-band variation.
    float tone = clamp(1.0 - i / 15.0 + (hb - 0.5) * 0.45, 0.0, 1.0);
    vec3 col = mix(c0.rgb, c1.rgb, smoothstep(0.05, 0.55, tone));
    col = mix(col, c2.rgb, smoothstep(0.55, 1.0, tone) * 0.85);

    float fk = max(fwidth(k), 1e-4);
    float f = fract(k);
    float edge = 1.0 - smoothstep(0.0, fk * 1.2, 0.5 - abs(f - 0.5));
    col = mix(col, c3.rgb, edge * 0.20);
    // About one band in five carries a bright vein down its middle, one to two pixels wide.
    float vw = fk * (0.3 + 0.7 * hash(vec2(i, 8.7)));
    float vein = 1.0 - smoothstep(vw, vw + fk, abs(f - 0.5));
    col = mix(col, c3.rgb, vein * step(0.80, hb) * 0.62);

    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
