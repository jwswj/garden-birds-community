"""Check every staged file or every reachable object. Never print matching values."""
import re
import subprocess
import sys

def git(*args):
    return subprocess.check_output(["git", *args])

rules = {
    "private address": rb"(?<![.\d])(?:10\.\d+|192\.168|172\.(?:1[6-9]|2\d|3[01])|100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7]))\.\d+\.\d+\b",
    "private IPv6": rb"(?<!\w)(?:f[cd][0-9a-f]{2}|fe[89ab][0-9a-f]):[a-f0-9:]+:",
    "personal path": rb"/(?:Users|home)/[^/\s]+/",
    "camera link": rb"rtsps?://[^\s`<>]+|rtsp_[a-f0-9]{8}",
    "local host": rb"\b[\w.-]+\.(?:ts\.net|localdomain|home\.arpa|lan|local)\b",
    "device": rb"\b(?:[a-f\d]{2}:){5}[a-f\d]{2}\b",
    "signing": rb"DEVELOPMENT_TEAM\s*[:=]\s*[A-Z0-9]{10}",
    "URL credentials": rb"https?://[^/\s]+:[^/\s]+@",
}
def check(data):
    for name, rule in rules.items():
        if re.search(rule, data, re.I):
            raise SystemExit("Publication check failed (" + name + "). Inspect locally.")

seen = set()
history = "--history" in sys.argv
if history:
    ids = [row.split()[0] for row in git("rev-list", "--objects", "--all").splitlines()]
else:
    ids = [git("write-tree").strip()] + [line.split()[1] for line in git("ls-files", "-s").splitlines()]
for oid in ids:
    if oid in seen:
        continue
    seen.add(oid)
    content = git("cat-file", "-p", oid.decode())
    check(content)
print("Privacy checks passed for", len(seen), "objects")
