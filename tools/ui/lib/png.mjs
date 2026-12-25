// Dependency-free PNG decoder and encoder (8-bit grey, RGB, RGBA, palette; non-interlaced) on node:zlib.
import { deflateSync, inflateSync, crc32 } from "node:zlib";

const SIGNATURE = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
const CHANNELS = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 };

function chunks(buf) {
  const out = [];
  for (let at = 8; at < buf.length;) {
    const size = buf.readUInt32BE(at);
    out.push([buf.toString("latin1", at + 4, at + 8), buf.subarray(at + 8, at + 8 + size)]);
    at += 12 + size;
  }
  return out;
}

function paeth(a, b, c) {
  const p = a + b - c;
  const pa = Math.abs(p - a),
    pb = Math.abs(p - b),
    pc = Math.abs(p - c);
  return pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
}

function unfilter(raw, width, height, bpp) {
  const stride = width * bpp;
  const out = Buffer.alloc(stride * height);
  for (let y = 0; y < height; y++) {
    const type = raw[y * (stride + 1)];
    const src = y * (stride + 1) + 1;
    for (let x = 0; x < stride; x++) {
      const a = x >= bpp ? out[y * stride + x - bpp] : 0;
      const b = y ? out[(y - 1) * stride + x] : 0;
      const c = x >= bpp && y ? out[(y - 1) * stride + x - bpp] : 0;
      const add = [0, a, b, (a + b) >> 1, paeth(a, b, c)][type];
      out[y * stride + x] = (raw[src + x] + add) & 255;
    }
  }
  return out;
}

function toRgba(pix, { width, height, colour, palette }) {
  const rgba = Buffer.alloc(width * height * 4, 255);
  const n = CHANNELS[colour];
  for (let i = 0; i < width * height; i++) {
    const p = pix.subarray(i * n, i * n + n);
    const o = i * 4;
    if (colour === 3) rgba.set(palette.subarray(p[0] * 3, p[0] * 3 + 3), o);
    else if (n < 3) rgba.set([p[0], p[0], p[0], n === 2 ? p[1] : 255], o);
    else rgba.set(p.subarray(0, n), o);
  }
  return rgba;
}

/** Decodes a PNG buffer to { width, height, data } (RGBA bytes). */
export function decode(buf) {
  if (!buf.subarray(0, 8).equals(SIGNATURE)) throw new Error("not a PNG");
  const list = chunks(buf);
  const head = list.find(([t]) => t === "IHDR")[1];
  const info = { width: head.readUInt32BE(0), height: head.readUInt32BE(4), colour: head[9] };
  if (head[8] !== 8 || head[12] !== 0) throw new Error("only 8-bit non-interlaced PNGs");
  info.palette = (list.find(([t]) => t === "PLTE") || [0, Buffer.alloc(0)])[1];
  const idat = Buffer.concat(list.filter(([t]) => t === "IDAT").map(([, d]) => d));
  const pix = unfilter(inflateSync(idat), info.width, info.height, CHANNELS[info.colour]);
  return { width: info.width, height: info.height, data: toRgba(pix, info) };
}

function chunk(type, data) {
  const body = Buffer.concat([Buffer.from(type, "latin1"), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(body));
  const size = Buffer.alloc(4);
  size.writeUInt32BE(data.length);
  return Buffer.concat([size, body, crc]);
}

/** Encodes { width, height, data } (RGBA bytes) to a PNG buffer. */
export function encode({ width, height, data }) {
  const head = Buffer.alloc(13);
  head.writeUInt32BE(width, 0);
  head.writeUInt32BE(height, 4);
  head.set([8, 6, 0, 0, 0], 8);
  const raw = Buffer.alloc((width * 4 + 1) * height);
  for (let y = 0; y < height; y++) data.copy(raw, y * (width * 4 + 1) + 1, y * width * 4, (y + 1) * width * 4);
  return Buffer.concat([
    SIGNATURE,
    chunk("IHDR", head),
    chunk("IDAT", deflateSync(raw)),
    chunk("IEND", Buffer.alloc(0)),
  ]);
}
