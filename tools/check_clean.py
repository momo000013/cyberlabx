"""Blocks the build if a company name, the real domain in scripts, or other forbidden text slips in.

Add words to FORBIDDEN as needed. Matching is case-insensitive.
"""
import hashlib
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FORBIDDEN = ["avasad", "contoso", "blogspot"]
# More internal names, stored as SHA-256 prefixes so the list itself reveals nothing.
# Add one: python3 -c "import hashlib;print(hashlib.sha256(b'word').hexdigest()[:16])"
FORBIDDEN_HASHES = {
    "dba860481672f50f",
    "12724e326dc9a427",
    "70a8e843b2510b24",
    "1cfb660bd0e12dbe",
    "0e5810d2e43faae8",
    "17159cb080ebb44e",
}
# The real domain must never appear in scripts (examples use cyberlabx.lab)
SCRIPT_FORBIDDEN = [r"@cyberlabx\.ch", r"\bcyberlabx\.ch\\"]

errors = []
for p in list(ROOT.glob("data/*")) + list(ROOT.glob("content/**/*.md")) + list(ROOT.glob("scripts/**/*")) + list(ROOT.glob("site/*")):
    if not p.is_file():
        continue
    text = p.read_text(encoding="utf-8", errors="ignore")
    low = text.lower()
    for word in FORBIDDEN:
        if word in low:
            errors.append(f"{p.relative_to(ROOT)}: contains '{word}'")
    for tok in set(re.findall(r"[a-z0-9]{3,}", low)):
        if hashlib.sha256(tok.encode()).hexdigest()[:16] in FORBIDDEN_HASHES:
            errors.append(f"{p.relative_to(ROOT)}: contains a forbidden internal name")
    if "scripts" in p.parts:
        for pat in SCRIPT_FORBIDDEN:
            if re.search(pat, text, re.I):
                errors.append(f"{p.relative_to(ROOT)}: real domain in a script ({pat})")

if errors:
    print("\n".join(errors))
    sys.exit(1)
print("Clean: no forbidden names found")
