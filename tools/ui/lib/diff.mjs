// Perceptual-ish image diff: a pixel differs when any channel moves more than the tolerance; the report is the share of differing pixels.

/**
 * Compares two RGBA images. `tolerance` is the largest per-channel
 * delta (0-255) that still counts as equal, so antialiasing and gradient
 * dithering pass. Different sizes are a full mismatch.
 * Returns { percent, differing, total, image } (image: red marks on a dimmed copy of `a`).
 */
export function compare(a, b, tolerance = 12) {
  const total = a.width * a.height;
  if (a.width !== b.width || a.height !== b.height) {
    return { percent: 100, differing: total, total, sized: false, image: null };
  }
  const data = Buffer.alloc(a.data.length);
  let differing = 0;
  for (let i = 0; i < a.data.length; i += 4) {
    const d = Math.max(
      Math.abs(a.data[i] - b.data[i]),
      Math.abs(a.data[i + 1] - b.data[i + 1]),
      Math.abs(a.data[i + 2] - b.data[i + 2]),
      Math.abs(a.data[i + 3] - b.data[i + 3]),
    );
    if (d > tolerance) {
      differing++;
      data.set([255, 0, 64, 255], i);
    } else {
      data.set([a.data[i] >> 1, a.data[i + 1] >> 1, a.data[i + 2] >> 1, 255], i);
    }
  }
  const image = { width: a.width, height: a.height, data };
  return { percent: (100 * differing) / total, differing, total, sized: true, image };
}

/** Crops an RGBA image to { x, y, width, height } (clamped to its bounds). */
export function crop(img, x, y, width, height) {
  const w = Math.min(width, img.width - x),
    h = Math.min(height, img.height - y);
  const data = Buffer.alloc(w * h * 4);
  for (let row = 0; row < h; row++) {
    img.data.copy(data, row * w * 4, ((y + row) * img.width + x) * 4, ((y + row) * img.width + x + w) * 4);
  }
  return { width: w, height: h, data };
}
