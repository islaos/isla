// Range: mountain ridges fading into haze, layer behind layer, drifting past at their own pace, in the wallpaper's four colors.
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

float hash1(float n)
{
    n = fract(n * 0.1031);
    n *= n + 33.33;
    n *= n + n;
    return fract(n);
}

float vnoise(float x)
{
    float i = floor(x);
    float f = fract(x);
    float u = f * f * (3.0 - 2.0 * f);
    return mix(hash1(i), hash1(i + 1.0), u);
}

// A ridge profile: a broad swell, a ridged mid octave for peaks, a little grit.
float ridge(float x, float seed)
{
    float a = vnoise(x + seed * 17.0);
    float b = 1.0 - abs(2.0 * vnoise(x * 2.3 + seed * 31.0) - 1.0);
    float c = vnoise(x * 6.1 + seed * 7.0);
    return a * 0.58 + b * 0.32 + c * 0.10;
}

void main()
{
    vec2 p = vec2(qt_TexCoord0.x * aspect, 1.0 - qt_TexCoord0.y);
    float t = time * 0.1;

    // Sky: five flat steps from the haze at the horizon to the top colour.
    float s = clamp((p.y - 0.42) / 0.58, 0.0, 1.0);
    float sk = min(floor(pow(s, 0.8) * 5.0) / 4.0, 1.0);
    vec3 col = mix(c1.rgb, c0.rgb, sk);

    // A pale disc low in the sky, sitting behind the far ridges.
    vec2 mc = vec2(aspect * 0.71, 0.71);
    float md = length(p - mc) - 0.042;
    float moon = 1.0 - smoothstep(0.0, fwidth(md) * 1.2, md);
    col = mix(col, mix(c1.rgb, c0.rgb, 0.18), moon * 0.85);

    // Six ridges, back to front. The frontmost one covering a pixel wins.
    float layer = -1.0;
    float d = 0.0;
    for (int i = 0; i < 6; i++) {
        float fi = float(i) / 5.0;
        float freq = 2.4 - fi * 1.35;
        float speed = 0.012 + 0.07 * fi * fi;
        float base_ = 0.62 - fi * 0.40;
        float amp = 0.20 + fi * 0.26;
        float y = base_ + amp * (ridge((p.x + t * speed) * freq + 3.0, float(i) + 1.0) - 0.5);
        if (p.y < y) {
            layer = fi;
            d = y - p.y;
        }
    }

    // Atmospheric perspective: far layers sit in the haze, near ones go deep.
    float lf = 0.14 + 0.86 * max(layer, 0.0);
    vec3 tone = mix(mix(c1.rgb, c2.rgb, clamp(lf * 2.0, 0.0, 1.0)), c3.rgb,
                    clamp(lf * 2.0 - 1.0, 0.0, 1.0));
    // Mist pooling at the foot of each layer, a quiet supporting gradient.
    float mist = smoothstep(0.02, 0.22, d) * (0.22 - lf * 0.12);
    tone = mix(tone, c1.rgb, mist);
    // The ridge line, one pixel wide, lit like a rim.
    float line = 1.0 - smoothstep(0.0, max(fwidth(d), 1e-4) * 1.2, d);
    tone = mix(tone, c1.rgb, line * (0.35 + 0.3 * lf));
    col = mix(col, tone, step(0.0, layer));

    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
