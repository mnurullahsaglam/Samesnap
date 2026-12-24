# Samesnap — spec

Menu bar screenshot app for macOS. One hotkey selects the front window, lets you
adjust the box, and copies the shot to the clipboard. It remembers your box per
app and window size, so repeat shots of the same area take one keystroke.

## Goals

- As fast as Cmd+Shift+4: hotkey, (adjust), Return, image is on the clipboard.
- Start from the front window, not from nothing.
- Remember the box per app + window size, relative to the window.
- The box can go past the window, even onto other displays.

## Hotkeys

| Hotkey (default) | Action |
|---|---|
| Ctrl+Shift+4 | Capture: freeze screen, show box, adjust, Return to copy |
| Ctrl+Shift+R | Repeat: capture the remembered box at once, no adjusting |

Both can be changed in Settings.

**Cmd+Shift+4 takeover (optional).** Settings has "Use Cmd+Shift+4". Turning it on
opens System Settings › Keyboard › Keyboard Shortcuts › Screenshots so the user can
untick the system shortcut, then Samesnap registers Cmd+Shift+4. Turning it off
unregisters it. The app does not edit system shortcut preferences itself.

## Capture flow

1. Hotkey pressed.
2. Read the front window: owning app (bundle ID), window frame (screen
   coordinates, points). Desktop or no window: use the full display under the
   mouse.
3. Freeze: take a still of every display before showing anything, so hover
   states and menus stay as they were.
4. Show an overlay on every display with the frozen image, dimmed outside the box.
5. Starting box:
   - Memory hit for (bundle ID, window size): saved offset + size, placed relative
     to the window's current top-left corner.
   - Miss: the window frame.
6. User adjusts (see Overlay). Return/Space/double-click captures; Esc cancels.
7. Crop the frozen image to the box, copy PNG to the clipboard (optionally also
   save a file), show a small preview in the corner.
8. Save the box to memory if it differs from the window frame; if the user
   reset to the full window, delete that entry.

## Overlay

- Box with 8 handles; drag inside to move; drag outside to draw a new box.
- Size label next to the box: `80 × 150 pt` with pixels on Retina
  (`160 × 300 px`). A setting picks points or pixels first.
- Keys: arrows move 1 pt, Shift+arrows 10 pt, Option+arrows resize from the
  bottom-right corner (Shift for 10 pt).
- W: reset box to the window frame.
- Tab: type exact size (`300x200`, `300 200`, or a width only); Return applies, Esc stops typing.
- Window outline drawn faintly so you can see where the window ends.
- Mouse edits snap box edges to window edges within 8 pt; ⌘ while dragging disables it.
- Label adds "Remembered box, W for window" when the box came from memory.
- Crosshair/magnifier near the cursor while dragging an edge (later).

## Memory

- Key: bundle ID + window size (width × height in points, rounded).
- Value: box as offset (x, y) from the window's top-left corner + size, in points.
- Window resized: different key, so the full window is used. Resize back and the
  old box returns.
- Kept per window size, so one app can have several remembered boxes.
- Stored in Application Support as JSON. "Forget all" in Settings.

**Repeat hotkey:** use the memory entry for the front window. No entry: behave
like the Capture hotkey.

## Settings

- Hotkeys (Capture, Repeat), Cmd+Shift+4 takeover.
- After capture: clipboard (always), also save to folder (off by default).
- Size label: points or pixels first.
- Show preview after capture: on.
- Launch at login.
- Forget remembered boxes.

Window shadows are never included: the box crops the frozen screen, so a full-window
capture is exactly the window's bounds.

## First launch

A welcome window lists the hotkeys and shows Screen Recording status with an Allow
button. Reopen it from the menu (Welcome…).

## Tech

- Swift 6, SwiftUI + AppKit, macOS 14+ (ScreenCaptureKit `SCScreenshotManager`).
- Menu bar only (`LSUIElement`), sandboxed, Mac App Store possible.
- Window info: `SCShareableContent` (frames, owning app). No Accessibility
  permission needed.
- Permission: Screen Recording. First launch explains why and links to System
  Settings.
- Hotkeys: Carbon `RegisterEventHotKey`.
- Overlay: one borderless `NSPanel` per display at screen-saver level.
- Pure logic (memory, geometry, nudging) in the `SamesnapCore` Swift package,
  covered by Swift Testing.

## Edge cases

- Several windows of the same app: the window-size key mostly separates them.
- Full-screen apps: the window equals the display; works the same.
- Mixed Retina / non-Retina displays: crop each display's still at its own scale;
  a box spanning displays is stitched.
- Window moves between hotkey and capture: not possible, the screen is frozen.

## Later

- Developer ID signing and notarization (needs a Developer ID certificate).
- Drag the preview thumbnail into other apps.

- Snap box edges to UI elements.
- Annotate before copying.
- Optional pixel-art / alternate overlay themes.
