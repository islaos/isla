#!/usr/bin/env python3
# A fake Steam (the Web API's IPublishedFileService/QueryFiles and the Workshop preview CDN) on a Unix socket for isla-sandbox, with switchable failures, plus `ctl` to switch them.
"""Fake Steam Web API and preview CDN, standard library only.

serve SOCKET          HTTP/1.1 on a Unix socket, reached by isla-system's curl
                      through --unix-socket. Host api.steampowered.com answers
                      GET /IPublishedFileService/QueryFiles/v1/ like Steam from
                      500 made up Wallpaper Engine items (catalogue.py), only
                      with key=0123456789ABCDEF0123456789ABCDEF (any other key,
                      or none, is Steam's HTTP 403 page). Host
                      images.steamusercontent.com (or
                      steamuserimages-a.akamaihd.net) answers /ugc/N/HEX/ with
                      the item's preview, a JPEG, PNG or GIF (art.py).
ctl SOCKET mode NAME  ok; error (HTTP 500 everywhere); redirect (a 302 to
                      another host everywhere); previews only: html, lie
                      (image/jpeg holding HTML), huge (3 MiB), giant (a
                      9000x9000 header).
ctl SOCKET filter off|on   off: the API ignores requiredtags and excludedtags
                      (isla-system's own filter must hold).
ctl SOCKET delay SORT SECONDS   searches of that sort (trend, popular,
                      recent, or a query_type number) answer late; `delay
                      preview TENTHS` slows every preview. 0 clears it.
ctl SOCKET throttle PAGE|off    searches of that page and later answer 429.
ctl SOCKET stats      request counts (search, preview, forbidden, foreign:
                      another host or path, keyOutsideApi: the key anywhere
                      but the API's query, always 0) and the settings.
The log (stdout) never holds the key.
"""

import os
import socketserver
import sys

from steamweb.ctl import ctl
from steamweb.handler import Handler


class Server(socketserver.ThreadingMixIn, socketserver.UnixStreamServer):
    daemon_threads = True


def serve(path):
    if os.path.exists(path):
        os.unlink(path)
    with Server(path, Handler) as server:
        os.chmod(path, 0o666)
        print("steam-fake: serving on " + path, flush=True)
        server.serve_forever()


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "serve":
        serve(sys.argv[2])
    elif len(sys.argv) >= 4 and sys.argv[1] == "ctl":
        ctl(sys.argv[2], sys.argv[3:])
    else:
        sys.exit(__doc__)
