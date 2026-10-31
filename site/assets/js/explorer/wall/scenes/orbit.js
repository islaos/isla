// Orbit: a quiet orrery, tilted orbits around an offset sun with a few planets crawling along them, in the wallpaper's four colors; the shell's scenes/orbit.frag below its uniforms, run by wall/gl.js.
'use strict';

window.IslaWall.define(
  'orbit',
  `
const float R0 = 0.11;
const float RATIO = 1.55;
const float TILT = -0.3;
const float INCL = 0.36;

// From the orbital plane to the screen.
vec2 toScreen(vec2 o, vec2 c)
{
    o.y *= INCL;
    float cs = cos(TILT);
    float sn = sin(TILT);
    return c + vec2(cs * o.x - sn * o.y, sn * o.x + cs * o.y);
}

float disc(vec2 p, vec2 at, float r, float px)
{
    return 1.0 - smoothstep(r - px, r + px, length(p - at));
}

void main()
{
    vec2 p = vec2(qt_TexCoord0.x * aspect, 1.0 - qt_TexCoord0.y);
    vec2 c = vec2(aspect * 0.63, 0.47);
    float px = fwidth(p.y);
    // Into the orbital plane: untilt, then unsquash.
    vec2 d = p - c;
    float cs = cos(TILT);
    float sn = sin(TILT);
    vec2 q = vec2(cs * d.x + sn * d.y, -sn * d.x + cs * d.y);
    q.y /= INCL;
    float r = length(q);
    // Orbit index: the orbits sit on a geometric ladder of radii.
    float z = log(max(r, 1e-4) / R0) / log(RATIO);
    float zone = clamp(floor(z) + 1.0, 0.0, 7.0);
    vec3 col = mix(c1.rgb, c0.rgb, smoothstep(0.0, 1.0, zone / 6.0));
    // The orbits: hairlines, the near half a touch stronger.
    float ring = 1.0 - smoothstep(0.0, fwidth(z) * 1.2, 0.5 - abs(fract(z) - 0.5));
    ring *= step(-0.5, z) * step(z, 5.5);
    col = mix(col, c3.rgb, ring * mix(0.5, 0.75, step(q.y, 0.0)));
    // A dotted guide ring between the third and fourth orbits.
    float rg = R0 * pow(RATIO, 3.5);
    float stp = 6.2831853 / 120.0;
    float th = (floor(atan(q.y, q.x) / stp) + 0.5) * stp;
    col = mix(col, c3.rgb, 0.6 * disc(p, toScreen(rg * vec2(cos(th), sin(th)), c), px * 1.1, px));
    // The sun.
    col = mix(col, c2.rgb, disc(p, c, px * 7.0, px));
    // Planets on four of the orbits, slower further out.
    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        if (i == 1 || i == 4) continue;
        float ri = R0 * pow(RATIO, fi);
        float w = 0.025 * pow(RATIO, -1.5 * fi);
        float a = 6.2831 * fract(fi * 0.618 + 0.13) + time * w;
        vec2 at = toScreen(ri * vec2(cos(a), sin(a)), c);
        float size = px * (i == 3 ? 5.0 : 3.2);
        col = mix(col, c1.rgb, disc(p, at, size + px * 3.0, px));
        col = mix(col, c2.rgb, disc(p, at, size, px));
    }
    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
`,
);
