"""Relay Notes sync. Only body text travels between providers."""
import argparse
import fcntl
import hashlib
import json
import os
import re
import stat
import subprocess
import sys
import tempfile
from pathlib import Path

HOME = Path.home()
DATA = HOME / ".local/share/relay-notes"
CLI = Path(__file__).resolve().parent / "bin/omarchy-relay-notes"
ENV = HOME / ".local/share/relay-notes-env/bin/python"


def board(*args, payload=None):
    return subprocess.check_output(
        [CLI, *args], text=True, timeout=15,
        input=json.dumps(payload, ensure_ascii=False) if payload else None
    ).strip()


def digest(body):
    return hashlib.sha256(body.encode()).hexdigest()


def checked(body):
    body = body.replace("\r\n", "\n")
    if len(body.encode("utf-16-le")) > 40000 or re.search(r"[\x00-\x08\x0b-\x1f\x7f-\x9f]", body):
        raise ValueError("Unsupported or oversized note")
    return body


def atomic(path, body, previous=None):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as out:
        tmp = Path(out.name)
        out.write(body.encode())
    try:
        if previous is None:
            os.link(tmp, path)
        else:
            if path.is_symlink() or path.read_bytes() != previous:
                raise RuntimeError("File changed during sync")
            tmp.replace(path)
    finally:
        tmp.unlink(missing_ok=True)


class Folder:
    def __init__(self, path):
        if not path.is_absolute() or path.resolve() != path:
            raise ValueError("Choose an absolute Markdown folder without symbolic links")
        self.path = path
        path.mkdir(parents=True, exist_ok=True)
        self.key = str(path.resolve())
        self.raw = {}

    def read(self):
        for file in self.path.glob("*.md"):
            if file.name.startswith(".") or file.is_symlink() or not file.is_file():
                continue
            with os.fdopen(os.open(file, os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW), "rb") as stream:
                meta = os.fstat(stream.fileno())
                if not stat.S_ISREG(meta.st_mode) or meta.st_nlink != 1:
                    continue
                data = stream.read(80001)
            if len(data) > 80000 or len(self.raw) >= 500:
                raise ValueError("Use a smaller notes folder")
            self.raw[file.name] = data
            yield file.name, checked(data.decode())

    def write(self, key, note):
        if key is None:
            title = note["body"].split("\n")[0].strip("# ")
            slug = re.sub(r"[^\w -]", "", title)[:50].strip() or "Note"
            if not re.fullmatch("[a-z0-9]+", note["id"]):
                raise ValueError("Invalid note ID")
            key = f'{slug} - {note["id"]}.md'
        atomic(self.path / key, note["body"], self.raw.get(key))
        return key


class Keep:
    def __init__(self, email):
        import gkeepapi
        self.key = "keep:" + email
        token = subprocess.check_output(
            ["secret-tool", "lookup", "app", "relay-notes", "account", email],
            text=True, timeout=60).strip()
        self.client = gkeepapi.Keep()
        self.client.authenticate(email, token)
        self.label = self.client.findLabel("Relay Notes", create=True)
        self.items = {}
        for item in self.client.all():
            if (isinstance(item, gkeepapi.node.Note) and not item.trashed
                    and not item.archived and self.label in item.labels.all()):
                self.items[item.id] = item

    def read(self):
        for key, item in self.items.items():
            yield key, checked(("# " + item.title + "\n" if item.title else "") + item.text)

    def write(self, key, note):
        body = note["body"]
        if len(body) > 19000:
            raise ValueError("Note too long for Keep")
        item = self.items[key] if key else self.client.createNote()
        if not key:
            item.labels.add(self.label)
        title, sep, rest = body.partition("\n")
        if sep and title.startswith("# ") and title[2:]:
            item.title, item.text = title[2:], rest
        else:
            item.title, item.text = "", body
        self.client.sync()
        return item.id


def exchange(provider, state, save):
    links = state.setdefault(provider.key, {})
    remote = dict(provider.read())
    local = {n["id"]: n for n in json.loads(board("list", "--json"))}
    if len(remote) > 500:
        raise ValueError("Too many notes")
    known = {link["key"] for link in links.values()}
    changes = conflicts = 0
    for uid, info in local.items():
        link = links.get(uid, {})
        key, base = link.get("key"), link.get("hash")
        if key is not None and key not in remote:
            continue  # Never propagate a removal or recreate a missing peer.
        other = digest(remote[key]) if key is not None else None
        if base and base == other and info["updated"] == link.get("updated"):
            continue
        note = json.loads(board("show", uid, "--json"))
        body = checked(note["body"])
        current = digest(body)
        if current != other:
            if current == base:
                board("merge-note", payload=dict(id=uid, body=remote[key], ifUpdated=note["updated"]))
                current = other
            elif other == base:
                if not body.strip() and key is None:
                    continue
                key = provider.write(key, note)
            else:
                print("Both edited, skipped", uid, ascii(key))
                conflicts += 1
                continue
            changes += 1
        links[uid] = dict(key=key, hash=current, updated=note["updated"])
        save()
    for key, body in remote.items():
        if key in known or not body.strip():
            continue
        uid = board("import-note", payload=dict(body=body))
        links[uid] = dict(key=key, hash=digest(body))
        save()
        changes += 1
    print("Keep" if provider.key.startswith("keep:") else "Markdown", changes, "changes,", conflicts, "conflicts")
    return conflicts


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--notify", action="store_true")
    args = parser.parse_args()
    os.umask(0o077)
    DATA.mkdir(parents=True, exist_ok=True)
    cfg = HOME / ".config/relay-notes.json"
    settings = json.loads(cfg.read_text()) if cfg.exists() else {}
    email = settings.get("keep")
    if email and Path(sys.prefix) != ENV.parent.parent:
        os.execv(ENV, [str(ENV), __file__, *sys.argv[1:]])
    with (DATA / "lock").open("w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        path = DATA / "links.json"
        state = json.loads(path.read_bytes()) if path.exists() else {}
        def save():
            atomic(path, json.dumps(state), path.read_bytes() if path.exists() else None)
        conflicts = 0
        folders = settings.get("folders", ["~/Documents/Relay Notes"])
        for folder in folders:
            conflicts += exchange(Folder(Path(folder).expanduser()), state, save)
        if email:
            conflicts += exchange(Keep(email), state, save)
        if conflicts:
            raise RuntimeError("Conflicts, run omarchy-relay-notes sync for IDs")
    if args.notify:
        subprocess.run(["notify-send", "Relay Notes", "Sync complete"])


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        # Authentication errors may contain credentials.
        message = str(exc) if type(exc) in (RuntimeError, ValueError) else type(exc).__name__
        print("Sync stopped:", message if not isinstance(exc, ValueError) else "Invalid settings or note data", file=sys.stderr)
        if "--notify" in sys.argv:
            subprocess.run(["notify-send", "Relay Notes", "Sync stopped. Run omarchy-relay-notes sync for details."])
        sys.exit(1)
