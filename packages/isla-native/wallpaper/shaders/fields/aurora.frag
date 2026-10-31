// Aurora: three soft curtains of light swaying over a quiet sky, in the wallpaper's four colors.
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

float hash(float n)
{
    return fract(sin(n) * 43758.5453);
}

float noise(float x)
{
    float i = floor(x);
    float f = fract(x);
    return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

// One curtain: a wavy line across the sky, glowing far above and close
// below, its brightness rippling along it.
float curtain(vec2 p, float base, float speed, float seed, float t)
{
    float line = base + 0.07 * sin(p.x * 1.3 + t * speed + seed)
                      + 0.035 * sin(p.x * 3.1 - t * speed * 1.4 + seed * 2.0);
    float d = p.y - line;
    float glow = d > 0.0 ? exp(-d * d * 14.0) : exp(-d * d * 220.0);
    float ripple = 0.55 + 0.45 * noise(p.x * 5.0 + t * 0.6 + seed * 7.0);
    return glow * ripple;
}

void main()
{
    // y up from the bottom edge.
    vec2 p = vec2(qt_TexCoord0.x * aspect, 1.0 - qt_TexCoord0.y);
    float t = time * 0.12;
    vec3 col = mix(c0.rgb, mix(c0.rgb, c3.rgb, 0.35), smoothstep(0.0, 1.0, p.y));
    col = mix(col, c1.rgb, curtain(p, 0.42, 0.9, 0.0, t) * 0.7);
    col = mix(col, c2.rgb, curtain(p, 0.55, 0.7, 2.4, t) * 0.55);
    col = mix(col, c3.rgb, curtain(p, 0.33, 1.1, 4.7, t) * 0.45);
    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
