# Text from a plugin, made safe for a terminal.


def printable(text):
    """`text` with every non printable character written as an escape, so a
    file name or a manifest cannot drive the terminal."""
    return "".join(c if c.isprintable() else repr(c)[1:-1] for c in str(text))
