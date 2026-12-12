"""Interactive setup in the user's terminal. Never pass secrets on argv."""
import getpass
import json
import os
import subprocess
import sys
import warnings
from pathlib import Path

from sync import ENV, HOME, atomic

CONFIG = HOME / ".config/relay-notes.json"
GUIDE = "https://gkeepapi.readthedocs.io/en/latest/#obtaining-a-master-token"


def show_guide(topic=None):
    guide = Path(__file__).with_name("SETUP.md").read_text(encoding="utf-8")
    for section in guide.split("\n## "):
        if topic is None or section.startswith(topic):
            print(section.replace("**", "").removeprefix("# ").rstrip(), "\n")


def connect(settings):
    show_guide("Google Keep")
    try:
        import gkeepapi
    except ImportError:
        print("Keep support is missing. See the uv installation steps in README.md.")
        return False
    print(GUIDE)
    if input("Open the authentication guide in the browser? [Y/n] ").lower() != "n":
        subprocess.Popen(["xdg-open", GUIDE], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    email = input("Google email (blank to cancel): ").strip()
    if not email:
        return False
    if email.count("@") != 1 or not email.isprintable() or " " in email:
        print("Invalid email.")
        return False
    if not sys.stdin.isatty():
        return False
    warnings.simplefilter("error", getpass.GetPassWarning)
    token = getpass.getpass("Google master token (hidden): ").strip()
    if not token:
        return False
    print("Checking Google Keep access…")
    gkeepapi.Keep().authenticate(email, token)
    if input("Connected. Save to keyring and enable automatic uploads? [y/N] ").lower() != "y":
        return False
    subprocess.run(["secret-tool", "store", "--label=Relay Notes", "app", "relay-notes",
                    "account", email], input=token, text=True, check=True, timeout=90)
    settings["keep"] = email
    return True


def vault(settings):
    show_guide("Obsidian")
    registry = HOME / ".config/obsidian/obsidian.json"
    entries = json.loads(registry.read_text())["vaults"] if registry.exists() else {}
    paths = [Path(v["path"]) for v in entries.values() if (Path(v["path"]) / ".obsidian").is_dir()]
    if not paths:
        print("No registered vault found. Open your vault in Obsidian, then try V again.")
        return False
    for i, path in enumerate(paths, 1):
        print(i, path)
    choice = input("Vault number (blank to cancel): ")
    if not choice.isdecimal() or not 1 <= int(choice) <= len(paths):
        return False
    folder = paths[int(choice) - 1] / "Relay Notes"
    if folder.is_symlink():
        raise ValueError()
    print("Replace Markdown destinations with", folder)
    print("This exchanges all board notes and top-level Markdown files here with connected services.")
    if input("Continue? [y/N] ").lower() != "y":
        return False
    folder.mkdir(exist_ok=True, mode=0o700)
    settings["folders"] = [str(folder)]
    return True


def main():
    os.umask(0o077)
    if "--guide" in sys.argv:
        show_guide()
        return
    previous = CONFIG.read_bytes() if CONFIG.exists() else None
    settings = json.loads(previous) if previous is not None else {}
    print("Relay Notes  /  Connections\n")
    print("Markdown    ", ", ".join(settings.get("folders", ["~/Documents/Relay Notes"])))
    print("Google Keep ", settings.get("keep", "Disconnected"))
    print("\nEnter  Sync now    G  Connect Google Keep    V  Choose Obsidian vault")
    print("H      Read setup guide and troubleshooting")
    print("D      Disconnect Keep and forget keyring token    Q  Quit")
    action = "g" if "--google" in sys.argv else input("\nChoice: ").strip().lower()
    old = settings.get("keep")
    if action == "h":
        show_guide()
        return
    if action == "g":
        if not connect(settings):
            return
    elif action == "v":
        if not vault(settings):
            return
    elif action == "d" and old:
        del settings["keep"]
    elif action:
        return
    if action:
        atomic(CONFIG, json.dumps(settings, indent=2) + "\n", previous)
        print("Settings saved.")
        if old and old != settings.get("keep"):
            subprocess.run(["secret-tool", "clear", "app", "relay-notes", "account", old], check=True)
    subprocess.run([sys.executable, str(Path(__file__).with_name("sync.py"))], check=True)


if __name__ == "__main__":
    if Path(sys.prefix) != ENV.parent.parent and ENV.exists():
        os.execv(ENV, [str(ENV), __file__, *sys.argv[1:]])
    try:
        main()
    except (KeyboardInterrupt, EOFError):
        sys.exit(1)
    except Exception as exc:
        print("Setup stopped:", type(exc).__name__, "— check account access, network and desktop keyring.")
    if sys.stdin.isatty() and "--guide" not in sys.argv:
        input("\nPress Enter to close.")
