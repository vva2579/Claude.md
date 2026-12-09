-- 3D-01 r3: Flame Sword. Low-poly mesh from Blender (FlameSword.fbx).
-- Idle: the molten core flickers and pulses, flames lick up the blade, embers rise.
-- Equip: the core ignites guard to tip in three steps, then a flare.
-- Swing: heavy two-hit combo (overhead chop, wide sweep) with a fire trail
-- and an ember burst on the hit.
local TOOL_NAME = "FlameSword"
local TOOL_TIP = "Flame Sword"
local GRIP = CFrame.new(0, 0, 0)

local COLD = Color3.fromRGB(70, 22, 14)

local function setupEffects(tool: Tool, handle: BasePart, parts: { [string]: BasePart })
	-- the core starts cold; the animator ignites it on equip
	for i = 1, 3 do
		local core = parts["Core" .. i]
		core.Material = Enum.Material.SmoothPlastic
		core.Color = COLD
		local flame = Instance.new("ParticleEmitter")
		flame.Name = "Flame" .. i
		flame.Enabled = false
		flame.Texture = "rbxasset://textures/particles/fire_main.dds"
		flame.Rate = 9
		flame.Lifetime = NumberRange.new(0.35, 0.6)
		flame.Speed = NumberRange.new(0.1, 0.4)
		flame.SpreadAngle = Vector2.new(25, 25)
		flame.Acceleration = Vector3.new(0, 5, 0)
		flame.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.34),
			NumberSequenceKeypoint.new(0.5, 0.28),
			NumberSequenceKeypoint.new(1, 0),
		})
		flame.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
		flame.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 226, 130)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 120, 30)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 40, 18)),
		})
		flame.LightEmission = 1
		flame.Rotation = NumberRange.new(-30, 30)
		flame.RotSpeed = NumberRange.new(-60, 60)
		flame.Parent = core
	end

	local light = Instance.new("PointLight")
	light.Name = "FireLight"
	light.Color = Color3.fromRGB(255, 140, 50)
	light.Brightness = 0
	light.Range = 9
	light.Parent = parts.Core2

	local embers = Instance.new("ParticleEmitter")
	embers.Name = "Embers"
	embers.Enabled = false
	embers.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	embers.Rate = 7
	embers.Lifetime = NumberRange.new(0.8, 1.3)
	embers.Speed = NumberRange.new(0.3, 0.8)
	embers.SpreadAngle = Vector2.new(60, 60)
	embers.Acceleration = Vector3.new(0, 2.5, 0)
	embers.Size = NumberSequence.new(0.13, 0)
	embers.LightEmission = 1
	embers.Color = ColorSequence.new(Color3.fromRGB(255, 190, 80), Color3.fromRGB(255, 90, 30))
	embers.Parent = parts.Blade

	local base = Instance.new("Attachment")
	base.Name = "TrailBase"
	base.Position = Vector3.new(0, 0.85, 0)
	base.Parent = handle
	local tip = Instance.new("Attachment")
	tip.Name = "TrailTip"
	tip.Position = Vector3.new(0, 3.4, 0)
	tip.Parent = handle

	local burst = Instance.new("ParticleEmitter")
	burst.Name = "Burst"
	burst.Enabled = false
	burst.Texture = "rbxasset://textures/particles/fire_main.dds"
	burst.Lifetime = NumberRange.new(0.25, 0.45)
	burst.Speed = NumberRange.new(5, 9)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Size = NumberSequence.new(0.55, 0)
	burst.Drag = 5
	burst.LightEmission = 1
	burst.Color = ColorSequence.new(Color3.fromRGB(255, 200, 90), Color3.fromRGB(230, 60, 20))
	burst.Parent = tip

	local trail = Instance.new("Trail")
	trail.Name = "SwingTrail"
	trail.Attachment0 = base
	trail.Attachment1 = tip
	trail.Lifetime = 0.28
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 205, 90), Color3.fromRGB(220, 50, 20))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new(1, 0.5)
	trail.LightEmission = 1
	trail.Enabled = false
	trail.Parent = handle
end

--[[ANIMATOR]]
local EMBER = Color3.fromRGB(255, 124, 32)
local HOT = Color3.fromRGB(255, 196, 90)
local COLD = Color3.fromRGB(70, 22, 14)
local lit = { false, false, false }
local flash = 0

local function ignite(ctx, i)
	lit[i] = true
	local core = ctx.parts["Core" .. i]
	core.Material = Enum.Material.Neon
	core.Color = EMBER
	ctx.find("Flame" .. i).Enabled = true
	ctx.find("Flame" .. i):Emit(6)
end

