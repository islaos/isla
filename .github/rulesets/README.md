# Rules for `main`

Applied since the repository went public (2026-12-25). After changing a file
here, apply it again:

```bash
.github/rulesets/apply.sh --dry-run   # shows what would change
.github/rulesets/apply.sh             # needs `gh` signed in as an organization owner
```

## Two rulesets

- `main-review.json`: a pull request with 1 approval from the code owner
  (`@alysnnix`, for every file), stale approvals dismissed, threads resolved,
  squash only. An author cannot approve their own pull request, so the owner's
  account alone is exempt (`bypass_mode: "exempt"`): GitHub does not evaluate
  this ruleset for it, and it merges without an approval or `--admin`. Everyone
  else needs the owner's approval, organization admins included.
- `main-protection.json`: the required check, linear history, no force push,
  no deletion. A bypass covers a whole ruleset, so these live apart and bind
  everyone, the owner included: no one merges, or pushes to `main`, a commit
  whose checks did not pass.

## Required checks

A check's name is its job id (these two set no `name:`):

|Check|Workflow|What it covers|
|---|---|---|
|`ci-ok`|`ci.yml`|succeeds only when every other job of the workflow did|
|`policy`|`policy.yml`|PR title, coverage floors and baseline not loosened|

GitHub blocks `pull_request_target` on public repositories by default, and
`policy.yml` needs it. The repository's Actions policy "policy.yml may use
pull_request_target" (Settings, Actions, Policies) allows it for that file
only. Without it, `policy` never starts and no pull request can merge.

Neither workflow filters by path, so both report on every pull request: a
required check whose workflow never starts would stay pending forever.

## Going public

- [ ] Self-hosted runners: fork pull requests never run on the owner's VMX
      machine by the workflows' own `runs-on`, but a fork can edit it. The
      runner is registered on the repository and runner groups are an
      organization feature, so closing a group may not cover it. The control
      that matters is "Require approval for all external contributors"
      (Settings, Actions, General), and reading workflow changes before
      approving
- [ ] Run `ci.yml` once on `ubuntu-latest`: forks land there, and it may lack
      the disk for `check` or vkms for `e2e`
- [x] Actions settings: require approval before workflows run for outside
      contributors, and a read-only default token
- [x] No secret is exposed to workflows triggered by forks
- [x] Secret scanning and push protection on. Vulnerability and conduct
      reports go to security@islaos.org (Cloudflare Email Routing)
- [x] Two-factor authentication required in the organization
- [x] History checked for secrets and personal data
- [x] Change the visibility, then run `apply.sh` and confirm both rulesets
- [x] The site deployed with its download open
