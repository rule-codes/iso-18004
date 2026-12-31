# iso-18004

An independent implementation of ISO 18004. Not affiliated with, endorsed by or certified by ISO.

Use this package when you need to make a QR Code symbol (ISO/IEC 18004:2015) from bytes: ISO.18004.Symbol(data, level:) returns the grid of dark and light modules, or nil when no symbol holds the data.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

Only this package's own tests cover it: no public test program and no public test data does.

## Install

- `.package(url: "https://github.com/rule-codes/iso-18004", branch: "main")`
- `.product(name: "ISO 18004", package: "iso-18004")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `ISO 18004` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### ISO_18004

- `ISO.18004` (enum)
- `ISO.18004.Correction` (enum)
- `ISO.18004.Correction.Level` (enum)
- `ISO.18004.Mask` (struct)
- `ISO.18004.Mode` (enum)
- `ISO.18004.Symbol` (struct)
- `ISO.18004.Symbol.Role` (enum)
- `ISO.18004.Version` (struct)
