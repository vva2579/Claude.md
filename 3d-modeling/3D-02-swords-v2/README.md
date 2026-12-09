# 3D-02: Five low-poly swords, v2 (Blender only, Looks only)

Same five themes as 3D-01, rebuilt with the approved 3D-01 rules: 5–6 studs
long, sharp tips and edges, much more modeled detail, blades fixed to the
hilt. Model only: no effects, no animations (Looks graded only).
Modeled and rendered in Blender (Eevee).

| Result | Sword | Length | Triangles |
|---|---|---|---|
| `result-1` | Knight Sword v2 | 5.76 studs | 2,620 |
| `result-2` | Crystal Sword v2 | 5.93 studs | 1,760 |
| `result-3` | Flame Sword v2 | 5.78 studs | 3,014 |
| `result-4` | Wooden Starter Sword v2 | 5.32 studs | 1,776 |
| `result-5` | Legendary Sword v2 | 6.00 studs | 3,502 |

Each `result-N/`: `<Name>.fbx` (Studio Import 3D), `<Name>.blend`,
`SetupSword.luau` (Command Bar: turns the import into a Tool with the
right colors/materials), `preview.png` (R6 character holding it + close-up;
also `preview-hand.png`, `preview-closeup.png`), `layout.json`.

Studio: avatar R6 → File > Import 3D the `.fbx` → paste `SetupSword.luau`
in the Command Bar → the Tool is in StarterPack.

Source: `_src/rN/model.py` (bpy; kit in `3d-modeling/_blender/`:
`lowpoly.py` modeling, `preview.py` R6 rig + Eevee renders).
Run: `python _src/rN/model.py` with the `bpy` module installed.
