#!/usr/bin/env python3
"""Bump Cubism 2 patch version by one and print the new version.

Updates every place the game version lives:
- project.godot: config/version="X.Y.Z"
- export_presets.cfg: version/name="X.Y.Z" and version/code=<int> (+1)

Called by .github/workflows/build.yml on every push to main, so the
version grows with every update instead of once a day.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main() -> int:
    project = ROOT / "project.godot"
    text = project.read_text(encoding="utf-8")
    match = re.search(r'config/version="(\d+)\.(\d+)\.(\d+)"', text)
    if not match:
        print("config/version not found in project.godot", file=sys.stderr)
        return 1
    major, minor, patch = (int(part) for part in match.groups())
    new_version = f"{major}.{minor}.{patch + 1}"
    text = text[: match.start()] + f'config/version="{new_version}"' + text[match.end():]
    project.write_text(text, encoding="utf-8")

    presets = ROOT / "export_presets.cfg"
    if presets.exists():
        ptext = presets.read_text(encoding="utf-8")
        ptext = re.sub(r'^version/name="[^"]*"', f'version/name="{new_version}"', ptext, flags=re.M)

        def bump_code(m: re.Match) -> str:
            return f"version/code={int(m.group(1)) + 1}"

        ptext = re.sub(r"^version/code=(\d+)", bump_code, ptext, flags=re.M)
        presets.write_text(ptext, encoding="utf-8")

    print(new_version)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
