# Analytics

What Google Analytics collects on islaos.org and when it is off, with paths relative to `site/`.

`assets/js/budget/analytics.js`, imported by `budget.js` so both pages run
it, is Google Analytics 4. Its measurement ID is the `GA_MEASUREMENT_ID`
constant at its top. gtag.js loads on idle after the load event; then come
page views, one event per click on a link or button
(`internal_link_click`, `outbound_link_click`, `button_click`, or the
element's `data-track`, like the download button's `download_cta`) with
`link_text`, `link_url`, `link_domain`, `location` (the landmark or
feature section clicked in) and `page_path`. Never any personal data. Off under Global Privacy Control or
with localStorage `analytics` = `off`, set by the switch on `/privacy`
(which also sets GA's `ga-disable-<ID>` kill switch). Its origins are in
the CSP (see [Deploy](deploy.md)).
