# qr-code-vectors

Source: `small-vectors.json.gz` of https://github.com/paulmillr/qr-code-vectors at commit `879c6b9d1f446d0cea3a4f908077d87902eea34d`, Apache License 2.0 (`LICENSE` beside this file). The source makes its vectors with the Python package `qrcode`.

Changed: `Vectors.swift` is a rewrite of that file, not a copy. Each of its 9281 cases is one line of six or seven fields:

1. the correction level: `L`, `M`, `Q` or `H`;
2. the alphabet of the text: `digits`, `characters` (the alphanumeric set) or `emoji`;
3. the length of the text: that many items of the alphabet, taken in turn from its start;
4. the version of the reference symbol;
5. the mask of the reference symbol, read from its format information;
6. the 64-bit FNV-1a digest of its modules, row by row without the quiet zone, one byte each, 1 for dark;
7. only where this package takes another mask: that mask.

## Cases that differ

They are the lines with a seventh field, 2711 of them, and all have the same reason. With the reference's mask, this package makes the reference symbol module for module. The two differ only in how they score the eight masks: `qrcode` scores a symbol before it writes the format information, the version information and the dark module, so those modules count as light, and it rounds the share of dark modules down; this package scores the finished symbol. A reader takes the mask from the format information, so it reads either symbol. The test repeats the reference's scoring and requires that it chooses the reference's mask in each of these cases.
