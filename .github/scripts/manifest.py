#!/usr/bin/env python3
"""Checks manifest.toml and the plugins' plugin.json files.

manifest.toml has to parse, and every file it deploys (the src of an entry) has to be in the
repository: caelestia install stops on one that is not. Every plugin.json under plugins/ has to
parse; what it says is checked by plugins/check.py, which runs beside this.

Usage: manifest.py
"""

import json
import sys
import tomllib
from pathlib import Path

root = Path(__file__).resolve().parents[2]
failed = False


def fail(message: str) -> None:
    global failed
    failed = True
    print(f"::error::{message}")


try:
    manifest = tomllib.loads((root / "manifest.toml").read_text(encoding="utf-8"))
except (OSError, tomllib.TOMLDecodeError) as e:
    fail(f"manifest.toml cannot be read: {e}")
else:
    entries = 0
    for group in manifest.get("groups", []):
        for member in group.get("members", []):
            for entry in member.get("entries", []):
                entries += 1
                src = entry.get("src")
                if not isinstance(src, str) or not (root / src).exists():
                    fail(f"manifest.toml: {group.get('name')}/{member.get('name')} deploys {src!r}, "
                         "which is not in the repository")
    print(f"manifest.toml parses; its {entries} entries deploy files that are here"
          if not failed else "manifest.toml has problems")

plugins = sorted((root / "plugins").rglob("plugin.json"))
for path in plugins:
    try:
        json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        fail(f"{path.relative_to(root)} cannot be read: {e}")
print(f"{len(plugins)} plugin.json files parse")

sys.exit(int(failed))
