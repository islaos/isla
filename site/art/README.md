# Art

The islaOS artwork and the scripts that make the site's pictures.

`render.sh` renders each HTML source in `src/` to a PNG here with headless Chrome,
and the ones in `src/release/` to `release/`. The site's build copies the PNG and
SVG files of this folder and of `release/` into `dist/art/`, so keep sources in
`src/`.

- [Features section](../../docs/site/content/features.md): how to retake its pictures.

<!-- pages:start -->

## Small folders

- `release/`: The rendered release artworks.
- `shots/`: Scripts that retake the landing page's feature pictures from the Storybook and from the real shell.
- `src/kit/`: The brand kit of the artwork: tokens, pill, mark and fonts.
- `src/release/`: The sources of the release artworks.

## Files

- `islaos_wordmark.py`: Draws the islaOS wordmark and the horizontal lockups (dark and light pages) as SVG paths from the page's own Heros fonts.
- `render.sh`: Renders every artwork in art/src to a PNG in art/ with headless Chrome.
- `src/art.css`: Shared artboard styles: each page is exactly its artboard, Mesa or Campo.
- `src/art.js`: Shared artwork runtime: waits for fonts and images, draws the bathymetry contours and flags html[data-ready].

<!-- pages:end -->
