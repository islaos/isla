# Shared fixture for test_auth*.py: loads the helper and fakes the accounts server.
"""Fixture for the spotify_auth tests: a fake accounts server and helper runners."""

import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import threading
import unittest
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer

# Importing the helper must not drop a __pycache__ into the repo.
sys.dont_write_bytecode = True

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.normpath(os.path.join(HERE, "..", "setup", "spotify_auth.py"))

spec = importlib.util.spec_from_file_location("spotify_auth", SCRIPT)
auth = importlib.util.module_from_spec(spec)
spec.loader.exec_module(auth)


class FakeAccounts(BaseHTTPRequestHandler):
    """Answers POST /api/token like Spotify does, recording each form."""

    forms = []
    revoke = False
    rotate = True

    def do_POST(self):
        length = int(self.headers.get("Content-Length", 0))
        form = dict(urllib.parse.parse_qsl(self.rfile.read(length).decode()))
        FakeAccounts.forms.append(form)
        if form.get("grant_type") == "refresh_token" and FakeAccounts.revoke:
            self.reply(400, {"error": "invalid_grant", "error_description": "Refresh token revoked"})
            return
        body = {
            "access_token": "access-" + form["grant_type"],
            "token_type": "Bearer",
            "scope": "user-read-playback-state",
            "expires_in": 3600,
        }
        if form["grant_type"] == "authorization_code" or FakeAccounts.rotate:
            body["refresh_token"] = "refresh-" + form["grant_type"]
        self.reply(200, body)

    def reply(self, code, body):
        data = json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, *args):
        pass


def free_port():
    import socket

    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class AuthBase(unittest.TestCase):
    """Shared fixture: a fake accounts server, a temp token file and helper runners."""

    @classmethod
    def setUpClass(cls):
        cls.server = HTTPServer(("127.0.0.1", 0), FakeAccounts)
        threading.Thread(target=cls.server.serve_forever, daemon=True).start()
        cls.accounts = f"http://127.0.0.1:{cls.server.server_address[1]}"

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()

    def setUp(self):
        FakeAccounts.forms = []
        FakeAccounts.revoke = False
        FakeAccounts.rotate = True
        self.tmp = tempfile.TemporaryDirectory()
        self.token_file = os.path.join(self.tmp.name, "state", "spotify-token.json")

    def tearDown(self):
        self.tmp.cleanup()

    def run_helper(self, *args):
        env = dict(os.environ, SPOTIFY_ACCOUNTS_URL=self.accounts)
        return subprocess.Popen([sys.executable, SCRIPT, *args], env=env, stdout=subprocess.PIPE, text=True)

    def events(self, proc):
        out, _ = proc.communicate(timeout=20)
        return [json.loads(line) for line in out.splitlines() if line.strip()]

    def login(self, callback_query):
        port = free_port()
        proc = self.run_helper("login", "--client-id", "abc123", "--port", str(port), "--token-file", self.token_file)
        first = json.loads(proc.stdout.readline())
        self.assertEqual(first["event"], "url")
        params = dict(urllib.parse.parse_qsl(urllib.parse.urlsplit(first["url"]).query))
        query = callback_query(params)
        with urllib.request.urlopen(
            f"http://127.0.0.1:{port}/callback?{urllib.parse.urlencode(query)}", timeout=10
        ) as page:
            self.assertEqual(page.status, 200)
        return proc, params, self.events(proc)

    def write_token(self, **fields):
        auth.write_token(
            self.token_file, {"access_token": "old", "refresh_token": "keep-me", "expires_at": 0, **fields}
        )
