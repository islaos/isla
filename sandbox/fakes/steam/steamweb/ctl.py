# The fake Steam API's `ctl` client: one control request over the Unix socket.

import socket
import sys


def ctl(path, args):
    if args[:1] in (["mode"], ["filter"]) and len(args) == 2:
        target = "/_fake/%s?set=%s" % (args[0], args[1])
    elif args[:1] == ["delay"] and len(args) == 3:
        target = "/_fake/delay?sort=%s&seconds=%s" % (args[1], args[2])
    elif args[:1] == ["throttle"] and len(args) == 2:
        target = "/_fake/throttle?page=" + args[1]
    elif args == ["stats"]:
        target = "/_fake/stats"
    else:
        sys.exit("usage: api.py ctl SOCKET mode NAME | filter off|on | delay SORT SECONDS | throttle PAGE|off | stats")
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(path)
        s.sendall(b"GET %s HTTP/1.1\r\nHost: fake\r\nConnection: close\r\n\r\n" % target.encode())
        answer = b"".join(iter(lambda: s.recv(4096), b""))
    head, _, body = answer.partition(b"\r\n\r\n")
    if b" 200 " not in head.split(b"\r\n", 1)[0]:
        sys.exit("steam-fake: " + body.decode().strip())
    print(body.decode().strip())
