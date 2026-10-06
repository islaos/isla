#!/usr/bin/env python3
# Writes /tmp/calendar-compare/index.html: per calendar mock scene the mock shot beside the sandbox shot, cropped to the island, with a status and reasons.
"""Usage: tools/calendar/compare_report.py [--shell DIR] [--mock DIR] [--verdicts TSV] [--out DIR] [ID ...]

  --shell     run-scenes.sh output (default /tmp/calendar-compare/shell: shell-<id>.png, results.tsv)
  --mock      the mock (default ~/isla-mocks/calendar-final: shots/<id>.png, shots/manifest.json
              and parts/*/scenes.js for each scene's crop)
  --verdicts  manual verdicts, TSV "id<TAB>status<TAB>reason" (default tools/calendar/verdicts.tsv);
              status ok, differs, unsupported or no-shot; it wins over the automatic one
  --out       report folder (default /tmp/calendar-compare); images go to OUT/img

Rows follow the mock's manifest (66 scenes, its groups). Both shots are cropped to the scene's crop
(the mock viewer's island region: 560,0 1440x810 unless the scene sets its own; sys-monitors whole).
Automatic hints (tools/gestures/lib/island_box.py on the crops): the black shapes hanging from the
top edge, the island's width and height deltas and the shape count. Without a manual verdict: ok
when every shape is within 4 px wide and 2 px tall (SPEC 14), else differs; run-scenes.sh's
unsupported scenes stay unsupported, a missing shot is no-shot. Motion plots (compare_traces.py:
OUT/motion/summary.tsv and its SVGs) are linked under their mock scene.
"""

import argparse
import html
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE / "lib"))
sys.path.insert(0, str(HERE.parent / "gestures" / "lib"))
import island_box
from scene_meta import scenes

# The calendar mock's desk is dark navy: its island shadow reads as island at the gestures'
# threshold (22). 12 keeps the black island and drops the shadow in both shots.
island_box.DARK = 12
components, pill_of = island_box.components, island_box.pill_of

CSS = """
body { margin: 0; padding: 24px; background: #15161c; color: #d8dbe6; font: 14px/1.4 system-ui, sans-serif; }
h1 { font-size: 20px; } h2 { margin-top: 32px; font-size: 16px; color: #8caaee; }
.sum span { margin-right: 16px; } table.idx td { padding: 1px 10px 1px 0; }
.row { margin: 18px 0; padding: 12px; border-radius: 12px; background: #1d1f27; }
.head { display: flex; gap: 12px; align-items: baseline; }
.id { font: bold 15px ui-monospace, monospace; } .title { color: #8b8fa3; }
.st { padding: 2px 8px; border-radius: 8px; font-size: 12px; }
.ok { background: #2e5b3a; } .differs { background: #6b2a2a; } .unsupported, .no-shot { background: #3a3d4d; }
.pair { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; margin-top: 8px; }
.pair img { width: 100%; border-radius: 6px; background: #000; } .pair figcaption { color: #8b8fa3; font-size: 12px; }
.why { color: #b5b9c9; white-space: pre-wrap; } a { color: #8caaee; }
"""


def read_tsv(path):
    rows = {}
    if path and path.is_file():
        for line in path.read_text().splitlines():
            if line.strip() and not line.startswith("#"):
                cells = line.split("\t") + ["", ""]
                rows[cells[0]] = (cells[1].strip(), cells[2].strip())
    return rows


def fmt(b):
    return f'{b["w"]}x{b["h"]} at x {b["x"]}' if b else "none"


def crop_to(src, dst, crop):
    """Copies `src` cropped to (x, y, w, h), or whole when crop is None; False when it fails."""
    geo = ["-crop", f"{crop[2]}x{crop[3]}+{crop[0]}+{crop[1]}", "+repage"] if crop else []
    return subprocess.run(["magick", str(src), *geo, str(dst)], check=False).returncode == 0


