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
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / "lib"))
from report_page import CSS, copy_img, row_html  # noqa: E402
from report_verdict import judge, motion_links, read_tsv  # noqa: E402

HERE = pathlib.Path(__file__).resolve().parent
GROUPS = {
    "rest": "Repouso e expansão",
    "glances": "Glances",
    "actions": "Botão direito e edição",
    "bubbles": "Bolhas",
    "notifications": "Notificações e faixa",
    "live": "Ao vivo",
    "system": "Apps e sistema",
}


def scene_ids():
    """(group, id) in scene file order."""
    out = []
    for stem in GROUPS:
        for line in (HERE / "scenes" / f"{stem}.steps").read_text().splitlines():
            if line.startswith("scene "):
                out.append((GROUPS[stem], line.split()[1]))
    return out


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
    p.add_argument("--mock", default=str(pathlib.Path.home() / "isla-mocks/gestures-final/shots"))
    p.add_argument("--verdicts", default=str(HERE / "verdicts.tsv"))
    p.add_argument("--out", default="/tmp/gestures-compare")
    p.add_argument("ids", nargs="*")
    path, counts = build(p.parse_args())
    print(path, " ".join(f"{k}={v}" for k, v in sorted(counts.items())))


if __name__ == "__main__":
    main()
