"""Uploads the sounds and songs to Roblox and writes their ids into the game.

    python tools/sound/upload.py --user 123456        (or --group 123456)
    python tools/sound/upload.py --list               shows what would go up

Needs an API key from https://create.roblox.com/dashboard/credentials with the
Assets API, read and write. It asks for the key, or reads ROBLOX_API_KEY; the
key is never saved. The owner must be whoever owns the game.

Only files that are new or have changed since the last run go up, because
Roblox limits uploads per month and can't replace an audio file: a changed one
becomes a new asset. uploaded.json remembers what went up; commit it. If
something fails, run it again and it goes on from there.
"""

import argparse
import getpass
import hashlib
import json
import os
import pathlib
import re
import sys
import time
import urllib.error
import urllib.request
import uuid

ROOT = pathlib.Path(__file__).resolve().parents[2]
RECORD = pathlib.Path(__file__).with_name("uploaded.json")
API = "https://apis.roblox.com/assets/v1/"
KINDS = (
    ("", ROOT / "assets/sounds", ".wav", "audio/wav", ROOT / "src/client/Battle/SoundIds.luau"),
    ("song ", ROOT / "assets/sounds/music", ".ogg", "audio/ogg", ROOT / "src/client/UI/SongIds.luau"),
)


def call(key, path, body=None, kind=None):
    """One request. Waits and tries again when Roblox is busy; an upload is only repeated if it was turned away."""
    headers = {"x-api-key": key, **({"Content-Type": kind} if kind else {})}
    for wait in (5, 15, 30, 60, None):
        try:
            with urllib.request.urlopen(urllib.request.Request(API + path, body, headers), timeout=120) as answer:
                return json.load(answer)
        except urllib.error.HTTPError as problem:
            text = problem.read().decode(errors="replace")[:500]
            again = problem.code == 429 or (problem.code >= 500 and body is None)
            if not again or wait is None:
                sys.exit(f"Roblox said no ({problem.code}): {text}")
            time.sleep(wait)


def form(request, name, data, kind):
    edge = uuid.uuid4().hex
    head = (
        f'--{edge}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(request)}\r\n'
        f'--{edge}\r\nContent-Disposition: form-data; name="fileContent"; filename="{name}"\r\nContent-Type: {kind}\r\n\r\n'
    )
    return head.encode() + data + f"\r\n--{edge}--\r\n".encode(), f"multipart/form-data; boundary={edge}"


def upload(key, creator, title, path, kind):
    request = {"assetType": "Audio", "displayName": title, "description": "Anime Combo Quest", "creationContext": {"creator": creator}}
    operation = call(key, "assets", *form(request, path.name, path.read_bytes(), kind))
    for _ in range(60):
        if operation.get("done"):
            break
        time.sleep(2)
        operation = call(key, operation["path"])
    answer = operation.get("response", {})
    if "assetId" not in answer:
        sys.exit(f"{path.name} was not accepted: {json.dumps(operation)[:500]}")
    return int(answer["assetId"]), answer.get("moderationResult", {}).get("moderationState", "unknown")


def write_id(table, name, asset):
    text = table.read_bytes().decode("utf8")
    text, count = re.subn(rf"(\t{name} = \{{ id = )\d+", rf"\g<1>{asset}", text)
    assert count == 1, f"{name} is not in {table.name}"
    table.write_bytes(text.encode("utf8"))


def main():
    options = argparse.ArgumentParser(description="Uploads sounds to Roblox.")
    owner = options.add_mutually_exclusive_group()
    owner.add_argument("--user", help="upload as this user id")
    owner.add_argument("--group", help="upload as this group id")
    options.add_argument("--list", action="store_true", help="only show what would go up")
    options = options.parse_args()

    record = json.loads(RECORD.read_text("utf8")) if RECORD.exists() else {}
    todo = []
    for prefix, folder, ending, kind, table in KINDS:
        for path in sorted(folder.glob("*" + ending)):
            digest = hashlib.sha256(path.read_bytes()).hexdigest()
            if record.get(prefix + path.stem, {}).get("sha256") != digest:
                todo.append((prefix + path.stem, path, kind, table, digest))
    print(f"{len(todo)} to upload: {', '.join(name for name, *_ in todo) or 'nothing'}")
    if options.list or not todo:
        return
    if not (options.user or options.group):
        sys.exit("Say who owns the game: --user ID or --group ID")
    creator = {"userId": options.user} if options.user else {"groupId": options.group}
    key = os.environ.get("ROBLOX_API_KEY") or getpass.getpass("API key (nothing shows as you paste): ").strip()

    for name, path, kind, table, digest in todo:
        asset, state = upload(key, creator, f"Combo Quest {name.replace('_', ' ')}", path, kind)
        write_id(table, path.stem, asset)
        record[name] = {"id": asset, "sha256": digest}
        RECORD.write_text(json.dumps(record, indent=1, sort_keys=True) + "\n", "utf8")
        print(f"{name}: {asset} ({state})")
    print("Done. Every id is in the game's tables.")


if __name__ == "__main__":
    main()
