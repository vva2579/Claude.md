# Roblox UI emulator

Previews Roblox GUI build scripts without Studio.

- `mock.luau`: a stand-in for the Roblox API (Instance, UDim2, Color3, Enum,
  TweenService, ...). The real build script runs against it in Luau (WASM, `luau-web`).
- `renderer.js`: lays the resulting ScreenGui tree out with Roblox rules
  (UDim2, AnchorPoint, UIPadding, list/grid layouts, constraints, UIScale,
  UICorner, UIStroke, UIGradient, TextScaled, clipping) in Chromium.
- `scene.js`: the low-poly game scene and top bar drawn behind the UI.
- `run.mjs <script.luau> <outDir>`: writes `preview.png` (1920x1080),
  `preview-scrolled.png` (scroll frames at the bottom) and
  `preview-phone.png` (844x390 landscape @2x).
- `figma-pack.mjs`, `figma-calls.mjs`, `figma-builder.js`: export a render to
  Figma as editable layers (octagons become one vector, facets become
  triangles, low-poly fields and ray bursts are regenerated from their seeds).

Setup: `npm install` in this folder. Chromium and Playwright come from the environment.
Limits: no image assets (ImageLabel draws only its background); tweens apply
their end state at once; input events never fire.
