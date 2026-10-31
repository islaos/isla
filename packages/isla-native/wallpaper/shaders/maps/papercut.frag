// Papercut: sheets of cut paper stacked deep around two openings, each sheet shading the one below, in the wallpaper's four colors.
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
    float t = time * 0.06;
    const float layers = 8.0;

    // Distance from two openings, merged softly so the cuts flow around both,
    // then warped so every edge is hand cut rather than compass drawn.
    vec2 q = p - vec2(aspect * 0.74, 0.34);
    q.y *= 1.18;
    vec2 q2 = p - vec2(aspect * 0.16, 0.86);
    float da = length(q);
    float db = length(q2) + 0.12;
    float m = clamp(0.5 + 0.5 * (db - da) / 0.2, 0.0, 1.0);
    float f = mix(db, da, m) - 0.2 * m * (1.0 - m)
            + 0.30 * (noise(p * 1.1 + vec2(t * 0.30, -t * 0.22)) - 0.5)
            + 0.07 * (noise(p * 3.1 - vec2(t * 0.18, t * 0.25)) - 0.5);
    float k = max(f * 8.5 - 0.3, 0.0);
    float band = clamp(floor(k), 0.0, layers);

    // Deep sheets toward the opening, the top sheet at the frame.
    float b = band / layers;
    vec3 col = mix(c1.rgb, c0.rgb, b);
    col = mix(col, c2.rgb, 0.3 * exp(-pow((b - 0.5) * 3.0, 2.0)));

    // Gradient of k in p units; dividing by dp keeps it right in GL and Vulkan alike.
    vec2 g = vec2(dFdx(k) / dFdx(p.x), dFdy(k) / dFdy(p.y));
    float glen = max(length(g), 1e-4);
    float dist = (floor(k) + 1.0 - k) / glen;
    vec2 nrm = -g / glen;
    float facing = 0.15 + 0.85 * clamp(dot(nrm, normalize(vec2(0.8, -1.0))) * 0.5 + 0.5, 0.0, 1.0);
    float reach = 0.022 * facing;
    float shade = (1.0 - smoothstep(0.0, reach, dist)) * step(k, layers);
    shade *= shade;
    col = mix(col, c3.rgb, shade * 0.32);

    // The cut edge of the upper sheet catches the light: a one-pixel hairline.
    vec3 lit = mix(c0.rgb, c1.rgb, step(dot(c0.rgb, vec3(0.3, 0.59, 0.11)), dot(c1.rgb, vec3(0.3, 0.59, 0.11))));
    float edge = 1.0 - smoothstep(0.0, max(fwidth(k), 1e-4) * 1.2, fract(k));
    edge *= step(1.0, k) * step(k, layers + 0.5);
    col = mix(col, lit, edge * 0.55);

    // Paper grain: short fibres, barely there.
    float grain = noise(gl_FragCoord.xy * vec2(0.22, 0.09)) - 0.5;
    col += grain * 0.008;

    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
