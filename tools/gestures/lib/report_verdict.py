# What compare_report.py says about a scene: the verdict and result tables, the automatic verdict from both shots' shapes, and the motion plots linked to it.
from island_box import components, pill_of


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


def auto_verdict(mock_png, shell_png):
    """(status, hint) from the shapes of both shots."""
    m, s = components(str(mock_png)), components(str(shell_png))
    mp, sp = pill_of(m), pill_of(s)
    if not mp or not sp:
        return "not matched", f"island: mock {fmt(mp)}, shell {fmt(sp)}"
    dw, dh = sp["w"] - mp["w"], sp["h"] - mp["h"]
    hint = f"pill: mock {fmt(mp)}, shell {fmt(sp)} (dw {dw:+d}, dh {dh:+d}); shapes: mock {len(m)}, shell {len(s)}"
    others = [f"{fmt(a)} vs {fmt(b)}" for a, b in zip(m, s, strict=False) if a is not mp]
    if others:
        hint += "\nall shapes, mock vs shell: " + "; ".join(others)
    close = len(m) == len(s) and all(
        abs(a["w"] - b["w"]) <= 2 and abs(a["h"] - b["h"]) <= 1 for a, b in zip(m, s, strict=True)
    )
    if close:
        return "matched", hint
    if abs(dw) <= 8 and abs(dh) <= 2:
        return "partial", hint
    return "not matched", hint


def judge(sid, mock_dir, shell_dir, results, verdicts):
    """(status, reasons) for one scene."""
    mock_png, shell_png = mock_dir / f"{sid}.png", shell_dir / f"shell-{sid}.png"
    run_status, run_detail = results.get(sid, ("", ""))
    reasons = []
    if run_status == "unsupported":
        status = "unsupported"
        reasons.append(f"unsupported: {run_detail}")
    elif not shell_png.is_file() or not mock_png.is_file():
        status = "not run"
        reasons.append("no sandbox shot" if mock_png.is_file() else "no mock shot")
    else:
        status, hint = auto_verdict(mock_png, shell_png)
        reasons.append(hint)
    if run_status == "errors":
        reasons.append(f"step errors: {run_detail}")
    if sid in verdicts:
        status, why = verdicts[sid]
        reasons.insert(0, f"verdict: {why}")
    return status, reasons


def motion_links(out):
    """scene id -> [(motion, svg, summary line)] from compare_traces.py."""
    links = {}
    for line in (
        (out / "motion" / "summary.tsv").read_text().splitlines() if (out / "motion" / "summary.tsv").is_file() else []
    ):
        cells = line.split("\t")
        if len(cells) >= 3 and cells[0] != "motion":
            links.setdefault(cells[1], []).append((cells[0], f"motion/{cells[0]}.svg", " ".join(cells[2:])))
    return links
