// A tiny static file server for the built Storybook (127.0.0.1, a free port), run as a child process.
import { spawn } from "node:child_process";
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { extname, join, normalize } from "node:path";
import { fileURLToPath } from "node:url";

const TYPES = {
  ".html": "text/html",
  ".js": "text/javascript",
  ".mjs": "text/javascript",
  ".css": "text/css",
  ".json": "application/json",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".woff2": "font/woff2",
  ".woff": "font/woff",
  ".ttf": "font/ttf",
  ".wasm": "application/wasm",
};

function handler(root) {
  return async (req, res) => {
    const path = decodeURIComponent(new URL(req.url, "http://x").pathname);
    const file = join(root, normalize(path === "/" ? "/index.html" : path));
    if (!file.startsWith(root)) return res.writeHead(403).end();
    try {
      const body = await readFile(file);
      res.writeHead(200, { "content-type": TYPES[extname(file)] || "application/octet-stream" }).end(body);
    } catch {
      res.writeHead(404).end("not found");
    }
  };
}

// Run as a child: `node server.mjs ROOT` prints its URL and serves until killed.
if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const server = createServer(handler(process.argv[2]));
  server.listen(0, "127.0.0.1", () => console.log(`http://127.0.0.1:${server.address().port}`));
}

/**
 * Serves `root` from a child process (the checks block their own event loop
 * on synchronous agent-browser calls, so the server cannot live in it).
 * Resolves { url, close() }.
 */
export function serve(root) {
  const child = spawn(process.execPath, [fileURLToPath(import.meta.url), root], {
    stdio: ["ignore", "pipe", "inherit"],
  });
  return new Promise((done, fail) => {
    child.on("error", fail);
    child.stdout.once("data", (d) => done({ url: d.toString().trim(), close: () => child.kill() }));
  });
}
