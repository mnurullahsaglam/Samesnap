# Changelog

All notable changes follow [Semantic Versioning](https://semver.org).

## 0.5.2 — 2026-12-23

- Fix: the app reported version 1.0; it now shows the release version.

## 0.5.1 — 2026-12-23

- Fix: dragging a handle past the opposite edge no longer loses that edge; drags
  now always start from the box at mouse-down.

## 0.5.0 — 2026-12-23

- App icon.
- Welcome window on first launch: hotkeys and Screen Recording status with an Allow
  button. Reopen from the menu.
- Spec updated to match the app.

## 0.4.0 — 2026-12-23

- Tab in the overlay: type an exact size (`300x200`, `300 200` or just a width), Return applies.
- Also save to folder: optional PNG per capture in a folder you choose (kept through a
  security-scoped bookmark), named `Samesnap <date> at <time>.png`.
- Capture now finds the right window when Samesnap's own Settings window is in front.

## 0.3.0 — 2026-12-23

- Settings window: record your own Capture and Repeat hotkeys; optional ⌘⇧4 for
  Capture with steps to free it from macOS; points or pixels first in the size label;
  sound and preview toggles; launch at login; count and forget remembered boxes.
- Preview thumbnail in the corner after each capture (click to dismiss, hides after 3 s).
- Menu shows the current hotkeys.
- Release builds no longer carry `get-task-allow`; the release script refuses a debuggable build.

## 0.2.0 — 2026-12-23

- Capture works: Ctrl+Shift+4 freezes every display and shows the box, starting at
  the front window or the remembered box for that app and window size.
- Drag handles, move, draw a new box; arrows move, Option resizes, Shift ×10, W resets
  to the window. Size label in points and pixels. Key hints on screen.
- Return / Space / double-click copies PNG + TIFF to the clipboard; Esc cancels.
- Ctrl+Shift+R copies the remembered box at once.
- Box may extend beyond the window and across displays (stitched).
- Screen Recording permission prompt; shutter sound; previous app re-activated.
- Debug-only `--selftest` runs the real capture path headless.

## 0.1.0 — 2026-12-23

- Spec, XcodeGen project, sandboxed menu bar app shell.
- Global hotkeys (Ctrl+Shift+4 capture, Ctrl+Shift+R repeat) via Carbon.
- `SamesnapCore`: region memory per app + window size, box editing, size label, with tests.
