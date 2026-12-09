-- 3D-01 r2: Crystal Sword. Low-poly mesh from Blender (CrystalSword.fbx).
-- Idle: the crystal blade hovers above the guard, slowly turning; three shards
-- orbit it; the inner core pulses softly; sparkles drift off the blade.
-- Equip: the blade rises out of the hilt and the shards spiral in.
-- Swing: flowing two-hit combo (sweep, then rising cut) with a cyan trail.
local TOOL_NAME = "CrystalSword"
local TOOL_TIP = "Crystal Sword"
local GRIP = CFrame.new(0, 0, 0)

local function setupEffects(tool: Tool, handle: BasePart, parts: { [string]: BasePart })
	local light = Instance.new("PointLight")
	light.Name = "CoreLight"
	light.Color = Color3.fromRGB(110, 215, 255)
	light.Brightness = 1.2
	light.Range = 7
	light.Parent = parts.Core

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "Sparkles"
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Rate = 5
	sparkles.Lifetime = NumberRange.new(0.6, 1)
	sparkles.Speed = NumberRange.new(0.2, 0.5)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Size = NumberSequence.new(0.26, 0)
	sparkles.LightEmission = 1
	sparkles.Color = ColorSequence.new(Color3.fromRGB(220, 250, 255), Color3.fromRGB(120, 220, 255))
	sparkles.Acceleration = Vector3.new(0, 0.6, 0)
	sparkles.Drag = 1
	sparkles.Parent = parts.Blade

	local base = Instance.new("Attachment")
	base.Name = "TrailBase"
	base.Position = Vector3.new(0, 1, 0)
	base.Parent = handle
	local tip = Instance.new("Attachment")
	tip.Name = "TrailTip"
	tip.Position = Vector3.new(0, 3.5, 0)
	tip.Parent = handle

	local burst = Instance.new("ParticleEmitter")
	burst.Name = "Burst"
	burst.Enabled = false
	burst.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	burst.Lifetime = NumberRange.new(0.3, 0.5)
	burst.Speed = NumberRange.new(4, 7)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Size = NumberSequence.new(0.36, 0)
	burst.LightEmission = 1
	burst.Color = ColorSequence.new(Color3.fromRGB(200, 245, 255))
	burst.Drag = 5
	burst.Parent = tip

	local trail = Instance.new("Trail")
	trail.Name = "SwingTrail"
	trail.Attachment0 = base
	trail.Attachment1 = tip
	trail.Lifetime = 0.24
	trail.Color = ColorSequence.new(Color3.fromRGB(200, 245, 255), Color3.fromRGB(90, 190, 255))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new(1, 0.3)
	trail.LightEmission = 0.8
	trail.Enabled = false
	trail.Parent = handle
end

