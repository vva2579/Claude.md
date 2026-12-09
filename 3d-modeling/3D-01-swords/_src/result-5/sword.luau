-- 3D-01 r5: Legendary Sword. Low-poly mesh from Blender (LegendarySword.fbx).
-- Idle: violet runes light up in a wave from guard to tip, the heart gem
-- pulses, the gold halo floats and turns around the blade, gold sparkles.
-- Equip: raised to the sky with a flash and a burst of light, then lowered.
-- Swing: grand two-hit combo with a gold-to-violet trail and a star burst.
local TOOL_NAME = "LegendarySword"
local TOOL_TIP = "Legendary Sword"
local GRIP = CFrame.new(0, 0, 0)

local function setupEffects(tool: Tool, handle: BasePart, parts: { [string]: BasePart })
	local light = Instance.new("PointLight")
	light.Name = "GemLight"
	light.Color = Color3.fromRGB(190, 120, 255)
	light.Brightness = 1.4
	light.Range = 9
	light.Parent = parts.HeartGem

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "Sparkles"
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Rate = 7
	sparkles.Lifetime = NumberRange.new(0.8, 1.4)
	sparkles.Speed = NumberRange.new(0.2, 0.5)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Acceleration = Vector3.new(0, 0.8, 0)
	sparkles.Size = NumberSequence.new(0.26, 0)
	sparkles.LightEmission = 1
	sparkles.Color = ColorSequence.new(Color3.fromRGB(255, 226, 130), Color3.fromRGB(200, 140, 255))
	sparkles.Parent = parts.Blade

	local base = Instance.new("Attachment")
	base.Name = "TrailBase"
	base.Position = Vector3.new(0, 0.95, 0)
	base.Parent = handle
	local tip = Instance.new("Attachment")
	tip.Name = "TrailTip"
	tip.Position = Vector3.new(0, 4.1, 0)
	tip.Parent = handle

	local burst = Instance.new("ParticleEmitter")
	burst.Name = "Burst"
	burst.Enabled = false
	burst.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	burst.Lifetime = NumberRange.new(0.35, 0.6)
	burst.Speed = NumberRange.new(5, 10)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Size = NumberSequence.new(0.5, 0)
	burst.Drag = 5
	burst.LightEmission = 1
	burst.Color = ColorSequence.new(Color3.fromRGB(255, 240, 190), Color3.fromRGB(190, 120, 255))
	burst.Parent = tip

	local trail = Instance.new("Trail")
	trail.Name = "SwingTrail"
	trail.Attachment0 = base
	trail.Attachment1 = tip
	trail.Lifetime = 0.32
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(170, 100, 255))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new(1, 0.45)
	trail.LightEmission = 1
	trail.Enabled = false
	trail.Parent = handle
end

