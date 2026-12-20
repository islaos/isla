#!/usr/bin/env python3
# Tests for the login round trip of setup/spotify_auth.py.
"""Tests for the login round trip through the loopback receiver."""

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


class LoginTests(AuthBase):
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


if __name__ == "__main__":
    unittest.main(verbosity=2)
