// Swell: wave after wave cut in flat bands like a woodblock print, rolling in from the horizon, in the wallpaper's four colors.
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
    float t = time * 0.018;
    const float horizon = 0.64;

    // Sky: flat, with one quiet step of haze above the horizon.
    float hs = 1.0 - smoothstep(0.0, fwidth(p.y) * 1.2, p.y - horizon - 0.075);
    vec3 sky = mix(c0.rgb, mix(c0.rgb, c1.rgb, 0.55), hs);

    // Sea in perspective: u counts wave rows outward, rows drift toward us.
    float dz = max(horizon - p.y, 0.0);
    float zw = 4.2 / (dz + 0.05);
    float xw = (p.x - aspect * 0.5) / (dz + 0.05);
    float u = zw + t * 0.5;

    // Scalloped crests: pointed peaks lifting each row's top edge, each row
    // offset from the last, travelling sideways a little as they come in.
    float sc = 1.0 - abs(sin(xw * 2.3 + u * 2.1 + t * 0.3));
    float w = 0.42 * sc * sc
            + 0.16 * sin(xw * 0.7 - u * 0.9 + t * 0.2)
            + 0.22 * (noise(vec2(xw * 0.5, u * 0.35)) - 0.5);
    // Far rows flatten out: the sea calms into plain lines toward the horizon.
    w *= smoothstep(0.03, 0.2, dz);
    float k = u - w;
    float b = floor(k);
    float fk = fract(k);

    // Each row one flat tone: deep near us, hazy far away, a slight alternation.
    float rowDz = 4.2 / max(b - t * 0.5 + 0.5, 1e-3) - 0.05;
    float depth = clamp(1.0 - rowDz / horizon, 0.0, 1.0);
    vec3 col = mix(c2.rgb, c1.rgb, smoothstep(0.1, 0.95, depth));
    col = mix(col, c0.rgb, 0.10 * mod(b, 2.0));

    // A lighter lip under each crest, like the second block of a print.
    float fw = max(fwidth(k), 1e-4);
    float lip = smoothstep(0.80 - fw, 0.80 + fw, fk);
    float fade = 1.0 - smoothstep(0.12, 0.3, fw);
    col = mix(col, mix(col, c3.rgb, 0.22), lip * fade);

    // The crest line, one pixel wide.
    float crest = 1.0 - smoothstep(0.0, fw * 1.2, 0.5 - abs(fk - 0.5));
    col = mix(col, c3.rgb, crest * 0.8 * fade);

    // Where rows get finer than a few pixels, settle into haze.
    col = mix(col, c1.rgb, smoothstep(0.15, 0.5, fw));

    float hl = 1.0 - smoothstep(0.0, fwidth(p.y) * 1.2, abs(p.y - horizon));
    col = mix(col, sky, step(horizon, p.y));
    col = mix(col, c3.rgb, hl * 0.45);

    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
