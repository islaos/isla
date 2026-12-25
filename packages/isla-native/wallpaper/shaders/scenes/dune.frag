// Dune: dune crests rolling to a low horizon, wind ripples combed into the sunlit slopes, in the wallpaper's four colors.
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
    float t = time * 0.2;
    const float horizon = 0.66;

    // Sky: four flat steps hugging the horizon, a wide quiet field above.
    float s = clamp((p.y - horizon) / (1.0 - horizon), 0.0, 1.0);
    float sst = min(floor(pow(s, 0.5) * 4.0) / 3.0, 1.0);
    vec3 sky = mix(mix(c1.rgb, c0.rgb, 0.45), c0.rgb, sst);

    // Ground plane in perspective: z is distance, x spreads with it.
    float dz = max(horizon - p.y, 1e-3);
    float z = 0.5 / (dz + 0.015);
    float xw = (p.x - aspect * 0.5) * z;

    // Crest phase: rows of dunes along z, swinging in long arcs across x.
    float a1 = xw * 0.45 + z * 0.21 + t * 0.03;
    vec2 nq = vec2(xw * 0.35 + t * 0.012, z * 0.18);
    float nz = noise(nq);
    float wob = 0.9 * sin(a1) + 0.8 * (nz - 0.5);
    float ph = z * 0.5 + wob;
    float sp = fract(ph);
    const float crest = 0.76;

    // Slope direction in the ground plane, to light each face by where it turns.
    float gx = 0.9 * 0.45 * cos(a1) + 0.8 * 0.35 * (noise(nq + vec2(0.05, 0.0)) - nz) / 0.05;
    vec2 g = normalize(vec2(gx, 0.5));
    vec2 sun = normalize(vec2(-1.0, -0.6));
    float aa = fwidth(ph) * 1.2;
    float slip = smoothstep(crest - aa, crest + aa, sp) * (1.0 - smoothstep(1.0 - aa, 1.0, sp));
    float lit = dot(-g, sun);

    // Flat tones: windward sand, its sunniest turns lighter; the slip face in
    // shade, a step lighter where it turns toward the sun.
    float la = fwidth(lit) * 1.2 + 1e-4;
    vec3 wind = mix(c2.rgb, mix(c2.rgb, c1.rgb, 0.4), smoothstep(0.72 - la, 0.72 + la, lit));
    vec3 lee = mix(c3.rgb, mix(c3.rgb, c2.rgb, 0.3), smoothstep(-0.62 - la, -0.62 + la, -lit));
    vec3 col = mix(wind, lee, slip);

    // Wind ripples: fine hairlines combed across the windward faces, creeping.
    float rk = ph * 14.0 + 0.5 * sin(xw * 3.1 + z * 0.9) - t * 0.35;
    float rw = fwidth(rk);
    float rip = 1.0 - smoothstep(0.0, rw * 1.2, 0.5 - abs(fract(rk) - 0.5));
    rip *= (1.0 - slip) * (1.0 - smoothstep(0.15, 0.4, rw)) * smoothstep(0.05, 0.25, sp);
    col = mix(col, c3.rgb, rip * 0.2);

    // Crest hairline, lit.
    float cl = 1.0 - smoothstep(0.0, aa, abs(sp - crest));
    col = mix(col, mix(c1.rgb, c2.rgb, 0.3), cl * 0.7 * (1.0 - smoothstep(0.25, 0.6, fwidth(ph))));

    // Haze toward the horizon, a quiet supporting gradient.
    float haze = smoothstep(3.0, 34.0, z);
    haze = max(haze, smoothstep(0.25, 0.7, fwidth(ph)));
    col = mix(col, mix(c1.rgb, c2.rgb, 0.4), haze * 0.75);

    // Horizon hairline, then the sky.
    float hl = 1.0 - smoothstep(0.0, fwidth(p.y) * 1.2, abs(p.y - horizon));
    col = mix(col, sky, step(horizon, p.y));
    col = mix(col, mix(c1.rgb, c3.rgb, 0.25), hl * 0.5);

    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
