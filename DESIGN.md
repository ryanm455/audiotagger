# DESIGN.md — Native Audio Tagger UI & Interaction Spec

> Target: Blood `v0.0.21` (`pkg/ui`, `pkg/ui.app`, `pkg/ui.kit`, `pkg/ui.desktop`, `pkg/image`, `pkg/fuzzy`).

---

## 1. Window & Visual System

- **Window:** Native `1180 × 760` initial size (`640 × 440` min), dark/light switchable. On macOS (`target_os == 1`), Blood uses `NSWindowStyleMaskFullSizeContentView`, so the toolbar reserves `82 pt` leading clearance (`52 pt` height) for native traffic lights. On Windows/Linux, standard OS titlebars sit outside the client area (`12 pt` leading pad, `48 pt` height).
- **Palette:** Warm neutral surfaces (`#151619` base / `#0f1013` sunken / `#1c1e23` raised / `#24272f` overlay in Dark; `#ffffff` / `#f2f3f6` / `#f8f9fb` in Light), calm macOS Accent Blue (`#4c8dff` dark / `#2563eb` light) reserved for the sole primary button (`Save All`), active selection, dirty dots, and active filters. Crimson reserved strictly for destructive actions (`Revert All`, `Discard`, staged removal).
- **Borders & Elevation:** Flat panes separated by `1 pt` hairlines (no 4-sided borders on toolbars, headers, rows, or status bar). Only floating surfaces (popovers, Spotlight palette, drawer, lightbox, toast) use shadows and macOS `frost`.
- **Typography:** System face (`SF Pro` on macOS); Hero `20 pt` Semibold, Heading `14 pt` Semibold, Row/Input `12.5 pt` (Title Medium, fallback Regular quiet), Label `11.5 pt` Medium, Caption/Header `11 pt`, right-aligned numbers.

```text
 [● ● ●] Open…  [ 🔍 Search tracks         ≡ ]      Actions ▾   ● 2 modified   [ Save All ]
 ────────────────────────────────────────────────────┬────────────────────────────────────
    Art  Title            Artist    Album     #  Fmt │ [Cover] Front cover
 ●  [■]  Night Train      A. Reed   Basin St  1 FLAC │         1400×1400 · PNG · 420 KB
 ●  [■]  Station Road     A. Reed   —         — FLAC │         [Choose…] [Paste] Export ×
    [♪]  03_demo.flac     B. Vance  —         — FLAC │ [ Basic | Extended | Details ]
                                                     │ Title       [ Night Train        ]
                                                     │ Artist      [ A. Reed            ]
                                                     │ Album       [ Basin St           ]
                                                     │ Track [1]/[4]    Disc [1]/[1]
                                                     │ Date  [2024]     Genre [Jazz     ]
                                                     │ ──────────────────────────────────
                                                     │ FLAC · 44.1 kHz · 24-bit · 0:10
 ────────────────────────────────────────────────────┴────────────────────────────────────
 4 tracks · 1 selected                                                       Undo   Redo
```

---

## 2. Layout & Responsive Behavior

- **Desktop (`≥ 900 pt`):** Split-pane master table + resizable Inspector (`348 pt` default, clamped `304–460 pt` via `v.on_drag` on a `7 pt` splitter over a `1 pt` hairline). Below `960 pt`, hide secondary columns (`Album`, `Fmt`, optional DJ columns) to protect `Title` and `Artist`.
- **Compact (`< 900 pt`):** Full-width track table + toggleable right-edge Inspector drawer (`⌘⌥I` / status bar `Inspector` button).
- **Empty State:** Centered icon badge, `"Open your audio files"`, blue primary `"Open Files or Folder…"` + `⌘O`/`Ctrl+O` keycap, supported format caption, and a clean status bar (no disabled `Undo`/`Redo`).

---

## 3. Core Surfaces

### Toolbar & Search-Integrated Filtering
- Single calm row: borderless `Open…`, recessed Search well (`max_w: 440 pt`, inline removable active-filter token only while filtering, trailing filter trigger), borderless `Actions ▾`, borderless `● N modified` (hidden at 0), and filled blue `Save All`.
- **Filter Popover (`⌘⇧F`):** Anchored dynamically beneath the search well's filter trigger; toggles `Missing artwork`, `Missing tags`, `Oversized artwork`, `Cloud-only`, `Modified` with right-aligned counts + `Clear filters` footer.

