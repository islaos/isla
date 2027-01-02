# Components

The markup of the site's shared pieces.

|Use|Markup|
|---|---|
|Code block|`<pre data-code="nix\|sh" id="c-x">` escaped source `</pre>`; `data-name="flake.nix"` names the file, `data-mark="2,4-6"` highlights lines, `data-wrap` wraps them. `lib/code.js` builds it, `lib/highlight.js` colours it|
|Inline code, keys|`<code>`, `<kbd>`|
|Segmented control|a `.seg[data-seg]` of buttons (`aria-pressed` or `aria-selected`) or radio labels|
|Tabs|`.tabs[data-tabs="name"]` with a `.seg[data-seg][role=tablist][hidden]`, then `.tab-panels` holding the `role=tabpanel`s; each tab has `data-tab` and `data-quiet`|
|Feedback links|`{{>feedback}}`, on the landing and releases pages: three links to GitHub. `lib/links.js` gives the bug link its form per page|
|Scroll reveal|`data-reveal` on a picture or card group, never on headings or prose|
