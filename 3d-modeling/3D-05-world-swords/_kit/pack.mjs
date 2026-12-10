// Builds WorldSwords-Roblox.zip: the five FBX models, one Command Bar script
// that turns all five imports into Tools, the previews and install notes.
import { readFileSync, writeFileSync, mkdirSync, copyFileSync, rmSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { execFileSync } from 'node:child_process'
const here = dirname(fileURLToPath(import.meta.url))
const root = join(here, '..')
const SWORDS = [
  ['result-1', 'MeadowSword', 'Meadow Guardian', 'Grass World', 'starter'],
  ['result-2', 'VerdantSword', 'Verdant Champion', 'Grass World', 'upgrade'],
  ['result-3', 'NomadSword', "Nomad's Blade", 'Desert', 'starter'],
  ['result-4', 'SunscarabSword', 'Sunscarab Blade', 'Desert', 'rare'],
  ['result-5', 'Kingsblade', 'Kingsblade', 'King Castle', 'royal'],
]
const num = (n) => String(Math.round(n * 10000) / 10000)
const out = join(root, '_pack', 'WorldSwords-Roblox')
rmSync(join(root, '_pack'), { recursive: true, force: true })
mkdirSync(join(out, 'models'), { recursive: true })
mkdirSync(join(out, 'previews'), { recursive: true })
const blocks = []
SWORDS.forEach(([folder, model, name, world, tier], i) => {
  const L = JSON.parse(readFileSync(join(root, folder, 'layout.json'), 'utf8'))
  copyFileSync(join(root, folder, `${model}.fbx`), join(out, 'models', `${model}.fbx`))
  copyFileSync(join(root, folder, 'preview.png'), join(out, 'previews', `${i + 1}-${model}.png`))
  const rows = Object.entries(L.parts).map(([k, p]) => `\t\t\t${k} = { size = { ${p.size.map(num).join(', ')} }, pos = { ${p.pos.map(num).join(', ')} }, color = { ${p.color.join(', ')} }, material = "${p.material}", transparency = ${p.transparency} },`)
  blocks.push([`\t{`, `\t\tmodel = "${model}", name = "${name}", world = "${world}", tier = "${tier}",`, `\t\tparts = {`, ...rows, `\t\t},`, `\t},`].join('\n'))
})
const script = `--!nonstrict
-- World Swords (Grass World, Desert, King Castle): builds all five sword Tools.
-- 1. Avatar type R6 (Game Settings > Avatar).
-- 2. File > Import 3D: import each .fbx from the models folder (default options).
--    Each import becomes a Model in Workspace named after its file.
-- 3. Paste this whole script into the Command Bar and press Enter.
-- Result: ServerStorage.WorldSwords holds the five Tools (one folder per world),
-- with attributes World and Tier. Set GIVE_IN_STARTERPACK = true to also drop a
-- copy of each into StarterPack for quick testing. Imports that are found are
-- consumed; missing ones are reported and skipped.
local GIVE_IN_STARTERPACK = false

local ServerStorage = game:GetService("ServerStorage")
local StarterPack = game:GetService("StarterPack")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Mesh layouts exported from Blender (studs, Roblox axes; grip centered at the origin)
local SWORDS = {
${blocks.join('\n')}
}

local function buildTool(def): Tool?
	local model = workspace:FindFirstChild(def.model, true)
	if not (model and model:IsA("Model")) then
		warn(("WorldSwords: %s.fbx is not imported yet; skipped"):format(def.model))
		return nil
	end
	for partName in def.parts do
		local mp = model:FindFirstChild(partName, true)
		if not (mp and mp:IsA("BasePart")) then
			warn(("WorldSwords: %s is missing the mesh '%s'; skipped"):format(def.model, partName))
			return nil
		end
	end
	local tool = Instance.new("Tool")
	tool.Name = def.model
	tool.ToolTip = def.name
	tool.Grip = CFrame.new(0, 0, 0)
	tool.CanBeDropped = false
	tool:SetAttribute("World", def.world)
	tool:SetAttribute("Tier", def.tier)
	tool:SetAttribute("DisplayName", def.name)
	local origin = CFrame.new(0, 20, 0)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.3, 1, 0.3)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CFrame = origin
	handle.Parent = tool
	for partName, info in def.parts do
		local mp = model:FindFirstChild(partName, true) :: BasePart
		local offset = CFrame.new(info.pos[1], info.pos[2], info.pos[3])
		mp.Anchored = false
		mp.CanCollide = false
		mp.Massless = true
		mp.Size = Vector3.new(info.size[1], info.size[2], info.size[3])
		mp.Color = Color3.fromRGB(info.color[1], info.color[2], info.color[3])
		mp.Material = Enum.Material[info.material]
		mp.Transparency = info.transparency
		mp.CastShadow = info.material ~= "Neon"
		mp.CFrame = origin * offset
		local weld = Instance.new("Weld")
		weld.Name = partName
		weld.Part0 = handle
		weld.Part1 = mp
		weld.C0 = offset
		weld.Parent = handle
		mp.Parent = tool
	end
	model:Destroy()
	return tool
end

local recording = ChangeHistoryService:TryBeginRecording("Build World Swords")
local root = ServerStorage:FindFirstChild("WorldSwords") or Instance.new("Folder")
root.Name = "WorldSwords"
root.Parent = ServerStorage
local built = 0
for _, def in SWORDS do
	local tool = buildTool(def)
	if tool then
		local worldFolder = root:FindFirstChild(def.world) or Instance.new("Folder")
		worldFolder.Name = def.world
		worldFolder.Parent = root
		local old = worldFolder:FindFirstChild(def.model)
		if old then
			old:Destroy()
		end
		tool.Parent = worldFolder
		if GIVE_IN_STARTERPACK then
			local oldPack = StarterPack:FindFirstChild(def.model)
			if oldPack then
				oldPack:Destroy()
			end
			tool:Clone().Parent = StarterPack
		end
		built += 1
	end
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(("WorldSwords: built %d of %d swords in ServerStorage.WorldSwords"):format(built, #SWORDS))
`
writeFileSync(join(out, 'SetupWorldSwords.luau'), script)
writeFileSync(join(out, 'README.md'), `# World Swords: Roblox package

Five low-poly swords for the game's worlds, modeled in Blender, sized for R6
(5.7–6.0 studs long, grip centered on the hand). Model only: no effects, no
animations yet.

| # | World | Tier | Tool name | File |
|---|---|---|---|---|
| 1 | Grass World | starter | MeadowSword (Meadow Guardian) | models/MeadowSword.fbx |
| 2 | Grass World | upgrade | VerdantSword (Verdant Champion) | models/VerdantSword.fbx |
| 3 | Desert | starter | NomadSword (Nomad's Blade) | models/NomadSword.fbx |
| 4 | Desert | rare | SunscarabSword (Sunscarab Blade) | models/SunscarabSword.fbx |
| 5 | King Castle | royal | Kingsblade | models/Kingsblade.fbx |

## Install in Roblox Studio

1. Game Settings > Avatar: avatar type **R6**.
2. File > **Import 3D**, pick each \`.fbx\` in \`models/\`, Import with the default
   options. Each one lands in Workspace as a Model named after its file.
3. Open the **Command Bar** (View > Command Bar), paste all of
   \`SetupWorldSwords.luau\`, press Enter.
4. The five Tools are in **ServerStorage > WorldSwords > <world>**, each with
   attributes \`World\`, \`Tier\` and \`DisplayName\` for shops or rewards.
   For a quick test set \`GIVE_IN_STARTERPACK = true\` at the top of the script
   and run it again (it replaces older copies).

The script sets every mesh's size, color and material from the Blender
layout, so the result does not depend on the importer's unit setting.
\`previews/\` has a picture of each sword.

## בעברית

1. הגדרות משחק > Avatar: סוג דמות **R6**.
2. File > **Import 3D** ולייבא כל קובץ \`.fbx\` מתיקיית \`models\` (אפשרויות ברירת מחדל).
3. להדביק את כל \`SetupWorldSwords.luau\` ב-**Command Bar** וללחוץ Enter.
4. החרבות נמצאות ב-**ServerStorage > WorldSwords**, בתיקייה לכל עולם, עם התכונות
   \`World\`, \`Tier\`, \`DisplayName\`. לבדיקה מהירה: \`GIVE_IN_STARTERPACK = true\`.
`)
execFileSync('zip', ['-qr', join(root, 'WorldSwords-Roblox.zip'), 'WorldSwords-Roblox'], { cwd: join(root, '_pack') })
rmSync(join(root, '_pack'), { recursive: true, force: true })
console.log('WorldSwords-Roblox.zip')
