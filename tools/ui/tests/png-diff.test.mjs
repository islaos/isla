// Unit tests for the PNG codec and the image diff (node --test tools/ui/tests).
import test from "node:test";
import assert from "node:assert/strict";
import { decode, encode } from "../lib/png.mjs";
import { compare, crop } from "../lib/diff.mjs";

function solid(width, height, rgba) {
  const data = Buffer.alloc(width * height * 4);
  for (let i = 0; i < data.length; i += 4) data.set(rgba, i);
  return { width, height, data };
}

test("encode then decode returns the same pixels", () => {
  const img = solid(7, 5, [10, 20, 30, 255]);
  img.data.set([200, 100, 50, 128], 12);
  const back = decode(encode(img));
  assert.equal(back.width, 7);
  assert.equal(back.height, 5);
  assert.deepEqual(back.data, img.data);
});

test("decode rejects what is not a PNG", () => {
  assert.throws(() => decode(Buffer.from("hello world, not an image")), /not a PNG/);
});

test("identical images differ by 0 percent", () => {
  const a = solid(10, 10, [1, 2, 3, 255]);
  assert.equal(compare(a, solid(10, 10, [1, 2, 3, 255])).percent, 0);
});

test("a delta inside the tolerance passes, outside it counts", () => {
  const a = solid(10, 10, [100, 100, 100, 255]);
  assert.equal(compare(a, solid(10, 10, [108, 100, 100, 255]), 12).percent, 0);
  assert.equal(compare(a, solid(10, 10, [140, 100, 100, 255]), 12).percent, 100);
});

test("the percentage is the share of changed pixels", () => {
  const a = solid(10, 10, [0, 0, 0, 255]);
  const b = solid(10, 10, [0, 0, 0, 255]);
  for (let i = 0; i < 10; i++) b.data.set([255, 255, 255, 255], i * 4);
  const r = compare(a, b);
  assert.equal(r.differing, 10);
  assert.equal(r.percent, 10);
});

test("different sizes are a full mismatch", () => {
  const r = compare(solid(4, 4, [0, 0, 0, 255]), solid(5, 4, [0, 0, 0, 255]));
  assert.equal(r.percent, 100);
  assert.equal(r.sized, false);
});

test("crop keeps the requested window", () => {
  const img = solid(6, 6, [0, 0, 0, 255]);
  img.data.set([9, 9, 9, 255], (2 * 6 + 3) * 4);
  const c = crop(img, 3, 2, 2, 2);
  assert.equal(c.width, 2);
  assert.deepEqual([...c.data.subarray(0, 4)], [9, 9, 9, 255]);
});
