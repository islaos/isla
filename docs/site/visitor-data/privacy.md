# Privacy page

What the privacy policy of islaos.org has to say, with paths relative to `site/`.

`privacy.html` says what the site really does, and must change with it:
the requests a page makes (its own origin, framebudget.dev, Google
Analytics, the demo frame from design.islaos.org), the browser storage keys
(`islaos-theme`, `framebudget`, `islaos-share`, `analytics`), Google
Analytics' `_ga` / `_ga_*` cookies, Cloudflare's NEL failure reports, and
that nothing else runs: no other cookies, no Worker logs. A change to any of
those updates the policy and its date in the same commit. Requests go to
privacy@islaos.org (Cloudflare Email Routing on islaos.org). The page also
says the closed waitlist's addresses stay in Workers KV until their owner
asks for removal.
