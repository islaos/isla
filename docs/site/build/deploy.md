# Site deploy

How the two Cloudflare Workers of islaos.org are deployed by hand, from `site/`.

Two Workers, both configured in `site/`, both deployed by hand:

- **`isla-site`** (`wrangler.jsonc`): the static assets of `dist/` on the custom
  domain `islaos.org`, with no Worker code. Its `build.command` runs `./build.sh`, so every wrangler command
  that uploads builds `dist/` first from the working tree.
- **`isla-redirect`** (`redirect/wrangler.jsonc`, `redirect/worker.js`): owns
  `www.islaos.org` and the old `isla.aly.engineer`, and answers every
  request on them with a 301 to the same path and query on
  `https://islaos.org`. Old links keep working. Keeping those hosts off `isla-site` is what
  lets `islaos.org` skip the Worker for assets.

`build.sh` writes `dist/_headers`, which Cloudflare's static assets send on
every page and asset: a Content Security Policy (the page's own origin,
Google Analytics' origins as Google documents them for GA4
(`*.googletagmanager.com`, `*.google-analytics.com`,
`*.analytics.google.com`), the hash of the inline framebudget boot
script, and inline style attributes for the memory bars' widths and
framebudget's panel), HSTS for a year
with subdomains, `nosniff`, a `strict-origin-when-cross-origin` referrer
and no framing.

Cloudflare manages each custom domain's DNS record and certificate. A
custom domain belongs to one Worker at a time, and a deploy sets a
Worker's whole set of custom domains, so a plain `wrangler deploy` of
`isla-site` would drop `isla.aly.engineer` before `isla-redirect` takes it.
Deploys are manual, never from CI. Once, before the first deploy: turn on
Always Use HTTPS in the islaos.org zone, under SSL/TLS, Edge Certificates
(wrangler's token cannot change zone settings). Then, from `site/`, with no
moment where `isla.aly.engineer` has no Worker:

```sh
wrangler login     # once, if `wrangler whoami` says you are logged out
wrangler deploy --dry-run && wrangler deploy --dry-run --config redirect/wrangler.jsonc

# 1. isla-site holds both hosts for a moment
wrangler deploy --domain islaos.org --domain isla.aly.engineer

# 2. verify: both answer 200 with the new page
curl -sI https://islaos.org/ | head -1
curl -sI https://isla.aly.engineer/ | head -1

# 3. the redirect takes isla.aly.engineer over (answer yes to the move,
#    and to a DNS conflict for www if one is asked)
wrangler deploy --config redirect/wrangler.jsonc

# 4. verify the 301s keep path and query
curl -sI 'https://isla.aly.engineer/a?b=1' | grep -iE '^(HTTP|location)'
curl -sI 'https://www.islaos.org/a?b=1' | grep -iE '^(HTTP|location)'
```

Both should answer `301` with `location: https://islaos.org/a?b=1`. Later
`wrangler deploy` runs of `isla-site` (its config lists only islaos.org)
leave `isla.aly.engineer` with `isla-redirect`.

Wrangler writes its cache to `site/.wrangler/`, ignored by the repo's
`.gitignore`; it is outside `dist/`, so it is never uploaded.

## Before deploying

A `published` release links its ISO on `download.islaos.org`, so deploy it only
once the file is there.
