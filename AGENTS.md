# AGENTS.md — Native Blood Audio Tagger

> **North Star:** *A fast, native desktop tagger for opening audio files, correcting their metadata and artwork, and saving with confidence.*

Built in **Blood (`v0.0.21`)** with Blood's native GPU UI stack (`ui`, `ui.app`, `ui.kit`, `ui.desktop`, `image`, `fuzzy`, `walk`, `flac`). See [DESIGN.md](DESIGN.md) for the UI and interaction specification.

---

## 1. Core Invariants

1. **Simple by default, capable when needed.** Open a file or folder, fix tags or cover art, and save in < 15 seconds — no library import, accounts, or format-string walls. Power tools live behind `⌘K`, configurable table columns, Pending Changes diff drawer, and `Extended`/`Details` tabs.
2. **Never rename files on disk** unless an explicit future Rename workflow is invoked and confirmed.
3. **Original-container retention + selective writes.** Retain raw container metadata records and apply `Keep | Set(values) | Remove` only to touched fields. Never strip unknown/vendor metadata (Serato/Rekordbox/MixedInKey markers, ReplayGain, iTunes freeform `----` atoms, MusicBrainz IDs, non-front embedded pictures, custom frames).
4. **No-op = zero disk writes.** Saving with no effective change performs zero filesystem writes.
5. **Safe 10-step save pipeline.** Verify `(dev, ino, mtime, size)` before write and before commit; refuse hard links (`nlink > 1`) and symlinks; write to an exclusive sibling temp file; `sync`; reparse & validate before atomic rename; never fall back to unsafe in-place writes.
6. **Zero silent cloud hydration.** Detect cloud placeholders (`SF_DATALESS` on macOS via `CloudStat`) without reading file contents. Browsing, searching, sorting, and selecting cloud-only files must never trigger downloads — require explicit `Download & Load`.
7. **Accessible & international by default.** Full keyboard operation, focus-aware shortcut routing, IME/combining-mark/UTF-8/UTF-16 fidelity, non-color status cues, and reduced-motion compliance.

---

## 2. Target Personas

Validate layouts, defaults, and edge cases against all six personas:

| Persona | Core Workflow | Key Requirements |
|---|---|---|
| **Alex** *(Casual Listener — Default UI Benchmark)* | Open local tracks, fix title/artist/cover, `⌘S` in < 15s | Calm `Basic` inspector, obvious cover choose/paste, quiet save feedback |
| **Jordan** *(Demo / Session Curator)* | Tag unreleased bounces across mixed formats/cloud folders | Original filenames untouched, Unicode combining marks preserved, zero accidental cloud downloads |
| **Sam** *(Working DJ)* | Rapidly edit Genre, BPM, Key, Grouping, Comments across crates | Optional `Genre`/`BPM`/`Key` table columns, `Cmd+Click`/`Shift+Click` multi-select, byte-exact preservation of Serato/MixedInKey frames |
| **Elena** *(Lossless / Classical Archivist)* | Multi-disc FLAC/ALAC box sets & classical metadata | Repeated `ARTIST` values, exact ISO dates, native FLAC `PICTURE` blocks (never ID3 in FLAC), non-front pictures preserved, technical strip |
| **Marcus** *(Album Ripper / Batch Organizer)* | Clean 50+ track rips & messy folders | Filename fallback when Title absent, missing-tag/art filters, visible-order Auto-Number/Trim/Case with frozen before/after preview, 1-step Undo |
| **Priya** *(Indie Creator / Spoken Word)* | Tag demos/episodes with notes/lyrics & clean art | Multiline Comment/Lyrics preserving `\n`, artwork size inspection, large-art batch impact warning |

---

## 3. Interaction & Multi-Selection Contracts

- **5 Explicit Multi-Select Field States:** `Shared`, `AllEmpty`, `MixedPartial`, `MixedDifferent`, and `StagedRemoval`. Never write placeholder text as literal tag data.
- **Mixed-field actions:** Clearly distinguish **Clear all** (stage removal), **Restore individual** (reinstate pre-bulk values), and **Revert** (restore saved baseline).
- **Hidden-selection safety:** Filtering commits any active draft first, then intersects selection with visible IDs so filtered-out tracks are never edited silently.
- **Draft-commit safety:** `⌘S`, selection changes, filter changes, and close requests commit the focused draft against its frozen target IDs first (respecting IME composition).
- **Undo preserved across saves:** Post-save Undo stages inverse operations relative to the newly saved baseline without touching disk until saved again.
- **Artwork rules:** Front-cover edits target picture type 3 only and preserve all other picture roles; deduplicate cover blobs in memory and undo history; warn before staging oversized covers across batches.

---

## 4. Format Support Matrix

| Format | Standard | Level | Key Invariants |
|---|---|---|---|
| **FLAC** | Native `VORBIS_COMMENT` + `PICTURE` (RFC 9639) | **Read/Write** | Never write ID3 into FLAC; preserve vendor string, repeated keys, key casing, `SEEKTABLE`/`CUESHEET`/`APPLICATION`, non-front `PICTURE`s |
| **MP3** | ID3v2.3 / ID3v2.4 | **Read/Write** | Preserve tag version (v2.3 UTF-16 BOM / v2.4 UTF-8), unknown frames (`GEOB`, `PRIV`, `TXXX`, Serato/MixedInKey), non-front `APIC`, trailing ID3v1/APEv2 |
| **M4A / MP4 / ALAC** | ISO BMFF (`moov.udta.meta.ilst`) | **Read/Write** | Preserve freeform `----` atoms, adjust `stco`/`co64` only when `mdat` shifts, keep fragmented MP4 (`moof`/`mvex`) read-only |
| **WAV / AIFF / Ogg** | RIFF / IFF / Vorbis & Opus headers | **Read-only (v1)** | Inspect metadata & technical specs without modifying disk (writers planned for v1.1) |

---

## 5. Architecture & Workflow

- `src/tag/` — Pure-Blood container readers/patchers, `CloudStat`, and 10-step safe `save_track` (zero UI deps; testable via `std.sys.MemFs`).
- `src/ops/` — Pure workspace projection, 5-state multi-select aggregation, deduplicated art blobs, command-based Undo/Redo, transforms, diffs, and autocomplete.
- `src/app/` — Native Blood GPU UI (`theme`, `state`, `view`) + `src/main.blood` (`ui.app.Runner` + GPU cover texture sync).
- **Blood skill:** [.agents/skills/blood/SKILL.md](.agents/skills/blood/SKILL.md).
- **Inner loop:** `blood test`
- **Finish gate:** `blood check && blood lint src/ && blood build tagger.main -o ./tagger`
