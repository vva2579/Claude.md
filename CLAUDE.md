# Roblox Skill Training: Knowledge Base

This file is the default working standard for any Roblox work for this user.
It is built from the user's grades (1–10) and feedback. Grades measure how
closely work matches **the user's personal taste**, not general quality.

Rules here override generic Roblox or design conventions. When a rule and a
generic best practice conflict, follow the rule.

## How to use this file

- Before any assignment: read the General section, the section for the skill,
  Common Mistakes, and Successful Patterns.
- After any graded assignment: follow the Feedback Loop below. Never only
  acknowledge feedback.
- Every rule must be concrete and testable ("blade length 3.5–4.5 studs",
  "max 2 accent colors"), never vague ("make it look better").
- Tag each rule with its evidence: assignment ID, result number, and the
  grade that produced it, as `(ID rN, L#/F#)`. Example: `(3D-01 r2, L9/F6)`.
- Rules marked `[tentative]` come from one data point. Promote to firm after a
  second consistent grade; delete if contradicted.

## Grading system

Every result gets **two separate grades**, each 1 to 10:

- **Looks (L):** visual quality: shape, proportion, color, materials,
  layout, VFX appearance, polish.
- **Functionality (F):** how it works in motion, **mostly the animations**:
  timing, smoothness, weight, anticipation and follow-through, tweens,
  transitions, plus whether the mechanic works as intended.

Consequences for every skill:
- Every result must have animation to grade, not just a static object.
  3D models ship with fitting animations (e.g. weapon idle, equip, swing;
  props that open, spin, bob). Abilities ship with character animations and
  animated VFX. UI ships with open/close, hover, press and value-change
  tweens. Games ship with all of these in context.
- Previews must show motion: provide an animated preview (GIF or short
  video) for every result, alongside any still image.
- Learn from the two grades separately. A high L with a low F means the look
  is right and the motion is wrong: keep the look, fix the animation. Write
  Looks rules and Functionality rules as separate lists in each skill section.

## Training sessions

Four independent sessions share this repository:

| Skill | Folder | Assignment IDs |
|---|---|---|
| 3D Modeling | `3d-modeling/` | `3D-01`, `3D-02`, ... |
| Ability Making | `abilities/` | `AB-01`, `AB-02`, ... |
| UI Designing | `ui/` | `UI-01`, `UI-02`, ... |
| Building (game integration) | `building/` | `BG-01`, `BG-02`, ... |

Each assignment lives in `<folder>/<ID>-<short-name>/`, with one subfolder per
result (`result-1/`, `result-2/`, ...) so each can be graded separately.

## Feedback loop (after every graded assignment)

1. Record both grades (Looks and Functionality) for each result and the
   user's words verbatim in `feedback/<skill>.md` under the assignment ID.
2. Compare high-graded vs low-graded results from the same assignment,
   separately for Looks and for Functionality: list what concretely differs
   (shape, proportion, color, layout for Looks; animation timing, easing,
   weight, transitions, behavior for Functionality).
3. Turn each difference into a draft rule (new, or a refinement of an
   existing rule), with its evidence tag. Do not write it into this file yet.
4. **Present the conclusions to the user and wait for their reply** before
   changing this file. Show, per result and then overall:
   - What earned the Looks grade and what earned the Functionality grade.
   - Each draft rule, marked as new / refined / removed, with its tag.
   - What goes into Common Mistakes and Successful Patterns.
   - What you will do differently on the next assignment.
   Then ask if they want to add, correct or remove anything.
5. Apply the user's additions and corrections. The user's own words outrank
   your conclusions: when they add a point, record it verbatim in
   `feedback/<skill>.md` and turn it into a rule tagged `(ID, user)`. If they
   reject a conclusion, drop it.
6. Write the confirmed rules into the skill section, add disliked choices to
   Common Mistakes, and add results with Looks or Functionality of 8+ to
   Successful Patterns with a path to the files, noting which grade earned it.
7. Update the grade history table.
8. Commit and push (`git pull --rebase` first: other sessions edit this file
   too; only touch your own skill section plus the shared sections).

## Grade history

Grades per result as `L/F` (Looks/Functionality), e.g. `r1 8/5, r2 6/7`.

