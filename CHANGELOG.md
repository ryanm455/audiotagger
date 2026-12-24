# Changelog

All notable changes to this project will be documented in this file.

## [1.0.0] — 2026-12-24

Initial public release of **Audio Tagger**, a fast, native desktop metadata and cover-art editor built in Blood (`v0.0.21`).

### Added
- **Pure-Blood container engine (`src/tag/`)**
  - Read/write support for **FLAC** (native `VORBIS_COMMENT` + `PICTURE`), **MP3** (ID3v2.3 UTF-16 BOM / ID3v2.4 UTF-8, `Xing`/`Info` VBR duration, iTunes `COMM` preservation), and **M4A / MP4 / ALAC** (ISO BMFF `ilst`, `Key` via `----:com.apple.iTunes:initialkey`, `stco`/`co64` patching, ALAC hi-res specs).
  - Read-only inspection for **WAV**, **AIFF** (80-bit IEEE sample rates), and **Ogg** (Vorbis / Opus headers).
  - Selective non-destructive patching preserving unknown/vendor frames (`GEOB`, `PRIV`, `TXXX`, Serato/Rekordbox/MixedInKey, freeform `----`, non-front embedded pictures).
  - Safe 10-step atomic save pipeline: `(dev, inode, size, mtime)` verification before read and before commit, hard-link (`nlink > 1`) & symlink (`nofollow`) refusal, exclusive sibling temp file, fsync + parent-dir fsync, reparse verification before atomic rename, and zero disk writes on no-ops.
  - Zero silent cloud hydration (`SF_DATALESS` detection on macOS via `CloudStat`).
  - Streaming header-only `pread` loading for fast 2,000+ track folder opens.
- **Workspace & batch operations (`src/ops/`)**
  - 5-state multi-select aggregation (`Shared`, `AllEmpty`, `MixedPartial`, `MixedDifferent`, `StagedRemoval`) with **Restore individual**, **Clear all**, and **Revert**.
  - Frozen before/after **Transform Previews** for Auto-number (`1/N`), Trim Whitespace, and Unicode-aware Title Case (preserving multi-value fields).
  - Deduplicated cover-art blob store (`wyhash`), Pending Changes diff computation, and command-based Undo/Redo preserved across saves.
- **Native GPU Desktop UI (`src/app/`, `src/main.blood`, `src/mac/`)**
  - Virtualized `ui.VList` track table with zero-copy cover-art cache lookups and deferred thumbnail decoding during active scrolling.
  - Dark & Light themes, optional DJ columns (`Genre`, `BPM`, `Key`, `Time`), Spotlight-style `⌘K` Command Palette, Pending Changes Diff Drawer, full-size Cover Art Lightbox, and compact `< 900pt` Inspector Drawer.
  - macOS `.app` bundle (`make app` / `make install-app` / `make release`) with native `AppIcon.icns`, `Info.plist` audio/folder associations, and `UiAppDelegate` `application:openURLs:` bridge for **Finder Right-Click → Open With** and Dock drops.
  - In-app right-click track context menu, `⌘V` / `Ctrl+V` clipboard file & image paste, Dock badge modified count, tabular numerals, reduced-motion toggle, and VoiceOver announcements.
