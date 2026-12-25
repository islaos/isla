# Icons

The Isla GTK icon theme and the scripts that generate it.

`apps.py` lists one entry per app, and `generate.py` draws each in three styles, at a large and a small size:

- `tile`: brand marks on a black tile
- `mono`: white glyphs with no tile
- `color`: full color marks on a light tile

In every style and size, and in `glyphs/`, the SVGs are grouped by kind of app: `chat` (messaging and mail), `dev` (editors, terminal, notes), `media` (music and games), `web` (browsers and web apps) and `system` (devices, VPN, files and Isla itself). An app's folder is `kind` in `apps.py`; the built theme is flat.

The SVG files are committed and the Nix build only copies them. After a change run `python3 icons/generate.py` and never edit an SVG by hand. Other names of an app are aliases in `default.nix`, which builds the theme in the style of `modules.isla.iconStyle`.

<!-- pages:start -->

## Small folders

- `color/`: Generated icons of the `color` style.
- `glyphs/`: Source paths of the brand marks, mostly from Simple Icons.
- `mono/`: Generated icons of the `mono` style.
- `tile/`: Generated icons of the `tile` style.

<!-- pages:end -->
