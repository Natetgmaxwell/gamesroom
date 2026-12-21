#!/usr/bin/env python3
"""Verify the generated Xcode project is fit to build.

GamesRoom.xcodeproj is generated from project.yml by xcodegen (the
hand-written pbxproj retired in commit 6ff470ef), so this gate checks
the generated project instead of the old hand-maintained ids:

  - the project and the shared GamesRoom scheme exist
  - every Swift source under GamesRoom/ is referenced by the project
  - every Swift source under GamesRoom/ is in a Sources build phase
  - the app Info.plist declares Live Activities

Run `xcodegen generate` first (the CI step does).
"""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "GamesRoom.xcodeproj" / "project.pbxproj"
SCHEME = ROOT / "GamesRoom.xcodeproj" / "xcshareddata" / "xcschemes" / "GamesRoom.xcscheme"

errors: list[str] = []

if not PROJECT.is_file():
    errors.append("GamesRoom.xcodeproj/project.pbxproj is missing — run xcodegen generate")
else:
    text = PROJECT.read_text()
    if not SCHEME.is_file():
        errors.append("GamesRoom shared scheme is missing — run xcodegen generate")

    phase = re.search(
        r"/\* Begin PBXSourcesBuildPhase section \*/(.*?)/\* End PBXSourcesBuildPhase section \*/",
        text,
        re.DOTALL,
    )
    phase_text = phase.group(1) if phase else ""
    if not phase_text:
        errors.append("PBXSourcesBuildPhase section is missing — run xcodegen generate")

    for source in sorted((ROOT / "GamesRoom").rglob("*.swift")):
        name = source.name
        if name not in text:
            errors.append(f"{source.relative_to(ROOT)} is not referenced by the project — run xcodegen generate")
        elif name not in phase_text:
            errors.append(f"{source.relative_to(ROOT)} is not in a Sources build phase — run xcodegen generate")

app_plist = ROOT / "GamesRoom" / "Info.plist"
if app_plist.is_file() and "<key>NSSupportsLiveActivities</key>" not in app_plist.read_text():
    errors.append("GamesRoom Info.plist must declare NSSupportsLiveActivities")

if errors:
    print("Xcode project verification failed:")
    for error in errors[:40]:
        print(f"- {error}")
    sys.exit(1)

print("Xcode project verification passed.")
