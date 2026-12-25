# What compare_report.py says about a scene: the verdict table, the automatic verdict from both crops' black shapes, and the motion plots linked to it.
# The calendar mock's desk is dark navy: its island shadow reads as island at the gestures'
# threshold (22). 12 keeps the black island and drops the shadow in both shots.
import island_box

island_box.DARK = 12
components, pill_of = island_box.components, island_box.pill_of


def read_tsv(path):
    rows = {}
    if path and path.is_file():
        for line in path.read_text().splitlines():
            if line.strip() and not line.startswith("#"):
                cells = line.split("\t") + ["", ""]
                rows[cells[0]] = (cells[1].strip(), cells[2].strip())
    return rows


def fmt(b):
    return f"{b['w']}x{b['h']} at x {b['x']}" if b else "none"


def auto_verdict(mock_png, shell_png, crop):
    """(status, hint) from the black shapes at the top of both crops."""
    width, rows, centre = (crop[2], crop[3], 1280 - crop[0]) if crop else (2560, 1440, 1280)
    m, s = components(str(mock_png), width, rows), components(str(shell_png), width, rows)
    mp, sp = pill_of(m, centre), pill_of(s, centre)
    if not mp or not sp:
        return "differs", f"island: mock {fmt(mp)}, shell {fmt(sp)}"
    dw, dh = sp["w"] - mp["w"], sp["h"] - mp["h"]
    hint = f"island: mock {fmt(mp)}, shell {fmt(sp)} (dw {dw:+d}, dh {dh:+d}); shapes: mock {len(m)}, shell {len(s)}"
    others = [f"{fmt(a)} vs {fmt(b)}" for a, b in zip(m, s, strict=False) if a is not mp]
    if others:
        hint += "\nother shapes, mock vs shell: " + "; ".join(others)
    close = len(m) == len(s) and all(
        abs(a["w"] - b["w"]) <= 4 and abs(a["h"] - b["h"]) <= 2 for a, b in zip(m, s, strict=True)
    )
    return ("ok" if close else "differs"), hint


def judge(scene, imgs, results, verdicts):
    """(status, reasons) for one scene; imgs = (mock crop or None, shell crop or None)."""
    sid = scene["id"]
    run_status, run_detail = results.get(sid, ("", ""))
    reasons = []
    if run_status == "unsupported":
        status = "unsupported"
        reasons.append(f"unsupported: {run_detail}")
    elif not imgs[0] or not imgs[1]:
        status = "no-shot"
        reasons.append("no mock shot" if not imgs[0] else "no sandbox shot (not run yet)")
    else:
        status, hint = auto_verdict(imgs[0], imgs[1], scene["crop"])
        reasons.append("auto " + hint)
    if run_status in ("errors", "no-shot") and run_detail:
        reasons.append(f"step errors: {run_detail}")
    if sid in verdicts:
        status, why = verdicts[sid]
        reasons.insert(0, f"verdict: {why}")
    return status, reasons


def motion_links(out):
    """mock scene id -> [(motion, svg, summary line)] from compare_traces.py."""
    links, summary = {}, out / "motion" / "summary.tsv"
    for line in summary.read_text().splitlines() if summary.is_file() else []:
        cells = line.split("\t")
        if len(cells) >= 3 and cells[0] != "motion":
            links.setdefault(cells[1], []).append((cells[0], f"motion/{cells[0]}.svg", " ".join(cells[2:])))
    return links
