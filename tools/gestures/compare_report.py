#!/usr/bin/env python3
# Writes /tmp/gestures-compare/index.html: per gesture scene the mock shot beside the sandbox shot, a status and the reasons.
"""Usage: tools/gestures/compare_report.py [--shell DIR] [--mock DIR] [--verdicts TSV] [--out DIR] [ID ...]

  --shell     run-scenes.sh output (default /tmp/gestures-compare/shell: shell-<id>.png, results.tsv)
  --mock      reference shots (default ~/isla-mocks/gestures-final/shots/<id>.png)
  --verdicts  manual verdicts, TSV "id<TAB>status<TAB>reason" (default tools/gestures/verdicts.tsv);
              status matched, partial, not matched or unsupported; it wins over the automatic one
  --out       report folder (default /tmp/gestures-compare); images are copied to OUT/img

Automatic hints (lib/island_box.py): the black shapes hanging from the top edge in both shots, the
pill's width and height delta, and the shape count. Without a manual verdict: matched when every
shape is within 2 px wide and 1 px tall, partial when the pill is within 8 px, else not matched;
run-scenes.sh's unsupported scenes stay unsupported. Motion plots from compare_traces.py
(OUT/motion/summary.tsv and its SVGs) are linked under the scene they belong to.
"""

import argparse
import html
import pathlib
import shutil
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / "lib"))
from island_box import components, pill_of  # noqa: E402

HERE = pathlib.Path(__file__).resolve().parent
CROP = "1000x560+300+0"
GROUPS = {
    "rest": "Repouso e expansão",
    "glances": "Glances",
    "actions": "Botão direito e edição",
    "bubbles": "Bolhas",
    "notifications": "Notificações e faixa",
    "live": "Ao vivo",
    "system": "Apps e sistema",
}
CSS = """
body { margin: 0; padding: 24px; background: #15161c; color: #d8dbe6; font: 14px/1.4 system-ui, sans-serif; }
h1 { font-size: 20px; } h2 { margin-top: 32px; font-size: 16px; color: #8caaee; }
.sum span { margin-right: 16px; }
.row { margin: 18px 0; padding: 12px; border-radius: 12px; background: #1d1f27; }
.head { display: flex; gap: 12px; align-items: baseline; }
.id { font: bold 15px ui-monospace, monospace; }
.st { padding: 2px 8px; border-radius: 8px; font-size: 12px; }
.matched { background: #2e5b3a; } .partial { background: #6b5a1f; } .not-matched { background: #6b2a2a; }
.unsupported { background: #3a3d4d; } .not-run { background: #3a3d4d; }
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


def scene_ids():
    """(group, id) in scene file order."""
    out = []
    for stem in GROUPS:
        for line in (HERE / "scenes" / f"{stem}.steps").read_text().splitlines():
            if line.startswith("scene "):
                out.append((GROUPS[stem], line.split()[1]))
    return out


def fmt(b):
    return f'{b["w"]}x{b["h"]} at x {b["x"]}' if b else "none"


def auto_verdict(mock_png, shell_png):
    """(status, hint) from the shapes of both shots."""
    m, s = components(str(mock_png)), components(str(shell_png))
    mp, sp = pill_of(m), pill_of(s)
    if not mp or not sp:
        return "not matched", f"island: mock {fmt(mp)}, shell {fmt(sp)}"
    dw, dh = sp["w"] - mp["w"], sp["h"] - mp["h"]
    hint = f"pill: mock {fmt(mp)}, shell {fmt(sp)} (dw {dw:+d}, dh {dh:+d}); shapes: mock {len(m)}, shell {len(s)}"
    others = [f"{fmt(a)} vs {fmt(b)}" for a, b in zip(m, s) if a is not mp]
    if others:
        hint += "\nall shapes, mock vs shell: " + "; ".join(others)
    close = len(m) == len(s) and all(abs(a["w"] - b["w"]) <= 2 and abs(a["h"] - b["h"]) <= 1 for a, b in zip(m, s))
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
    for line in (out / "motion" / "summary.tsv").read_text().splitlines() if (out / "motion" / "summary.tsv").is_file() else []:
        cells = line.split("\t")
        if len(cells) >= 3 and cells[0] != "motion":
            links.setdefault(cells[1], []).append((cells[0], f"motion/{cells[0]}.svg", " ".join(cells[2:])))
    return links


def copy_img(src, img_dir, name):
    """Copies the shot and a 1:1 crop of the island's area (x 300 to 1300, y 0 to 560) next to the page."""
    if not src.is_file():
        return None
    shutil.copyfile(src, img_dir / name)
    crop = f"crop-{name}"
    subprocess.run(["magick", str(src), "-crop", CROP, "+repage", str(img_dir / crop)], check=False)
    return f"img/{name}", f"img/{crop}"


