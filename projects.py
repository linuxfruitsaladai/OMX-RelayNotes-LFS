"""Local, read-only projection of the connected vault's Projects folder."""
import json
import os
import re
import stat
import struct
from pathlib import Path
from urllib.parse import quote, unquote

TASK = re.compile(r"^\s*(?:[-+*]|\d+[.)])\s+\[([ xX])\]\s+(.+)")
FENCE = re.compile(r"^\s*(`{3,}|~{3,})")
LINK = re.compile(r"\[([^\]]{1,250})\]\([^)]*\)")


EMBED = re.compile(
    r"!\[\[([^\]\n|]+?\.png)(?:\|[^\]\n]*)?\]\]|"
    r"!\[[^\]\n]*\]\(<?([^>\n]+?\.png)>?\)", re.I)


def local_png(vault, note, target):
    """Resolve local embeds without giving QML arbitrary URLs or linked files."""
    if len(target) > 900:
        return None
    name = unquote(target)
    if not name.isprintable() or ":" in name or name.startswith("/") or "\\" in name:
        return None
    for base in (note.parent, vault):
        path = Path(os.path.normpath(base / name))
        if not path.is_relative_to(vault) or any(
                part.startswith(".") for part in path.relative_to(vault).parts):
            continue
        try:
            if path.resolve(strict=True) != path:
                continue
            with os.fdopen(os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK), "rb") as f:
                info = os.fstat(f.fileno())
                if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1 or info.st_size > 12582912:
                    continue
                header = f.read(24)
            if len(header) != 24 or header[:16] != b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR":
                continue
            w, h = struct.unpack(">II", header[16:])
            if 0 < w <= 8192 and 0 < h <= 8192 and w*h <= 16000000:
                return path.as_uri()
        except (OSError, RuntimeError):
            continue
    return None


def parse(text, path):
    title, status, section, fence = "", "", "", ""
    tasks = []
    embeds = []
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
        if not fence and len(embeds) < 16 and "![" in line:
            for match in EMBED.finditer(line[:2048]):
                embeds.append(match[1] or match[2])
                if len(embeds) >= 16:
                    break
    return dict(embeds=embeds, title=(title or path.stem)[:100], status=status, tasks=tasks,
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
            images = []
            for target in item.pop("embeds"):
                uri = local_png(vault, path, target)
                if uri and uri not in images:
                    images.append(uri)
            item["images"] = images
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