def auto_verdict(mock_png, shell_png, crop):
    """(status, hint) from the black shapes at the top of both crops."""
    width, rows, centre = (crop[2], crop[3], 1280 - crop[0]) if crop else (2560, 1440, 1280)
    m, s = components(str(mock_png), width, rows), components(str(shell_png), width, rows)
    mp, sp = pill_of(m, centre), pill_of(s, centre)
    if not mp or not sp:
        return "differs", f"island: mock {fmt(mp)}, shell {fmt(sp)}"
    dw, dh = sp["w"] - mp["w"], sp["h"] - mp["h"]
    hint = f"island: mock {fmt(mp)}, shell {fmt(sp)} (dw {dw:+d}, dh {dh:+d}); shapes: mock {len(m)}, shell {len(s)}"
    others = [f"{fmt(a)} vs {fmt(b)}" for a, b in zip(m, s) if a is not mp]
    if others:
        hint += "\nother shapes, mock vs shell: " + "; ".join(others)
    close = len(m) == len(s) and all(abs(a["w"] - b["w"]) <= 4 and abs(a["h"] - b["h"]) <= 2 for a, b in zip(m, s))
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


def row_html(scene, status, reasons, names, motions):
    def fig(name, label):
        body = f'<a href="img/{name}"><img src="img/{name}" loading="lazy"></a>' if name else "<p>no image</p>"
        return f"<figure>{body}<figcaption>{label}</figcaption></figure>"

    sid, crop = scene["id"], scene["crop"]
    where = f"crop {crop[2]}x{crop[3]} at {crop[0]},{crop[1]}" if crop else "whole monitor"
    links = "".join(f'<div>motion <a href="{svg}">{html.escape(m)}</a>: {html.escape(t)}</div>' for m, svg, t in motions)
    return (
        f'<div class="row" id="{sid}"><div class="head"><span class="id">{sid}</span>'
        f'<span class="title">{html.escape(scene["title"])} · at {scene["at"][11:]}</span>'
        f'<span class="st {status}">{status}</span></div><div class="why">{html.escape(chr(10).join(reasons))}</div>{links}'
        f'<div class="pair">{fig(names[0], "mock (" + where + ")")}{fig(names[1], "sandbox (" + where + ")")}</div></div>'
    )


def build(args):
    out, mock = pathlib.Path(args.out), pathlib.Path(args.mock)
    img = out / "img"
    img.mkdir(parents=True, exist_ok=True)
    shell_dir = pathlib.Path(args.shell)
    results, verdicts = read_tsv(shell_dir / "results.tsv"), read_tsv(pathlib.Path(args.verdicts))
    motions, wanted = motion_links(out), set(args.ids)
    parts, index, counts, group = [], [], {}, None
    for scene in scenes(mock):
        sid = scene["id"]
        if wanted and sid not in wanted:
            continue
        if scene["group"] != group:
            group = scene["group"]
            parts.append(f"<h2>{html.escape(group)}</h2>")
        names = []
        for src, name in ((mock / "shots" / f"{sid}.png", f"mock-{sid}.png"), (shell_dir / f"shell-{sid}.png", f"shell-{sid}.png")):
            names.append(name if src.is_file() and crop_to(src, img / name, scene["crop"]) else None)
        status, reasons = judge(scene, [img / n if n else None for n in names], results, verdicts)
        counts[status] = counts.get(status, 0) + 1
        index.append(f'<tr><td><a href="#{sid}">{sid}</a></td><td class="st {status}">{status}</td><td>{html.escape(reasons[0][:160])}</td></tr>')
        parts.append(row_html(scene, status, reasons, names, motions.get(sid, [])))
    summary = "".join(f"<span>{html.escape(k)}: {v}</span>" for k, v in sorted(counts.items()))
    page = (
        '<!doctype html><html lang="en"><meta charset="utf-8"><title>Isla calendar: mock vs sandbox</title>'
        f'<style>{CSS}</style><h1>Isla calendar: mock vs sandbox</h1><p class="sum">{summary}</p>'
        f'<table class="idx">{"".join(index)}</table>' + "".join(parts) + "</html>"
    )
    (out / "index.html").write_text(page)
    return out / "index.html", counts


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--shell", default="/tmp/calendar-compare/shell")
    p.add_argument("--mock", default="~/isla-mocks/calendar-final")
    p.add_argument("--verdicts", default=str(HERE / "verdicts.tsv"))
    p.add_argument("--out", default="/tmp/calendar-compare")
    p.add_argument("ids", nargs="*")
    path, counts = build(p.parse_args())
    print(path, " ".join(f"{k}={v}" for k, v in sorted(counts.items())))


if __name__ == "__main__":
    main()
