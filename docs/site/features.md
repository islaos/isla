# Site features section

How the landing page shows features and how to retake its pictures, with paths relative to `site/`.

`#features` shows the product in chapters by what a person wants to do, then
an index of every feature without a picture, with its shortcuts. Claim only
what `shell/services/guide/feature-list.js` has, and put a new feature in
the index or give it a picture.

- A picture of a panel is the island alone, cut out with alpha from a
  Storybook story in both themes
  (`assets/img/features/<chapter>/<name>-<theme>.webp`), hanging from the
  top of a screen whose wallpaper is the hero's painted sea. Retake them
  with `art/shots/shots.sh` (the stories are listed in `art/shots/shots.list`)
  after `npm run build` in `storybook/`, with its `dist/` served on port 8816.
  Set `width` and `height` in the partial to half the picture's size.
- The window switcher, the workspace overview, Capture, Annotate, Mail and
  the wallpaper page are pictures of the real shell, running in
  `isla-sandbox` with invented windows (`art/shots/desk/`) and the mail
  fixtures. Retake them with `art/shots/shell.sh`, which starts and stops its
  own sandbox. The shell's words in them are English.
- Five pieces of the features are interactive: the pill explorer, the reply in
  the pill, the launcher, the window switcher and Capture. Their markup is in
  `partials/demos/`, their styles in `sections/demos/`, and each script is its
  own file in `assets/js/demos/`, loaded only when the piece nears the view
  (`sections/demos.js`). Without JavaScript the pictures show instead. They
  follow `shell/services/guide/feature-list.js`: change them with the shell.
- Below 600px a wide window is drawn larger and cut at one side (`wide` with
  `pan-start`, `pan-mid` or `pan-end`), and a whole-screen picture around its
  middle (`zoom` and `cap`, in `features/screens.css`).
