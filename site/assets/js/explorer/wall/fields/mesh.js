// Mesh: four pools of color wandering slowly and blending into each other, the wallpaper's four colors; the shell's fields/mesh.frag below its uniforms, run by wall/gl.js.
'use strict';

window.IslaWall.define(
  'mesh',
  `
// A pool's weight at p: inverse distance, softened so no point is a pole.
float weight(vec2 p, vec2 at)
{
    vec2 d = p - at;
    return 1.0 / pow(dot(d, d) + 0.04, 1.6);
}

void main()
{
    vec2 p = vec2(qt_TexCoord0.x * aspect, qt_TexCoord0.y);
    float t = time * 0.05;
    // Lissajous paths, each its own speeds, inside the screen.
    vec2 a = vec2(aspect * (0.25 + 0.18 * sin(t * 0.9)), 0.30 + 0.20 * cos(t * 0.7));
    vec2 b = vec2(aspect * (0.75 + 0.17 * cos(t * 0.6 + 1.0)), 0.25 + 0.18 * sin(t * 1.1 + 2.0));
    vec2 c = vec2(aspect * (0.70 + 0.20 * sin(t * 0.8 + 4.0)), 0.75 + 0.17 * cos(t * 0.5 + 1.5));
    vec2 d = vec2(aspect * (0.28 + 0.16 * cos(t * 1.0 + 3.0)), 0.72 + 0.20 * sin(t * 0.6 + 0.5));
    float wa = weight(p, a);
    float wb = weight(p, b);
    float wc = weight(p, c);
    float wd = weight(p, d);
    vec3 col = (c0.rgb * wa + c1.rgb * wb + c2.rgb * wc + c3.rgb * wd) / (wa + wb + wc + wd);
    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (n - 0.5) / 255.0;
    fragColor = vec4(col, 1.0) * (cornerMask() * qt_Opacity);
}
`,
);
