// Isobar: a quiet weather chart, pressure lines curling around slow highs and lows with every fifth one a touch heavier, in the wallpaper's four colors.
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

float gauss(vec2 p, vec2 c, float s)
{
    vec2 d = p - c;
    return exp(-dot(d, d) / (s * s));
}

void main()
{
    vec2 p = vec2(qt_TexCoord0.x * aspect, 1.0 - qt_TexCoord0.y);
    float t = time * 0.01;
    float a = aspect;
    // Two highs and two lows wander on slow, never-repeating paths.
    vec2 h1 = vec2(a * 0.30 + 0.12 * sin(t * 0.90), 0.62 + 0.08 * cos(t * 0.70));
    vec2 h2 = vec2(a * 0.82 + 0.14 * sin(t * 0.61 + 2.0), 0.28 + 0.10 * sin(t * 0.83 + 1.0));
    vec2 l1 = vec2(a * 0.60 + 0.16 * cos(t * 0.53 + 0.5), 0.80 + 0.09 * sin(t * 0.97 + 2.5));
    vec2 l2 = vec2(a * 0.10 + 0.09 * sin(t * 0.71 + 4.0), 0.14 + 0.07 * cos(t * 0.59 + 3.0));
    float P = 1.00 * gauss(p, h1, 0.40)
            + 0.80 * gauss(p, h2, 0.34)
            - 0.95 * gauss(p, l1, 0.30)
            - 0.65 * gauss(p, l2, 0.36);
    vec2 o = vec2(sin(t * 0.37), cos(t * 0.29)) * 3.0;
    P += 0.12 * (noise(p * 1.5 + o) - 0.5) + 0.05 * (noise(p * 3.6 - o.yx) - 0.5);
    P += 0.10 * (p.y - 0.5);

    const float levels = 11.0;
    float k = P * levels;
    float band = clamp(floor(k) / levels * 0.5 + 0.5, 0.0, 1.0);
    // Lows sink to the base, highs lift through c1 into a faint c2 core.
    vec3 col = mix(c0.rgb, c1.rgb, smoothstep(0.30, 0.80, band));
    col = mix(col, c2.rgb, 0.55 * smoothstep(0.62, 0.95, band));

    float fk = max(fwidth(k), 1e-4);
    float e = 0.5 - abs(fract(k) - 0.5);
    float idx = floor(k + 0.5);
    float major = 1.0 - step(0.5, mod(idx, 5.0));
    float minorLine = 1.0 - smoothstep(0.0, fk * 1.2, e);
    float majorLine = 1.0 - smoothstep(fk * 0.4, fk * 1.7, e);
    col = mix(col, c3.rgb, mix(minorLine * 0.22, majorLine * 0.50, major));

    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
