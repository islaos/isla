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
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE / "lib"))
sys.path.insert(0, str(HERE.parent / "gestures" / "lib"))
from cal_page import CSS, crop_to, row_html  # noqa: E402
from cal_verdict import judge, motion_links, read_tsv  # noqa: E402
from scene_meta import scenes  # noqa: E402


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
        for src, name in (
            (mock / "shots" / f"{sid}.png", f"mock-{sid}.png"),
            (shell_dir / f"shell-{sid}.png", f"shell-{sid}.png"),
        ):
            names.append(name if src.is_file() and crop_to(src, img / name, scene["crop"]) else None)
        status, reasons = judge(scene, [img / n if n else None for n in names], results, verdicts)
        counts[status] = counts.get(status, 0) + 1
        index.append(
            f'<tr><td><a href="#{sid}">{sid}</a></td><td class="st {status}">{status}</td><td>{html.escape(reasons[0][:160])}</td></tr>'
        )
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
    p.add_argument("--mock", default=str(pathlib.Path.home() / "isla-mocks/calendar-final"))
    p.add_argument("--verdicts", default=str(HERE / "verdicts.tsv"))
    p.add_argument("--out", default="/tmp/calendar-compare")
    p.add_argument("ids", nargs="*")
    path, counts = build(p.parse_args())
    print(path, " ".join(f"{k}={v}" for k, v in sorted(counts.items())))


if __name__ == "__main__":
    main()
