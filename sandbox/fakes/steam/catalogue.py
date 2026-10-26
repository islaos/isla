# The fake Steam's made up Wallpaper Engine Workshop (500 items of every type and rating, over 200 of them Video for everyone) and its QueryFiles search, in the shape api.steampowered.com answers.
"""Catalogue and IPublishedFileService/QueryFiles of the fake Steam (api.py)."""

import hashlib
import re

APPID = 431960
COUNT = 500
GENRES = [
    "Anime", "Nature", "Abstract", "Landscape", "Sci-Fi", "Fantasy", "Game", "Cyberpunk", "Pixel art",
    "Vehicle", "Relaxing", "Music", "Animal", "Space", "Technology", "Retro", "Cartoon", "Medieval",
]  # fmt: skip
RESOLUTIONS = ["1920 x 1080", "2560 x 1440", "3840 x 2160", "Ultrawide 2560 x 1080", "Dual 3840 x 1080"]
ADJECTIVES = ["Rainy", "Neon", "Quiet", "Endless", "Golden", "Frozen", "Drifting", "Crimson", "Lofi", "Starlit", "Misty", "Electric"]
NOUNS = ["window", "city drive", "forest", "ocean waves", "train ride", "koi pond", "galaxy", "campfire", "rooftop", "lighthouse", "aurora", "waterfall"]
EXTRAS = ["", " (loop)", " 4K", " at night", " - 60 FPS", " in the rain", " with music visualizer"]
FORMATS = ["jpg", "png", "gif"]
IMAGES_HOST = "http://images.steamusercontent.com"
# Items that pass the API's own filter (Video, Everyone) yet isla-system
# must drop or degrade: (n, what is wrong).
HOSTILE = {
    7: "result", 13: "banned", 19: "appid", 23: "foreign-preview", 29: "userinfo-preview",
    31: "port-preview", 37: "no-preview", 41: "glob-preview", 53: "bad-id",
}  # fmt: skip
SPECIAL_TITLES = {
    2: "Rainy window",
    11: "\u202eodnaw\u202c Rain on glass\u0007 (loop)\u200f",
    17: "Lofi study room, raining outside, 4K, 60 FPS, no audio, made with love over three weekends, "
    "please rate and favourite if you enjoy it, more coming soon to the collection",
    47: "\u96e8\u306e\u7a93 Rain window \u30ed\u30fc\u30d5\u30a1\u30a4",
    59: "Tab\there\r\nnewline\x1b[31m red",
    61: "   ",
}


def kind(n):
    t = (n * 7) % 20
    return "Video" if t <= 10 else "Scene" if t <= 15 else "Web" if t <= 17 else "Application"


def rating(n):
    r = (n * 11) % 10
    return "Everyone" if r <= 6 else "Questionable" if r <= 8 else "Mature"


def item(n):
    """The n-th item (from 1) with every field Steam sends for return_tags."""
    t, r = ("Video", "Everyone") if n in HOSTILE or n in SPECIAL_TITLES else (kind(n), rating(n))
    pid = str(2100000000 + n * 104729)
    title = SPECIAL_TITLES.get(n, "%s %s%s" % (ADJECTIVES[n % 12], NOUNS[(n // 12 + n * 5) % 12], EXTRAS[(n * 3) % 7]))
    tags = [t, r, GENRES[n % len(GENRES)], GENRES[(n * 7 + 3) % len(GENRES)], RESOLUTIONS[n % len(RESOLUTIONS)]]
    if n % 9 == 0:
        tags.append("Approved")
    ugc = 2050000000000000000 + n * 7777777
    preview = "%s/ugc/%d/%s/" % (IMAGES_HOST, ugc, hashlib.sha1(b"%d" % n).hexdigest().upper())
    created = 1500000000 + (n * 2654435761) % 270000000
    detail = {
        "result": 1, "publishedfileid": pid, "creator": str(76561197960265728 + n * 31337),
        "creator_appid": APPID, "consumer_appid": APPID, "consumer_shortcutid": 0, "filename": "",
        "file_size": str(3000000 + (n * 9973127) % 400000000), "preview_file_size": str(20000 + n * 911),
        "preview_url": preview, "url": "", "hcontent_file": str(1000000000000000000 + n * 4111),
        "hcontent_preview": str(ugc), "title": title,
        "file_description": "A %s wallpaper for Wallpaper Engine. %s" % (t.lower(), " ".join(tags[2:4])),
        "time_created": created, "time_updated": created + (n * 86413) % 9000000, "visibility": 0,
        "flags": 1536, "workshop_file": False, "workshop_accepted": False, "show_subscribe_all": False,
        "num_comments_public": n * 13 % 900, "banned": False, "ban_reason": "", "banner": "76561197960265728",
        "can_be_deleted": True, "app_name": "Wallpaper Engine", "file_type": 0, "can_subscribe": True,
        "subscriptions": (n * 48271) % 400000 + 120, "favorited": (n * 1103) % 30000,
        "followers": 0, "lifetime_subscriptions": (n * 48271) % 400000 + 900,
        "lifetime_favorited": (n * 1103) % 30000 + 40, "lifetime_followers": 0,
        "lifetime_playtime": "0", "lifetime_playtime_sessions": "0", "views": (n * 69621) % 2000000 + 500,
        "num_children": 0, "num_reports": 0,
        "tags": [{"tag": tag, "display_name": tag} for tag in tags],
        "language": 0, "maybe_inappropriate_sex": r == "Mature", "maybe_inappropriate_violence": False,
        "revision_change_number": str(1 + n % 7), "revision": 1, "available_revisions": [1],
        "ban_text_check_result": 5, "content_descriptorids": [],
    }  # fmt: skip
    return detail


def harm(n, d):
    """What Steam sends for the n-th item: hostile ones broken their way."""
    d = dict(d)
    what = HOSTILE.get(n)
    if what == "result":
        return {"result": 9, "publishedfileid": d["publishedfileid"], "language": 0}
    if what == "banned":
        d.update(banned=True, ban_reason="Reported")
    elif what == "appid":
        d.update(consumer_appid=730, creator_appid=730, app_name="Counter-Strike 2")
    elif what == "bad-id":
        d["publishedfileid"] = "21000x0042"
    elif what:
        url = d["preview_url"]
        d["preview_url"] = {
            "foreign-preview": url.replace("images.steamusercontent.com", "images.steamusercontent.com.evil.example"),
            "userinfo-preview": url.replace("://", "://user:pass@"),
            "port-preview": url.replace(".com/", ".com:8443/", 1),
            "no-preview": "",
            "glob-preview": url[:-1] + "{a,b}[0-9]/",
        }[what]
    return d


# (what the search matches, what it sends): a result 9 item still matches.
CATALOGUE = [(item(n), harm(n, item(n))) for n in range(1, COUNT + 1)]
PREVIEWS = {re.sub(r"^https?://[^/]+", "", d["preview_url"]): (n, FORMATS[n % 3]) for n, (d, _) in enumerate(CATALOGUE, 1)}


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
    return [(n, d, sent) for n, (d, sent) in enumerate(CATALOGUE, 1) if wanted(d, required, excluded, match_all, words)], words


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