local CONFIG = {
	cooldown = 0.45,
	comboWindow = 1.4,
	equipLock = 0.7,
	swings = { "swing1", "swing2" },
	ready = { sp = -42, sy = -18, sr = 0, wp = 8, wy = 0, wr = -18, ty = 0, lp = 0, lr = 0 },
	idle = function(_ctx, t)
		return { sp = math.sin(t * 1.9) * 2, wp = math.sin(t * 1.9 + 0.6) * 2.4, ty = math.sin(t * 0.95) * 2.4 }
	end,
	clips = {
		equip = { -- raise the blade upright, ignite, flare
			keys = {
				{ t = 0, pose = { sp = -96, sy = -12, wp = 60, ty = -10 } },
				{ t = 0.3, pose = { sp = -6, sy = -4, wp = 26, wr = 0, ty = 4 }, style = "Quad", dir = "Out" },
				{ t = 0.62, pose = { sp = 2, sy = -4, wp = 22, wr = 0, ty = 4 }, style = "Sine", dir = "InOut" },
				{ t = 0.7, pose = { sp = 10, sy = -4, wp = 14, wr = 0, ty = 6 }, style = "Quad", dir = "Out" },
				{ t = 1.05, pose = {}, style = "Back", dir = "Out" },
			},
			events = {
				{ t = 0.28, name = "ignite1" }, { t = 0.42, name = "ignite2" }, { t = 0.56, name = "ignite3" },
				{ t = 0.68, name = "flare" },
			},
		},
		swing1 = { -- heavy overhead chop with a long wind-up
			keys = {
				{ t = 0, pose = {} },
				{ t = 0.26, pose = { sp = 100, sy = -16, wp = 70, wr = -6, ty = -18, lp = 20 }, style = "Quad", dir = "Out" },
				{ t = 0.31, pose = { sp = 104, sy = -16, wp = 74, wr = -6, ty = -20, lp = 22 }, style = "Sine", dir = "InOut" },
				{ t = 0.42, pose = { sp = -56, sy = 18, wp = -30, wr = 4, ty = 20, lp = -20 }, style = "Quart", dir = "In" },
				{ t = 0.56, pose = { sp = -66, sy = 24, wp = -40, wr = 6, ty = 24, lp = -22 }, style = "Quad", dir = "Out" },
				{ t = 1.0, pose = {}, style = "Sine", dir = "InOut" },
			},
			events = { { t = 0.3, name = "trailOn" }, { t = 0.42, name = "strike" }, { t = 0.62, name = "trailOff" } },
		},
		swing2 = { -- wide horizontal sweep
			keys = {
				{ t = 0, pose = {} },
				{ t = 0.22, pose = { sp = 0, sy = -70, wp = -10, wr = -80, ty = -34, lp = 10 }, style = "Quad", dir = "Out" },
				{ t = 0.34, pose = { sp = -10, sy = 64, wp = -10, wr = -86, ty = 34, lp = -12 }, style = "Quart", dir = "In" },
				{ t = 0.48, pose = { sp = -12, sy = 78, wp = -12, wr = -84, ty = 40, lp = -14 }, style = "Quad", dir = "Out" },
				{ t = 0.92, pose = {}, style = "Sine", dir = "InOut" },
			},
			events = { { t = 0.2, name = "trailOn" }, { t = 0.34, name = "strike" }, { t = 0.54, name = "trailOff" } },
		},
	},
	on = {
		ignite1 = function(ctx) ignite(ctx, 1) end,
		ignite2 = function(ctx) ignite(ctx, 2) end,
		ignite3 = function(ctx) ignite(ctx, 3) end,
		flare = function(ctx)
			ctx.find("Embers").Enabled = true
			ctx.find("Burst"):Emit(22)
			flash = 1
		end,
		trailOn = function(ctx) ctx.find("SwingTrail").Enabled = true end,
		trailOff = function(ctx) ctx.find("SwingTrail").Enabled = false end,
		strike = function(ctx)
			ctx.find("Burst"):Emit(18)
			flash = 0.8
		end,
		unequip = function(ctx)
			ctx.find("SwingTrail").Enabled = false
			ctx.find("Embers").Enabled = false
			for i = 1, 3 do
				lit[i] = false
				ctx.parts["Core" .. i].Material = Enum.Material.SmoothPlastic
				ctx.parts["Core" .. i].Color = COLD
				ctx.find("Flame" .. i).Enabled = false
			end
		end,
		step = function(ctx, dt)
			local t = ctx.t
			-- flicker: two detuned waves, so it never looks like a clean pulse
			local f = 0.5 + 0.3 * math.sin(t * 11.3) * math.sin(t * 4.7) + 0.2 * math.sin(t * 2.1)
			local nLit = 0
			for i = 1, 3 do
				if lit[i] then
					nLit += 1
					ctx.parts["Core" .. i].Color = EMBER:Lerp(HOT, math.clamp(f + (i - 2) * 0.08 + flash * 0.5, 0, 1))
				end
			end
			flash = math.max(0, flash - dt * 3)
			ctx.find("FireLight").Brightness = nLit / 3 * (1.5 + 1.1 * f) + flash * 4
		end,
	},
}