def row_html(sid, status, reasons, mock, shell, motions):
    def fig(src, label):
        body = f'<a href="{src[0]}"><img src="{src[1]}" loading="lazy"></a>' if src else "<p>no image</p>"
        return f"<figure>{body}<figcaption>{label} (island area 1:1; click for the full shot)</figcaption></figure>"

    cls = status.replace(" ", "-")
    links = "".join(f'<div>motion <a href="{svg}">{html.escape(m)}</a>: {html.escape(t)}</div>' for m, svg, t in motions)
    why = html.escape("\n".join(reasons))
    return (
        f'<div class="row" id="{sid}"><div class="head"><span class="id">{sid}</span>'
        f'<span class="st {cls}">{status}</span></div><div class="why">{why}</div>{links}'
        f'<div class="pair">{fig(mock, "mock")}{fig(shell, "sandbox")}</div></div>'
    )


def build(args):
    out = pathlib.Path(args.out)
    img = out / "img"
    img.mkdir(parents=True, exist_ok=True)
    shell_dir, mock_dir = pathlib.Path(args.shell), pathlib.Path(args.mock)
    results = read_tsv(shell_dir / "results.tsv")
    verdicts = read_tsv(pathlib.Path(args.verdicts))
    motions = motion_links(out)
    wanted = set(args.ids)
    parts, counts, group = [], {}, None
    for g, sid in scene_ids():
        if wanted and sid not in wanted:
            continue
        if g != group:
            group = g
            parts.append(f"<h2>{html.escape(g)}</h2>")
        status, reasons = judge(sid, mock_dir, shell_dir, results, verdicts)
        counts[status] = counts.get(status, 0) + 1
        mock = copy_img(mock_dir / f"{sid}.png", img, f"mock-{sid}.png")
        shell = copy_img(shell_dir / f"shell-{sid}.png", img, f"shell-{sid}.png")
        parts.append(row_html(sid, status, reasons, mock, shell, motions.get(sid, [])))
    summary = "".join(f"<span>{html.escape(k)}: {v}</span>" for k, v in sorted(counts.items()))
    page = (
        '<!doctype html><html lang="en"><meta charset="utf-8"><title>Isla gestures: mock vs sandbox</title>'
        f"<style>{CSS}</style><h1>Isla gestures: mock vs sandbox</h1><p class=\"sum\">{summary}</p>"
        + "".join(parts)
        + "</html>"
    )
    (out / "index.html").write_text(page)
    return out / "index.html", counts


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--shell", default="/tmp/gestures-compare/shell")
    p.add_argument("--mock", default="~/isla-mocks/gestures-final/shots")
    p.add_argument("--verdicts", default=str(HERE / "verdicts.tsv"))
    p.add_argument("--out", default="/tmp/gestures-compare")
    p.add_argument("ids", nargs="*")
    path, counts = build(p.parse_args())
    print(path, " ".join(f"{k}={v}" for k, v in sorted(counts.items())))


if __name__ == "__main__":
    main()
