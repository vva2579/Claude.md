# 3D-03: Five new swords (Blender only, Looks only, blade-first detail)

New themes, built on the approved 3D-01/3D-02 rules: 5–6 studs, sharp,
fixed blades, and this round the blade carries the detail: separate edge
bands, raised ridges, sculpted reliefs and socketed gems (no flat
stickers); each hilt has one element unique to its theme. Preview shows the
sword only (user's request). Modeled and rendered in Blender (Eevee).

| Result | Sword | Length | Triangles | Blade detail | Unique hilt |
|---|---|---|---|---|---|
| `result-1` | Frost Greatsword | 5.90 | 3,552 | ice edge bands, ice ridge, ice-shard reliefs, frost rune on the ricasso | fan of ice shards |
| `result-2` | Dragonbone Blade | 5.84 | 4,065 | serrated bone spine, obsidian cutting edge, vertebrae relief | dragon skull with horns, red eyes |
| `result-3` | Shadow Reaver | 5.80 | 3,538 | curved, violet steel edges, back notch + hooked tip, 3 socketed gems on a raised spine | bat wings |
| `result-4` | Tidecaller Scimitar | 5.61 | 4,366 | curved and widening, white-gold edges, crescent wave reliefs | coral branches, pearl pommel |
| `result-5` | Sunforged Paladin Sword | 6.00 | 5,314 | blade wings + flame flare silhouette, gold edges and ridge, sun socket with relief rays, V chevrons | sunburst guard |

Each `result-N/`: `<Name>.fbx` (Studio Import 3D), `<Name>.blend`,
`SetupSword.luau` (Command Bar: Tool with the right colors/materials),
`preview.png`, `layout.json`. Source: `_src/rN/model.py` (bpy) using
`3d-modeling/_blender/lowpoly.py` (`blade_parts`, `ridge`, `relief`,
`socket_gem`) and `preview.py`.
