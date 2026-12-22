#!/usr/bin/env python3
# Adds the source files a Node run never loaded to its lcov report, as unrun.
"""Usage: unloaded.py REPORT, with the component's source files on stdin.

Node's coverage lists only the files the tests load. Every other source file is
added with all its lines unhit, counted the way Node counts them (every line),
so a floor measures the whole component.
"""

import sys
from pathlib import Path


def with_unloaded(report, sources):
    """The lcov report plus one unrun record per {path: text} it does not list."""
    listed = {line[3:] for line in report.splitlines() if line.startswith("SF:")}
    extra = [
        f"SF:{path}\nLH:0\nLF:{len(text.splitlines())}\nend_of_record\n"
        for path, text in sorted(sources.items())
        if path not in listed
    ]
    return report + "".join(extra)


def main(argv):
    paths = sys.stdin.read().split()
    sources = {path: Path(path).read_text() for path in paths}
    sys.stdout.write(with_unloaded(Path(argv[0]).read_text(), sources))


if __name__ == "__main__":
    main(sys.argv[1:])
