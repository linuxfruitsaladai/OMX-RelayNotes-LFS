#!/usr/bin/env bash
# omarchy:summary=Render the plugin's board to an image without the shell
# omarchy:args=[scene] [--out file.png] [--language code]
# omarchy:examples=dev/preview.sh board | dev/preview.sh write --out /tmp/write.png | dev/preview.sh style --language id

# Development preview. Runs the plugin's Board in a quickshell of its own, on
# no display, with sample notes in a data directory that is thrown away, and
# saves what it drew. The running shell is not touched and nothing appears on
# screen.
#
# Scenes:
#   home, selected, projects, compact, filters   project dashboard with synthetic tasks
#   board   notes of every kind, rendered (the default)
#   narrow  the same on a small screen
#   search  the notes a search leaves
#   write   a note open for editing
#   style   the Style sheet
#   plain   Markdown off: every note as the text it was typed as
#   empty   no notes
#   error   a notes folder the plugin refuses to use
#   dusk    the dark palette, square corners, a bigger font
#   huge    a note of the longest length, to catch a layout that stalls
#   edit    opens, types in and closes a note, and checks its text survives
#   help    the cheatsheet
#   prefix  the hint shown after the prefix key
#   keys    presses the key bindings and turns the wheel on a slider, and checks
#   showcase  the notes of the screenshots in the README
#   welcome  the notes a new installation starts with
#
# A panel is a layer-shell surface, which only the compositor can show, so
# this draws the Board the panel is built around, not the panel. The bar
# button and the panel's own load are checked with:
#   omarchy agent look plugin .

set -uo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
plugin=$(cd -- "$here/.." && pwd)

scene=board
out=""
language=""
while (( $# )); do
  case $1 in
    --out) out=${2:?--out needs a file}; shift 2 ;;
    --language) language=${2:?--language needs a code}; shift 2 ;;
    -h|--help)
      sed -n '/^# Development preview/,/^set /{/^set /!p}' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    -*) echo "dev/preview.sh: unknown option $1" >&2; exit 2 ;;
    *) scene=$1; shift ;;
  esac
done
case $scene in
  home|selected|projects|compact|filters|board|narrow|search|write|style|plain|empty|error|dusk|huge|edit|help|prefix|keys|showcase|welcome) ;;
  *) echo "dev/preview.sh: no scene '$scene'" >&2; exit 2 ;;
esac
[[ -n $out ]] || out="${TMPDIR:-/tmp}/relay-notes-$scene.png"
# A picture left from an earlier run must not pass for this one.
rm -f -- "$out"

shell=${OMARCHY_PATH:-/usr/share/omarchy}/shell
[[ -d $shell ]] || { echo "dev/preview.sh: the shell's sources are not at $shell" >&2; exit 1; }
command -v quickshell >/dev/null || { echo "dev/preview.sh: quickshell is not installed" >&2; exit 1; }

work=$(mktemp -d)
# RELAY_NOTES_PREVIEW_KEEP=1 leaves the config and its log where they are.
if [[ ${RELAY_NOTES_PREVIEW_KEEP:-0} == 1 ]]; then
  echo "dev/preview.sh: working in $work" >&2
else
  trap 'rm -rf "$work"' EXIT
fi
mkdir -p "$work/config" "$work/data"
# The scenes bring their own notes. Only "welcome" starts as a new
# installation does, with no notes file.
if [[ $scene != welcome ]]; then
  mkdir -p "$work/data/omarchy-relay-notes"
  echo '{"notes":[]}' > "$work/data/omarchy-relay-notes/notes.json"
fi
# The shell's modules, under the names the plugin imports them by.
for item in "$shell"/*; do
  [[ $(basename "$item") == shell.qml ]] || ln -s -- "$item" "$work/config/$(basename "$item")"
done
entry=$(jq -Rn --arg path "$plugin/dev/Preview.qml" '"file://" + ($path | split("/") | map(@uri) | join("/"))')
cat > "$work/config/shell.qml" <<EOF
import QtQuick
import Quickshell
ShellRoot {
  Loader { source: $entry }
}
EOF

command=(
  env
  RELAY_NOTES_SCENE=$scene RELAY_NOTES_OUT=$out
  XDG_DATA_HOME="$work/data" OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
  QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE=
)
command+=(HOME="$work")
if [[ $scene == selected || $scene == home || $scene == projects || $scene == compact || $scene == filters ]]; then
  vault="$work/Studio"
  mkdir -p "$work/.config/obsidian" "$vault/.obsidian" "$vault/Projects/Design"
  jq -n --arg path "$vault" '{vaults:{demo:{path:$path}}}' > "$work/.config/obsidian/obsidian.json"
  jq -n --arg path "$vault/Relay Notes" '{folders:[$path]}' > "$work/.config/relay-notes.json"
  cat > "$vault/Projects/Design/Field journal.md" <<'DEMO'
---
status: in progress
---
# Field journal
## Print edition
- [x] Choose the paper stock
- [x] Review cover proofs
- [x] Approve the type samples
- [ ] Confirm the first print run with the studio
- [ ] Check the index against the final page numbers
## Launch
- [ ] Photograph the sample copies in daylight
- [ ] Send the launch schedule to contributors
DEMO
  printf '%s\n' '- [x] Make a route map' '- [ ] Check the north trail' > "$vault/Projects/Trail atlas.md"
  printf '%s\n' '- [x] Organize the negatives' > "$vault/Projects/Photo archive.md"
fi
# The shell reads its language from this file when it is set.
if [[ -n $language ]]; then
  printf '%s' "$language" > "$work/language"
  command+=(OMARCHY_LANGUAGE_FILE="$work/language")
fi
command+=(timeout 40 quickshell -p "$work/config" --no-color)

# A display that is off has nothing to draw on, and a preview needs no
# display: render in software, to no output, and read the picture back.
"${command[@]}" >"$work/log" 2>&1 </dev/null &
preview_pid=$!
for _ in {1..120}; do
  # Logged from inside the preview once the picture is on disk.
  grep -q "PREVIEW_SAVED" "$work/log" 2>/dev/null && break
  kill -0 $preview_pid 2>/dev/null || break
  sleep 0.25
done
kill $preview_pid 2>/dev/null
wait $preview_pid 2>/dev/null

problems=$(grep -E "WARN|ERROR" "$work/log" | grep -vE "HYPRLAND_INSTANCE_SIGNATURE|window masks|Detected locale|ANSI_X3|toplevel-mapping|QT_QPA_PLATFORM|WARNING ---|WAYLAND_DISPLAY" | sed -E 's/^ *(WARN|ERROR)[^:]*: //' | sort -u)
if ! grep -q "PREVIEW_SAVED" "$work/log"; then
  echo "dev/preview.sh: the $scene scene did not render" >&2
  [[ -n $problems ]] && printf '%s\n' "$problems" >&2
  tail -n 25 "$work/log" | sed 's/^/  /' >&2
  exit 1
fi
if [[ -n $problems ]]; then
  echo "problems:"
  echo "$problems"
fi
grep -oE "PREVIEW_SAVED .*" "$work/log" | sed 's/^PREVIEW_SAVED //'
check=$(grep -oE "PREVIEW_CHECK .*" "$work/log" | sed 's/^PREVIEW_CHECK //')
if [[ -n $check ]]; then
  echo "$check"
  [[ $check == "edit ok" || $check == "keys ok" ]]
elif [[ $scene == edit || $scene == keys ]]; then
  echo "dev/preview.sh: the $scene check did not run" >&2
  exit 1
fi
