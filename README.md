# iso-18004

Use this package when you need to make a QR Code symbol (ISO/IEC 18004:2015) from bytes: ISO.18004.Symbol(data, level:) returns the grid of dark and light modules, or nil when no symbol holds the data.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/iso-18004", branch: "main")`
- `.product(name: "ISO 18004", package: "iso-18004")`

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
