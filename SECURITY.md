# Relay Notes security review · 12 December 2026

Local defensive review of the project reader, sync boundaries, credential
handling and packaged files. This is a targeted review, not certification.

## Findings and changes

- A configured folder could follow a symbolic link and an ordinary-looking
  Markdown file could be a hard link to data outside the folder. The sync
  reader now requires absolute paths without symlink components, uses
  O_NOFOLLOW on files and skips multiply linked and non-regular inputs.
  Users with linked paths should select the real directory instead.
- Sync diagnostics previously printed the account identifier or full folder
  path. Normal summaries now print only the provider type. Invalid data
  errors omit raw exception messages. Local conflict output can still show
  filenames. The user timer discards standard output.
- Project titles and task labels are untrusted. The dashboard uses plain
  text, no HTML interpretation or embedded content. It launches only a fixed
  Obsidian open URI with encoded vault ID and file path after user action.
  The local reader uses an isolated Python process with no network requests.
  It skips hidden paths, symlinks, hard links and special files. It stops at
  200 notes, 1,500 tasks, 5,000 entries or 512 KiB per file.
- The project reader has no write or sync operation. Only configured Markdown
  directories and optional Keep participate in sync. Do not manually add
  Projects to the sync configuration if it should stay local.

## Remaining risks

Project previews check local PNG headers and skip remote URLs, hidden paths, symlinks and multiply linked files. Limits are 12 MiB, 8192 pixels per side and 16 million pixels total. Qt reopens the path for display, so use trusted vaults. The preview feature does not upload images.

Omarchy plugins run with desktop user privileges. The system trusts the
local account, plugin files, vault registration, config and installed URI
handler. Filesystem checks do not defend against a malicious process racing
directory changes as the same user. Use trusted folders. Local notes and
sync metadata are plaintext. Other applications can render embedded content
differently. Review imported Markdown before opening it in other apps.

Optional Keep access uses an unofficial client with a broad master token.
The keyring protects the saved credential, but the client can fetch account
data outside the import label. All synced notes can be uploaded after opt-in.
A dedicated account limits exposure. This review used offline Keep tests
and did not exercise a real Google account. No external penetration test or
exhaustive audit of the host shell or third-party code was performed.

## Recheck

Run node --test tests/*.mjs and run python -B -m unittest discover -s tests
with the optional Keep environment. Render dev/preview.sh projects, compact
and filters with synthetic data. Validate with omarchy plugin validate .
The local pip-audit check of the nine installed Keep environment packages
reported no known vulnerabilities at review time. Repeat after upgrades.
