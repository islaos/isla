# Waitlist (removed)

Where the addresses of the closed email waitlist are and how to delete one.

The email waitlist and its Worker are gone, and the page points to GitHub
Releases. The addresses collected earlier stay in the `WAITLIST`
Workers KV namespace (Cloudflare account of the site) and can be read with
wrangler, dropping `--remote` for the local one:

```sh
wrangler kv key list --binding WAITLIST --remote
wrangler kv key get --binding WAITLIST --remote 'email:someone@example.com'
```

The binding is no longer in `wrangler.jsonc`, so pass the namespace id with
`--namespace-id` (see `wrangler kv namespace list`) instead of `--binding`.
A removal request deletes the address's `email:<address>` entry.