| Assignment | Task | Grades (L/F per result) | Avg L | Avg F | Top lesson |
|---|---|---|---|---|---|
| UI-01 | Low-poly gamepass/product store, 5 variants | r1 5/2, r2 3/2, r3 4/2, r4 5/2, r5 5/2 | 4.4 | 2.0 | Special deal must be the star; UI must animate while idle |
| UI-02 | Store v2: kit v2, idle animation, rainbow special | r1 6/6, r2 3/4, r3 3/7, r4 4/6, r5 6/6 | 4.4 | 5.8 | Idle motion works; violet + Fredoka wins, dark navy / brown / pastel lose |
| UI-03 | Store v3: violet lead, side tabs, purchase burst | r1 6/5, r2 6/6, r3 7/7, r4 6/6, r5 4/4 | 5.8 | 5.6 | Opaque colored panel, side tabs, calm motion; no transparency or popup overload |
| 3D-01 | Five low-poly swords (Blender mesh, scripted anims) | r1 5/1, r2 2/1, r3 4/1, r4 1/1, r5 5/1 | 3.4 | 1.0 | Swords must be 5+ studs, sharp and detailed; scripted anims failed, paused |
| 3D-02 | Swords v2 in Blender (Looks only) | r1 5/–, r2 5/–, r3 4/–, r4 5/–, r5 5/– | 4.8 | – | Length + sharpness fixed; the blade itself needs sculpted detail |
| 3D-03 | New swords, blade-first detail (Looks only) | r1 5/–, r2 7/–, r3 2/–, r4 3/–, r5 6/– | 4.6 | – | Best so far: Dragonbone (concept through blade + hilt, strong contrast) |

---

## General Roblox development standards

Defaults until the user's feedback says otherwise:

- Code is Luau, `--!strict` where practical, typed function signatures.
- Use `game:GetService()` for every service; never index services by name.
- Server authority: the server validates all gameplay (damage, cooldowns,
  hits, purchases). The client only requests and renders.
- RemoteEvents/RemoteFunctions live in `ReplicatedStorage.Remotes`; every
  server handler validates argument types, ranges and rate.
- Shared modules in `ReplicatedStorage.Shared`, server-only code in
  `ServerScriptService`, client code in `StarterPlayerScripts` /
  `StarterGui`.
- Tunable numbers (damage, cooldowns, sizes, colors) go in one config table
  at the top of a module, not scattered as magic numbers.
- Clean up: disconnect connections, destroy temporary instances, use
  `Debris` or explicit lifetimes for effects.
- Names: PascalCase for instances and modules, camelCase for locals.

### Delivery format (default; change if the user prefers another)

