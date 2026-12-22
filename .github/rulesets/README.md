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

|Check|Workflow|Required|
|---|---|---|
|`quality`|`core.yml`|yes|
|`site`|`site.yml`|no, path filtered|
|`storybook`|`storybook.yml`|no, path filtered|

A required check whose workflow never starts stays pending and blocks the
pull request forever. `core.yml` skips site-only and storybook-only changes
(`paths-ignore`), so **before applying**, `core.yml` must start on every pull
request (drop `paths-ignore`, or add a job that always runs and require that
one). `site` and `storybook` can be required only behind such an always
running job.

## Going public

- [ ] `core.yml` starts on every pull request (see above)
- [ ] Self-hosted runners: fork pull requests never run on the owner's VMX
      machine. The `VMX_<actor>` variable falls back to `ubuntu-latest`, but a
      fork can edit `runs-on`, so also keep the runner group closed to public
      repositories or require approval for all outside collaborators
- [ ] Actions settings: require approval before workflows run for outside
      contributors, and a read-only default token
- [ ] No secret is exposed to workflows triggered by forks
- [ ] Private vulnerability reporting on (SECURITY and the code of conduct
      point to it), with secret scanning and push protection
- [ ] Two-factor authentication required in the organization
- [ ] History checked for secrets and personal data
- [ ] Change the visibility, then run `apply.sh` and confirm both rulesets
