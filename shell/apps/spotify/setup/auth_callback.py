# Spotify sign-in helper, browser side: the one-shot loopback handler that receives Spotify's redirect.
"""Loopback callback page for spotify_auth.py."""

import html
import urllib.parse
from http.server import BaseHTTPRequestHandler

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
