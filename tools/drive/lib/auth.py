# The fake rclone's remotes: listremotes and config (dump, file, create, reconnect, delete), sign in through a pretend browser.
import json
import os
import secrets
import subprocess
import time

import seed
import state
from log import DENIED, Log

SIGN_IN_SECONDS = 3


def listremotes(log: Log, args: list, flags: dict) -> None:
    conf = state.remotes()
    width = max((len(r) for r in conf), default=0) + 1
    for name in sorted(conf):
        print(f"{name + ':':<{width}} {conf[name]['type']}" if "--long" in flags else f"{name}:")


def dump(log: Log, args: list, flags: dict) -> None:
    print(json.dumps(state.remotes(), indent=4))


def conf_file(log: Log, args: list, flags: dict) -> None:
    print(f"Configuration file is stored at:\n{state.conf_file()}")


def params(words: list) -> dict:
    """`key=value` words, or `key value` pairs as older rclone takes them."""
    out, i = {}, 0
    while i < len(words):
        if "=" in words[i]:
            k, _, v = words[i].partition("=")
            i += 1
        else:
            k, v = words[i], words[i + 1] if i + 1 < len(words) else ""
            i += 2
        out[k] = v
    return out


def open_browser(url: str) -> None:
    """Hands the link to ISLA_XDG_OPEN (the sandbox's logging fake); never the real browser."""
    opener = os.environ.get("ISLA_XDG_OPEN")
    if opener:
        subprocess.Popen([opener, url], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def sign_in(log: Log, what: str, remote: str, custom_client: bool) -> None:
    """The OAuth dance's log, a pause for the user, then success or the switch's failure."""
    url = f"http://127.0.0.1:53682/auth?state={secrets.token_urlsafe(16)}"
    if custom_client:
        log.notice('Make sure your Redirect URL is set to "http://127.0.0.1:53682/" in your custom config.')
    log.notice(f"If your browser doesn't open automatically go to the following link: {url}")
    log.notice("Log in and authorize rclone for access")
    open_browser(url)
    log.notice("Waiting for code...")
    time.sleep(SIGN_IN_SECONDS)
    if state.switch_on("offline", remote):
        log.fatal(
            what,
            'failed to get token: Post "https://oauth2.googleapis.com/token": dial tcp: lookup oauth2.googleapis.com: no such host',
        )
    if state.switch_on("denied", remote):
        log.fatal(what, DENIED)
    log.notice("Got code")
    state.set_token(remote)


def create(log: Log, args: list, flags: dict) -> None:
    if len(args) < 2:
        log.fatal("create", "command create needs 2 arguments minimum")
    name, kind, opts = args[0], args[1], params(args[2:])
    if kind != "drive":
        log.fatal("create", f"the fake rclone only makes drive remotes, not {kind!r}")
    client = {k: opts[k] for k in ("client_id", "client_secret") if opts.get(k)}
    # rclone writes the section before sign in, so a killed create leaves it behind.
    state.add_remote(name, seed.NEW_QUOTA, client)
    sign_in(log, "create", name, bool(client))
    conf = state.remotes()[name]
    print(f"[{name}]")
    for key, value in {**conf, "team_drive": ""}.items():
        print(f"{key} = {value}")


def reconnect(log: Log, args: list, flags: dict) -> None:
    remote = (args[0] if args else "").rstrip(":")
    conf = state.remotes()
    if remote not in conf:
        log.no_remote(remote)
    sign_in(log, "reconnect", remote, bool(conf[remote].get("client_id")))
    s = state.settings()
    s["signedOut"] = [r for r in s.get("signedOut", []) if r != remote]
    state.save("switches.json", s)


def delete(log: Log, args: list, flags: dict) -> None:
    conf = state.remotes()
    for name in args:
        conf.pop(name.rstrip(":"), None)
    state.save("config.json", conf)


def config(log: Log, args: list, flags: dict) -> None:
    sub = {"dump": dump, "file": conf_file, "create": create, "reconnect": reconnect, "delete": delete}
    if not args or args[0] not in sub:
        log.fatal("config", f"unknown config command {args[:1]} (the fake knows {', '.join(sub)})")
    sub[args[0]](log, args[1:], flags)
