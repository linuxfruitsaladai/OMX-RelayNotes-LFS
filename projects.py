"""Local, read-only projection of the connected vault's Projects folder."""
import json
import os
import re
import stat
from pathlib import Path
from urllib.parse import quote

TASK = re.compile(r"^\s*(?:[-+*]|\d+[.)])\s+\[([ xX])\]\s+(.+)")
FENCE = re.compile(r"^\s*(`{3,}|~{3,})")
LINK = re.compile(r"\[([^\]]{1,250})\]\([^)]*\)")


def parse(text, path):
    title, status, section, fence = "", "", "", ""
    tasks = []
    front = text.startswith("---\n")
    for i, line in enumerate(text.splitlines()):
        if front:
            if i and line.strip() == "---":
                front = False
            elif line.startswith("status:"):
                status = line[7:].strip()[:40]
            continue
        match = FENCE.match(line)
        if fence:
            if line.strip().startswith(fence) and not line.strip().strip(fence[0]):
                fence = ""
        elif match:
            fence = match[1]
        elif line.startswith("# ") and not title:
            title = line[2:].strip()
        elif line.startswith("##"):
            section = line.lstrip("# ").strip()[:70]
        elif task := TASK.match(line):
            label = LINK.sub(r"\1", task[2][:600])
            tasks.append(dict(done=task[1] != " ", label=label[:320], section=section))
    return dict(title=(title or path.stem)[:100], status=status, tasks=tasks,
                pending=sum(not t["done"] for t in tasks))


def scan(vault, vault_id):
    root = vault / "Projects"
    if root.is_symlink() or not root.is_dir():
        return []
    result = []
    remaining = 0
    for directory, dirs, files, fd in os.fwalk(root, follow_symlinks=False):
        dirs[:] = sorted(d for d in dirs if not d.startswith("."))
        remaining += len(files) + len(dirs)
        if remaining > 5000:
            raise ValueError()
        for name in sorted(files):
            if name.startswith(".") or not name.lower().endswith(".md"):
                continue
            path = Path(directory) / name
            rel = path.relative_to(vault)
            if len(str(rel)) > 900 or not str(rel).isprintable():
                continue
            info = os.stat(name, dir_fd=fd, follow_symlinks=False)
            if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
                continue
            with os.fdopen(os.open(name, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK,
                                   dir_fd=fd), "rb") as stream:
                data = stream.read(524289)
            if len(data) > 524288 or len(result) >= 200:
                raise ValueError()
            item = parse(data.decode("utf-8-sig").replace("\r\n", "\n"), path)
            item.update(group=str(rel.parent), uri="obsidian://open?vault=" + quote(vault_id, safe="")
                        + "&file=" + quote(str(rel), safe=""))
            result.append(item)
            if sum(len(p["tasks"]) for p in result) > 1500:
                raise ValueError()
    return sorted(result, key=lambda p: (-p["pending"], p["title"].casefold()))


def load(home):
    config = home / ".config/relay-notes.json"
    registry = home / ".config/obsidian/obsidian.json"
    if not config.exists() or not registry.exists():
        return {"error": "connect"}
    folders = json.loads(config.read_bytes()).get("folders", [])
    for key, entry in json.loads(registry.read_bytes())["vaults"].items():
        vault = Path(entry["path"])
        if any(Path(f).expanduser().parent == vault for f in folders):
            if not vault.is_absolute() or vault.is_symlink() or not (vault / ".obsidian").is_dir():
                continue
            return dict(vault=vault.name, projects=scan(vault, key))
    return {"error": "connect"}


if __name__ == "__main__":
    try:
        print(json.dumps(load(Path.home()), ensure_ascii=False))
    except (OSError, ValueError, TypeError, KeyError):
        print('{"error":"failed"}')
