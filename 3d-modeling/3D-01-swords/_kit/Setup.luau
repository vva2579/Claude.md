-- Turns the imported Blender meshes into a ready Tool in StarterPack.
-- 1. File > Import 3D > choose the .fbx next to this script (keep the default options).
-- 2. Paste this whole script into the Command Bar and press Enter.
-- The Tool lands in StarterPack; press Play with the avatar set to R6.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local StarterPack = game:GetService("StarterPack")

local function findImport(): Model?
	for _, inst in Selection:Get() do
		if inst:IsA("Model") and inst:FindFirstChild("Blade", true) then
			return inst
		end
	end
	local m = workspace:FindFirstChild(MODEL_NAME, true)
	if m and m:IsA("Model") then
		return m
	end
	return nil
end

local model = findImport()
if not model then
	error(("%s: import %s.fbx first (File > Import 3D), then run this again"):format(TOOL_NAME, MODEL_NAME))
end
for name in LAYOUT do
	local mp = model:FindFirstChild(name, true)
	if not (mp and mp:IsA("BasePart")) then
		error(("%s: the import is missing the mesh '%s'"):format(TOOL_NAME, name))
	end
end

local recording = ChangeHistoryService:TryBeginRecording("Build " .. TOOL_NAME)
local old = StarterPack:FindFirstChild(TOOL_NAME)
if old then
	old:Destroy()
end

local tool = Instance.new("Tool")
tool.Name = TOOL_NAME
tool.ToolTip = TOOL_TIP
tool.Grip = GRIP
tool.CanBeDropped = false

local origin = CFrame.new(0, 20, 0)
local handle = Instance.new("Part")
handle.Name = "Handle"
handle.Size = Vector3.new(0.3, 1, 0.3)
handle.Transparency = 1
handle.CanCollide = false
handle.CFrame = origin
handle.Parent = tool

local parts: { [string]: BasePart } = {}
for name, info in LAYOUT do
	local mp = model:FindFirstChild(name, true) :: BasePart
	local offset = CFrame.new(info.pos[1], info.pos[2], info.pos[3])
	mp.Anchored = false
	mp.CanCollide = false
	mp.Massless = true
	mp.Size = Vector3.new(info.size[1], info.size[2], info.size[3]) -- studs, as modeled in Blender
	mp.Color = Color3.fromRGB(info.color[1], info.color[2], info.color[3])
	mp.Material = Enum.Material[info.material]
	mp.Transparency = info.transparency
	mp.CastShadow = info.material ~= "Neon"
	mp.CFrame = origin * offset
	local weld = Instance.new("Weld")
	weld.Name = name
	weld.Part0 = handle
	weld.Part1 = mp
	weld.C0 = offset
	weld.Parent = handle
	mp.Parent = tool
	parts[name] = mp
end

setupEffects(tool, handle, parts)

local animator = Instance.new("LocalScript")
animator.Name = "SwordAnimator"
animator.Source = ANIMATOR_SOURCE
animator.Parent = tool

tool.Parent = StarterPack
model:Destroy()
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
Selection:Set({ tool })
print(("%s built in StarterPack (%d meshes). Set Game Settings > Avatar to R6, then Play."):format(TOOL_NAME, #tool:GetChildren() - 2))
