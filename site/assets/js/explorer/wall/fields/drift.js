// Drift: slow domain-warped noise, ink spreading in water, in the wallpaper's four colors; the shell's fields/drift.frag below its uniforms, run by wall/gl.js.
'use strict';

window.IslaWall.define(
  'drift',
  `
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

// Four octaves, each turned so their grids never line up.
float fbm(vec2 p)
{
    const mat2 turn = mat2(1.6, 1.2, -1.2, 1.6);
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 4; i++) {
        v += a * noise(p);
        p = turn * p;
        a *= 0.5;
    }
    return v;
}

void main()
{
    vec2 p = vec2(qt_TexCoord0.x * aspect, qt_TexCoord0.y) * 1.6;
    float t = time * 0.025;
    vec2 q = vec2(fbm(p + vec2(0.0, t)), fbm(p + vec2(5.2, 1.3) - t));
    float f = fbm(p + 2.2 * q + vec2(t * 0.7, -t * 0.4));
    vec3 col = mix(c0.rgb, c1.rgb, smoothstep(0.25, 0.85, f));
    col = mix(col, c2.rgb, smoothstep(0.45, 0.95, q.x) * 0.65);
    col = mix(col, c3.rgb, smoothstep(0.55, 1.0, f * q.y * 1.8) * 0.55);
    // Interleaved gradient noise, half a step of 8 bits: no banding.
    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
`,
);
