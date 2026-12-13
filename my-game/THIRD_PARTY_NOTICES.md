# Third-Party Notices

This project includes or is built with the following third-party software.

---

## pixelfx

- Source: https://github.com/patch-gg/pixelfx
- Version: commit `5294518ce7c72e48b6100a744596e0acf57f2826` (package version 0.3.1), vendored in `tools/pixelfx/`
- Used for: the effects rendered into `assets/vfx/` (e.g. `assets/vfx/poof/`)
- License: MIT

```
MIT License

Copyright (c) 2026 Patch
Copyright (c) 2026 Hugo Duprez

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

pixelfx in turn adapts (both MIT, per its `NOTICE.md`):

- **Sprite Fusion pixel art VFX** — Copyright (c) 2026 Hugo Duprez, MIT License.
  https://www.spritefusion.com/pixel-art-vfx (used by `src/core/sim.js` and the effects that say so).
- **Hollow Crown** — Copyright (c) 2026 rehan-remade, MIT License.
  https://github.com/rehan-remade/hollow-crown (used by `src/core/act.js`).

**Not used:** the **Patch Pixel** font from pixelfx's `gallery/fonts` is © Patch, all rights reserved, and is not
covered by the MIT license. It is not included in this repository and must not be used in this game. The gallery
tools that embed it (`build-gallery.mjs`, `serve.mjs`) were removed from the vendored copy.

---

## Galmuri (갈무리) font

- Author: Lee Minseo (quiple), https://github.com/quiple/galmuri
- Version: release `v2.40.4` (https://github.com/quiple/galmuri/releases/tag/v2.40.4), file `Galmuri11.ttf`, unmodified
- Used for: all UI text (project default theme font, `src/ui/ui_theme.tres`)
- License: SIL Open Font License, Version 1.1 — full text with the copyright notice in `assets/fonts/galmuri/OFL.txt`
- Copyright (c) 2019–2025 Lee Minseo (quiple@quiple.dev). The license file declares no Reserved Font Name.
  The font is bundled with the game and is not sold by itself.

## plinkfx sounds

- Source: https://github.com/maximilianfeix/plinkfx (release pack `plinkfx-wav-ogg.zip`, downloaded 2026-12-05)
- Used: `assets/audio/sfx/*.ogg` (imported by `tools/audio/import_plinkfx.py`)
- License: the sounds are dedicated to the public domain under CC0 1.0 Universal; no credit required.
  The plinkfx engine and tooling code (MIT) is not included in this project.
