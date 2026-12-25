# The report page for compare_report.py: its style, a scene's row, and the shot copies with the island-area crop.
import html
import shutil
import subprocess

CROP = "1000x560+300+0"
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
    links = "".join(
        f'<div>motion <a href="{svg}">{html.escape(m)}</a>: {html.escape(t)}</div>' for m, svg, t in motions
    )
    why = html.escape("\n".join(reasons))
    return (
        f'<div class="row" id="{sid}"><div class="head"><span class="id">{sid}</span>'
        f'<span class="st {cls}">{status}</span></div><div class="why">{why}</div>{links}'
        f'<div class="pair">{fig(mock, "mock")}{fig(shell, "sandbox")}</div></div>'
    )