Results are produced without Roblox Studio, so each result ships as:
- **3D models:** modeled in **Blender** (user's choice): a low-poly mesh
  exported as `.fbx` (Studio: File > Import 3D) plus the `.blend`, and a Luau
  setup script (Command Bar) that turns the import into a working Tool/Model
  with colors, materials, effects and its animations, plus `preview.png` and
  an animated `preview.gif` for grading.
- **Abilities:** ready-to-drop scripts (server, client, shared config) with a
  short setup note, plus a written breakdown of the timeline (windup, active,
  recovery, VFX, SFX, camera) and an animated preview.
- **UI:** a Luau script that builds the `ScreenGui` with all its tweens,
  plus a still preview and an animated preview of its transitions.
- **Building (games):** a Rojo-compatible project (`default.project.json` +
  `src/` mapped to services) so the whole game syncs into Studio, plus a
  design doc (`DESIGN.md`: core loop, progression, systems list) and
  previews of key moments.

## 3D Modeling guidelines

### Looks rules
- Swords are 5.0–6.0 studs long in total (blade at least 3.6 studs).
  4.3–4.5 studs read as "not long enough"; 5.15 got no length complaint.
  (3D-01 r1 L5, r3 L4, r4 L1; confirmed 3D-02, no length complaints)
- Every blade has a sharp pointed tip and sharp edges, starter and wooden
  swords included; never a rounded or plank-shaped tip.
  (3D-01 r4 L1; confirmed 3D-02 r4 L1→5)
- The blade carries the detail, at least as much as the hilt: stepped
  bevels, a separate edge band (own color/material) along the sharp edge,
  a center ridge, a sculpted ricasso near the guard, modeled engravings and
  a shaped profile. A plain blade with one fuller caps the grade at ~5
  however detailed the hilt is; triangle count alone is not quality.
  (3D-02 r1 L5, r2 L5, r3 L4, r5 L5)
- Blade decoration is sculpted, never flat stickers: no thin flat neon
  lines, flat slash marks, or a flat strip with dots. Use raised relief,
  channels with beveled walls, and gems set in sockets.
  (3D-02 r3 L4, r5 L5; confirmed 3D-03 r2 L7, sculpted vertebrae)
- Color contrast: every weapon has at least 3 clearly distinct value/hue
  zones (e.g. light body, dark edge, one saturated accent); never one color
  family throughout. (3D-03 r1 L5 "everything the same color"; r2 L7
  bone + obsidian + red)
- One strong concept carried through the whole weapon, in both blade and
  hilt, using the theme's own forms (vertebrae, claws, skull, horns), like
  the best result so far. `[tentative]` (3D-03 r2, L7)
- Every hilt/guard element has real volume (lofted, tapered, beveled,
  sculpted); no flat 2D outlines given thickness. Large dark surfaces get
  relief that catches light. `[tentative]` (3D-03 r3, L2)
- The tip is one clean point that continues the blade's lines; no chopped or
  angled cut. Curved blades taper smoothly into the point. `[tentative]`
  (3D-03 r4, L3 "the tip and blade shape look awful")
- A legendary/rare blade has a distinctive silhouette (flares, curves,
  notches, wings running into the blade), not a plain straight leaf.
  `[tentative]` (3D-02 r5, L5)
- Each sword's hilt has one element unique to its theme (a shaped guard,
  carved motif), never a plain plank guard. The user calls the hilt "נדן".
  (3D-02 r4 L5; confirmed 3D-03 r2 L7)
- Enough modeled detail to read as quality: about 300–600 triangles was
  "low quality". A common sword gets at least ~1,500 triangles (beveled
  edges, layered guard, fuller, wrapped grip); a rare/legendary one at least
  ~3,000 and must look clearly richer than the common ones. `[tentative]`
  (3D-01 r4 L1, r5 L5)
- The blade is fixed to the hilt: no spinning or floating blade. `[tentative]`
  (3D-01 r2, L2)
- Crystal/glass blades are only slightly transparent (transparency about
  0.1 or less): mostly solid color, facets doing the work. Refines "transparent
  is fine". (3D-01, user; 3D-02 r2 L5 "a bit too transparent")

### Functionality rules
- Paused: no animations or effects for now; grade Looks only. (3D-01, user)

Stated by the user (firm, not from grades):
- Make 3D models in Blender, not from Roblox Parts. (3D-01 brief)
- Use only Blender: model, animate and render previews (PNG/GIF) in Blender.
  Do not build or use custom renderers/emulators for 3D. (3D-01, user)
- Weapons are scaled to the R6 character. For now each result is only a
  model: no animations, no effects. (3D-01, user)
- The preview shows only the weapon itself, no character holding it.
  (3D-02, user)

Starting assumptions (unconfirmed, revise from feedback):
- Clean silhouettes readable at gameplay distance.
- Consistent scale relative to the R15 character (about 5 studs tall).
- Limited, deliberate palette; materials chosen per part.
- Anchored, sensibly named parts, grouped in one `Model` with a `PrimaryPart`.

## Ability Making guidelines

_No graded data yet. Rules will be added from AB-01 onward._

Starting assumptions (unconfirmed, revise from feedback):
- Every ability has a clear windup, active phase and recovery.
- Hit detection is server-validated; effects are client-rendered.
- Feedback on hit: VFX, sound, and a small camera response.

## UI Designing guidelines

_No graded data yet. Rules will be added from UI-01 onward._

Stated by the user (firm, not from grades):
- Store UIs must look appealing and colorful, with the color in the right
  places, and must not feel overwhelming. (UI-01 brief)
- A "store" means a gamepass / developer-product shop in a scrollable
  container, like the user's references: tab row, currency + red close X,
  section-header pills, value-tier cards ("Good / Great / Most Value"
  ribbons), wide gamepass cards, green Robux price buttons. (UI-01 brief)
