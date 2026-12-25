# The fake Wallhaven's search: the catalogue filtered, sorted and paged as wallhaven.cc's API answers /api/v1/search.
"""Search for the fake Wallhaven (wallhaven.py), standard library only."""

import random
import re
import string

from wallhaven_art import CATALOGUE, entry

PER_PAGE = 24
SORT_KEYS = {
    "date_added": lambda w: w["created_at"],
    "views": lambda w: w["views"],
    "hot": lambda w: w["views"],
    "favorites": lambda w: w["favorites"],
    "toplist": lambda w: w["favorites"],
    "relevance": lambda w: w["id"],
}


def dims(text):
    w, _, h = text.partition("x")
    return int(w), int(h)


def ratio_ok(w, ratios):
    width, height = w["dimension_x"], w["dimension_y"]
    for ratio in ratios:
        if ratio == "landscape" and width > height or ratio == "portrait" and height > width:
            return True
        if "x" in ratio:
            rw, rh = dims(ratio)
            if rh and abs(width / height - rw / rh) < 0.02:
                return True
    return False


def matches(w, q, categories, purities, filters):
    if w["category"] not in categories or w["purity"] not in purities:
        return False
    if any(not any(term in tag for tag in w["tags"]) for term in q.lower().split()):
        return False
    size = (w["dimension_x"], w["dimension_y"])
    if filters["resolutions"] and size not in filters["resolutions"]:
        return False
    if filters["atleast"] and (size[0] < filters["atleast"][0] or size[1] < filters["atleast"][1]):
        return False
    return not filters["ratios"] or ratio_ok(w, filters["ratios"])


def bits(text, names, default):
    text = text if re.fullmatch(r"[01]{3}", text or "") else default
    return {name for bit, name in zip(text, names, strict=True) if bit == "1"}


def arrange(found, arg):
    """Sorts `found` in place; the seed for random (given or new), else None."""
    sorting = arg("sorting", "date_added")
    if sorting != "random":
        found.sort(key=SORT_KEYS.get(sorting, SORT_KEYS["date_added"]), reverse=arg("order", "desc") != "asc")
        return None
    seed = arg("seed") if re.fullmatch(r"[A-Za-z0-9]{6}", arg("seed")) else ""
    seed = seed or "".join(random.choice(string.ascii_letters + string.digits) for _ in range(6))
    random.Random(seed).shuffle(found)
    return seed


def search(params, keyed):
    def arg(name, default=""):
        return params.get(name, [default])[0]

    purities = bits(arg("purity"), ["sfw", "sketchy", "nsfw"], "100")
    if not keyed:
        purities.discard("nsfw")
    filters = {
        "resolutions": [dims(r) for r in arg("resolutions").split(",") if "x" in r],
        "atleast": dims(arg("atleast")) if "x" in arg("atleast") else None,
        "ratios": [r for r in arg("ratios").split(",") if r],
    }
    categories = bits(arg("categories"), ["general", "anime", "people"], "111")
    found = [w for w in CATALOGUE if matches(w, arg("q"), categories, purities, filters)]
    seed = arrange(found, arg)
    last = max(1, -(-len(found) // PER_PAGE))
    page = max(1, int(arg("page", "1")) if arg("page", "1").isdigit() else 1)
    meta = {
        "current_page": page,
        "last_page": last,
        "per_page": PER_PAGE,
        "total": len(found),
        "query": arg("q") or None,
        "seed": seed,
    }
    data = [entry(w) for w in found[(page - 1) * PER_PAGE : page * PER_PAGE]]
    return {"data": data, "meta": meta}
