// Gale: a wind chart at rest, long streamlines bending around slow eddies with a faint glint gliding along each, in the wallpaper's four colors.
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

void main()
{
    vec2 p = vec2(qt_TexCoord0.x * aspect, 1.0 - qt_TexCoord0.y);
    float t = time * 0.0025;
    // Stream function: a steady westerly plus slow plane waves. The flow is its curl,
    // so the streamlines are exactly its level sets and stay continuous for free.
    vec2 k1 = vec2(1.6, 1.1);
    vec2 k2 = vec2(-0.9, 2.3);
    vec2 k3 = vec2(2.7, -1.4);
    vec2 k4 = vec2(0.6, -3.4);
    float a1 = dot(k1, p) + t;
    float a2 = dot(k2, p) + 1.3 - 0.8 * t;
    float a3 = dot(k3, p) + 2.0 + 0.6 * t;
    float a4 = dot(k4, p) + 4.1 - 0.5 * t;
    // The westerly dominates so most lines run across the screen, with a few eddies closing off.
    const float U = 0.62;
    float psi = U * p.y + 0.20 * sin(a1) + 0.13 * sin(a2) + 0.07 * sin(a3) + 0.04 * sin(a4);
    vec2 g = vec2(0.0, U) + k1 * 0.20 * cos(a1) + k2 * 0.13 * cos(a2)
           + k3 * 0.07 * cos(a3) + k4 * 0.04 * cos(a4);
    float speed = length(g);

    // Flat wind-speed bands, calm water darkest, the jets lifting toward c2.
    float ks = speed * 3.0;
    float sb = floor(ks);
    vec3 col = mix(c0.rgb, c1.rgb, smoothstep(0.0, 2.0, sb));
    col = mix(col, c2.rgb, 0.6 * smoothstep(2.0, 4.0, sb));
    float fs = max(fwidth(ks), 1e-4);
    float iso = 1.0 - smoothstep(0.0, fs * 1.2, 0.5 - abs(fract(ks) - 0.5));
    col = mix(col, c2.rgb, iso * 0.35);

    // Streamlines: one-pixel hairlines on the level sets of psi.
    const float K = 30.0;
    float k = psi * K;
    float fk = max(fwidth(k), 1e-4);
    float line = 1.0 - smoothstep(0.0, fk * 1.2, 0.5 - abs(fract(k) - 0.5));
    // Where lines crowd closer than ~4 px they thin out, so the jets never turn to solid fill.
    line *= 1.0 - smoothstep(0.12, 0.30, fk);

    // A soft glint drifts along each line: phase runs with the mean wind, staggered per line.
    float id = floor(k + 0.5);
    float along = p.x * 1.6 + 0.25 * sin(p.y * 2.3 + 1.0) + 0.15 * sin(a2);
    float ph = fract(along - time * 0.007 + hash(vec2(id, 5.3)) * 3.0);
    float glint = pow(0.5 + 0.5 * cos(6.2831853 * ph), 6.0);
    col = mix(col, c3.rgb, line * (0.16 + 0.42 * glint));

    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
