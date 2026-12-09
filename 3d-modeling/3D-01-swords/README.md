# 3D-01: Five low-poly swords (Blender)

| Result | Sword | Length | Idle | Equip | Swing |
|---|---|---|---|---|---|
| `result-1` | Classic Knight Sword | 4.32 studs | glint sweeps up the blade, breathing sway | drawn up with a salute flourish | forehand diagonal + backhand, silver trail |
| `result-2` | Crystal Sword | 4.54 studs | blade hovers and turns, 3 orbiting shards, core pulses, sparkles | blade rises out of the hilt, shards spiral in | flowing sweep + rising cut, cyan trail |
| `result-3` | Flame Sword | 4.42 studs | molten core flickers, flames lick up, embers rise | core ignites guard to tip, flare | heavy overhead chop + wide sweep, fire trail, ember burst |
| `result-4` | Wooden Starter Sword | 3.52 studs | bouncy sway, twirl in the hand every few seconds | flipped end over end into the hand | cartoony bonk + bat swing, dust puff |
| `result-5` | Legendary Sword | 5.15 studs | rune wave guard to tip, heart gem pulses, gold halo floats, sparkles | raised to the sky with a flash | grand diagonal + wide backhand, gold-violet trail |

Scale: R6 character is 5 studs tall (arm 2 studs); grips are 0.9–1.0 studs
so one R6 hand holds them.

## Files per result

- `<Name>.fbx`: the low-poly mesh from Blender, one mesh per color/material.
- `<Name>.blend`: the Blender file, to edit the model.
- `SetupSword.luau`: turns the import into a working Tool (colors,
  materials, Neon, effects, animations).
- `SwordAnimator.client.luau`: readable copy of the animator the setup
  script puts inside the Tool.
- `preview.png` (in hand + close-up), `preview.gif` (equip, idle, 2-hit combo).
- `layout.json`, `sword.glb`: export data used by the setup script and the previews.

## Use in Studio

1. Game Settings > Avatar > set the avatar type to **R6**.
2. File > **Import 3D** > pick `<Name>.fbx` > Import (default options).
3. Paste all of `SetupSword.luau` into the **Command Bar**, press Enter.
   The Tool appears in **StarterPack**. Press Play, equip it and click to swing.

Animations are scripted Motor6D/weld offsets (no uploads needed). They run
on the client, so other players see the default hold pose; for multiplayer,
publish them as Animation assets later.

## Source

- `_src/result-N/model.py`: Blender (bpy) script that models the sword
  (kit: `3d-modeling/_blender/lowpoly.py`).
- `_src/result-N/sword.luau`: tool settings, effects and animation clips.
- `_kit/`: shared setup + animator; `node _kit/build.mjs 1 2 3 4 5` rebuilds
  the setup scripts.
- Previews: `3d-modeling/_emulator` runs the real `SetupSword.luau` on an
  R6 rig with the Blender mesh and renders the PNG/GIF.
