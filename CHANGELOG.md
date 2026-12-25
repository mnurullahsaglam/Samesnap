# Changelog

All notable changes to Samesnap are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/).

## [0.7.2] - 2026-12-25

### Added
- Install with Homebrew: `brew install --cask mnurullahsaglam/tap/samesnap`.
- Each release updates the Homebrew cask automatically.

### Changed
- GitHub release notes now come from this changelog.

## [0.7.1] - 2026-12-25

### Added
- MIT license.
- Install steps in the README.

### Fixed
- Release zips no longer contain an unused icon file left over from older builds.

## [0.7.0] - 2026-12-25

### Changed
- New app icon: crop corners with a solid box landing back in them, on yellow. Built
  with Icon Composer layers, so macOS draws its glass, dark and tinted looks.
- New menu bar icon matching the app icon, in place of the generic viewfinder symbol.

## [0.6.1] - 2026-12-25

### Security
- Releases are signed with a Developer ID certificate, notarized by Apple and
  stapled, so the app opens without Gatekeeper warnings.

### Changed
- The release script notarizes every release and refuses to publish a build that is
  not signed with Developer ID or that Apple rejects.

## [0.6.0] - 2026-12-24

### Added
- The size label says "Remembered box, W for window" when the box came from memory
  and differs from the window.
- Snapping: box edges snap to the window's edges within 8 pt while you drag a handle,
  move the box or draw a new one. Hold ⌘ while dragging to turn it off. Arrow keys
  never snap.

### Fixed
- Settings opened behind the front app; it now comes to the front.

## [0.5.2] - 2026-12-23

### Fixed
- The app reported version 1.0; it now shows the release version.

## [0.5.1] - 2026-12-23

### Fixed
- Dragging a resize handle past the opposite edge lost that edge. Drags now start
  from the box as it was at mouse-down.

## [0.5.0] - 2026-12-23

### Added
- App icon.
- Welcome window on first launch, with the hotkeys and Screen Recording status and an
  Allow button. Reopen it from the menu.

## [0.4.0] - 2026-12-23

### Added
- Tab in the overlay types an exact size (`300x200`, `300 200`, or a width only);
  Return applies it.
- Optional save to folder: a PNG for every capture, named
  `Samesnap <date> at <time>.png`, in a folder you choose.

### Fixed
- Capture picked the wrong window when Samesnap's own Settings window was in front.

## [0.3.0] - 2026-12-23

### Added
- Settings window: record your own Capture and Repeat hotkeys; optional ⌘⇧4 for
  Capture, with steps to free it from macOS; points or pixels first in the size label;
  sound and preview switches; launch at login; count and forget remembered boxes.
- Preview thumbnail in the corner after each capture. Click to dismiss; it hides
  after 3 seconds.
- The menu shows the current hotkeys.

### Security
- Release builds are no longer debuggable (`get-task-allow` removed), and the release
  script refuses a debuggable build. The v0.2.0 download was debuggable.

## [0.2.0] - 2026-12-23

### Added
- Capture: ⌃⇧4 freezes every display and shows the box, starting at the front window
  or at the box you used last time for that app and window size.
- Edit the box with handles, by moving it or by drawing a new one. Arrows move it,
  Option+arrows resize, Shift moves 10 at a time, W resets to the window.
- Size label in points and pixels, and key hints on screen.
- Return, Space or a double-click copies PNG and TIFF to the clipboard; Esc cancels.
- Repeat: ⌃⇧R copies the remembered box at once.
- The box can go past the window and across displays.
- Screen Recording permission prompt, shutter sound, and the previous app comes back
  to the front after a capture.

## [0.1.0] - 2026-12-23

### Added
- Spec, Xcode project and a sandboxed menu bar app.
- Global hotkeys (⌃⇧4 capture, ⌃⇧R repeat).
- Core logic for remembering boxes per app and window size, editing boxes and the
  size label, with tests.

[0.7.2]: https://github.com/mnurullahsaglam/Samesnap/releases/tag/v0.7.2
[0.7.1]: https://github.com/mnurullahsaglam/Samesnap/releases/tag/v0.7.1
[0.7.0]: https://github.com/mnurullahsaglam/Samesnap/releases/tag/v0.7.0
[0.6.1]: https://github.com/mnurullahsaglam/Samesnap/releases/tag/v0.6.1
[0.6.0]: https://github.com/mnurullahsaglam/Samesnap/releases/tag/v0.6.0
[0.5.2]: https://github.com/mnurullahsaglam/Samesnap/releases/tag/v0.5.2
[0.5.1]: https://github.com/mnurullahsaglam/Samesnap/releases/tag/v0.5.1
[0.5.0]: https://github.com/mnurullahsaglam/Samesnap/releases/tag/v0.5.0
[0.4.0]: https://github.com/mnurullahsaglam/Samesnap/releases/tag/v0.4.0
[0.3.0]: https://github.com/mnurullahsaglam/Samesnap/releases/tag/v0.3.0
[0.2.0]: https://github.com/mnurullahsaglam/Samesnap/releases/tag/v0.2.0
[0.1.0]: https://github.com/mnurullahsaglam/Samesnap/releases/tag/v0.1.0
