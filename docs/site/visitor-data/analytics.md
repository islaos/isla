# Analytics

What Google Analytics collects on islaos.org and when it is off, with paths relative to `site/`.

`assets/js/budget/analytics.js`, imported by `budget.js` so both pages run
it, is Google Analytics 4. Its measurement ID is the `GA_MEASUREMENT_ID`
constant at its top. gtag.js loads on idle after the load event; then come
page views, one event per click on a link or button
(`internal_link_click`, `outbound_link_click`, `button_click`, or the
element's `data-track`, like the download button's `download_cta`) with
`link_text`, `link_url`, `link_domain`, `location` (the landmark or
feature section clicked in) and `page_path`. Then the events of use:
`section_view` (`section`, once each, the landing page, `reach.js`),
`code_copy` (`block`, the block's id, never its text), `tab_select`
(`tab_group`, `tab`), `demo_start` (the Try it button), `demo_piece` (`piece`, the first use of a
feature demo or of the configuration switches) and `demo_use`
(first click into the demo), `theme_select` (`theme`) and `language_select`
(`language`). Interest in the release is `download_cta`, `releases_cta` and
`download_release`. The feedback block on the landing and releases pages
(`#feedback`, its `location`) names its links `feedback_story`, `feedback_bug`
and `feedback_idea`; only the landing page counts its `section_view`. A control with `data-quiet` sends no click event of its
own. Never any personal data. Off under Global Privacy Control or
with localStorage `analytics` = `off`, set by the switch on `/privacy`
(which also sets GA's `ga-disable-<ID>` kill switch). Its origins are in
the CSP (see [Deploy](../build/deploy.md)).
