#!/usr/bin/env python3
# Copies what this machine built, and nothing a public cache has, into a file:// Nix cache (nix-cache.sh save).
"""Usage: nix_cache_copy.py CACHE_DIR"""

import json
import pathlib
import subprocess
import sys

# A binary cache refuses a path whose references it lacks. Those come from the
# public cache, so each gets a stand-in that is gone before anyone reads it.
STUB = "StorePath: {path}\nURL: nar/stub\nCompression: none\nNarHash: sha256:{zeros}\nNarSize: 1\nReferences: \n"


def built_here(info):
    """The store paths no public cache signed, without derivations and downloads."""
    return {p for p, i in info.items() if i and not (p.endswith(".drv") or i.get("signatures") or i.get("ca"))}


def narinfo(store, path):
    return store / f"{pathlib.PurePath(path).name.split('-')[0]}.narinfo"


def write_stubs(store, info, paths):
    """Stands in for every reference of `paths` the cache lacks; returns the files."""
    wanted = {ref for p in paths for ref in info[p]["references"]} - set(paths)
    stubs = [(narinfo(store, ref), ref) for ref in wanted if not narinfo(store, ref).exists()]
    for file, ref in stubs:
        file.write_text(STUB.format(path=ref, zeros="0" * 52))
    return [file for file, _ in stubs]


def copy(store, info):
    """Adds the missing paths to `store`; returns how many, and nix's exit code."""
    paths = sorted(p for p in built_here(info) if not narinfo(store, p).exists())
    if not paths:
        return 0, 0
    store.mkdir(parents=True, exist_ok=True)
    stubs = write_stubs(store, info, paths)
    try:
        url = f"file://{store}?compression=zstd&parallel-compression=true"
        command = ["nix", "copy", "--no-recursive", "--stdin", "--to", url]
        done = subprocess.run(command, input="\n".join(paths), text=True, check=False)
    finally:
        for file in stubs:
            file.unlink()
    return len(paths), done.returncode


def main():
    command = ["nix", "path-info", "--all", "--json", "--json-format", "1"]
    info = json.loads(subprocess.run(command, stdout=subprocess.PIPE, check=True).stdout)
    count, code = copy(pathlib.Path(sys.argv[1]), info)
    print(f"nix cache: {count} paths to add")
    return code


if __name__ == "__main__":
    sys.exit(main())
