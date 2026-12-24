# Audio Tagger

A fast, native desktop audio metadata and cover-art editor written in **Blood (`v0.0.21`)** with a native GPU UI (`Metal` on macOS, `Vulkan` on Linux, `D3D12` on Windows).

Open local audio files or folders, fix tags and album art across single tracks or multi-thousand-track crates, review exact diffs, and save safely — without library imports, accounts, or renaming your files.

---

## Features

- **Zero-copy, safe tagging engine**
  - **Selective non-destructive writes:** Only touched fields are patched. Unknown/vendor metadata (Serato/Rekordbox/MixedInKey markers, iTunes `iTunNORM`/`iTunSMPB` `COMM` frames, ReplayGain, MusicBrainz IDs, freeform `----` atoms, custom frames, and non-front embedded pictures) is preserved byte-for-byte.
  - **Safe 10-step atomic save pipeline:** Verifies `(dev, inode, size, mtime)` before reading and before committing, refuses hard links (`nlink > 1`) and symlinks (`nofollow`), writes to an exclusive sibling temp file, fsyncs data and parent directory, reparses & validates before atomic rename, and performs **zero disk writes** on no-ops.
  - **Never renames files on disk.**
  - **Zero silent cloud hydration:** Detects macOS dataless cloud placeholders (`SF_DATALESS`) without reading file contents; browsing, searching, sorting, and selecting cloud-only files never triggers downloads until you click **Download & Load**.
- **Built for 2,000+ track libraries**
  - Streaming header-only `pread` loading (zero audio payload bytes read on open).
  - Virtualized `ui.VList` track table with zero-copy cover-art cache lookups and deferred thumbnail decoding during active trackpad scrolling.
- **Thoughtful multi-selection & batch workflows**
  - Explicit 5-state multi-select fields (`Shared`, `AllEmpty`, `MixedPartial`, `MixedDifferent`, `StagedRemoval`) with **Restore individual**, **Clear all**, and **Revert** actions.
  - Frozen before/after **Transform Previews** for **Auto-number (1/N)**, **Trim Whitespace**, and Unicode-aware **Title Case** (preserving multi-value tags like repeated `ARTIST` entries).
  - **Pending Changes Diff Drawer** showing field-by-field before/after values, artwork thumbnails, and signed byte deltas.
  - **Undo/Redo preserved across saves** (post-save Undo stages inverse edits against the newly saved baseline without touching disk until saved again).
- **Native OS integration**
  - macOS `.app` bundle (`Audio Tagger.app`) supporting **Finder Right-Click → Open With → Audio Tagger**, Dock icon drag-and-drop, and CLI file/folder arguments.
  - In-app right-click track context menu (`Reveal in Finder` / `Show in Explorer` / `Show in Files`, batch actions, revert).
  - Clipboard file & cover-art paste (`⌘V` / `Ctrl+V`), Dock badge modified counter, reduced-motion toggle, Dark/Light mode, and VoiceOver announcements.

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

Requires **Blood `v0.0.21`** (`~/.blood/bin/blood`) and **Clang 16+**.

```sh
# Balanced native build (--opt s --lto full + strip + macOS ad-hoc codesign, ~2.7 MB)
make build

# Build Audio Tagger.app bundle (with native icon & Finder "Open With" associations)
make app

# Install to /Applications and register with macOS LaunchServices for Finder "Open With"
make install-app

# Build verified distributable zip in dist/AudioTagger-v1.0.0-macos-arm64.zip
make release
```

### Other `Makefile` targets

- `make fast` — Maximum runtime speed (`--release --lto full` + `strip`)
- `make tiny` — Smallest binary (`--opt z --lto full` + `strip`, ~2.5 MB)
- `make dev` — Fast incremental debug build
- `make verify` — Run full gate (`blood check && blood test && blood lint --dead src/ && make build`)
- `make run` — Build and launch `./tagger`

### Opening files from the CLI or Finder

- **Finder (after `make install-app`):** Right-click any supported audio file or folder → **Open With → Audio Tagger**, or drag files/folders onto **Audio Tagger.app** in Finder or the Dock (works on both cold launch and while already running).
- **Terminal:** `./tagger /path/to/album /path/to/track.flac`
