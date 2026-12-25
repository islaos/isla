# Spotify sign-in helper, token side: JSON events on stdout, the token request and the atomic 0600 token file.
"""Token plumbing for spotify_auth.py: events, the token endpoint and the token file."""

import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

ACCOUNTS_URL = os.environ.get("SPOTIFY_ACCOUNTS_URL", "https://accounts.spotify.com").rstrip("/")


def emit(event, **fields):
    print(json.dumps({"event": event, **fields}), flush=True)


def fail(error, message, code=1):
    emit("error", error=error, message=message)
    sys.exit(code)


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
        fail(
            body.get("error", f"http_{err.code}"),
            body.get("error_description", f"Token request failed ({err.code})"),
            2,
        )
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
