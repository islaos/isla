#!/usr/bin/env python3
# A fake tailscaled LocalAPI on a Unix socket for isla-sandbox: status, prefs, the IPN bus watch stream and prefs changes, plus `ctl` to move its state.
"""Fake tailscaled LocalAPI, standard library only.

serve SOCKET   answer /localapi/v0/status, /prefs (GET and PATCH) and
               /watch-ipn-bus (HTTP/1.0, one JSON line per change) as
               tailscaled 1.102 does, from a made up tailnet: this desktop,
               four peers online (one an exit node) and three offline.
               PATCH /prefs needs the operator (ISLA_FAKE_TAILSCALE_OPERATOR=0
               starts without one: HTTP 403, as for a user who is not).
ctl SOCKET CMD changes it: `operator on|off`, `state Running|Stopped|
               NeedsLogin|NeedsMachineAuth`, `peer NAME online|offline`,
               `restart` (ends every watch stream, as a restarting daemon).
"""

import json
import os
import socket
import socketserver
import sys

from tslib.handler import Handler


class Server(socketserver.ThreadingMixIn, socketserver.UnixStreamServer):
    daemon_threads = True


def serve(path):
    if os.path.exists(path):
        os.unlink(path)
    with Server(path, Handler) as server:
        os.chmod(path, 0o666)
        server.serve_forever()


def ctl(path, args):
    body = json.dumps(args).encode()
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(path)
        s.sendall(
            b"POST /isla-fake/ctl HTTP/1.0\r\nHost: local-tailscaled.sock\r\nContent-Length: %d\r\n\r\n" % len(body)
            + body
        )
        answer = b"".join(iter(lambda: s.recv(4096), b""))
    status = answer.split(b"\r\n", 1)[0]
    if b" 200 " not in status:
        sys.exit("tailscaled-fake: " + answer.split(b"\r\n\r\n", 1)[-1].decode().strip())


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "serve":
        serve(sys.argv[2])
    elif len(sys.argv) >= 4 and sys.argv[1] == "ctl":
        ctl(sys.argv[2], sys.argv[3:])
    else:
        sys.exit(__doc__)
