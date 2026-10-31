// The shaders' WebGL2 kit: the shared GLSL ES 3.00 header (Qt's uniform block as plain uniforms, the corner mask), program building per context, one frame's draw and the no-WebGL2 gradient.
(function () {
  'use strict';

  const Wall = window.IslaWall;

  // One triangle covering the canvas. qt_TexCoord0 runs as Qt's does,
  // y = 0 at the top, so every source reads exactly as in the shell.
  const VERTEX = `#version 300 es
out vec2 qt_TexCoord0;
void main() {
  vec2 v = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
  qt_TexCoord0 = vec2(v.x, 1.0 - v.y);
  gl_Position = vec4(v * 2.0 - 1.0, 0.0, 1.0);
}
`;

  // Every source's header, its uniform block flattened: `size` is the
  // item's size in CSS pixels as Qt's in logical ones, qt_Opacity is 1
  // (the desk fades the canvas itself).
  const HEADER = `#version 300 es
precision highp float;
in vec2 qt_TexCoord0;
out vec4 fragColor;
uniform float time;
uniform float aspect;
uniform vec4 c0;
uniform vec4 c1;
uniform vec4 c2;
uniform vec4 c3;
uniform vec2 size;
uniform float radius;
const float qt_Opacity = 1.0;

float cornerMask()
{
    if (radius <= 0.0)
        return 1.0;
    vec2 half_ = size * 0.5;
    vec2 q = abs(qt_TexCoord0 * size - half_) - (half_ - radius);
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    return clamp(0.5 - d, 0.0, 1.0);
}
`;

  const UNIFORMS = ['time', 'aspect', 'c0', 'c1', 'c2', 'c3', 'size', 'radius'];

  function compile(gl, type, text, name) {
    const s = gl.createShader(type);
    gl.shaderSource(s, text);
    gl.compileShader(s);
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS) && !gl.isContextLost()) {
      console.warn('isla: shader ' + name + ' did not compile: ' + gl.getShaderInfoLog(s));
    }
    return s;
  }

  // The program of `name` in `gl`, built once per context (null when the
  // source is missing or failed). Programs live on the context's cache.
  function program(gl, name) {
    const cache = gl.islaPrograms || (gl.islaPrograms = new Map());
    if (cache.has(name)) return cache.get(name);
    let built = null;
    if (Wall.sources[name]) {
      const p = gl.createProgram();
      const vs = compile(gl, gl.VERTEX_SHADER, VERTEX, name);
      const fs = compile(gl, gl.FRAGMENT_SHADER, HEADER + Wall.sources[name], name);
      gl.attachShader(p, vs);
      gl.attachShader(p, fs);
      gl.linkProgram(p);
      gl.deleteShader(vs);
      gl.deleteShader(fs);
      if (gl.getProgramParameter(p, gl.LINK_STATUS)) {
        const at = {};
        for (const u of UNIFORMS) at[u] = gl.getUniformLocation(p, u);
        built = { p, at };
      } else {
        gl.deleteProgram(p);
      }
    }
    cache.set(name, built);
    return built;
  }

  // '#rrggbb' as [r, g, b] in 0..1.
  function rgb(hex) {
    const n = parseInt(hex.slice(1), 16);
    return [((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255];
  }

  // A WebGL2 context for `canvas`, opaque and without the depth and
  // stencil buffers a flat pass never reads; null where WebGL2 is missing.
  function context(canvas, keep) {
    const gl = canvas.getContext('webgl2', {
      alpha: false,
      antialias: false,
      depth: false,
      stencil: false,
      powerPreference: 'low-power',
      preserveDrawingBuffer: !!keep,
    });
    if (gl) gl.bindVertexArray(gl.createVertexArray());
    return gl;
  }

  // One frame of `name` at `time` over the whole drawing buffer. `colors`
  // are four [r, g, b]; `css` the canvas' size in CSS pixels. `alpha`
  // below 1 blends it over what is there (a crossfade). False when the
  // program is missing.
  function draw(gl, name, time, colors, css, alpha) {
    const prog = program(gl, name);
    if (!prog) return false;
    gl.viewport(0, 0, gl.drawingBufferWidth, gl.drawingBufferHeight);
    gl.useProgram(prog.p);
    const at = prog.at;
    gl.uniform1f(at.time, time);
    gl.uniform1f(at.aspect, css[1] > 0 ? css[0] / css[1] : 1);
    for (let i = 0; i < 4; i++) gl.uniform4f(at['c' + i], colors[i][0], colors[i][1], colors[i][2], 1);
    gl.uniform2f(at.size, css[0], css[1]);
    gl.uniform1f(at.radius, 0);
    if (alpha < 1) {
      gl.enable(gl.BLEND);
      gl.blendColor(0, 0, 0, alpha);
      gl.blendFunc(gl.CONSTANT_ALPHA, gl.ONE_MINUS_CONSTANT_ALPHA);
    } else {
      gl.disable(gl.BLEND);
    }
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    return true;
  }

  // Without WebGL2: a still, flat gradient through the shader's colors,
  // so the desk shows the wallpaper's tones and never breaks.
  function gradient(canvas, name, dark) {
    const ctx = canvas.getContext('2d');
    if (!ctx) return;
    const c = Wall.colors(name, dark);
    const w = canvas.width;
    const h = canvas.height;
    const lin = ctx.createLinearGradient(0, 0, w, h);
    lin.addColorStop(0, c[0]);
    lin.addColorStop(0.55, c[1]);
    lin.addColorStop(1, c[2]);
    ctx.fillStyle = lin;
    ctx.fillRect(0, 0, w, h);
    const glow = ctx.createRadialGradient(w * 0.75, h * 0.3, 0, w * 0.75, h * 0.3, Math.max(w, h) * 0.6);
    glow.addColorStop(0, c[3] + '66');
    glow.addColorStop(1, c[3] + '00');
    ctx.fillStyle = glow;
    ctx.fillRect(0, 0, w, h);
  }

  Wall.kit = { context, program, draw, rgb, gradient };
})();
