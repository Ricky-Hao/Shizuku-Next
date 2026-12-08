#!/usr/bin/env python3
import argparse
import json
import re
import subprocess
from pathlib import Path


def replay(target):
    root = Path(__file__).resolve().parent.parent
    manifest = json.loads((root / "manifest.json").read_text(encoding="utf-8"))
    base, api = manifest["base"], manifest["api"]
    if not all(re.fullmatch(r"[0-9a-f]{40}", sha) for sha in (base, api)):
        raise SystemExit("Both base and api must be full commit SHAs.")

    def git(*args, capture=False):
        return subprocess.run(
            ["git", "-C", str(target), *args],
            check=True, text=True, stdout=subprocess.PIPE if capture else None,
        ).stdout

    target.mkdir()
    git("init", "--quiet")
    git("fetch", "--no-tags", manifest["upstream"], base)
    git("switch", "--quiet", "--detach", "FETCH_HEAD")
    if git("rev-parse", "HEAD", capture=True).strip() != base:
        raise SystemExit("The application HEAD differs from the manifest base.")

    # Use the upstream URL as origin so relative submodule URLs resolve against upstream too.
    git("remote", "add", "origin", manifest["upstream"])
    git("submodule", "update", "--init", "--recursive")
    for patch in manifest["patches"]:
        print(f"Applying {patch}", flush=True)
        git("apply", "--index", "--whitespace=error-all", str(root / patch))

    submodules = git("submodule", "status", "--recursive", capture=True)
    if any(not line.startswith(" ") for line in submodules.splitlines()):
        raise SystemExit(f"Submodules must match the staged gitlinks:\n{submodules}")
    if git("rev-parse", ":api", capture=True).strip() != api:
        raise SystemExit("The api gitlink differs from the manifest.")
    git("diff", "--cached", "--check")
    tree = git("write-tree", capture=True).strip()
    print(f"Upstream {base}\n{submodules.rstrip()}\nApplication tree {tree}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Replay the patches in a new application checkout.")
    parser.add_argument("target", type=Path, help="path to a directory that does not exist yet")
    args = parser.parse_args()
    try:
        replay(args.target.resolve())
    except OSError as exc:
        raise SystemExit(str(exc)) from exc
    except subprocess.CalledProcessError as exc:
        print(f"git failed with exit code {exc.returncode}", flush=True)
        raise SystemExit(exc.returncode) from exc
