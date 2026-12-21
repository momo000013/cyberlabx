"""Blocks the build if a company name, the real domain in scripts, or other forbidden text slips in.

Add words to FORBIDDEN as needed. Matching is case-insensitive.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FORBIDDEN = ["avasad", "contoso", "blogspot"]
# The real domain must never appear in scripts (examples use cyberlabx.lab)
SCRIPT_FORBIDDEN = [r"@cyberlabx\.ch", r"\bcyberlabx\.ch\\"]

errors = []
for p in list(ROOT.glob("data/*")) + list(ROOT.glob("content/**/*.md")) + list(ROOT.glob("scripts/**/*")) + list(ROOT.glob("site/*")):
    if not p.is_file():
        continue
    text = p.read_text(encoding="utf-8", errors="ignore")
    for word in FORBIDDEN:
        if word in text.lower():
            errors.append(f"{p.relative_to(ROOT)}: contains '{word}'")
    if "scripts" in p.parts:
        for pat in SCRIPT_FORBIDDEN:
            if re.search(pat, text, re.I):
                errors.append(f"{p.relative_to(ROOT)}: real domain in a script ({pat})")

if errors:
    print("\n".join(errors))
    sys.exit(1)
print("Clean: no forbidden names found")
