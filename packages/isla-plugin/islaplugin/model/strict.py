# JSON as QML's JSON.parse takes it: no NaN, Infinity or overflowing float.
import json
import math


def _refuse(text):
    raise ValueError(f"{text} is not a finite number")


def _float(text):
    value = float(text)
    return value if math.isfinite(value) else _refuse(text)


def loads(text, **hooks):
    """`json.loads`, with every refusal a ValueError."""
    try:
        return json.loads(text, parse_constant=_refuse, parse_float=_float, **hooks)
    except RecursionError:
        raise ValueError("nested too deeply") from None
