-- 3D-01 r4: Wooden Starter Sword. Low-poly mesh from Blender (WoodenSword.fbx).
-- Idle: a bouncy, casual sway; every few seconds a playful twirl in the hand.
-- Equip: flipped end over end into the hand.
-- Swing: cartoony two-hit combo (overhead bonk, side bat) with springy
-- recoil and a little dust puff on the hit. No glow: it is a training sword.
local TOOL_NAME = "WoodenSword"
local TOOL_TIP = "Wooden Sword"
local GRIP = CFrame.new(0, 0, 0)

local function setupEffects(tool: Tool, handle: BasePart, parts: { [string]: BasePart })
	local base = Instance.new("Attachment")
	base.Name = "TrailBase"
	base.Position = Vector3.new(0, 0.75, 0)
	base.Parent = handle
	local tip = Instance.new("Attachment")
	tip.Name = "TrailTip"
	tip.Position = Vector3.new(0, 2.8, 0)
	tip.Parent = handle

	local dust = Instance.new("ParticleEmitter")
	dust.Name = "Dust"
	dust.Enabled = false
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Lifetime = NumberRange.new(0.35, 0.6)
	dust.Speed = NumberRange.new(1, 2.2)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Size = NumberSequence.new(0.35, 0.9)
	dust.Transparency = NumberSequence.new(0.35, 1)
	dust.Drag = 4
	dust.Color = ColorSequence.new(Color3.fromRGB(214, 196, 160))
	dust.Parent = tip

	local trail = Instance.new("Trail")
	trail.Name = "SwingTrail"
	trail.Attachment0 = base
	trail.Attachment1 = tip
	trail.Lifetime = 0.14
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new(1, 0.4)
	trail.Enabled = false
	trail.Parent = handle
end

--[[ANIMATOR]]
local TWIRL_EVERY = 3.4
local TWIRL_TIME = 0.55
local CONFIG = {
	cooldown = 0.35,
	comboWindow = 1.4,
	equipLock = 0.45,
	swings = { "swing1", "swing2" },
	ready = { sp = -48, sy = -16, sr = 0, wp = 22, wy = 0, wr = -16, ty = 0, lp = 0, lr = 0 },
	idle = function(ctx, t)
		-- bouncy sway + a twirl around the blade axis every few seconds
		local add = { sp = math.sin(t * 2.4) * 2.6, wp = math.sin(t * 2.4 + 0.9) * 3, ty = math.sin(t * 1.2) * 2.5 }
		local p = (t - 1.2) % TWIRL_EVERY / TWIRL_TIME
		if t > 1.2 and p < 1 then
			local e = p < 0.5 and 4 * p ^ 3 or 1 - (-2 * p + 2) ^ 3 / 2 -- cubic in-out
			add.wy = e * 360
			add.sp += math.sin(p * math.pi) * 8
		end
		return add
	end,
	clips = {
		equip = { -- flipped end over end into the hand
			keys = {
				{ t = 0, pose = { sp = -95, sy = -10, wp = -300, ty = -6 } },
				{ t = 0.3, pose = { sp = 30, sy = -8, wp = -120, ty = 8 }, style = "Quad", dir = "Out" },
				{ t = 0.55, pose = { sp = -28, sy = -14, wp = 4, ty = 2 }, style = "Sine", dir = "InOut" },
				{ t = 0.8, pose = {}, style = "Back", dir = "Out" },
			},
		},
		swing1 = { -- overhead bonk with a springy recoil
			keys = {
				{ t = 0, pose = {} },
				{ t = 0.22, pose = { sp = 86, sy = -10, wp = 70, wr = -6, ty = -8, lp = 15 }, style = "Back", dir = "Out" },
				{ t = 0.33, pose = { sp = -46, sy = 10, wp = -26, wr = 0, ty = 10, lp = -10 }, style = "Quad", dir = "In" },
				{ t = 0.43, pose = { sp = -30, sy = 8, wp = -4, wr = -4, ty = 6, lp = -6 }, style = "Quad", dir = "Out" },
				{ t = 0.78, pose = {}, style = "Back", dir = "Out" },
			},
			events = { { t = 0.2, name = "trailOn" }, { t = 0.33, name = "strike" }, { t = 0.42, name = "trailOff" } },
		},
		swing2 = { -- side bat swing
			keys = {
				{ t = 0, pose = {} },
				{ t = 0.2, pose = { sp = -6, sy = -66, wp = -8, wr = -72, ty = -30, lp = 8 }, style = "Back", dir = "Out" },
				{ t = 0.31, pose = { sp = -14, sy = 56, wp = -10, wr = -76, ty = 30, lp = -8 }, style = "Quad", dir = "In" },
				{ t = 0.41, pose = { sp = -12, sy = 44, wp = -8, wr = -70, ty = 22, lp = -6 }, style = "Quad", dir = "Out" },
				{ t = 0.78, pose = {}, style = "Back", dir = "Out" },
			},
			events = { { t = 0.18, name = "trailOn" }, { t = 0.31, name = "strike" }, { t = 0.4, name = "trailOff" } },
		},
	},
	on = {
		trailOn = function(ctx) ctx.find("SwingTrail").Enabled = true end,
		trailOff = function(ctx) ctx.find("SwingTrail").Enabled = false end,
		strike = function(ctx) ctx.find("Dust"):Emit(7) end,
		unequip = function(ctx) ctx.find("SwingTrail").Enabled = false end,
	},
}
