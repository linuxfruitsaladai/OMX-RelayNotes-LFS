# Connect your notes

Right-click the Relay Notes icon in the bar. The **Markdown** line shows the
folder currently in use. **Google Keep** shows the configured account or
“Disconnected”. You can use Obsidian on its own.

## Obsidian · V

A vault is a folder of notes. Relay Notes reads and writes Markdown files on
this computer. You need no Obsidian login, API key or paid Sync subscription.

1. Open your vault in Obsidian once. If it is missing, click the vault name,
   choose Manage vaults, then Open folder as vault. Pick the vault root.
2. Right-click Relay Notes, press V and Enter, then enter the vault number.
   Review the path before confirming. This replaces the previous folder
   selection. Files in the old folder stay there.
3. In Obsidian, look for Relay Notes inside your vault. Only visible .md files
   directly inside that folder are exchanged. Other folders are left alone.
   Existing board notes are copied in. Start with an empty subfolder if possible.

Try it with a harmless note. Create “Sync test” on the board. Right-click the
bar icon and press Enter to sync. Open the matching file in Obsidian, add a
line, save and sync again. Check the new line on the board. With the timer
enabled you can also wait about a minute between changes.

Keep filenames stable. Renaming can create duplicates. Deleting on one side
does not delete the other copy. If both copies change, sync skips that note.
Compare the two versions, save the same merged text in both and sync again.

## Google Keep · G

Optional. Connecting uploads the entire board, including notes imported from
Obsidian's Relay Notes folder. A label controls imports, not account access.
The unofficial gkeepapi client reads the account's Keep data into memory.
Its master token can grant access beyond Keep. Prefer a dedicated account.
You can leave Google disconnected and continue using local Markdown.

1. Right-click Relay Notes, press G and Enter, then press Enter to open the
   gkeepapi guide at “Obtaining a Master Token”. The guide opens in a browser.
   Opening it does not connect your account.
2. Read the linked gpsoauth instructions before deciding whether to proceed.
   The client guide describes the exchange from a temporary OAuth credential
   to a master token. Relay Notes needs the final master token. A Google
   password, app password, browser cookie or temporary code will not work.
   Avoid third-party token generators. If unsure, cancel with Ctrl+C.
3. Return to the local terminal. Enter the matching Google email, then enter
   the master token at the hidden prompt. Nothing appears as you type.
   Never put credentials in chat, screenshots, shell commands or config files.
4. Relay Notes checks access first. Only approve saving if you want all board
   notes uploaded. The desktop keyring stores the token for future sessions.
   The first sync starts immediately. Keep the keyring unlocked for later syncs.

Check Google Keep for the Relay Notes label after syncing a test note. To
import an existing note, add that label to an active text note in Keep.
Archived notes, trash, native lists and attachments are skipped. Sync twice
to carry a Keep edit through the board to Obsidian.

If login fails, check the email, token type, connection and desktop keyring.
Never send the token with a bug report. Use D to disconnect and remove the
local keyring entry. This leaves uploaded notes in Keep and does not revoke
Google sessions. If a token leaks, review your Google account security and
sign out affected sessions.

## References

- [Managing Obsidian vaults](https://help.obsidian.md/manage-vaults)
- [gkeepapi authentication guide](https://gkeepapi.readthedocs.io/en/latest/#obtaining-a-master-token)
- [Google account sessions](https://support.google.com/accounts/answer/3067630)
