# Samesnap

macOS menu bar screenshot app. One hotkey selects the front window, you adjust
the box (size shown), Return copies it to the clipboard. It remembers your box
per app and window size, so repeat shots of the same area take one keystroke.

See [SPEC.md](SPEC.md) and [CHANGELOG.md](CHANGELOG.md).

## Install

With [Homebrew](https://brew.sh):

```sh
brew install --cask mnurullahsaglam/tap/samesnap
```

Or download the latest notarized `Samesnap-<version>.zip` from
[Releases](https://github.com/mnurullahsaglam/samesnap/releases), unzip it and move
`Samesnap.app` to Applications. On first launch, allow Screen Recording.

Default hotkeys: **⌃⇧4** capture, **⌃⇧R** repeat the remembered box. Both can be changed
in Settings, including using **⌘⇧4**.

## Build

```sh
brew install xcodegen
xcodegen generate
open Samesnap.xcodeproj
```

Core tests: `cd Packages/SamesnapCore && swift test`

## License

[MIT](LICENSE)
