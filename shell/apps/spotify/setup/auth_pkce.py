# Spotify sign-in helper, PKCE side: verifier, challenge, redirect URI and the authorize URL.
"""PKCE helpers for spotify_auth.py."""

import base64
import hashlib
import secrets
import urllib.parse

from auth_store import ACCOUNTS_URL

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
    query = urllib.parse.urlencode(
        {
            "client_id": client_id,
            "response_type": "code",
            "redirect_uri": redirect_uri(port),
            "code_challenge_method": "S256",
            "code_challenge": challenge,
            "state": state,
            "scope": " ".join(scopes),
        }
    )
    return f"{ACCOUNTS_URL}/authorize?{query}"
