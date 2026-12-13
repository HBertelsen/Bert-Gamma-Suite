#!/usr/bin/env python3
"""Publishes each addon's zip as a GitHub release, where its mod page's Download button points:
tag <mod>-v<version>, asset <Name>_<version>.zip (names from tools/package_all.sh), notes from
the newest CHANGELOG entry. Addons whose release already exists are skipped.

Usage: python3 tools/release.py [mod ...]            dry run: shows what would be published
       python3 tools/release.py --publish [mod ...]  creates the releases (needs gh, logged in)

The tag is made on the current commit, which must already be pushed."""
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "modpages"))
import build_pages as B  # noqa: E402

OWNER_REPO = B.REPO.split("github.com/")[1]


def gh(*args, data=None):
    r = subprocess.run(["gh", "api", *args], input=data, capture_output=True)
    return r.returncode, r.stdout, r.stderr.decode(errors="replace")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    publish = "--publish" in sys.argv[1:]
    names = B.zip_names()
    mods = args or list(B.MODS)
    head = subprocess.run(["git", "-C", ROOT, "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
    subprocess.run(["bash", os.path.join(ROOT, "tools", "package_all.sh")], check=True, capture_output=True)
    failed = False
    for mod in mods:
        ver = B.mod_version(mod)
        tag = f"{mod}-v{ver}"
        zip_name = f"{names[mod]}_{ver}.zip"
        path = os.path.join(ROOT, "dist", zip_name)
        entry = B.changelog(mod)[0]
        code, _, _ = gh(f"repos/{OWNER_REPO}/releases/tags/{tag}")
        if code == 0:
            print(f"{tag}: already released, skipped")
            continue
        if not publish:
            print(f"{tag}: would publish {zip_name} ({os.path.getsize(path) // 1024} KB) on {head[:7]}")
            continue
        code, out, err = gh(f"repos/{OWNER_REPO}/releases", "-X", "POST",
                            "-f", f"tag_name={tag}", "-f", f"target_commitish={head}",
                            "-f", f"name={B.MODS[mod]['title']} {ver}", "-f", f"body={entry['body']}")
        if code != 0:
            print(f"{tag}: could not create the release: {err.strip()}")
            failed = True
            continue
        rid = json.loads(out)["id"]
        with open(path, "rb") as f:
            code, _, err = gh("-X", "POST", "-H", "Content-Type: application/zip", "--input", "-",
                              f"https://uploads.github.com/repos/{OWNER_REPO}/releases/{rid}/assets?name={zip_name}",
                              data=f.read())
        if code != 0:
            print(f"{tag}: release made, but the upload failed: {err.strip()}")
            failed = True
            continue
        print(f"{tag}: published {B.download_url(mod, ver, names[mod])}")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
