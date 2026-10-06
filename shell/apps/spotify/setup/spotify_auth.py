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
import base64
import hashlib
import html
import json
import os
import secrets
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer

ACCOUNTS_URL = os.environ.get("SPOTIFY_ACCOUNTS_URL", "https://accounts.spotify.com").rstrip("/")

SCOPES = [
    "user-read-playback-state",
    "user-modify-playback-state",
    "user-read-currently-playing",
    "user-read-recently-played",
    "playlist-read-private",
    "playlist-read-collaborative",
    "user-library-read",
    "user-library-modify",
    "user-top-read",
]

LOGIN_TIMEOUT = 300


def emit(event, **fields):
    print(json.dumps({"event": event, **fields}), flush=True)


def fail(error, message, code=1):
    emit("error", error=error, message=message)
    sys.exit(code)


def b64url(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def make_verifier():
    # RFC 7636: 43 to 128 characters from [A-Za-z0-9-._~]; 96 random bytes
    # encode to exactly 128 base64url characters.
    return b64url(secrets.token_bytes(96))


def challenge_for(verifier):
    return b64url(hashlib.sha256(verifier.encode("ascii")).digest())


def redirect_uri(port):
    # Spotify rejects "localhost"; loopback must be the IP literal.
    return f"http://127.0.0.1:{port}/callback"


def authorize_url(client_id, port, challenge, state, scopes=SCOPES):
    query = urllib.parse.urlencode({
        "client_id": client_id,
        "response_type": "code",
        "redirect_uri": redirect_uri(port),
        "code_challenge_method": "S256",
        "code_challenge": challenge,
        "state": state,
        "scope": " ".join(scopes),
    })
    return f"{ACCOUNTS_URL}/authorize?{query}"


def post_token(form):
    request = urllib.request.Request(
        f"{ACCOUNTS_URL}/api/token",
        data=urllib.parse.urlencode(form).encode("ascii"),
        headers={"Content-Type": "application/x-www-form-urlencoded"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            return json.load(response)
    except urllib.error.HTTPError as err:
        try:
            body = json.load(err)
        except ValueError:
            body = {}
        fail(body.get("error", f"http_{err.code}"), body.get("error_description", f"Token request failed ({err.code})"), 2)
    except (urllib.error.URLError, TimeoutError) as err:
        fail("network", f"Could not reach Spotify: {getattr(err, 'reason', err)}")


def write_token(path, token):
    directory = os.path.dirname(path) or "."
    os.makedirs(directory, mode=0o700, exist_ok=True)
    tmp = f"{path}.{os.getpid()}.tmp"
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    try:
        with os.fdopen(fd, "w") as out:
            json.dump(token, out, indent=2)
            out.write("\n")
            out.flush()
            os.fsync(out.fileno())
        os.chmod(tmp, 0o600)
        os.replace(tmp, path)
    except BaseException:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise


def store(path, response, previous_refresh=None):
    refresh = response.get("refresh_token") or previous_refresh
    if not response.get("access_token") or not refresh:
        fail("bad_response", "Spotify answered without the expected tokens")
    token = {
        "access_token": response["access_token"],
        "refresh_token": refresh,
        "token_type": response.get("token_type", "Bearer"),
        "scope": response.get("scope", ""),
        # Absolute, so readers need no clock of when the file was written.
        "expires_at": int(time.time()) + int(response.get("expires_in", 3600)),
    }
    write_token(path, token)
    emit("token", expires_at=token["expires_at"], scope=token["scope"])


PAGE = """<!doctype html><meta charset="utf-8"><title>{title}</title>
<style>body{{font:16px system-ui,sans-serif;background:#000;color:#fff;display:grid;place-items:center;height:100vh;margin:0}}
p{{color:#aaa}}</style><main><h1>{title}</h1><p>{body}</p></main>"""


class Callback(BaseHTTPRequestHandler):
    result = None

    def do_GET(self):
        url = urllib.parse.urlsplit(self.path)
        if url.path != "/callback":
            self.send_error(404)
            return
        params = dict(urllib.parse.parse_qsl(url.query))
        Callback.result = params
        if "code" in params:
            title, body = "Spotify is connected", "You can close this tab and go back to Isla."
        else:
            reason = params.get("error", "unknown error")
            title, body = "Spotify sign-in stopped", f"Spotify said: {html.escape(reason)}. Start again from Isla."
        page = PAGE.format(title=title, body=body).encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(page)))
        self.end_headers()
        self.wfile.write(page)

    def log_message(self, *args):
        pass


def login(args):
    try:
        server = HTTPServer(("127.0.0.1", args.port), Callback)
    except OSError as err:
        fail("port_busy", f"Port {args.port} is in use ({err.strerror}); set redirect_port in spotify.json")
    server.timeout = 1
    verifier = make_verifier()
    state = secrets.token_urlsafe(24)
    emit("url", url=authorize_url(args.client_id, args.port, challenge_for(verifier), state), redirect_uri=redirect_uri(args.port))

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
        fail(params.get("error", "denied"), "Spotify sign-in was cancelled" if params.get("error") == "access_denied" else f"Spotify returned {params.get('error', 'no code')}")

    response = post_token({
        "grant_type": "authorization_code",
        "code": params["code"],
        "redirect_uri": redirect_uri(args.port),
        "client_id": args.client_id,
        "code_verifier": verifier,
    })
    store(args.token_file, response)


def refresh(args):
    try:
        with open(args.token_file) as src:
            current = json.load(src)
    except (OSError, ValueError):
        fail("no_token", "No stored Spotify sign-in", 2)
    if not current.get("refresh_token"):
        fail("no_token", "The stored sign-in has no refresh token", 2)
    response = post_token({
        "grant_type": "refresh_token",
        "refresh_token": current["refresh_token"],
        "client_id": args.client_id,
    })
    store(args.token_file, response, previous_refresh=current["refresh_token"])


def logout(args):
    try:
        os.unlink(args.token_file)
    except FileNotFoundError:
        pass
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
