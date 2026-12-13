# pixelfx — pinned vendor copy

- Upstream: https://github.com/patch-gg/pixelfx (MIT)
- Commit: `5294518ce7c72e48b6100a744596e0acf57f2826` (2026-11-12, "Link pixelfx's page on Patch (#13)")
- package.json version: 0.3.1
- Vendored: 2026-12-02

Copied: `src/`, `tools/`, `docs/AUTHORING.md`, `docs/CATALOG.md`, `LICENSE`, `NOTICE.md`, `package.json`, `README.md`.
Not copied on purpose: `gallery/` (it carries the **Patch Pixel** font, which is not MIT and is not used in this
project), `.github/`, `.claude-plugin/`, `docs/readme/` (images), `package-lock.json`.
Removed after copying: `tools/build-gallery.mjs` and `tools/serve.mjs` (gallery-only; the first embeds the Patch
Pixel font), the `gallery` npm script and the `esbuild` devDependency (gallery build only).

To update: re-clone upstream at a new commit, copy the same paths, re-run
`node tools/pixelfx/tools/check.mjs` on the effects the game uses, and update this file and THIRD_PARTY_NOTICES.md.
