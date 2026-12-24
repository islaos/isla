# Site languages

How islaos.org is written in eleven languages, with paths relative to `site/`.

Eleven languages, listed in `i18n/langs.json`: English (the default, served
at `/`), zh-cn, hi, es, fr, ar (right to left), pt-br, ru, ja, de and ko
(each under `/<code>/`, for example `/ja/docs/`). Strings live in
`i18n/<code>/{common,landing,docs,privacy,apps,releases,app}.json`, flat key to string;
English is the source. `lib/strings.js` fails the build when a language lacks
a file or key, has one more, changes a `{placeholder}` or an HTML tag of a
string, or contains an en or em dash. `lib/render.js` fills each template per
language and writes the pages, `<html lang dir>`, hreflang links, a language
picker in the header, `sitemap.xml` (every page with its alternates) and
`robots.txt`. Strings the scripts need (`app.json`, the copy button, the
theme button) ship in a `<script type="application/json" id="i18n">` block
that `core/i18n.js` reads into `window.I18N`. Product terms follow
`docs/terms.md`. `llms.txt` stays in English. In right-to-left languages
`lib/bidi.js` wraps Latin words and numbers in directional isolates at build
time, so strings need no marks of their own.

To add a language: copy `i18n/en/` to `i18n/<code>/`, translate, and add it to
`langs.json` (with a native name and a font stack in `core/i18n.css` if it
needs one). To change a string: edit English first, then every language.
