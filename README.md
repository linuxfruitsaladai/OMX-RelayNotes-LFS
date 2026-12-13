<p align="center">
  <img src="assets/relay-banner.png" alt="A peach passes a checked sticky note to a lime racing across a keyboard" width="100%">
</p>

<h1 align="center">🥗🍑 OMX-RelayNotes-LFS</h1>
<p align="center">
  <b>You wrote it down. The lime has it now.</b><br>
  Markdown sticky notes and unfinished Obsidian tasks, one click from your Omarchy bar.<br>
  <sub>Quattro · <code>lfs.relay-notes</code> · MIT · freshly tossed by <b>LinuxFruitSalad-HAZK</b></sub>
</p>

<p align="center">
  <a href="#install">Install</a> · <a href="#showcase">Watch the relay</a> · <a href="SETUP.md">Connect a vault</a> · <a href="#key-bindings">Keys</a> · <a href="SECURITY.md">Privacy</a> · <a href="#remove">Remove</a>
</p>

### 🧪 What's in the fruit bowl?

```toml
# Today's tasting menu
peach = "A stack of sticky notes with real Markdown checkboxes"
lime  = "A project runner carrying your next two unfinished tasks"
plum  = "Obsidian vault on disk, no login required"
jam   = "Whatever you were doing before you opened 47 tabs"
```

## Install

Requires Omarchy Quattro, Bash, Python 3.10+, jq and a Nerd Font.
Review the [security notes](SECURITY.md) before installing. Plugins run with
your desktop permissions. The board works offline with no account.

```bash
omarchy plugin add https://github.com/linuxfruitsaladai/OMX-RelayNotes-LFS --enable
```

If you used the development build, disable it and stop its sync timer first.
Both editions share the board database. Use one at a time.

| Action | Result |
| --- | --- |
| Left-click the bar icon | Open the project cards and sticky notes |
| Middle-click | Start a note |
| Right-click, then V | Pick an existing Obsidian vault |
| Click a project or press P | See pending and completed tasks |
| Right-click, then H | Read the [connection guide](SETUP.md) |

