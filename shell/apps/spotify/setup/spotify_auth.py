#!/usr/bin/env python3
# Spotify sign-in helper: PKCE login, token refresh and logout; sole writer of the token file.
"""Spotify sign-in for the island: Authorization Code with PKCE.

The island never sees a client secret; a desktop app has none to keep.
This helper owns everything that touches the token file, so the file is
always written atomically with 0600 permissions:

  login    serve a one-shot loopback receiver on 127.0.0.1:<port>, print
           the authorize URL, wait for Spotify's redirect, exchange the code
  refresh  trade the stored refresh token for a fresh access token
  logout   delete the token file

Every subcommand prints one JSON object per line on stdout, e.g.
{"event": "url", "url": "..."}, {"event": "token", "expires_at": 0} or
{"event": "error", "error": "...", "message": "..."}, and exits non-zero
on error. Only the Python standard library is used.

SPOTIFY_ACCOUNTS_URL overrides https://accounts.spotify.com (tests).
"""

import argparse
import json
import os
import secrets
import sys
import time
from http.server import HTTPServer

# Run by path (and loaded by path in tests): the sibling modules sit next to this file.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import contextlib

from auth_callback import Callback
from auth_pkce import SCOPES, authorize_url, challenge_for, make_verifier, redirect_uri  # noqa: F401
from auth_store import emit, fail, post_token, store, write_token  # noqa: F401

LOGIN_TIMEOUT = 300


def login(args):
    try:
        server = HTTPServer(("127.0.0.1", args.port), Callback)
    except OSError as err:
        fail("port_busy", f"Port {args.port} is in use ({err.strerror}); set redirect_port in spotify.json")
    server.timeout = 1
    verifier = make_verifier()
    state = secrets.token_urlsafe(24)
    emit(
        "url",
        url=authorize_url(args.client_id, args.port, challenge_for(verifier), state),
        redirect_uri=redirect_uri(args.port),
    )

    deadline = time.monotonic() + args.timeout
    try:
        while Callback.result is None:
            if time.monotonic() > deadline:
                fail("timeout", "Sign-in timed out; start again from Isla")
            server.handle_request()
    finally:
        server.server_close()

    params = Callback.result
    if params.get("state") != state:
        fail("state_mismatch", "The browser returned an unexpected sign-in state; start again")
    if "code" not in params:
        fail(
            params.get("error", "denied"),
            "Spotify sign-in was cancelled"
            if params.get("error") == "access_denied"
            else f"Spotify returned {params.get('error', 'no code')}",
        )

    response = post_token(
        {
            "grant_type": "authorization_code",
            "code": params["code"],
            "redirect_uri": redirect_uri(args.port),
            "client_id": args.client_id,
            "code_verifier": verifier,
        }
    )
    store(args.token_file, response)


def refresh(args):
    try:
        with open(args.token_file) as src:
            current = json.load(src)
    except (OSError, ValueError):
        fail("no_token", "No stored Spotify sign-in", 2)
    if not current.get("refresh_token"):
        fail("no_token", "The stored sign-in has no refresh token", 2)
    response = post_token(
        {"grant_type": "refresh_token", "refresh_token": current["refresh_token"], "client_id": args.client_id}
    )
    store(args.token_file, response, previous_refresh=current["refresh_token"])


def logout(args):
    with contextlib.suppress(FileNotFoundError):
        os.unlink(args.token_file)
    emit("logout")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="command", required=True)
    for name in ("login", "refresh", "logout"):
        cmd = sub.add_parser(name)
        cmd.add_argument("--token-file", required=True)
        if name != "logout":
            cmd.add_argument("--client-id", required=True)
        if name == "login":
            cmd.add_argument("--port", type=int, default=8974)
            cmd.add_argument("--timeout", type=int, default=LOGIN_TIMEOUT)
    args = parser.parse_args()
    {"login": login, "refresh": refresh, "logout": logout}[args.command](args)


if __name__ == "__main__":
    main()