### Virtualized Track Table
- Columns: `Status` (`16 pt`), `Art` (`26×26` GPU cover thumb), `Title` (`.Fill`, Medium weight, quiet filename fallback), `Artist`, `Album`, optional toggleable DJ columns (`Genre`, `BPM`, `Key`, `Time`), `#` (numeric sort, missing last), `Fmt` (plain text + lock icon if read-only).
- Every cell sets `clip_children: true` so long strings never overflow across columns.
- Virtualized via `ui.VList` + `v.list` (1/64-pt row heights) with wheel/trackpad scrolling and keyboard auto-reveal for smooth 2,000–10,000+ track performance.
- Mouse selection via `v.on_input`: `Click` (single), `Cmd/Ctrl+Click` (toggle), `Shift+Click` (range), `Double-Click` (focus Title in Inspector).

### Inspector (`Basic` · `Extended` · `Details`)
- **Artwork Header:** Flattened directly onto the inspector surface (no nested card). Click existing cover for a `260×260` Full-Size Lightbox (`Export Original…` / `Done`); click empty tile to `Choose…`; mixed selection renders overlapping stacked cover cards. Non-front pictures appear under a quiet `"N images"` disclosure.
- **Basic:** `Title`, `Artist` (with `+N` ordered multi-value editor when repeated), `Album`, `Album Artist`, single-row paired `Track [ ] / [ ]` and `Disc [ ] / [ ]`, paired `Date` & `Genre`.
- **Extended:** `Composer`, `Grouping`, paired `BPM` & `Key`, newline-preserving multiline `Comment` & `Lyrics`.
- **Details:** Filename, folder, container/tag version, file size, `Reveal in Finder` / `Show in Explorer`, and read-only raw container records.
- **Empty & Mixed Inputs:** Empty single-track fields stay blank (never repeat the field label inside the box). Mixed/removal placeholders use muted ink with explicit `caret_ink`. Dirty fields show a blue dot + compact `↶` icon (plus `Restore individual` when a bulk edit overwrote distinct values).

### Overlays & Feedback
- **Root Stack:** `v.stack("window_root")` hosts `app_root` at layer 0 and all overlays above so popovers, drawers, modals, and toasts never shift workspace layout.
- **`⌘K` Command Palette:** Top-centered Spotlight panel with auto-focused search input, `Esc` keycap, 2-column Name / Scope rows, `↑`/`↓`/`↵` navigation, fuzzy matching (`pkg/fuzzy`), and dimmed disabled items.
- **Pending Changes Diff Drawer:** Opaque right-edge drawer with header `×` close button, per-track cards, 2-column `Before`/`After` alignment, `30×30` cover art thumbnails + signed byte delta, per-field/per-track `↶` revert, and two-step `Confirm Revert All`.
- **Transform Previews & Safety Dialogs:** Frozen before/after previews for Auto-Number, Trim, and Title Case; oversized batch-artwork warning; external-modification conflict & save-failure review; unsaved-changes close guard (`ClosePolicy.Ask` / `QuitPolicy.Ask`).
- **Toasts:** Single-line floating bottom-center pill with colored status dot, auto-dismissed after `2.8s` via `cmds.after`.

---

## 4. Keyboard Routing

- **Global:** `⌘O` Open, `⌘S` Save All (commits active draft first), `⌘K` Command Palette, `⌘F` Focus Search, `⌘⇧F` Filter Popover, `⌘⌥I` Toggle Inspector, `Esc` Close top overlay / cancel draft / clear filters.
- **Workspace-gated (suppressed while editing text or in `⌘K`):** `⌘Z` / `⇧⌘Z` Undo/Redo, `⌘A` Select all visible, `↑` / `↓` / `⇧↑` / `⇧↓` Track navigation & range extension.
- On Windows/Linux, `Ctrl` maps to `⌘` and `Alt` maps to `⌥`.

---

## 5. Phased Roadmap

- **v1 (Implemented):** Local Open, virtualized table + `Art` thumbs + DJ columns, Split-Pane + compact drawer, 5-state multi-select, Spotlight `⌘K`, Diff Drawer, Lightbox, multiline editors, safe FLAC/MP3/M4A writers, read-only WAV/AIFF/OGG, cloud-safe loading.
- **v1.1 (Planned):** Off-thread `ui.inbox.darwin` background scan/save workers, built-in cover resize/compress (`pkg/image`), Recent Covers & Tag Presets, zero-syntax `Filename → Tags`, `Space` local audio audition, WAV/AIFF/Ogg writers.
- **v2 (Deferred):** Optional `Tags → Filename` renamer with diff preview, regex transforms.
