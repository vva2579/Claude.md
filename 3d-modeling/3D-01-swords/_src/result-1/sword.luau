-- 3D-01 r1: Classic Knight Sword. Low-poly mesh from Blender (KnightSword.fbx).
-- Idle: a light glint sweeps up the blade every few seconds, slow breathing sway.
-- Equip: drawn up from the hip with a small salute flourish.
-- Swing: two-hit combo, forehand diagonal then backhand, with a silver trail.
local TOOL_NAME = "KnightSword"
local TOOL_TIP = "Knight Sword"
local GRIP = CFrame.new(0, 0, 0)

local function setupEffects(tool: Tool, handle: BasePart, parts: { [string]: BasePart })
	-- glint: a thin neon streak that slides up the blade (moved by the animator)
	local glint = Instance.new("Part")
	glint.Name = "Glint"
	glint.Size = Vector3.new(0.5, 0.05, 0.116)
	glint.Material = Enum.Material.Neon
	glint.Color = Color3.fromRGB(255, 250, 235)
	glint.Transparency = 1
	glint.CanCollide = false
	glint.CanTouch = false
	glint.Massless = true
	glint.CastShadow = false
	glint.CFrame = handle.CFrame * CFrame.new(0, 1, 0)
	local w = Instance.new("Weld")
	w.Name = "Glint"
	w.Part0 = handle
	w.Part1 = glint
	w.C0 = CFrame.new(0, 1, 0)
	w.Parent = handle
	glint.Parent = tool

	local base = Instance.new("Attachment")
	base.Name = "TrailBase"
	base.Position = Vector3.new(0, 0.9, 0)
	base.Parent = handle
	local tip = Instance.new("Attachment")
	tip.Name = "TrailTip"
	tip.Position = Vector3.new(0, 3.4, 0)
	tip.Parent = handle
	local trail = Instance.new("Trail")
	trail.Name = "SwingTrail"
	trail.Attachment0 = base
	trail.Attachment1 = tip
	trail.Lifetime = 0.2
	trail.Color = ColorSequence.new(Color3.fromRGB(235, 240, 255), Color3.fromRGB(170, 185, 210))
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new(1, 0.4)
	trail.LightEmission = 0.2
	trail.Enabled = false
	trail.Parent = handle

	local spark = Instance.new("ParticleEmitter")
	spark.Name = "TipSpark"
	spark.Enabled = false
	spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	spark.Lifetime = NumberRange.new(0.25, 0.4)
	spark.Speed = NumberRange.new(3, 6)
	spark.SpreadAngle = Vector2.new(180, 180)
	spark.Size = NumberSequence.new(0.35, 0)
	spark.LightEmission = 1
	spark.Color = ColorSequence.new(Color3.fromRGB(255, 244, 214))
	spark.Drag = 6
	spark.Parent = tip
end

--[[ANIMATOR]]
local glintPeriod = 2.6
local CONFIG = {
	cooldown = 0.38,
	comboWindow = 1.4,
	equipLock = 0.45,
	swings = { "swing1", "swing2" },
	ready = { sp = -50, sy = -12, sr = 0, wp = 26, wy = 0, wr = -12, ty = 0, lp = 0, lr = 0 },
	-- breathing sway added while idle
	idle = function(_ctx, t)
		return { sp = math.sin(t * 1.7) * 1.6, wp = math.sin(t * 1.7 + 0.7) * 2.2, ty = math.sin(t * 0.85) * 2 }
	end,
	clips = {
		equip = {
			keys = {
				{ t = 0, pose = { sp = -98, sy = -18, wp = 70, ty = -12, lp = 6 } },
				{ t = 0.28, pose = { sp = 22, sy = -6, wp = 20, ty = 8, lp = -4 }, style = "Quad", dir = "Out" },
				{ t = 0.48, pose = { sp = 8, sy = 4, wp = -6, ty = 4 }, style = "Sine", dir = "InOut" },
				{ t = 0.8, pose = {}, style = "Back", dir = "Out" },
			},
		},
		swing1 = { -- forehand: high right to low left
			keys = {
				{ t = 0, pose = {} },
				{ t = 0.16, pose = { sp = 78, sy = -34, wp = 58, wr = -18, ty = -24, lp = 12 }, style = "Quad", dir = "Out" },
				{ t = 0.29, pose = { sp = -36, sy = 52, wp = -32, wr = 22, ty = 28, lp = -16 }, style = "Quint", dir = "In" },
				{ t = 0.4, pose = { sp = -48, sy = 62, wp = -40, wr = 26, ty = 32, lp = -18 }, style = "Quad", dir = "Out" },
				{ t = 0.72, pose = {}, style = "Sine", dir = "InOut" },
			},
			events = { { t = 0.13, name = "trailOn" }, { t = 0.29, name = "strike" }, { t = 0.44, name = "trailOff" } },
		},
		swing2 = { -- backhand: left to right, flatter
			keys = {
				{ t = 0, pose = {} },
				{ t = 0.15, pose = { sp = 14, sy = 66, wp = -8, wr = 70, ty = 30, lp = -10 }, style = "Quad", dir = "Out" },
				{ t = 0.28, pose = { sp = -12, sy = -48, wp = -22, wr = 58, ty = -30, lp = 14 }, style = "Quint", dir = "In" },
				{ t = 0.39, pose = { sp = -18, sy = -58, wp = -26, wr = 52, ty = -34, lp = 16 }, style = "Quad", dir = "Out" },
				{ t = 0.74, pose = {}, style = "Sine", dir = "InOut" },
			},
			events = { { t = 0.12, name = "trailOn" }, { t = 0.28, name = "strike" }, { t = 0.43, name = "trailOff" } },
		},
	},
	on = {
		trailOn = function(ctx) ctx.find("SwingTrail").Enabled = true end,
		trailOff = function(ctx) ctx.find("SwingTrail").Enabled = false end,
		strike = function(ctx) ctx.find("TipSpark"):Emit(8) end,
		unequip = function(ctx) ctx.find("SwingTrail").Enabled = false end,
		-- glint sweep: base to tip over 0.55 s, once per period
		step = function(ctx)
			local glint = ctx.parts.Glint
			local w = ctx.welds.Glint
			local p = (ctx.t + 0.9) % glintPeriod / 0.55
			if p > 1 or ctx.phase ~= "idle" then
				glint.Transparency = 1
				return
			end
			w.C0 = CFrame.new(0, 0.85 + p * 2.35, 0) * CFrame.Angles(0, 0, math.rad(32))
			glint.Size = Vector3.new(0.5 - p * 0.18, 0.05, 0.116)
			glint.Transparency = 0.15 + 0.85 * math.abs(p * 2 - 1) ^ 1.5
		end,
	},
}
