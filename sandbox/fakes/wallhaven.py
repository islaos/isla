#!/usr/bin/env python3
# A fake Wallhaven (API search, thumbnails, full images) on a Unix socket for isla-sandbox, with switchable download failures, plus `ctl` to switch them.
"""Fake Wallhaven, standard library only.

serve SOCKET          HTTP/1.1 on a Unix socket, reached by isla-system's curl
                      through --unix-socket (Host wallhaven.cc, th.wallhaven.cc,
                      w.wallhaven.cc). GET /api/v1/search answers like
                      wallhaven.cc's API from a made up catalogue of 60
                      wallpapers (wallhaven_art.py); NSFW entries only with
                      `X-API-Key: fakekey12345678`, any other key is HTTP 401.
                      Thumbs (/lg/xx/ID.jpg) and full images
                      (/full/xx/wallhaven-ID.EXT) are PNGs drawn on demand.
ctl SOCKET mode NAME  how full images fail: ok, slow (headers, then 40 s of
                      nothing), html, lie (image/jpeg holding HTML), huge
                      (Content-Length 60 MB of zeros), chunked-huge (60 MB of
                      zeros, chunked), error (HTTP 500); redirect answers
                      every path (the API, thumbs, full images) with a 302 to
                      another host.
ctl SOCKET delay SORTING SECONDS   searches with that sorting answer late
                      (0 clears it): two searches can finish out of order.
                      `delay thumb TENTHS` slows every thumb by TENTHS of a
                      second, as a real network: the thumb queue matters.
ctl SOCKET throttle PAGE|off       searches of that page and later answer
                      HTTP 429, as Wallhaven's rate limit.
ctl SOCKET stats      request counts by kind (search, thumb, full), requests
                      that named another host (`foreign`) or carried the key
                      outside the API (`keyOutsideApi`), and the settings.
"""
import os
import socketserver
import sys

from whlib.ctl import ctl
from whlib.handler import Handler


class Server(socketserver.ThreadingMixIn, socketserver.UnixStreamServer):
    daemon_threads = True


def serve(path):
    if os.path.exists(path):
        os.unlink(path)
    with Server(path, Handler) as server:
        os.chmod(path, 0o666)
        print("wallhaven-fake: serving on " + path, flush=True)
        server.serve_forever()


def serve(path):
    if os.path.exists(path):
        os.unlink(path)
    with Server(path, Handler) as server:
        os.chmod(path, 0o666)
        print("wallhaven-fake: serving on " + path, flush=True)
        server.serve_forever()


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "serve":
        serve(sys.argv[2])
    elif len(sys.argv) >= 4 and sys.argv[1] == "ctl":
        ctl(sys.argv[2], sys.argv[3:])
    else:
        sys.exit(__doc__)
