# Reads a pull request from the GitHub API, as data, for policy.py.
"""The title, labels, changed files and the two gate files of one pull request."""

import json
import os
import urllib.error
import urllib.request

FLOORS = "tools/coverage/floors.json"
BASELINE = "quality-baseline.json"


def getter(root, token):
    """get(path) -> the body, or None for a 404. Raw bytes for file contents."""

    def get(path):
        headers = {"Authorization": f"Bearer {token}", "Accept": "application/vnd.github.raw+json"}
        try:
            with urllib.request.urlopen(urllib.request.Request(f"{root}/{path}", headers=headers), timeout=60) as reply:
                return reply.read().decode()
        except urllib.error.HTTPError as error:
            if error.code == 404:
                return None
            raise

    return get


def _json(get, path):
    body = get(path)
    if body is None:
        raise ValueError(f"the API has no {path}")
    return json.loads(body)


def changed_files(get, number, expected):
    """Every changed file; a list the API cuts short is an error."""
    files, page = [], 1
    while True:
        batch = _json(get, f"pulls/{number}/files?per_page=100&page={page}")
        files += batch
        if len(batch) < 100:
            break
        page += 1
    if len(files) != expected:
        raise ValueError(f"the API listed {len(files)} of {expected} changed files")
    return files


def gather(get, number):
    """The pull request, its files, and (floors, baseline) at merge base and head."""
    pull = _json(get, f"pulls/{number}")
    base, head = pull["base"]["sha"], pull["head"]["sha"]
    merge_base = _json(get, f"compare/{base}...{head}?per_page=1")["merge_base_commit"]["sha"]
    at = [get(f"contents/{path}?ref={merge_base}") for path in (FLOORS, BASELINE)]
    return {
        "pull": pull,
        "files": changed_files(get, number, pull["changed_files"]),
        # Not there at the merge base: nothing to loosen yet.
        "base": ["{}" if body is None else body for body in at],
        "head": [get(f"contents/{path}?ref={head}") for path in (FLOORS, BASELINE)],
    }


def from_environment():
    repository = f"{os.environ['GITHUB_API_URL']}/repos/{os.environ['GITHUB_REPOSITORY']}"
    return gather(getter(repository, os.environ["GH_TOKEN"]), int(os.environ["NUMBER"]))
