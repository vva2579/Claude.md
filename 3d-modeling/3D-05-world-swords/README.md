# 3D-05: Five swords for the game's worlds (Blender only, Looks only)

The game's worlds, in order: Grass World → Desert → King Castle. Two swords
per early world (starter + upgrade) and the royal sword for King Castle; each
step is richer than the last. Built on all approved rules plus the 3D-04
lessons (sword profile: full width up to ~3.7 studs then one taper; widest at
the guard, never a narrow base that "grows").

| Result | World | Sword | Length | Triangles |
|---|---|---|---|---|
| `result-1` | Grass World (starter) | Meadow Guardian: steel, sculpted climbing leaves + vine at the ricasso, leaf guard, acorn pommel | 5.79 | 3,618 |
| `result-2` | Grass World (upgrade) | Verdant Champion: emerald edges, grass-blade relief, socketed emerald, layered gold leaf guard, bud pommel | 5.74 | 4,084 |
| `result-3` | Desert (starter) | Nomad's Blade: sun-bleached steel, bronze edges, sun + dune reliefs, crescent guard, cloth wrap + tassel | 5.97 | 3,912 |
| `result-4` | Desert (rare) | Sunscarab Blade: bronze-gold, lapis edges, scarab + glyph reliefs, symmetric scarab-wing guard on a gold crossguard, ring pommel | 5.88 | – |
| `result-5` | King Castle (royal) | Kingsblade: silver, gold edges, crown on a blue shield, socketed rubies, crown guard with fleurs, velvet + gold wire, crowned pommel | 6.00 | 6,468 |

Each folder: `<Name>.fbx` (Studio Import 3D), `<Name>.blend`,
`SetupSword.luau` (Command Bar: Tool with colors/materials), `preview.png`,
`layout.json`. Source: `_src/rN/model.py` + `_src/common.py`.

Revision (user feedback): blades start inside their guards (no gap); edge
bands widen into the tip so the whole tip is edge-colored; fuller,
symmetric tips (taper exponent 2, thinning blade); Meadow gets a center leaf
joining the side leaves; Verdant and Sunscarab get a solid crossguard with
the decoration on it; Nomad's grip reaches the guard and the pommel.