--[[ANIMATOR]]
local VIOLET = Color3.fromRGB(176, 98, 255)
local VIOLET_HOT = Color3.fromRGB(226, 180, 255)
local flash = 0
local CONFIG = {
	cooldown = 0.45,
	comboWindow = 1.4,
	equipLock = 0.9,
	swings = { "swing1", "swing2" },
	ready = { sp = -46, sy = -14, sr = 0, wp = 28, wy = 0, wr = -12, ty = 0, lp = 0, lr = 0 },
	idle = function(_ctx, t)
		return { sp = math.sin(t * 1.4) * 1.6, wp = math.sin(t * 1.4 + 0.7) * 2, ty = math.sin(t * 0.7) * 2 }
	end,
	clips = {
		equip = { -- raised to the sky, flash, then lowered to guard
			keys = {
				{ t = 0, pose = { sp = -95, sy = -10, wp = 50, ty = -8 } },
				{ t = 0.42, pose = { sp = 112, sy = 0, wp = -8, wr = 0, ty = 4, lp = -4 }, style = "Quart", dir = "Out" },
				{ t = 0.78, pose = { sp = 116, sy = 0, wp = -10, wr = 0, ty = 4, lp = -4 }, style = "Sine", dir = "InOut" },
				{ t = 1.2, pose = {}, style = "Back", dir = "Out" },
			},
			events = { { t = 0.42, name = "flash" } },
		},
		swing1 = { -- grand diagonal, high right to low left
			keys = {
				{ t = 0, pose = {} },
				{ t = 0.24, pose = { sp = 96, sy = -40, wp = 64, wr = -20, ty = -30, lp = 20 }, style = "Quad", dir = "Out" },
				{ t = 0.38, pose = { sp = -46, sy = 56, wp = -40, wr = 24, ty = 34, lp = -24 }, style = "Quart", dir = "In" },
				{ t = 0.52, pose = { sp = -58, sy = 68, wp = -48, wr = 28, ty = 40, lp = -26 }, style = "Quad", dir = "Out" },
				{ t = 0.95, pose = {}, style = "Sine", dir = "InOut" },
			},
			events = { { t = 0.22, name = "trailOn" }, { t = 0.38, name = "strike" }, { t = 0.58, name = "trailOff" } },
		},
		swing2 = { -- wide backhand sweep, left to right
			keys = {
				{ t = 0, pose = {} },
				{ t = 0.22, pose = { sp = 18, sy = 70, wp = -6, wr = 74, ty = 38, lp = -14 }, style = "Quad", dir = "Out" },
				{ t = 0.36, pose = { sp = -14, sy = -60, wp = -20, wr = 60, ty = -40, lp = 16 }, style = "Quart", dir = "In" },
				{ t = 0.5, pose = { sp = -18, sy = -72, wp = -24, wr = 56, ty = -46, lp = 18 }, style = "Quad", dir = "Out" },
				{ t = 0.95, pose = {}, style = "Sine", dir = "InOut" },
			},
			events = { { t = 0.2, name = "trailOn" }, { t = 0.36, name = "strike" }, { t = 0.56, name = "trailOff" } },
		},
	},
	on = {
		flash = function(ctx)
			ctx.find("Burst"):Emit(34)
			flash = 1
		end,
		trailOn = function(ctx) ctx.find("SwingTrail").Enabled = true end,
		trailOff = function(ctx) ctx.find("SwingTrail").Enabled = false end,
		strike = function(ctx)
			ctx.find("Burst"):Emit(20)
			flash = 0.7
		end,
		unequip = function(ctx) ctx.find("SwingTrail").Enabled = false end,
		step = function(ctx, dt)
			local t = ctx.t
			-- rune wave: a bright band travels guard -> tip every 1.6 s
			for i = 1, 5 do
				local phase = (t * 1.25 - i * 0.16) % 1
				local glow = math.max(0, 1 - math.abs(phase - 0.5) * 4) + flash
				local rune = ctx.parts["Rune" .. i]
				rune.Color = VIOLET:Lerp(VIOLET_HOT, math.clamp(glow, 0, 1))
				rune.Transparency = 0.35 * (1 - math.clamp(glow, 0, 1))
			end
			-- heart gem pulse
			local pulse = 0.5 + 0.5 * math.sin(t * 2.6)
			ctx.parts.HeartGem.Color = VIOLET:Lerp(VIOLET_HOT, pulse * 0.6 + flash * 0.4)
			ctx.find("GemLight").Brightness = 1 + pulse * 0.9 + flash * 5
			flash = math.max(0, flash - dt * 2.2)
			-- halo: floats, tilts and turns; spins fast while equipping
			local spin = t * 0.9 + (ctx.phase == "equip" and ctx.clipT ^ 2 * 6 or 0)
			ctx.welds.Halo.C0 = ctx.rest.Halo
				* CFrame.new(0, math.sin(t * 1.4) * 0.09, 0)
				* CFrame.Angles(math.rad(9) * math.sin(t * 0.9), spin, math.rad(7) * math.cos(t * 0.9))
		end,
	},
}
