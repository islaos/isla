// IslaWall.poster: a shader's still at time 0 (the shell's poster), drawn offscreen on one shared context and cached per name, mode and size as a data URL for the picker's tiles.
(function () {
  'use strict';

  const Wall = window.IslaWall;
  const kit = Wall.kit;

  // A tile never needs more: larger asks draw at this width and scale up.
  const MAX_SIDE = 2048;
  const cache = new Map();
  let shared = null;

  // The one offscreen canvas every poster draws on, WebGL2 when it can.
  function surface() {
    if (!shared) {
      const canvas = document.createElement('canvas');
      shared = { canvas, gl: kit.context(canvas, false) };
    }
    return shared;
  }

  function still(name, dark, width, height) {
    const s = surface();
    const k = Math.min(1, MAX_SIDE / Math.max(width, height));
    s.canvas.width = Math.max(1, Math.round(width * k));
    s.canvas.height = Math.max(1, Math.round(height * k));
    if (!s.gl) {
      kit.gradient(s.canvas, name, dark);
      return s.canvas.toDataURL('image/png');
    }
    if (s.gl.isContextLost()) throw new Error('isla: the poster context is lost');
    const colors = Wall.colors(name, dark).map(kit.rgb);
    // The source's own size, so its pixel-based widths read as on the tile.
    if (!kit.draw(s.gl, name, 0, colors, [width, height], 1)) throw new Error('isla: no shader ' + name);
    // Read in the same task as the draw: the buffer is still there.
    return s.canvas.toDataURL('image/png');
  }

  // A Promise of the PNG data URL of `name` in light or dark at
  // width x height pixels. A failed draw is not cached, so it can retry.
  Wall.poster = function (name, dark, width, height) {
    const w = Math.max(1, Math.round(width));
    const h = Math.max(1, Math.round(height));
    const key = [name, dark ? 'dark' : 'light', w + 'x' + h].join(':');
    if (!cache.has(key)) {
      const made = new Promise((resolve) => resolve(still(name, !!dark, w, h)));
      made.catch(() => cache.delete(key));
      cache.set(key, made);
    }
    return cache.get(key);
  };
})();
