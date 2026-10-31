// Relief: a hill country map, stepped elevation tints and contour lines under sunlight slowly circling the hills, in the wallpaper's four colors; the shell's maps/relief.frag below its uniforms, run by wall/gl.js.
'use strict';

window.IslaWall.define(
  'relief',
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
    // Quintic fade: smooth slopes, so the hillshade shows no grid.
    vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Three octaves of terrain, each drifting its own way so the hills reshape slowly.
float terrain(vec2 p, float t)
{
    float h = 0.55 * noise(p + vec2(t * 0.12, t * 0.05));
    p = mat2(1.6, 1.2, -1.2, 1.6) * p;
    h += 0.28 * noise(p + vec2(-t * 0.1, t * 0.16));
    p = mat2(1.6, 1.2, -1.2, 1.6) * p;
    h += 0.14 * noise(p + vec2(t * 0.2, -t * 0.08));
    return h;
}

void main()
{
    vec2 p = vec2(qt_TexCoord0.x * aspect, 1.0 - qt_TexCoord0.y) * 1.1 + vec2(3.7, 1.9);
    float t = time * 0.016;
    float h = terrain(p, t);
    // Hillshade from the slope, lit by a sun circling about every eighteen minutes.
    const float e = 0.01;
    float hx = terrain(p + vec2(e, 0.0), t) - h;
    float hy = terrain(p + vec2(0.0, e), t) - h;
    vec3 nrm = normalize(vec3(-hx / e, -hy / e, 0.9));
    float a = time * 0.006 + 2.4;
    vec3 sun = normalize(vec3(cos(a), sin(a), 1.1));
    // Flat ground reads as zero: only slopes facing toward or away from the sun change.
    float shade = dot(nrm, sun) - sun.z * nrm.z;
    // Elevation tints stepped like a map legend, light on the summits.
    const float steps = 16.0;
    float k = (h - 0.22) / 0.52 * steps;
    float band = clamp(floor(k) / (steps - 1.0), 0.0, 1.0);
    vec3 col = mix(c0.rgb, c1.rgb, band);
    col = mix(col, c2.rgb, 0.3 * exp(-pow((band - 0.3) * 3.2, 2.0)));
    col = mix(col, shade > 0.0 ? c1.rgb : c0.rgb, min(abs(shade) * 0.45, 0.14));
    // Contours on every step, every fourth one an index contour.
    float line = 1.0 - smoothstep(0.0, fwidth(k) * 1.2, 0.5 - abs(fract(k) - 0.5));
    float major = step(mod(floor(k + 0.5), 4.0), 0.5);
    col = mix(col, c3.rgb, line * mix(0.24, 0.5, major));
    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
`,
);
