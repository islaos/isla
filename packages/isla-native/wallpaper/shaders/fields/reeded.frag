// Reeded: fluted glass in front of soft light, every rib bending the colour behind it, in the wallpaper's four colors.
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

// The light behind the glass: a warm rose light and a cooler violet one, drifting slowly.
vec2 lights(vec2 p, float t)
{
    vec2 a = vec2(aspect * (0.34 + 0.1 * sin(t * 0.7)), 0.42 + 0.12 * cos(t * 0.5));
    vec2 b = vec2(aspect * (0.72 + 0.08 * cos(t * 0.6 + 1.0)), 0.64 + 0.12 * sin(t * 0.45 + 2.0));
    vec2 c = vec2(aspect * (0.9 + 0.05 * sin(t * 0.4 + 4.0)), 0.14 + 0.08 * cos(t * 0.55));
    float rose = exp(-dot(p - a, p - a) / 0.2) + 0.45 * exp(-dot(p - c, p - c) / 0.07);
    float violet = exp(-dot(p - b, p - b) / 0.22);
    return vec2(rose, violet);
}

void main()
{
    vec2 p = vec2(qt_TexCoord0.x * aspect, 1.0 - qt_TexCoord0.y);
    float t = time * 0.07;
    // About 34 ribs across the screen width.
    float x = qt_TexCoord0.x * 34.0;
    float rib = aspect / 34.0;
    float u = fract(x) - 0.5;
    // Each rib shows a squeezed, mirrored slice of the scene behind it.
    vec2 q = vec2((floor(x) + 0.5 - u * 0.55) * rib, p.y);
    vec2 l = lights(q, t);
    vec3 col = c0.rgb;
    col = mix(col, c1.rgb, smoothstep(0.0, 1.0, l.y));
    col = mix(col, c2.rgb, smoothstep(0.0, 1.0, l.x));
    // The rib's roundness: brighter on the left shoulder, a soft shadow into the right.
    float lit = 1.0 - smoothstep(-0.5, 0.05, u);
    float dark = smoothstep(0.0, 0.5, u);
    col = mix(col, c3.rgb, 0.07 * lit);
    col = mix(col, c0.rgb * 0.82, 0.38 * dark * dark);
    // A crisp highlight hairline on each shoulder and a fine seam between ribs.
    float w = fwidth(x);
    float glow = l.x + l.y;
    float hi = 1.0 - smoothstep(0.0, w * 1.2, abs(fract(x) - 0.15));
    float seam = 1.0 - smoothstep(0.0, w * 1.2, 0.5 - abs(u));
    col = mix(col, c3.rgb, hi * (0.16 + 0.22 * clamp(glow, 0.0, 1.0)));
    col = mix(col, c0.rgb * 0.75, seam * 0.45);
    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
