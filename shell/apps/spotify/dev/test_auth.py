#!/usr/bin/env python3
# Tests for the PKCE challenge and the authorize URL of setup/spotify_auth.py.
"""Tests for the PKCE challenge and the authorize URL.

Run: python3 apps/spotify/dev/test_auth.py   (from the shell directory)
Also see test_auth_login.py and test_auth_refresh.py.
"""

import json
import os
import stat
import sys
import time
import unittest
import urllib.parse

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from auth_fixture import FakeAccounts, AuthBase, auth  # noqa: E402


class PkceTests(AuthBase):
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


if __name__ == "__main__":
    unittest.main(verbosity=2)
