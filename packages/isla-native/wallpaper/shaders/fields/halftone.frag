// Halftone: two inks of a print screen on quiet paper, their dots slowly swelling and fading as the tone drifts, in the wallpaper's four colors.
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

// Ink coverage 0..1 for one screen: a soft pool around a drifting anchor, its rim broken up by noise.
float field(vec2 p, vec2 anchor, float reach, vec2 o)
{
    float g = 1.0 - length((p - anchor) * vec2(0.8, 1.0)) / reach;
    float nz = noise(p * 1.4 + o) - 0.5;
    return 0.62 * smoothstep(0.0, 1.0, g + nz * 0.5);
}

// One rotated dot screen; the radius is sampled at the cell centre so every dot stays round.
float screen(vec2 p, float ang, float cell, vec2 anchor, float reach, vec2 o, float px)
{
    float c = cos(ang);
    float s = sin(ang);
    mat2 R = mat2(c, -s, s, c);
    vec2 r = R * p / cell;
    vec2 ctr = (floor(r) + 0.5) * cell;
    vec2 cp = transpose(R) * ctr;
    float cover = field(cp, anchor, reach, o);
    float rad = sqrt(cover) * cell * 0.56;
    float d = length(fract(r) - 0.5) * cell;
    // Dots smaller than about a pixel are dropped (faded out) so the quiet paper stays clean.
    float keep = smoothstep(0.6 * px, 1.4 * px, rad);
    float dotInk = (1.0 - smoothstep(rad - 0.6 * px, rad + 0.6 * px, d)) * keep;
    // A screen too fine to resolve (cells under ~5 px) settles into its flat tone, never moire.
    float flatInk = 3.14159265 * rad * rad / (cell * cell);
    return mix(flatInk, dotInk, smoothstep(4.5, 6.5, cell / px));
}

void main()
{
    vec2 p = vec2(qt_TexCoord0.x * aspect, 1.0 - qt_TexCoord0.y);
    float t = time * 0.15;
    float px = fwidth(p.y);
    vec2 oA = vec2(sin(t * 0.43), cos(t * 0.31)) * 1.2;
    vec2 oB = vec2(cos(t * 0.37 + 2.0), sin(t * 0.29 + 1.0)) * 1.2 + 9.0;
    // About nine pixels per cell at any size, capped so large screens keep a fine screen.
    float cell = 1.0 / clamp(size.y / 9.0, 20.0, 90.0);
    // Ink A pools low and left, ink B high and right; they overlap through the middle and wander.
    vec2 anA = vec2(aspect * 0.34 + 0.20 * sin(t * 0.21), 0.30 + 0.10 * cos(t * 0.17));
    vec2 anB = vec2(aspect * 0.66 + 0.18 * cos(t * 0.19 + 1.0), 0.72 + 0.10 * sin(t * 0.23 + 2.0));
    float a = screen(p, 0.2618, cell, anA, 0.60, oA, px);
    float b = screen(p, 1.3090, cell, anB, 0.56, oB, px);
    vec3 col = c0.rgb;
    col = mix(col, c1.rgb, a);
    col = mix(col, c2.rgb, b);
    col = mix(col, c3.rgb, a * b * 0.5);

    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
