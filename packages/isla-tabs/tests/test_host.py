# Tests isla-tabs' host as Chrome runs it, against a fake island socket, and the packed extension.
"""isla-tabs-host relays both ways and tells a restarted island the tabs again."""

import json
import os
import pathlib
import socket
import struct
import subprocess
import tempfile
import unittest

PACKAGE = pathlib.Path(os.environ["ISLA_TABS"])
TABS = {"type": "tabs", "tabs": [{"id": 7, "title": "Canção", "site": "youtube.com", "playing": True}]}


class HostTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.path = os.path.join(tmp.name, "isla-tabs.sock")
        self.server = self.listen()
        self.host = subprocess.Popen(
            [PACKAGE / "bin/isla-tabs-host"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            env={"XDG_RUNTIME_DIR": tmp.name},
        )
        self.addCleanup(self.stop)

    def stop(self):
        self.host.stdin.close()
        self.host.wait(5)
        self.host.stdout.close()

    def listen(self):
        server = socket.socket(socket.AF_UNIX)
        self.addCleanup(server.close)
        server.bind(self.path)
        server.listen(1)
        server.settimeout(10)
        return server

    def island(self, server):
        link, _ = server.accept()
        self.addCleanup(link.close)
        link.settimeout(10)
        lines = link.makefile("r")
        self.addCleanup(lines.close)
        return link, lines

    def tell(self, message):
        body = json.dumps(message).encode()
        self.host.stdin.write(struct.pack("=I", len(body)) + body)
        self.host.stdin.flush()

    def test_relays_both_ways(self):
        link, lines = self.island(self.server)
        self.assertEqual(json.loads(lines.readline()), {"type": "hello", "pid": os.getpid()})
        self.tell(TABS)
        self.assertEqual(json.loads(lines.readline()), TABS)
        link.sendall(b'{"type": "focus", "id": 7}\n')
        size = struct.unpack("=I", self.host.stdout.read(4))[0]
        self.assertEqual(json.loads(self.host.stdout.read(size)), {"type": "focus", "id": 7})

    def test_tells_a_restarted_island_again(self):
        link, lines = self.island(self.server)
        lines.readline()
        self.tell(TABS)
        lines.readline()
        self.server.close()
        os.unlink(self.path)
        server = self.listen()
        link.shutdown(socket.SHUT_RDWR)
        _, lines = self.island(server)
        self.assertEqual(json.loads(lines.readline())["type"], "hello")
        self.assertEqual(json.loads(lines.readline()), TABS)


class PackTest(unittest.TestCase):
    def test_the_host_trusts_the_packed_extension(self):
        host = json.loads((PACKAGE / "native-messaging-hosts/org.islaos.tabs.json").read_text())
        appid = host["allowed_origins"][0].split("/")[2]
        self.assertIn(f'appid="{appid}"', (PACKAGE / "update.xml").read_text())
        self.assertEqual(host["path"], str(PACKAGE / "bin/isla-tabs-host"))
        self.assertEqual((PACKAGE / "isla-tabs.crx").read_bytes()[:4], b"Cr24")


if __name__ == "__main__":
    unittest.main()
