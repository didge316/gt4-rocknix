# Licenses

| Component | License | File |
|---|---|---|
| GT4 Revisited (game reimplementation, `gt4/gt4r`, `gt4/gt4tool`) | MIT — © Matthew Pulsipher and the GT4 Revisited contributors | `GT4-Revisited-LICENSE` |
| GT4 Revisited third-party notices (SDL, libchdr, fonts, …) | — | `THIRD-PARTY-NOTICES.md` |
| GT3 Revisited (the engine under GT4 Revisited, statically linked) | MIT — © Matthew Pulsipher and contributors | see THIRD-PARTY-NOTICES.md |
| SDL 3.4.12 (statically linked into `gt4r`) | zlib | see THIRD-PARTY-NOTICES.md |
| libchdr v0.3.0 (statically linked; CHD reading) | BSD-3-Clause | see THIRD-PARTY-NOTICES.md |
| Barlow font (UI) | SIL OFL 1.1 | `Barlow-OFL.txt` |
| Prompt font (UI) | SIL OFL 1.1 | `PromptFont-OFL.txt` |
| OpenXR loader (`gt4/libopenxr_loader.so.1`, from the upstream VR build) | Apache-2.0 | `LICENSE-OpenXR.txt` |

`THIRD-PARTY-NOTICES.md` is upstream's own notice file, copied from the
AppImage payload (`usr/share/doc/gt4r/`).

**Game data** (Gran Turismo 4 — Polyphony Digital / Sony Computer
Entertainment) is *not* part of this package: the engine reads it at runtime
from the user's own disc image.