--[[ANIMATOR]]
local CRYSTAL_ALPHA = 0.12
local CONFIG = {
	cooldown = 0.4,
	comboWindow = 1.4,
	equipLock = 0.55,
	swings = { "swing1", "swing2" },
	ready = { sp = -46, sy = -14, sr = 0, wp = 30, wy = 0, wr = -10, ty = 0, lp = 0, lr = 0 },
	idle = function(_ctx, t)
		return { sp = math.sin(t * 1.3) * 1.4, wp = math.sin(t * 1.3 + 0.8) * 1.8, ty = math.sin(t * 0.7) * 1.5 }
	end,
	clips = {
		equip = {
			keys = {
				{ t = 0, pose = { sp = -92, sy = -10, wp = 50 } },
				{ t = 0.38, pose = { sp = 8, sy = -6, wp = -8, wr = 0 }, style = "Sine", dir = "Out" },
				{ t = 0.62, pose = { sp = 4, sy = -6, wp = -4, wr = 0 }, style = "Sine", dir = "InOut" },
				{ t = 0.95, pose = {}, style = "Sine", dir = "InOut" },
			},
			events = { { t = 0.5, name = "assembled" } },
		},
		swing1 = { -- flowing horizontal sweep, right to left
			keys = {
				{ t = 0, pose = {} },
				{ t = 0.2, pose = { sp = 8, sy = -62, wp = -18, wr = -72, ty = -28, lp = 8 }, style = "Sine", dir = "Out" },
				{ t = 0.37, pose = { sp = -8, sy = 60, wp = -14, wr = -80, ty = 28, lp = -10 }, style = "Cubic", dir = "In" },
				{ t = 0.5, pose = { sp = -12, sy = 70, wp = -16, wr = -78, ty = 32, lp = -12 }, style = "Quad", dir = "Out" },
				{ t = 0.86, pose = {}, style = "Sine", dir = "InOut" },
			},
			events = { { t = 0.17, name = "trailOn" }, { t = 0.37, name = "strike" }, { t = 0.55, name = "trailOff" } },
		},
		swing2 = { -- rising diagonal, low left to high right
			keys = {
				{ t = 0, pose = {} },
				{ t = 0.18, pose = { sp = -72, sy = 44, wp = -30, wr = 30, ty = 24, lp = -8 }, style = "Sine", dir = "Out" },
				{ t = 0.34, pose = { sp = 58, sy = -30, wp = 40, wr = -20, ty = -24, lp = 10 }, style = "Cubic", dir = "In" },
				{ t = 0.46, pose = { sp = 70, sy = -38, wp = 50, wr = -22, ty = -28, lp = 12 }, style = "Quad", dir = "Out" },
				{ t = 0.86, pose = {}, style = "Sine", dir = "InOut" },
			},
			events = { { t = 0.16, name = "trailOn" }, { t = 0.34, name = "strike" }, { t = 0.52, name = "trailOff" } },
		},
	},
	on = {
		trailOn = function(ctx) ctx.find("SwingTrail").Enabled = true end,
		trailOff = function(ctx) ctx.find("SwingTrail").Enabled = false end,
		strike = function(ctx) ctx.find("Burst"):Emit(14) end,
		assembled = function(ctx) ctx.find("Burst"):Emit(20) end,
		unequip = function(ctx) ctx.find("SwingTrail").Enabled = false end,
		step = function(ctx)
			local t = ctx.t
			-- equip: the blade rises 1 stud out of the hilt and fades in over 0.5 s
			local k = math.clamp(t / 0.5, 0, 1)
			local rise = (1 - k) ^ 3
			local swinging = ctx.phase == "swing1" or ctx.phase == "swing2"
			local hover = math.sin(t * 1.6) * 0.07
			local spin = t * 0.9 + (swinging and ctx.clipT * 6 or 0)
			for _, name in { "Blade", "Core" } do
				local rest = ctx.rest[name]
				ctx.welds[name].C0 = rest * CFrame.new(0, hover - rise * 1.1, 0) * CFrame.Angles(0, spin, 0)
			end
			ctx.parts.Blade.Transparency = CRYSTAL_ALPHA + (1 - CRYSTAL_ALPHA) * rise
			-- core pulse
			local pulse = 0.5 + 0.5 * math.sin(t * 2.4)
			ctx.parts.Core.Transparency = math.max(rise, 0.12 + 0.3 * (1 - pulse))
			ctx.find("CoreLight").Brightness = (0.8 + 0.8 * pulse) * k
			-- shards: spiral in during equip, then orbit
			local radius = 0.46 + (1 - k) ^ 2 * 0.9
			for i = 1, 3 do
				local name = "Shard" .. i
				local y = ctx.rest[name].Position.Y
				local a = t * (1.6 + (1 - k) * 6) + i * math.pi * 2 / 3
				ctx.welds[name].C0 = CFrame.new(0, y + math.sin(t * 2 + i) * 0.06, 0)
					* CFrame.Angles(0, a, 0)
					* CFrame.new(radius, 0, 0)
					* CFrame.Angles(0, -a * 2, math.rad(20))
				ctx.parts[name].Transparency = 0.1 + 0.9 * (1 - k)
			end
		end,
	},
}