- Design in Figma: every result also goes into the UI Figma file as
  editable layers (team "Super City";
  https://www.figma.com/design/Dioq4Y4JMX9otiViIxswAR). (UI-01 brief)
- Without Roblox Studio open, the user wants an in-game simulation:
  render with `ui/_emulator` (runs the real Luau script, draws it over a game
  scene with the top bar) and ship `preview.png`, `preview-scrolled.png`,
  `preview-phone.png` and `preview.gif` (open, hover, press, tab switch and
  close, played on a virtual clock with a scripted cursor). (UI-01 brief)

Looks rules (from grades):
- Every store opens with a featured special-deal section: the largest card,
  with its own big item art, ray burst + glow, a LIMITED / BEST DEAL tag, the
  struck-through old price and a SAVE tag. (UI-01 r3, L4) (UI-01 r2, L3)
  (UI-01 r1, L5)
- Every gamepass gets its own color identity and its own art; never uniform
  plain rows or neutral cards for passes. (UI-01 r4, L5) (UI-01 r3, L4)
- Special and bundle items get a soft glow behind their art. (UI-01 r5, L5)
- A rainbow / color-cycling effect goes only on special or limited items
  (title, outline or tag), never on the whole UI. (UI-01 r1, L5) [tentative]
- Frames are built with depth: drop shadow, top highlight edge, inner shadow;
  icons have more facets and detail than flat 3-4 shape icons.
  (UI-01 r1, L5) (UI-01 r4, L5)
- Default layout skeleton: Shop title, tab row, currency and red X along the
  top; featured banner with side deals; then sections. (UI-01 r1, L5)
  (UI-02 r1, L6). The skeleton always sits inside a panel; the no-panel
  variant is dropped. (UI-03 r1, L6)
- All content sits on a solid, opaque panel; the game never shows through
  the gaps between cards. No-panel floating layouts read as "scattered" and
  "transparent". (UI-03 r1, L6) (UI-03 r3, L7) (UI-03 r5, L4)
- The panel carries color (e.g. a violet-tinted body), not dull neutral
  charcoal ("not eye-catching enough"). (UI-03 r2, L6) [tentative]
- Attention budget: at most 2 pulsing/popping elements at once (the special
  deal's tag plus one); ribbons and tags on other cards stay still.
  (UI-03 r4, L6) (UI-03 r5, L4)
- A dark neutral framed panel with a violet-magenta header, like the user's
  reference screenshots, also works. (UI-02 r5, L6)
- Lead color is violet/purple (special deal and/or header), font is
  Fredoka One. Both L6 results did this. (UI-02 r1, L6) (UI-02 r5, L6)
  [tentative]
- No dark night-navy chrome, no warm dark-brown panel, no Luckiest Guy.
  (UI-02 r2, L3) (UI-02 r3, L3) (UI-01 r3, L4)
- No light cream / pastel theme. (UI-02 r4, L4) [tentative]

Functionality rules (from grades):
- The UI must feel alive while idle, not only on interaction: shine sweeps
  across buy buttons and special cards every few seconds, slowly rotating
  ray bursts, bobbing item icons, pulsing ribbons/tags, cycling rainbow on
  special items, pulsing glows. Hover + press + open alone scored F2.
  (UI-01 r1-r5, F2)
- Transitions: staggered card entrance on open, tab-switch transition,
  currency count-up; keep tweened hover and press. (UI-01 r1-r5, F2)
- The idle animation layer works: it lifted F from 2 to about 6.
  (UI-02 r1-r5, F4-7)
- Tab navigation: a vertical side tab column with a highlight that slides
  between tabs, plus an animated scroll to the section. (UI-02 r3, F7)
  (UI-03 r3, F7)
- Calm motion: idle motion yes, but one effect per element and no extra
  layers of entrance slides and bounces; piling on motion scored F4.
  (UI-03 r5, F4) [tentative]
- A carousel must not page by itself while it is off screen. (UI-02 r2, F4)
  [tentative]

Starting assumptions (unconfirmed, revise from feedback):
- Scale-based sizing with `UIAspectRatioConstraint` so layouts hold on phone
  and PC; respect the top-bar inset.
- Consistent spacing, corner radius and type scale across one UI.
- Hover/press feedback on every button (tween, not instant).

## Building guidelines (mechanics, game loop, full games)

This skill combines the other three into playable games. It must reuse the
3D Modeling, Ability Making and UI Designing rules above, not invent new
styles: models, abilities and UI inside a game follow their own sections.

_No graded data yet. Rules will be added from BG-01 onward._

Starting assumptions (unconfirmed, revise from feedback):
- Every game has a written core loop before any code: the 30-second loop
  (moment-to-moment action), the 5-minute loop (a session goal and reward),
  and the long-term loop (progression that brings players back).
- Each mechanic states what the player does, what feedback they get, and
  how it feeds the loop. A mechanic that feeds no loop is cut.
- Rewards are visible and frequent early; the first reward comes within the
  first minute of play.
- Systems are separate modules (data/saving, combat, economy, UI controller,
  round/state manager) talking through clear interfaces, not one big script.
- Player data saves with `DataStoreService` behind a wrapper with retries
  and session locking; never lose progress on leave or shutdown.
- Balance numbers (rewards, prices, XP curves, spawn rates) live in one
  config module so they can be tuned without touching logic.

## Common mistakes to avoid

_Filled from low grades. Each entry: the mistake, why the user disliked it,
evidence tag._

- UI: a store with no special-deal section ("No special deals"). (UI-01 r2, L3)
- UI: gamepasses as uniform plain rows or cards with no identity ("other
  passes look not special and appealing enough"). (UI-01 r3, L4)
- UI: static UI whose only motion is hover, press and open ("lacks alot of
  animations"). (UI-01 r1-r5, F2)
- UI: flat, simple icons and frames ("more dedication to the base build of
  the ui frames", "shaping higher quality assets"). (UI-01 r1, L5) (UI-01 r4, L5)
- UI: dark night-navy chrome. (UI-02 r2, L3)
- UI: warm dark-brown panel with Luckiest Guy. (UI-02 r3, L3) (UI-01 r3, L4)
- UI: transparent / floating layout with no panel ("מפוזר מדי", "מבולגן
  ושקוף"). (UI-03 r1, L6) (UI-03 r5, L4)
- UI: too many popups and pulsing things at once ("יותר מדי popups ודברים
  שקופצים לעין וזה מסיח את הדעת"). (UI-03 r4, L6)
- UI: dull neutral charcoal panel ("לא מושך מספיק את העין"). (UI-03 r2, L6)

- 3D: swords shorter than ~4.5 studs: "not long enough". (3D-01 r1 L5, r3 L4, r4 L1)
- 3D: a blunt, rounded plank of a blade: "not sharp, not long, low quality". (3D-01 r4, L1)
- 3D: a spinning (floating) blade: "looks weird that the blade spins". (3D-01 r2, L2)
- 3D: too little detail (300–600 triangles) for the sword's tier: "not
  high quality enough for a sword of this level". (3D-01 r5, L5)
- 3D: scripted Motor6D/C0 equip-idle-swing animations: "the animation just
  doesn't look good", F1 on all five. (3D-01 r1–r5, F1)
- 3D: previews from a self-built renderer instead of Blender. (3D-01, user)
- 3D: all the detail in the hilt, a plain blade with one fuller: "not enough
  detail in the blade itself". (3D-02 r1 L5, r2 L5)
- 3D: flat neon lines and slash "cracks" on the blade: "the details look
  cheap". (3D-02 r3, L4)
- 3D: a flat gold strip with dot gems on a plain straight leaf blade: "the
  blade looks bad in both shape and details". (3D-02 r5, L5)
- 3D: crystal blade at transparency 0.18: "a bit too transparent". (3D-02 r2, L5)
- 3D: a plain plank crossguard: "the hilt lacks uniqueness". (3D-02 r4, L5)
- 3D: a weapon in one color family (pale blue/white throughout): "not nice
  that everything is the same color". (3D-03 r1, L5)
- 3D: flat extruded wing plates, a large plain dark blade and thin line
  ridges: "looks very low quality and cheap". (3D-03 r3, L2)
- 3D: a curved blade that widens and ends in a chopped tip: "the tip and
  blade shape look awful". (3D-03 r4, L3)

## Successful design patterns and examples

_Filled from results graded 8+. Each entry: what worked, path to the files,
evidence tag._

## Lessons learned from grades and feedback

_Cross-skill patterns in the user's taste (e.g. preferred color moods, level
of detail, pacing) that show up in more than one skill._
