#!/usr/bin/env python3
"""Compare the string catalogs with what the compiler found in the last debug build of the app.
Every shipping string must be translated into every language, with the same numbers and names in
it: a placeholder of another kind crashes the app.  usage: strings.py [ios folder]"""
import json
import re
import sys
from pathlib import Path

ios = Path(sys.argv[1] if len(sys.argv) > 1 else "ios")
LANGUAGES = {"ru", "uk", "de", "fr", "es", "it", "pt-PT", "nl", "pl"}
PLURALS = {"ru": {"one", "few", "many", "other"}, "uk": {"one", "few", "many", "other"}, "pl": {"one", "few", "many", "other"}}
DEBUG_ONLY = {"Demo.swift", "Catalog.swift", "CameraBench.swift"}
BUILD = ios / "DerivedData/Build/Intermediates.noindex/Breaks.build/Debug-iphonesimulator"
problems = []


def placeholders(text, extra=()):
    """{position: kind}, also for text without written positions."""
    found = dict(extra)
    for i, (at, kind) in enumerate(re.findall(r"%(?:(\d)\$)?(lld|@)", text)):
        found[int(at or i + 1)] = kind
    return found


def check(name, catalog, keys):
    strings = json.loads(catalog.read_text())["strings"]
    problems.extend("%s: not in the catalog: %r" % (name, k) for k in sorted(keys - set(strings)))
    problems.extend("%s: no longer in the code: %r" % (name, k) for k in sorted(set(strings) - keys))
    for key, entry in strings.items():
        there = entry["localizations"]
        problems.extend("%s: no %s: %r" % (name, l, key) for l in sorted(LANGUAGES - set(there)))
        for language, value in there.items():
            text, plural = value["stringUnit"]["value"], value.get("substitutions", {})
            counted = {s["argNum"]: s["formatSpecifier"] for s in plural.values()}
            if not text.strip():
                problems.append("%s: empty %s: %r" % (name, language, key))
            if not key.startswith("NS") and placeholders(text, counted) != placeholders(key):
                problems.append("%s: other placeholders in %s: %r" % (name, language, key))
            for part, s in plural.items():
                forms = s["variations"]["plural"]
                wrong = "%#@" + part + "@" not in text or any("%arg" not in f["stringUnit"]["value"] for f in forms.values())
                if wrong or set(forms) != PLURALS.get(language, {"one", "other"}):
                    problems.append("%s: plural forms in %s: %r" % (name, language, key))
    return len(strings)


def compiled(target, debug_only=DEBUG_ONLY):
    keys = set()
    for f in (BUILD / (target + ".build") / "Objects-normal/arm64").glob("*.stringsdata"):
        data = json.loads(f.read_text())
        source = Path(data.get("source") or "")
        # A build folder keeps what belonged to files that are gone.
        if source.name not in debug_only and source.is_file():
            keys |= {e["key"] for e in data.get("tables", {}).get("Localizable", [])}
    if not keys:
        problems.append("%s: no strings found, build it first" % target)
    return keys


count = check("app", ios / "App/Localizable.xcstrings", compiled("Breaks", DEBUG_ONLY | {"GlanceView.swift"}))
count += check("widget", ios / "AlarmUI/Localizable.xcstrings", compiled("AlarmUI"))
usage = set(re.findall(r"^ +(NS\w+UsageDescription):", (ios / "project.yml").read_text(), re.M))
count += check("permissions", ios / "App/InfoPlist.xcstrings", usage)
print("\n".join(problems) or "%d strings in %d languages and English, nothing missing" % (count, len(LANGUAGES)))
sys.exit(bool(problems))
