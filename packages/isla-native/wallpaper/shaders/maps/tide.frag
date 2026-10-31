// Tide: layered swells like a contour map breathing, fine lines between the layers, in the wallpaper's four colors.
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
    // y up from the bottom edge.
    vec2 p = vec2(qt_TexCoord0.x * aspect, 1.0 - qt_TexCoord0.y);
    float t = time * 0.06;
    float h = p.y
            + 0.06 * sin(p.x * 2.1 + t)
            + 0.035 * sin(p.x * 4.7 - t * 1.3 + 1.7)
            + 0.14 * (noise(p * 1.4 + vec2(t * 0.35, -t * 0.2)) - 0.5);
    const float layers = 9.0;
    float k = h * layers;
    float band = floor(k) / layers;
    // Each layer a flat tone stepping from c0 at the bottom to c1 at the
    // top, with c2 rising through the middle.
    vec3 col = mix(c0.rgb, c1.rgb, smoothstep(0.0, 1.0, band));
    col = mix(col, c2.rgb, 0.5 * exp(-pow((band - 0.5) * 3.2, 2.0)));
    // The line on each layer's edge, one pixel wide whatever the scale.
    float edge = abs(fract(k) - 0.5);
    float line = 1.0 - smoothstep(0.0, fwidth(k) * 1.2, 0.5 - edge);
    col = mix(col, c3.rgb, line * 0.35);
    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
