#!/usr/bin/env python3
# Tests for token refresh and logout of setup/spotify_auth.py.
"""Tests for token refresh, revocation and logout."""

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


class RefreshTests(AuthBase):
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
