# Samesnap

macOS menu bar screenshot app. One hotkey selects the front window, you adjust
the box (size shown), Return copies it to the clipboard. It remembers your box
per app and window size, so repeat shots of the same area take one keystroke.

See [SPEC.md](SPEC.md) and [CHANGELOG.md](CHANGELOG.md).

## Build

```sh
brew install xcodegen
xcodegen generate
open Samesnap.xcodeproj
```

Core tests: `cd Packages/SamesnapCore && swift test`
