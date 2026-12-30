#!/usr/bin/env python3
"""Checks every plugin's plugin.json, and that the files it names are there."""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
TEXT = ("name", "author", "icon", "tint", "category", "summary", "description")
CATEGORIES = {"media", "tools", "system", "fun", "festive"}
SLOTS = {"background", "desktop", "overlay", "frame", "settingsWindow", "festiveBanner", "launcher",
         "action", "activity", "sidebar", "widget", "card", "panel", "page", "mediaPanel", "dashboardTab",
         "audio", "batteries", "player"}
KNOWN = {"id", "api", "features", "usage", "service", "settings", "provides", *TEXT}


def problems(folder: Path, plugin_id: str) -> list[str]:
    try:
        data = json.loads((folder / "plugin.json").read_text())
    except (OSError, ValueError) as e:
        return [f"plugin.json cannot be read: {e}"]
    if not isinstance(data, dict):
        return ["plugin.json is not an object"]

    found = [f"unknown key {key}" for key in sorted(data.keys() - KNOWN)]
    if data.get("id") != plugin_id or not re.fullmatch(r"[a-z0-9][a-z0-9-]*", plugin_id):
        found.append(f"id has to be {plugin_id}, in small letters, numbers and dashes")
    if type(data.get("api")) is not int:
        found.append("api has to be a whole number")
    found += [f"{key} is missing" for key in TEXT if not isinstance(data.get(key), str) or not data[key].strip()]
    if not re.fullmatch(r"#[0-9a-fA-F]{6}", str(data.get("tint"))):
        found.append("tint has to be a colour such as #90caf9")
    if data.get("category") not in CATEGORIES:
        found.append(f"category has to be one of {', '.join(sorted(CATEGORIES))}")
    features = data.get("features", [])
    if not isinstance(features, list) or len(features) > 3 or not all(isinstance(f, str) for f in features):
        found.append("features has to be a list of up to three short texts")

    provides = data.get("provides", {})
    if not isinstance(provides, dict):
        return [*found, "provides has to be an object"]
    found += [f"there is no slot called {slot}" for slot in sorted(provides.keys() - SLOTS)]
    for name in [*provides.values(), *(data[key] for key in ("service", "settings") if key in data)]:
        if not isinstance(name, str) or name.startswith("/") or ".." in Path(name).parts:
            found.append(f"{name} is not a file in the plugin's folder")
        elif not (folder / name).is_file():
            found.append(f"{name} does not exist")
    found += [f"{path.relative_to(folder)} is a link" for path in folder.rglob("*") if path.is_symlink()]
    return found


def main() -> int:
    plugins = [(path, path.name) for path in sorted((ROOT / "plugins").iterdir()) if path.is_dir()]
    failed = False
    for folder, plugin_id in [*plugins, (ROOT / "template", "my-plugin")]:
        for problem in problems(folder, plugin_id):
            failed = True
            print(f"{folder.relative_to(ROOT)}: {problem}")
    if not failed:
        print(f"{len(plugins)} plugins and the template are fine")
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