Obsidian is optional. On opening, Relay Notes reads project summaries from
the connected vault. Editing a task opens its source in Obsidian. The
separate Markdown sync folder exchanges whole notes on request or by timer.
Google Keep is optional and unofficial. Read [what gets uploaded](#optional-google-keep)
before enabling it.

## Showcase

### 🍊 The midnight marmalade incident

Three boxes ticked, four to go, and the labels still aren’t printed. Click
**Midnight marmalade** to see what’s left. Use the arrows beside the jar to flip through the PNGs embedded in the project note. Switch between **Pending**, **Done**
and **All**. **Open in Obsidian** takes you straight to the source note.

![Board opens Midnight marmalade, flips through its PNG gallery, cycles through its task filters and switches to Orchard map](assets/project-relay.gif)

<details>
<summary>Prefer stills? Open the board and project views</summary>

![Home with pixel-art covers of a marmalade jar, a lime and a peach above the sticky notes](preview.webp)
![Midnight marmalade with gallery arrows and the pending task list](assets/projects.webp)

</details>

### 🍋‍🟩 Find the lime. 🎨 Change the lighting.

<table>
<tr>
<td width="50%"><img src="assets/find-the-lime.gif" alt="Typing lime filters eight sticky notes down to three matches"></td>
<td width="50%"><img src="assets/fruit-punch.gif" alt="The same board in Pastel, Paper, Vivid and Dusk palettes"></td>
</tr>
<tr>
<td><b>Lost in the produce aisle?</b> Press <kbd>/</kbd> and type <code>lime</code>. Eight notes become three. The lime has an alibi.</td>
<td><b>Four servings of the same board.</b> Choose Pastel, Paper, Vivid or Dusk in Settings. Your notes keep their words.</td>
</tr>
</table>

### 🥝 Pocket tour

<table>
<tr>
<td width="36%" rowspan="2"><img src="assets/compact.webp" alt="Narrow project view with the project strip above the tasks"><br><b>Small screen?</b> Projects slide into a row above your tasks.</td>
<td width="64%"><img src="assets/write.webp" alt="Editing Markdown source on a yellow note"><br><b>Write it down.</b> Middle-click the bar icon to catch a thought before it escapes.</td>
</tr>
<tr>
<td><img src="assets/help.webp" alt="Keyboard shortcut sheet over the board"><br><b>Forget the shortcut?</b> Press <kbd>?</kbd> for the cheat sheet.</td>
</tr>
</table>

The demos use sample notes and staged UI states. Your vault stays out of the photos.

## Remove

If you enabled the timer, stop it first. Disconnect Keep with **D** in the
right-click menu before removing the plugin. Remove optional integrations
while the plugin is still installed.

```bash
systemctl --user disable --now relay-notes.timer  # only if installed
~/.config/omarchy/plugins/lfs.relay-notes/bin/omarchy-relay-notes unsetup
omarchy plugin remove lfs.relay-notes
```

If you copied the timer units, remove those two files from
`~/.config/systemd/user/` and run `systemctl --user daemon-reload`.
Removal keeps notes, vault files, settings and sync history. See
[Your data](#your-data). The optional Python environment lives at
`~/.local/share/relay-notes-env`.

## Obsidian projects

**Give your project a cover.** Embed `![[Cover.png]]` beside the note or use `![Sketch](Attachments/Sketch.png)` from the vault root. The first local PNG appears on the home card. Open the project and use the image arrows to browse the rest. For images in another folder, include the folder path.

The opening page shows project cards above sticky notes. Each previews up to two pending tasks. Click a card to open its full task list. Use the arrows for more projects. Searching sticky notes temporarily hides the cards.

Choose **Projects** or press **P** on the board. Each Markdown file in the
connected vault’s Projects folder, including subfolders, appears as a project.
The title comes from its first H1 or filename. A simple status field in YAML
front matter appears next to the folder name. Write tasks with standard
Markdown checkboxes. Fenced examples are ignored.

- Up and Down select a project. Left and Right switch Pending, Done and All.
- Enter opens the selected file in Obsidian. Change checkboxes there.
- Reopen Projects or press Refresh to reload. Escape returns to notes.
- If the list is empty, right-click the bar icon, choose V and select a vault.
  Create a Projects folder alongside Relay Notes in that vault.

The dashboard reads the first matching registered vault. It never imports
project tasks to the board database. Keep the Projects tree separate from
configured sync folders. See [security review](SECURITY.md) for limits.

## Markdown sync

In Obsidian choose **Open folder as vault** and select **~/Documents/Relay Notes**. Or use the same folder in [QOwnNotes](https://www.qownnotes.org/) or [Markor](https://github.com/gsantner/markor) via a shared folder. [Syncthing](https://syncthing.net/) can replicate this Markdown folder across devices. These are free, open-source alternatives. For a Logseq file graph use a dedicated pages folder. Only ordinary Markdown is exchanged. App-specific properties, renames and links have no special handling.

To change destinations create `~/.config/relay-notes.json`. Example for a dedicated subfolder inside an existing vault:

```json
{"folders":["~/Documents/My Vault/Relay Notes"]}
```

**Every connected destination shares the entire board.** Only top-level non-hidden .md files are read. Start with an empty dedicated folder. Never point this at a whole existing vault unless you want its notes imported and shared. Each provider runs in order, so changes may take a second pass to reach earlier destinations. The board supports 500 notes of up to 20,000 UTF-16 units each. Pin, color and layout stay local. Filenames remain stable after creation. Missing peers are skipped. Renaming a file imports a new note. Deletions never propagate. If both versions change, merge them manually so both texts match and sync again. Back up the Markdown, board database and `~/.local/share/relay-notes/links.json` together. Losing the mapping can create duplicates.

## Optional Google Keep

Google's [official API](https://developers.google.com/workspace/keep/api/reference/rest/v1/notes) lacks text updates. This integration uses [gkeepapi](https://gkeepapi.readthedocs.io/en/latest/) 0.17.1, an unofficial client. It may stop working. Its master token is sensitive and the client fetches the account's Keep data into memory. Use a dedicated account if possible. Do not paste tokens into chat or config files.

Run `omarchy-relay-notes login` or right-click the bar icon and press G. Follow the guide for a Google master token. The hidden prompt verifies access before asking to store the token in the desktop keyring. Approving enables automatic upload of the whole board. The user timer resumes sync after desktop login when the keyring unlocks. Use D to disconnect.

Run `omarchy-relay-notes sync`. New uploads receive the **Relay Notes** label. Apply that label to existing Keep text notes to import them. Archived, trashed and native list notes are skipped. A leading Markdown heading followed by a newline becomes the Keep title. Limit uploads to 19,000 characters. No attachments are transferred.

## Optional sync tools

Right-click and press Enter to sync manually. The optional timer runs about
once a minute while logged in, even with the board closed. Set up the target
folder first. Run these commands only to enable automatic sync.

```bash
mkdir -p ~/.config/systemd/user
cp -i ~/.config/omarchy/plugins/lfs.relay-notes/systemd/relay-notes.{service,timer} ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now relay-notes.timer
```

For Keep only, install uv, secret-tool (libsecret), xdg-open and an unlocked
Secret Service keyring. Install the Python client before using **G**.

```bash
uv venv ~/.local/share/relay-notes-env
uv pip install --python ~/.local/share/relay-notes-env/bin/python gkeepapi==0.17.1
```

The sync configuration lives in `~/.config/relay-notes.json`. Run
`journalctl --user -u relay-notes.service -n 10` to inspect timer failures.
For manual commands on your PATH enable the CLI in Settings.

## Set up

Open Settings → Integrations to install the CLI, agent skill or keyboard shortcut individually.

| Extra | What you get | What it changes |
| --- | --- | --- |
| Command line | `omarchy-relay-notes` in any terminal | Creates one link, `~/.local/bin/omarchy-relay-notes` |
| Agent skill | Your coding agent knows your notes | Creates a link named `relay-notes` in `~/.agents/skills`, and in the `skills` folder of Claude Code, Codex and Pi if you have them |
| Keyboard shortcut | `SUPER + ALT + N` opens the board | Adds three marked lines to `~/.config/hypr/bindings.lua`, after copying it to `bindings.lua.relay-notes.bak` |

The same from a terminal, for all three or only those you name (`cli`, `skill`, `keybinding`):

```bash
notes=~/.config/omarchy/plugins/lfs.relay-notes/bin/omarchy-relay-notes
$notes setup cli skill
$notes setup-status
$notes unsetup skill
```

A file, skill or shortcut that is already there and was not made by this plugin is never replaced. **Remove** and `unsetup` take out only what setup put in.

### Agent skill

With the skill installed, just ask. If your agent does not see it, start a new session. For an agent that does not load skills from these folders, point it at `skills/relay-notes/SKILL.md`.

The skill is a set of instructions, not a restriction: an agent that can run commands as you can read and change every note.

### Keyboard shortcut

The shortcut is `SUPER + ALT + N`, listed with your other bindings under `SUPER + K`. If something else uses it, nothing is changed; add a binding with a free shortcut to `~/.config/hypr/bindings.lua` yourself:

```lua
o.bind("SUPER + SHIFT + M", "Relay Notes", "omarchy-shell shell toggle lfs.relay-notes")
```

## Command line

Everything an agent can do, you and your scripts can do too. The command ships inside the plugin; [setup](#set-up) puts it on your `PATH`.

```bash
omarchy-relay-notes add "Buy milk" --color pink
git log --oneline -5 | omarchy-relay-notes add --pin
id=$(omarchy-relay-notes add "# Today")
omarchy-relay-notes append "$id" "- [ ] Call the bank"
omarchy-relay-notes search release
omarchy-relay-notes list --json | jq -r '.[] | select(.pinned) | .id'
omarchy-relay-notes show "$id" > today.md
```

### Commands

```text
omarchy-relay-notes list [--json]               Every note: id, color and first line
omarchy-relay-notes search <words> [--json]     The notes that hold every one of the words
omarchy-relay-notes show <id> [--json]          One note's Markdown
omarchy-relay-notes add [text] [options]        A new note; text may come from a pipe
omarchy-relay-notes set <id> [text] [options]   Change a note
omarchy-relay-notes append <id> <text>          Add lines to the end of a note
omarchy-relay-notes edit <id>                   Edit a note in $VISUAL or $EDITOR
omarchy-relay-notes pin <id> | unpin <id>       Keep a note at the top, or let it go
omarchy-relay-notes rm <id>...                  Delete notes
omarchy-relay-notes open [id] | close | toggle  Control the board
omarchy-relay-notes status                      Whether the plugin is running
omarchy-relay-notes setup | unsetup [name]...   Add or remove the integrations
omarchy-relay-notes setup-status [--json]
```

Options of `add` and `set`:

| Option | Meaning |
| --- | --- |
| `-c`, `--color <name>` | `yellow`, `pink`, `blue`, `green`, `orange`, `purple`, `gray`, `charcoal` |
| `-p`, `--pin` / `--unpin` | Pin to the top, or not |
| `-w`, `--wide` / `--narrow` | Span two columns, or one |
| `-o`, `--open` | Bring the note up on the board |
| `-` | Read the text from standard input |

An id can be shortened to any start of it that only one note has. `list` gives the first line of each note; `show` gives the whole text. The command talks to the running shell, so the shell must be up and the plugin enabled.

The command hands a note's text to the shell in a file in `$XDG_RUNTIME_DIR` that only you can read, never as an argument of another process. Text you type as an argument of the command itself can be seen by other programs while it runs, so pipe anything private.

## Using the board

Using Barcraft? Click the Relay Notes widget to open the same board on that screen. The background service keeps a single copy of your notes.

| Action | How |
| --- | --- |
| Open the board | Click the bar icon |
| Close it | `Esc`, the close button, or click an empty spot |
| New note | **New note**, or middle-click the bar icon |
| Edit a note | Click its text |
| Finish editing | `Esc`, or click elsewhere |
| Tick a task | Click its checkbox |
| Find a note | Type in the search field: the notes with every word stay |
| See the key bindings | The round **?** button |

Hover a note for its buttons: pin, color, wide or narrow, show the source and delete. While you edit, they change to bold, italic, checklist, bullet list and code.

To move a note, hover it, then hold the four-arrow handle in its top right corner and drag. The outline shows where the note will land, and `Esc` puts it back. Each note goes under the shortest column, so you are choosing its turn in the order rather than a free position. Pinned notes move among themselves, and so do the others. A search hides the handle: clear it to move notes.

Notes are saved as you type. A note holds up to 20,000 characters, and the board up to 500 notes.

## Key bindings

Press the prefix, `CTRL + SPACE`, release it, then press one key, as in Herdr or tmux. While it waits, a strip at the bottom of the screen shows the choices you need most: `c` new note, `/` search, `s` settings, `?` cheatsheet and `esc` to cancel.

The prefix works while you are writing too, so you can pin or recolor a note without leaving it. "The note" is the one being written, or the one selected on the board.

| After the prefix | Does |
| --- | --- |
| `c` | New note |
| `/` | Search |
| `e` | Edit the note, or finish |
| `p` | Pin or unpin it |
| `z` | Wide or narrow |
| `m` | Show its source or the rendered note |
| `1` … `8` | Color: yellow, pink, blue, green, orange, purple, gray, charcoal |
| `x` | Delete it; press `x` again to confirm |
| `s` | Settings |
| `?` | Cheatsheet |
| `q` | Close the board |
| `Esc` | Cancel |

Without the prefix:

| On the board | Does |
| --- | --- |
| Arrow keys or `h` `j` `k` `l` | Select a note |
| `Enter` | Edit it |
| `Alt+Shift` with an arrow key or `h` `j` `k` `l` | Move the note that way, also while writing |
| `/` or `Ctrl+F` | Search |
| `Ctrl+N` | New note |
| `Delete` or `x`, twice | Delete it |
| `?` | Cheatsheet |
| `Esc` | Back, or close |

| While writing | Does |
| --- | --- |
| `Ctrl+B` | Bold |
| `Ctrl+I` | Italic |
| `Ctrl+E` or `Esc` | Finish |

You do not have to remember any of it: `CTRL + SPACE` then `?`, or the **?** button, shows the whole list in a cheatsheet over the board.

To open and close the board from anywhere, set up the `SUPER + ALT + N` [shortcut](#keyboard-shortcut).

### Another prefix

Add `prefix` to the widget's entry in `~/.config/omarchy/shell.json`. It needs `ctrl` or `alt`, with a letter, a digit or `space`:

```json
{ "id": "lfs.relay-notes", "prefix": "ctrl+b" }
```

The prefix takes the place of whatever that combination did while writing: with `ctrl+b`, bold is left to its button.

## Markdown

Type this in a note:

````markdown
# Release sync
**Decided:** ship on *Friday*.

- [x] Freeze features
- [ ] Write the changelog
- [ ] ~~Wait for next week~~

> Done is better than perfect.

| Service | Port |
| --- | --- |
| web | 3000 |

```bash
make release
```

Notes live at [omarchy.org](https://omarchy.org).
````

Click elsewhere and it is rendered, with boxes you can tick. Raw HTML and images are not rendered: they stay as the text you typed. Only `http` and `https` links open, and only when clicked. To see every note as typed, turn **Render Markdown** off in the settings.

## Settings

![Settings with a live sample note, palette options and integration controls](assets/style.webp)

Press the settings button on the board, or `CTRL + SPACE` then `s`. A sample note shows each change as you make it:

- **Colors:** the Pastel, Paper, Vivid and Dusk palettes, your own background and text color for any of the eight note colors, the color new notes get, or one color for all.
- **Text:** font, size, and Markdown rendered or as typed.
- **Notes and board:** corner rounding, shadow and how see-through the board is.
- **Integrations:** install or remove the command line, the agent skill and the keyboard shortcut.

Changes apply at once. The sliders change only when clicked or dragged, never by scrolling past them. Settings are saved with the widget's entry in `~/.config/omarchy/shell.json`:

| Setting | Key | Default |
| --- | --- | --- |
| Color preset: `pastel`, `paper`, `vivid`, `dusk` | `palette` | `pastel` |
| Your own paper and text colors | `colors` | `{}` |
| Color of new notes; `auto` takes the colors in turn | `defaultColor` | `auto` |
| One color for every note | `singleColor` | `false` |
| Font; empty is a sans-serif font of your system | `fontFamily` | `""` |
| Text size, 10 to 28; 0 is the default size | `fontSize` | `0` |
| Render Markdown | `markdown` | `true` |
| Corner rounding, 0 to 24; -1 follows the theme | `cornerRadius` | `14` |
| Shadow, 0 to 0.6 | `shadow` | `0.18` |
| How solid the board's background is, 0.2 to 1 | `backdrop` | `0.72` |
| [Prefix](#another-prefix) of the key bindings; not on the settings view | `prefix` | `ctrl+space` |

To change one by hand, add it to the entry:

```json
{ "id": "lfs.relay-notes", "palette": "dusk", "fontSize": 14 }
```

Code in a rendered note keeps the system monospace font.

## Your data

CLI and sync mutations wait for the atomic file write to succeed. If a save
fails, the CLI reports an error and sync leaves the failed note’s last confirmed
mapping intact. The editor prints the path of the private recovery file under
`$XDG_STATE_HOME/omarchy-relay-notes/recovery` (default
`~/.local/state/omarchy-relay-notes/recovery`). Copy any needed text back
after fixing disk space or permissions. Remove recovered files when finished.
A missing reply can mean the write succeeded but its confirmation was lost.
Check the board before retrying an append or add.

Notes are in `$XDG_DATA_HOME/omarchy-relay-notes/notes.json`, which is `~/.local/share/omarchy-relay-notes/notes.json` unless you changed it. The folder is readable by your user only (`0700`) and the file too (`0600`). Both have to be real: if the folder or the file is a symbolic link, the plugin leaves it alone and says so. They are not encrypted, and any program running as your user can read and change notes, either from the file or through the shell's IPC, so do not keep passwords in them.

If the file cannot be read as notes, or is not safely yours, the board says why and leaves it untouched.

## Requirements

- Omarchy with the Quickshell-based shell (developed and tested on 4.6)
- `jq` and `omarchy-shell`, both part of Omarchy, for the command line
- A Nerd Font for the icons, which Omarchy installs
- For the AI features, a coding agent of your choice. The plugin includes no model and needs no API key

### Older computers

The board is built the first time you open it and kept for the next time, and a note's buttons are built when you first use them. The part most worth turning down is the blur behind the board: set **Board background** to 100% in the settings and no blur is asked for.



## Development

Run `node --test tests/*.mjs` with Node 22+, Bash and jq. Run
`python3 -B -m unittest discover -s tests` with the Keep dependency installed.
Keep tests use an offline account simulation.
Run `bash tests/ipc-storage.sh` as a regular user on Omarchy to check
save failures and retries in an isolated, offscreen Quickshell session. On Omarchy run
`omarchy plugin validate "$PWD"` and `bash dev/preview.sh home` to render sample data.

## 🥗 Also in the bowl

[GitHUD](https://github.com/linuxfruitsaladai/OMX-GitHUD-LFS) watches the repo.
[Network SF](https://github.com/linuxfruitsaladai/OMX-NetworkSF-LFS) finds out who ate the bandwidth.
[LockScreen](https://github.com/linuxfruitsaladai/OMX-LockScreen-LFS) guards the leftovers.

## License and credits

MIT. Adapted from [Pribadi Notes](https://github.com/charismapribadi/omarchy-pribadi-notes)
by Charisma Pribadi. See [credits](CREDITS.md) and [license](LICENSE).
