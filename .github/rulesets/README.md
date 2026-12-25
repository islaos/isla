# Rules for `main`

GitHub refuses rulesets on a private repository of a free organization (403),
so nothing here is applied yet. Apply them once the repository is public:

```bash
.github/rulesets/apply.sh --dry-run   # shows what would change
.github/rulesets/apply.sh             # needs `gh` signed in as an organization owner
```

## Two rulesets

- `main-review.json`: a pull request with 1 approval from a code owner, stale
  approvals dismissed, threads resolved, squash only. An author cannot approve
  their own pull request, so organization admins bypass it, in pull requests
  only (`bypass_mode: "pull_request"`): the owner still cannot push to `main`.
- `main-protection.json`: the required check, linear history, no force push,
  no deletion. A bypass covers a whole ruleset, so these live apart and bind
  everyone, the owner included.

## Required checks

A check's name is its job id (the jobs set no `name:`):

|Check|Workflow|What it covers|
|---|---|---|
|`ci-ok`|`ci.yml`|succeeds only when `check` and `e2e` did|
|`policy`|`policy.yml`|PR title, coverage floors and baseline not loosened|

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
- [ ] Actions settings: require approval before workflows run for outside
      contributors, and a read-only default token
- [ ] No secret is exposed to workflows triggered by forks
- [ ] Secret scanning and push protection on. Vulnerability and conduct
      reports go to security@islaos.org (Cloudflare Email Routing)
- [ ] Two-factor authentication required in the organization
- [ ] History checked for secrets and personal data
- [ ] Change the visibility, then run `apply.sh` and confirm both rulesets
- [ ] After the repository is public: export the waitlist entries, then deploy
      the site (`site/README.md`, Waitlist and Deploy). The live site still
      has a waitlist and says the source is not public, so the new site must
      not be deployed before that
