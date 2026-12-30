#!/usr/bin/env python3
import json
import os
import subprocess
import sys
import urllib.request
from pathlib import Path

REPOS = [
    "zHElEARN/CSUSTPlanet",
    "zHElEARN/CSUSTPlanet-Android",
    "zHElEARN/CSUSTKit",
    "zHElEARN/csustkit-rs",
    "zHElEARN/go-csust-planet",
    "zHElEARN/csust-planet-share",
]
SOURCE = Path(__file__).resolve().parent.parent / "CSUSTPlanet/Resources/Data/Contributors.json"
TOKEN = os.environ.get("GH_TOKEN") or subprocess.check_output(["gh", "auth", "token"], text=True).strip()


def api(path: str, payload: dict | None = None):
    data = json.dumps(payload).encode() if payload else None
    headers = {
        "Accept": "application/vnd.github+json",
        "Authorization": f"Bearer {TOKEN}",
        "User-Agent": "CSUSTPlanet-Sync",
        "Content-Type": "application/json",
    }
    with urllib.request.urlopen(urllib.request.Request(f"https://api.github.com{path}", data=data, headers=headers)) as r:
        return json.loads(r.read())


def fetch_logins() -> set[str]:
    logins: set[str] = set()
    for repo in REPOS:
        for item in api(f"/repos/{repo}/contributors?per_page=100"):
            if item["type"] != "Bot":
                logins.add(item["login"])

    blocks = [
        f'r{i}: repository(owner: "{r.split("/")[0]}", name: "{r.split("/")[1]}") '
        "{ pullRequests(states: MERGED, first: 100) { nodes { author { __typename login } } } }"
        for i, r in enumerate(REPOS)
    ]
    data = api("/graphql", {"query": "query {\n" + "\n".join(blocks) + "\n}"})["data"]
    for i in range(len(REPOS)):
        for pr in data[f"r{i}"]["pullRequests"]["nodes"]:
            author = pr["author"]
            if author and author["__typename"] != "Bot":
                logins.add(author["login"])
    return logins


def fetch_profiles(logins: list[str]) -> dict[str, dict]:
    fields = [f'u{i}: user(login: "{u}") {{ login name }}' for i, u in enumerate(logins)]
    data = api("/graphql", {"query": "query {\n" + "\n".join(fields) + "\n}"})["data"]
    profiles = {}
    for i, raw in enumerate(logins):
        if node := data[f"u{i}"]:
            login = node["login"]
            profiles[raw.lower()] = {
                "url": f"https://github.com/{login}",
                "username": login,
                "displayName": (node["name"] or "").strip() or None,
            }
    return profiles


def main() -> None:
    baseline = json.loads(SOURCE.read_text(encoding="utf-8"))
    by_key = {e["username"].lower(): e for e in baseline}
    for login in fetch_logins():
        by_key.setdefault(login.lower(), {"username": login})

    profiles = fetch_profiles([e["username"] for e in by_key.values()])
    merged = sorted(
        (profiles.get(k, e) for k, e in by_key.items()),
        key=lambda e: e["username"].lower(),
    )
    output = json.dumps(merged, indent=2, ensure_ascii=False) + "\n"

    for path in [SOURCE, *(Path(p) for p in sys.argv[1:])]:
        path.write_text(output, encoding="utf-8")


if __name__ == "__main__":
    main()
