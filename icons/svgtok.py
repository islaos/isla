# SVG path tokenizer for svgpath.py: command letters and numbers, with packed arc flags.
import re

NUM = re.compile(r"[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?")


def tokenize(d):
    i, n = 0, len(d)
    out = []
    cmd = None
    argi = 0
    while i < n:
        c = d[i]
        if c.isspace() or c == ",":
            i += 1
            continue
        if c.isalpha():
            out.append(c)
            cmd = c
            argi = 0
            i += 1
            continue
        # arc flags may be packed ("011"), single digit each
        if cmd in ("a", "A") and argi % 7 in (3, 4):
            out.append(float(c))
            argi += 1
            i += 1
            continue
        m = NUM.match(d, i)
        if not m:
            raise ValueError("bad path at %d: %r" % (i, d[i : i + 20]))
        out.append(float(m.group()))
        argi += 1
        i = m.end()
    return out
