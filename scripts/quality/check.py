# Quality gates entrypoint: runs every rule and compares against the baseline.
import argparse
import os
import sys

import config
import linters
import metrics
import ratchet
import structure

FIX = "nix run .#quality -- --update-baseline"


def parse():
    p = argparse.ArgumentParser(prog="quality", description="Isla quality gates (ratchet).")
    p.add_argument("--fast", action="store_true", help="skip the slow linters (qmllint, clippy)")
    p.add_argument("--write-index", action="store_true", help="regenerate INDEX.md")
    mode = p.add_mutually_exclusive_group()
    mode.add_argument("--update-baseline", action="store_true", help="shrink the baseline")
    mode.add_argument("--init-baseline", action="store_true", help="record every violation")
    p.add_argument("--root", default=".", help="repository root (default: .)")
    return p.parse_args()


def measure(root, cfg, fast):
    """Every rule that ran -> {key: value}, exemptions removed, plus the descriptions."""
    files = config.git_files(root)
    sources = config.sources(root, files, cfg)
    limits = cfg["limits"]
    descs, missing = structure.headers(root, sources, cfg)
    sizes, ccn = metrics.function_metrics(root, sources, cfg)
    current = {
        "dir-files": structure.dir_files(root, files, limits["dir-files"]),
        "naming": structure.naming(root, files, cfg),
        "header": missing,
        "file-size": metrics.file_sizes(root, sources, limits["file-code-lines"]),
        "function-size": sizes,
        "complexity": ccn,
    }
    for name in cfg.get("linters", {}).get("enabled", []):
        if not (fast and name in linters.SLOW):
            current[name] = linters.ALL[name](root, sources, cfg)
    for rule, found in current.items():
        current[rule] = {k: v for k, v in found.items() if not config.exempt(cfg, rule, k)}
    return current, descs


def describe(kind, rule, key, now, before, limits):
    if kind == "new":
        limit = {"file-size": "file-code-lines", "function-size": "function-lines"}.get(rule, rule)
        cap = f" (limit {limits[limit]})" if limit in limits else ""
        return f"NEW    {rule}: {key} = {now}{cap}"
    if kind == "worse":
        return f"WORSE  {rule}: {key} = {now}, baseline {before}"
    return f"BETTER {rule}: {key} = {now}, baseline {before}; run `{FIX}`"


def report(diffs, current, baseline, cfg):
    for rule in sorted(current):
        print(f"{rule:14} {len(current[rule]):4} current, {len(baseline.get(rule, {})):4} baselined")
    for diff in diffs:
        print(describe(*diff, cfg["limits"]), file=sys.stderr)


def main():
    args = parse()
    root = os.path.abspath(args.root)
    cfg = config.load(root)
    current, descs = measure(root, cfg, args.fast)
    stale = structure.index_state(root, descs, args.write_index)
    baseline = ratchet.load(root)
    if args.init_baseline:
        if baseline is not None:
            sys.exit(f"{ratchet.BASELINE} exists; --init-baseline only creates it")
        ratchet.save(root, current)
        baseline = current
    elif baseline is None:
        sys.exit(f"no {ratchet.BASELINE}; create it once with --init-baseline")
    elif args.update_baseline:
        shrunk, blocking = ratchet.shrink(baseline, current)
        if shrunk is None:
            report(blocking, current, baseline, cfg)
            sys.exit("refusing to update the baseline: fix the NEW/WORSE entries first")
        ratchet.save(root, shrunk)
        baseline = shrunk
    diffs = ratchet.compare(baseline, current)
    report(diffs, current, baseline, cfg)
    if stale:
        print(stale, file=sys.stderr)
    if diffs or stale:
        sys.exit("quality: FAILED")
    print("quality: ok")


if __name__ == "__main__":
    main()
