#!/usr/bin/env python3
# Tests for setup/spotify_auth.py against a fake Spotify accounts server.
"""Tests for setup/spotify_auth.py against a fake accounts server.

Run: python3 apps/spotify/dev/test_auth.py   (from the shell directory)

Covers the PKCE challenge (RFC 7636 appendix B vector), the authorize URL,
the full login round trip through the loopback receiver, token refresh
(including a response without a new refresh token, and a revoked one),
and the token file's 0600 permissions.
"""

import importlib.util
import json
import os
import stat
import subprocess
import sys
import tempfile
import threading
import time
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
        body = {"access_token": "access-" + form["grant_type"], "token_type": "Bearer",
                "scope": "user-read-playback-state", "expires_in": 3600}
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


class AuthTests(unittest.TestCase):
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

    def test_rfc7636_vector(self):
        self.assertEqual(auth.challenge_for("dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"),
                         "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")

    def test_verifier_shape(self):
        for _ in range(20):
            v = auth.make_verifier()
            self.assertEqual(len(v), 128)
            self.assertRegex(v, r"^[A-Za-z0-9\-._~]+$")

    def test_authorize_url(self):
        url = urllib.parse.urlsplit(auth.authorize_url("abc123", 8974, "CHAL", "STATE"))
        q = dict(urllib.parse.parse_qsl(url.query))
        self.assertEqual(url.path, "/authorize")
        self.assertEqual(q["client_id"], "abc123")
        self.assertEqual(q["response_type"], "code")
        self.assertEqual(q["redirect_uri"], "http://127.0.0.1:8974/callback")
        self.assertEqual(q["code_challenge_method"], "S256")
        self.assertEqual(q["code_challenge"], "CHAL")
        self.assertEqual(q["state"], "STATE")
        self.assertIn("user-modify-playback-state", q["scope"].split(" "))
        self.assertIn("user-top-read", q["scope"].split(" "))
        self.assertNotIn("localhost", url.geturl())

    def login(self, callback_query):
        port = free_port()
        proc = self.run_helper("login", "--client-id", "abc123", "--port", str(port), "--token-file", self.token_file)
        first = json.loads(proc.stdout.readline())
        self.assertEqual(first["event"], "url")
        params = dict(urllib.parse.parse_qsl(urllib.parse.urlsplit(first["url"]).query))
        query = callback_query(params)
        with urllib.request.urlopen(f"http://127.0.0.1:{port}/callback?{urllib.parse.urlencode(query)}", timeout=10) as page:
            self.assertEqual(page.status, 200)
        return proc, params, self.events(proc)

    def test_login_round_trip(self):
        proc, params, events = self.login(lambda p: {"code": "the-code", "state": p["state"]})
        self.assertEqual(proc.returncode, 0)
        self.assertEqual(events[-1]["event"], "token")
        form = FakeAccounts.forms[-1]
        self.assertEqual(form["grant_type"], "authorization_code")
        self.assertEqual(form["code"], "the-code")
        self.assertEqual(form["client_id"], "abc123")
        self.assertEqual(form["redirect_uri"], params["redirect_uri"])
        # The verifier sent at exchange must hash to the challenge sent first.
        self.assertEqual(auth.challenge_for(form["code_verifier"]), params["code_challenge"])
        self.assertEqual(stat.S_IMODE(os.stat(self.token_file).st_mode), 0o600)
        with open(self.token_file) as f:
            token = json.load(f)
        self.assertEqual(token["access_token"], "access-authorization_code")
        self.assertEqual(token["refresh_token"], "refresh-authorization_code")
        self.assertAlmostEqual(token["expires_at"], time.time() + 3600, delta=30)

    def test_login_state_mismatch(self):
        proc, _, events = self.login(lambda p: {"code": "x", "state": "forged"})
        self.assertNotEqual(proc.returncode, 0)
        self.assertEqual(events[-1]["error"], "state_mismatch")
        self.assertFalse(os.path.exists(self.token_file))

    def test_login_denied(self):
        proc, _, events = self.login(lambda p: {"error": "access_denied", "state": p["state"]})
        self.assertNotEqual(proc.returncode, 0)
        self.assertEqual(events[-1]["error"], "access_denied")

    def write_token(self, **fields):
        auth.write_token(self.token_file, {"access_token": "old", "refresh_token": "keep-me", "expires_at": 0, **fields})

    def test_refresh_keeps_refresh_token_when_not_rotated(self):
        FakeAccounts.rotate = False
        self.write_token()
        proc = self.run_helper("refresh", "--client-id", "abc123", "--token-file", self.token_file)
        events = self.events(proc)
        self.assertEqual(proc.returncode, 0)
        self.assertEqual(events[-1]["event"], "token")
        self.assertEqual(FakeAccounts.forms[-1], {"grant_type": "refresh_token", "refresh_token": "keep-me", "client_id": "abc123"})
        with open(self.token_file) as f:
            token = json.load(f)
        self.assertEqual(token["access_token"], "access-refresh_token")
        self.assertEqual(token["refresh_token"], "keep-me")
        self.assertEqual(stat.S_IMODE(os.stat(self.token_file).st_mode), 0o600)

    def test_refresh_rotates(self):
        self.write_token()
        self.events(self.run_helper("refresh", "--client-id", "abc123", "--token-file", self.token_file))
        with open(self.token_file) as f:
            self.assertEqual(json.load(f)["refresh_token"], "refresh-refresh_token")

    def test_refresh_revoked(self):
        FakeAccounts.revoke = True
        self.write_token()
        proc = self.run_helper("refresh", "--client-id", "abc123", "--token-file", self.token_file)
        events = self.events(proc)
        self.assertEqual(proc.returncode, 2)
        self.assertEqual(events[-1]["error"], "invalid_grant")

    def test_refresh_without_token(self):
        proc = self.run_helper("refresh", "--client-id", "abc123", "--token-file", self.token_file)
        events = self.events(proc)
        self.assertEqual(proc.returncode, 2)
        self.assertEqual(events[-1]["error"], "no_token")

    def test_logout(self):
        self.write_token()
        self.events(self.run_helper("logout", "--token-file", self.token_file))
        self.assertFalse(os.path.exists(self.token_file))


if __name__ == "__main__":
    unittest.main(verbosity=2)
