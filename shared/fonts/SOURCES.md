# Font sources

Fetched 2026-12-24 from the raw files of https://github.com/google/fonts (`main`), all under the SIL Open Font License 1.1. Licence texts are in `licenses/`.
No CDN is used at runtime: apps bundle these files. `ttf/` is for Flutter (it cannot load woff2); `woff2/` is for the web.

| Family | Source file (under `ofl/…`) | Licence file | Shipped here |
|---|---|---|---|
| IBM Plex Sans | `ibmplexsans/IBMPlexSans[wdth,wght].ttf` | `licenses/OFL-PlexSans.txt` | static 400, 500, 600 (wdth 100) |
| IBM Plex Mono | `ibmplexmono/IBMPlexMono-Regular.ttf` | `licenses/OFL-PlexMono.txt` | Regular 400 (unmodified) |
| Noto Sans Sinhala | `notosanssinhala/NotoSansSinhala[wdth,wght].ttf` | `licenses/OFL-NotoSinhala.txt` | static 400, 600 |
| Noto Sans Tamil | `notosanstamil/NotoSansTamil[wdth,wght].ttf` | `licenses/OFL-NotoTamil.txt` | static 400, 600 |

Static instances were cut from the variable fonts with fontTools `varLib.instancer` (fontTools 4.69.1 + brotli). woff2 files are the same TTFs compressed with fontTools (not fontsource packages), so TTF and woff2 are identical in design. Outlines are not edited; family/style names were set to the static names.
Reserved Font Names: IBM Plex ("Plex") and Source ("Source") are reserved in their licences. The instances keep those names, as Google Fonts' own static builds do. If you publish these files outside this concept, check the licence or rename.

## Verification: OpenType features (fontTools, GSUB table)

| Font | `tnum` | `lnum` | Digits (default advance widths) |
|---|---|---|---|
| IBM Plex Sans | absent as a feature | present (`lnum`, `onum`) | already tabular by default (all 600) |
| IBM Plex Mono | n/a | n/a | monospaced (600) |

