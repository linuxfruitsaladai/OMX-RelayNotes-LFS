#!/usr/bin/env bash
# Exercise the real service, IPC client and editor with a private read-only store.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
cleanup() {
  if [[ -n ${pid:-} ]]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi
  chmod u+w "$db" 2>/dev/null || true
  rm -rf -- "$work"
}
trap cleanup EXIT
export HOME="$work" XDG_STATE_HOME="$work/state" XDG_DATA_HOME="$work/data" XDG_RUNTIME_DIR="$work/run"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
db="$XDG_DATA_HOME/omarchy-relay-notes"
mkdir -m700 "$work/config" "$work/run"
shell=${OMARCHY_PATH:-/usr/share/omarchy}/shell
for entry in "$shell"/*; do
  if [[ ${entry##*/} != shell.qml ]]; then ln -s "$entry" "$work/config/"; fi
done
uri=$(jq -Rn --arg path "$PWD/Service.qml" '"file://" + ($path | split("/") | map(@uri) | join("/"))')
cat > "$work/config/shell.qml" <<QML
import QtQuick
import Quickshell
ShellRoot { Loader { source: $uri } }
QML
cat > "$work/ipc" <<'SH'
#!/usr/bin/env bash
LC_ALL=C.UTF-8 exec qs ipc -p "$HOME/config" call "$@"
SH
cat > "$work/editor" <<'SH'
#!/usr/bin/env bash
printf 'recover me' > "$1"
SH
chmod +x "$work/ipc" "$work/editor"
export OMARCHY_RELAY_NOTES_SHELL="$work/ipc" VISUAL="$work/editor"
cli=bin/omarchy-relay-notes
qs -p "$work/config" >"$work/log" 2>&1 &
pid=$!
for i in {1..50}; do
  if [[ -f $db/notes.json ]] && "$cli" status 2>/dev/null; then break; fi
  sleep .1
done
if ! id=$("$cli" add original); then tail -20 "$work/log"; exit 1; fi
jq -e '.notes[0].body == "original"' "$db/notes.json" >/dev/null
# Export the starting version, then simulate an edit made in Obsidian.
"$cli" sync
links="$HOME/.local/share/relay-notes/links.json"
cp "$links" "$work/confirmed"
markdown=("$HOME/Documents/Relay Notes/"*.md)
printf 'incoming' > "${markdown[0]}"
chmod 500 "$db"
if [[ -w $db ]]; then echo 'Run as a non-root user' >&2; exit 1; fi
reject() {
  if "$cli" "$@" >"$work/out" 2>"$work/error"; then echo "Unexpected success: $1"; exit 1; fi
  grep -q 'save was not confirmed' "$work/error" || { cat "$work/error"; exit 1; }
}
reject edit "$id"
recovery=$(sed -n 's/.*your text is in //p' "$work/error")
[[ $(cat "$recovery") == 'recover me' ]]
reject set "$id" changed --pin --wide
reject add rejected
reject rm "$id"
reject sync
cmp "$links" "$work/confirmed"
[[ $(cat "${markdown[0]}") == incoming ]]
jq -e '.notes[0].body == "original"' "$db/notes.json" >/dev/null
[[ $("$cli" show "$id") == original ]]
[[ $("$cli" list --json | jq length) == 1 ]]
chmod 700 "$db"
"$cli" sync
jq -e '.notes[0].body == "incoming"' "$db/notes.json" >/dev/null
[[ $("$cli" show "$id") == incoming ]]
"$cli" set "$id" changed --pin --wide
jq -e '.notes[0] | .body == "changed" and .pinned and .size == "wide"' "$db/notes.json" >/dev/null
"$cli" rm "$id"
jq -e '.notes == []' "$db/notes.json" >/dev/null
echo 'IPC persistence and recovery passed'
