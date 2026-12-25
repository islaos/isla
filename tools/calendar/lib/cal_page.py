# The report page for compare_report.py: its style, a scene's row, and the crop of a shot.
import html
import subprocess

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


def crop_to(src, dst, crop):
    """Copies `src` cropped to (x, y, w, h), or whole when crop is None; False when it fails."""
    geo = ["-crop", f"{crop[2]}x{crop[3]}+{crop[0]}+{crop[1]}", "+repage"] if crop else []
    return subprocess.run(["magick", str(src), *geo, str(dst)], check=False).returncode == 0


def row_html(scene, status, reasons, names, motions):
    def fig(name, label):
        body = f'<a href="img/{name}"><img src="img/{name}" loading="lazy"></a>' if name else "<p>no image</p>"
        return f"<figure>{body}<figcaption>{label}</figcaption></figure>"

    sid, crop = scene["id"], scene["crop"]
    where = f"crop {crop[2]}x{crop[3]} at {crop[0]},{crop[1]}" if crop else "whole monitor"
    links = "".join(
        f'<div>motion <a href="{svg}">{html.escape(m)}</a>: {html.escape(t)}</div>' for m, svg, t in motions
    )
    return (
        f'<div class="row" id="{sid}"><div class="head"><span class="id">{sid}</span>'
        f'<span class="title">{html.escape(scene["title"])} · at {scene["at"][11:]}</span>'
        f'<span class="st {status}">{status}</span></div><div class="why">{html.escape(chr(10).join(reasons))}</div>{links}'
        f'<div class="pair">{fig(names[0], "mock (" + where + ")")}{fig(names[1], "sandbox (" + where + ")")}</div></div>'
    )
