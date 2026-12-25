# The fake Steam's made up Wallpaper Engine Workshop (500 items of every type and rating, over 200 of them Video for everyone) and its QueryFiles search, in the shape api.steampowered.com answers.
"""Catalogue and IPublishedFileService/QueryFiles of the fake Steam (api.py)."""

import re

from steamdata.items import APPID, CATALOGUE


def trend(n, days):
    """Votes in the last `days` days, for RankedByTrend."""
    return sum((n * 2654435761 >> (d * 3)) % 97 for d in range(days))


ORDERS = {
    0: lambda n, d, days: d.get("favorited", 0),
    1: lambda n, d, days: d.get("time_created", 0),
    3: lambda n, d, days: trend(n, days),
    9: lambda n, d, days: d.get("lifetime_subscriptions", 0),
    21: lambda n, d, days: d.get("time_updated", 0),
}


def listed(params, prefix):
    """requiredtags[0]=..&requiredtags[1]=.. (or a bare requiredtags=..), in index order."""
    found = []
    for name, values in params.items():
        m = re.fullmatch(re.escape(prefix) + r"(?:\[(\d+)\])?", name)
        if m:
            found += [(int(m.group(1) or -1), v) for v in values]
    return [v for _, v in sorted(found)]


def wanted(d, required, excluded, match_all, words):
    tags = {t["tag"].lower() for t in d.get("tags", [])}
    if required and not (all if match_all else any)(t.lower() in tags for t in required):
        return False
    if any(t.lower() in tags for t in excluded):
        return False
    text = (d.get("title", "") + " " + d.get("file_description", "")).lower()
    return all(w in text for w in words)


def number(params, name, default, low, high):
    v = params.get(name, [""])[0]
    return max(low, min(high, int(v))) if v.isdigit() else default


def flag(params, name, default):
    v = params.get(name, [""])[0].lower()
    return default if not v else v in ("1", "true")


def matching(params, filtered):
    """(n, matched detail, sent detail) of every item the query's filters let through."""
    words = params.get("search_text", [""])[0].lower().split()
    required = listed(params, "requiredtags") if filtered else []
    excluded = listed(params, "excludedtags") if filtered else []
    match_all = flag(params, "match_all_tags", True)
    apps = {params.get(k, [""])[0] for k in ("appid", "creator_appid")} - {""}
    if not apps <= {str(APPID)}:
        return [], words
    return [
        (n, d, sent) for n, (d, sent) in enumerate(CATALOGUE, 1) if wanted(d, required, excluded, match_all, words)
    ], words


def query(params, filtered=True):
    """The `response` object of QueryFiles/v1 for parsed query params."""
    qtype = number(params, "query_type", 0, 0, 21)
    days = number(params, "days", 7, 1, 7)
    found, words = matching(params, filtered)
    if qtype == 12 and words:
        found.sort(key=lambda p: -sum(w in p[1]["title"].lower() for w in words))
    else:
        order = ORDERS.get(qtype, ORDERS[0])
        found.sort(key=lambda p: order(p[0], p[1], days), reverse=True)
    per = number(params, "numperpage", 1, 1, 100)
    page = number(params, "page", 1, 1, 1000)
    details = [sent for _, _, sent in found[(page - 1) * per : page * per]]
    if not flag(params, "return_tags", False):
        details = [{k: v for k, v in d.items() if k != "tags"} for d in details]
    response = {"total": len(found)}
    if details:
        response["publishedfiledetails"] = details
    return response
