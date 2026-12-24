# Audio Tagger

[![Language: Blood v0.0.21](https://img.shields.io/badge/Blood-v0.0.21-2563eb)](https://github.com/anomalyco/blood)
[![Platform: macOS · Linux · Windows](https://img.shields.io/badge/Platform-macOS%20%C2%B7%20Linux%20%C2%B7%20Windows-334155)](#build--install)
[![License: MIT](https://img.shields.io/badge/License-MIT-16a34a)](LICENSE)

> **A fast, native desktop tagger for opening audio files, correcting their metadata and artwork, and saving with confidence.**

Built in **[Blood](https://github.com/anomalyco/blood) (`v0.0.21`)** with Blood's native GPU UI stack (`Metal` on macOS, `Vulkan` on Linux, `D3D12` on Windows) — single `~2.7 MB` self-contained native binary with zero Electron, zero library import wall, and zero silent file renames.

![Audio Tagger — Dark Mode](docs/screenshots/desktop-dark.png)

---

## Screenshots

| Light Mode | Spotlight Command Palette (`⌘K`) |
| :---: | :---: |
| ![Light Mode](docs/screenshots/desktop-light.png) | ![Command Palette](docs/screenshots/command-palette.png) |

| Pending Changes Diff Drawer | Multi-Selection & Stacked Covers |
| :---: | :---: |
| ![Pending Changes Diff Drawer](docs/screenshots/diff-drawer.png) | ![Multi-Selection](docs/screenshots/multi-select.png) |

---

## Highlights

- **Non-destructive selective writes:** Only touched fields are patched. Unknown/vendor metadata (Serato/Rekordbox/MixedInKey markers, iTunes `iTunNORM`/`iTunSMPB` `COMM` frames, ReplayGain, MusicBrainz IDs, freeform `----` atoms, custom frames, and non-front embedded pictures) is preserved byte-for-byte.
- **Safe 10-step atomic save pipeline:** Verifies `(dev, inode, size, mtime)` before reading and before committing, refuses hard links (`nlink > 1`) and symlinks (`nofollow`), writes to an exclusive sibling temp file, fsyncs data and parent directory, reparses & validates before atomic rename, and performs **zero disk writes** on no-ops.
- **Zero silent cloud hydration:** Detects macOS dataless cloud placeholders (`SF_DATALESS`) without reading file contents; browsing, searching, sorting, and selecting cloud-only files never triggers downloads until you click **Download & Load**.
- **Built for 2,000+ track libraries:** Streaming header-only `pread` loading (zero audio payload bytes read on open), virtualized `ui.VList` track table, zero-copy cover-art cache lookups, and deferred thumbnail decoding during active scrolling.
- **Multi-select & batch workflows:** Explicit 5-state fields (`Shared`, `AllEmpty`, `MixedPartial`, `MixedDifferent`, `StagedRemoval`) with **Restore individual**, **Clear all**, and **Revert**; frozen before/after previews for **Auto-number (1/N)**, **Trim Whitespace**, and Unicode-aware **Title Case** (preserving repeated `ARTIST` values); Undo/Redo preserved across saves.
- **Native OS integration:** macOS `.app` bundle supporting **Finder Right-Click → Open With → Audio Tagger** and Dock drops (cold & warm launch), in-app right-click track context menu, `⌘V`/`Ctrl+V` clipboard file & image paste, Dock badge counter, tabular numerals, Dark/Light mode, reduced motion, and VoiceOver announcements.

---

## Format Support

| Format | Standard | Support | Preserved Details |
|---|---|---|---|
| **FLAC** | Native `VORBIS_COMMENT` + `PICTURE` (RFC 9639) | Read / Write | Never writes ID3 into FLAC; preserves vendor string, repeated keys, `SEEKTABLE`/`CUESHEET`/`APPLICATION`, non-front pictures |
| **MP3** | ID3v2.3 / ID3v2.4 | Read / Write | Preserves v2.3 (UTF-16 BOM) / v2.4 (UTF-8), `GEOB`/`PRIV`/`TXXX`, iTunes `COMM`, non-front `APIC`, trailing ID3v1/APEv2, Xing/Info VBR duration |
| **M4A / MP4 / ALAC** | ISO BMFF (`moov.udta.meta.ilst`) | Read / Write | Reads/writes `Key` via `----:com.apple.iTunes:initialkey`, preserves all other `----` atoms, updates `stco`/`co64` on shift, ALAC hi-res specs; fragmented MP4 kept read-only |
| **WAV / AIFF / Ogg** | RIFF / IFF / Vorbis & Opus headers | Read-only (v1) | Metadata & technical inspection (including AIFF 80-bit sample rates and Ogg Vorbis/Opus headers) without modifying disk |

---

## Keyboard Shortcuts

| Shortcut (macOS / Win·Linux) | Action |
|---|---|
| `⌘O` / `Ctrl+O` | Open audio files or folder |
| `⌘S` / `Ctrl+S` | Save all modified files (commits active field first) |
| `⌘K` / `Ctrl+K` | Open Spotlight-style Command Palette |
| `⌘F` / `Ctrl+F` | Focus track search |
| `⇧⌘F` / `Ctrl+Shift+F` | Toggle health filters (`Missing art`, `Missing tags`, `Oversized`, `Cloud-only`, `Modified`) |
| `⌘⌥I` / `Ctrl+Alt+I` | Toggle Inspector sidebar / compact drawer |
| `⌘V` / `Ctrl+V` | Paste copied audio files or cover art (when table focused) |
| `⌘A` / `Ctrl+A` | Select all visible tracks (when table focused) |
| `⌘Z` / `⇧⌘Z` (`Ctrl+Z` / `Ctrl+Y`) | Undo / Redo |
| `↑` / `↓` (`⇧↑` / `⇧↓`) | Move focus / extend selection |
| `Esc` | Dismiss active overlay, context menu, or draft |

---

## Build & Install

Requires **[Blood `v0.0.21`](https://github.com/anomalyco/blood/releases)** and **Clang 16+**.

```sh
# Fetch locked Blood packages (first time after cloning)
blood pkg fetch

# Balanced native binary (--opt s --lto full + strip + macOS ad-hoc codesign, ~2.7 MB)
make build

# Build native Audio Tagger.app bundle (with AppIcon.icns & Finder "Open With" associations)
make app

# Install to /Applications and register with macOS LaunchServices for Finder "Open With"
make install-app

# Run full verification gate and create dist/AudioTagger-v1.0.0-macos-arm64.zip
make release
```

### Other `Makefile` targets

- `make fast` — Maximum runtime speed (`--release --lto full` + `strip`)
- `make tiny` — Smallest binary (`--opt z --lto full` + `strip`, ~2.5 MB)
- `make dev` — Fast incremental debug build
- `make verify` — `blood check && blood test && blood lint --dead src/ && make build`
- `make run` — Build and launch `./tagger`

### Opening files from Finder or Terminal

- **Finder (after `make install-app`):** Right-click any supported audio file or folder → **Open With → Audio Tagger**, or drag files/folders onto **Audio Tagger.app** in Finder or the Dock.
- **Terminal:** `./tagger /path/to/album /path/to/track.flac`

---

## Architecture

```text
src/
├── tag/    Pure-Blood container readers/patchers (FLAC, MP3, M4A, WAV, AIFF, Ogg),
│           CloudStat (SF_DATALESS), and 10-step atomic saver (zero UI deps)
├── ops/    Workspace projection, 5-state multi-select aggregation, wyhash art blob store,
│           command Undo/Redo, frozen transform previews, diffs, and autocomplete
├── app/    Native Blood GPU UI (theme, state, view) + layout-lint & scroll stress tests
├── mac/    macOS UiAppDelegate application:openURLs: bridge (+ Linux/Windows stub)
└── main.blood  ui.app.Runner loop, GPU cover texture sync, Dock badge, a11y, open-file drain
```

See [DESIGN.md](DESIGN.md) for the UI/interaction specification and [CHANGELOG.md](CHANGELOG.md) for release notes.

## License

[MIT](LICENSE)
