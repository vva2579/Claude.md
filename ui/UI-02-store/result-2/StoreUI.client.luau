--!strict
-- UI-02 result 2 - "Starlight Vault" gamepass / product store (low-poly, v2)
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Built only from Frames. No outer panel; navy night chrome. A full-width
-- hero carousel (rainbow frame, glowing art, countdown, real arrow paging),
-- glowing bundle cards and a 2x2 grid of colored gamepasses. Everything
-- animates while idle.
-- Replace the 0 ids in CONFIG with your real gamepass / developer product ids.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

--------------------------------------------------------------------------------
-- LowPolyKit v2: faceted UI primitives built only from Frames (no image assets).
-- v2 (UI-02): frame depth (shadow, highlight, inner shadow), detailed icons,
-- faceted glow, rainbow border/text, and an idle animation layer (Kit.anim).
--   octagon   chamfered shape = 2 bands + 4 rotated corner squares
--   facet     two-tone diagonal split (rotated square inside a clipping frame)
--   tri       right triangle (half of a rect, any corner)
--   gem       outlined chamfered panel: outline > rim > faceted face
--   button    gem + label + hover/press tweens
--   icon      low-poly item art (gem, coin, sword, potion, egg, bolt, crown, chest, shield)
-- All sizes are pixels in the store's design space; a UIScale on the root fits
-- the whole store to the screen.
--------------------------------------------------------------------------------
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Kit = {}
local SQRT2 = math.sqrt(2)

function Kit.new(className: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(className)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end
local new = Kit.new

function Kit.shade(c: Color3, amount: number): Color3
	-- amount > 0 lightens toward white, < 0 darkens toward black
	if amount >= 0 then
		return c:Lerp(Color3.new(1, 1, 1), amount)
	end
	return c:Lerp(Color3.new(0, 0, 0), -amount)
end

function Kit.rect(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number?, name: string?): Frame
	return new("Frame", {
		Name = name or "Rect",
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = z or 1,
	}, parent)
end

function Kit.holder(parent: Instance, x: number, y: number, w: number, h: number, z: number?, name: string?): Frame
	return new("Frame", {
		Name = name or "Holder",
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = z or 1,
	}, parent)
end

-- Diamond = square rotated 45 degrees, centred on (cx, cy), with half-diagonal r.
function Kit.diamond(parent: Instance, cx: number, cy: number, r: number, color: Color3, z: number?, name: string?): Frame
	local s = r * SQRT2
	return new("Frame", {
		Name = name or "Diamond",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(s, s),
		Rotation = 45,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = z or 1,
	}, parent)
end

-- Chamfered rectangle. Returns its pieces so callers can recolor them together.
function Kit.octagon(parent: Instance, x: number, y: number, w: number, h: number, cut: number, color: Color3, z: number?): { Frame }
	cut = math.max(0, math.min(cut, w / 2, h / 2))
	local pieces = {}
	if cut <= 0.5 then
		table.insert(pieces, Kit.rect(parent, x, y, w, h, color, z, "Face"))
		return pieces
	end
	table.insert(pieces, Kit.rect(parent, x, y + cut, w, h - 2 * cut, color, z, "BandH"))
	table.insert(pieces, Kit.rect(parent, x + cut, y, w - 2 * cut, h, color, z, "BandV"))
	for _, c in { { x + cut, y + cut }, { x + w - cut, y + cut }, { x + cut, y + h - cut }, { x + w - cut, y + h - cut } } do
		table.insert(pieces, Kit.diamond(parent, c[1], c[2], cut, color, z, "Corner"))
	end
	return pieces
end

-- Fills the part of `clip` above (side = 1) or below (side = -1) the line from
-- (0, a*h) to (w, b*h). `clip` must have ClipsDescendants = true.
function Kit.facet(clip: Frame, w: number, h: number, a: number, b: number, color: Color3, z: number?, side: number?, transparency: number?): Frame
	local s = side or 1
	local theta = math.atan2((b - a) * h, w)
	local L = (w + h) * 2.2
	local mx, my = w / 2, (a + b) / 2 * h
	local nx, ny = math.sin(theta) * s, -math.cos(theta) * s
	return new("Frame", {
		Name = "Facet",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(mx + nx * L / 2, my + ny * L / 2),
		Size = UDim2.fromOffset(L, L),
		Rotation = math.deg(theta),
		BackgroundColor3 = color,
		BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0,
		ZIndex = z or 1,
	}, clip)
end

function Kit.clip(parent: Instance, x: number, y: number, w: number, h: number, z: number?, name: string?): Frame
	local f = Kit.holder(parent, x, y, w, h, z, name or "Clip")
	f.ClipsDescendants = true
	return f
end

-- Right triangle filling half of rect (x, y, w, h); `corner` is the right-angle corner.
function Kit.tri(parent: Instance, x: number, y: number, w: number, h: number, corner: string, color: Color3, z: number?, transparency: number?): Frame
	local c = Kit.clip(parent, x, y, w, h, z, "Tri")
	if corner == "TL" then
		Kit.facet(c, w, h, 1, 0, color, z, 1, transparency)
	elseif corner == "BR" then
		Kit.facet(c, w, h, 1, 0, color, z, -1, transparency)
	elseif corner == "TR" then
		Kit.facet(c, w, h, 0, 1, color, z, 1, transparency)
	else -- "BL"
		Kit.facet(c, w, h, 0, 1, color, z, -1, transparency)
	end
	return c
end

export type Gem = {
	frame: Frame,
	face: Frame,
	rimPieces: { Frame },
	outlinePieces: { Frame },
	faceFill: Frame,
	light: Frame?,
}

-- Outlined chamfered panel: outline octagon > rim octagon > clipped face with
-- a diagonal light facet. opts: cut, outline, outlineW, rim, rimW, face,
-- faceLight, facetA, facetB, z, name.
function Kit.gem(parent: Instance, x: number, y: number, w: number, h: number, opts: { [string]: any }): Gem
	local z = opts.z or 1
	local frame = Kit.holder(parent, x, y, w, h, z, opts.name or "Gem")
	local cut = opts.cut or 12
	local ow = opts.outlineW or 3
	if opts.shadow then
		-- drop shadow: solid pieces in a CanvasGroup so overlaps don't double up
		local sh = new("CanvasGroup", {
			Name = "Shadow", Position = UDim2.fromOffset(0, opts.shadow), Size = UDim2.fromOffset(w, h),
			BackgroundTransparency = 1, GroupTransparency = 0.55, ZIndex = z,
		}, frame)
		Kit.octagon(sh, 0, 0, w, h, cut, Color3.new(0, 0, 0), z)
	end
	local outlinePieces = Kit.octagon(frame, 0, 0, w, h, cut, opts.outline, z)
	local rimCut = cut - ow * (SQRT2 - 1)
	local rimPieces = Kit.octagon(frame, ow, ow, w - 2 * ow, h - 2 * ow, rimCut, opts.rim, z + 1)
	local rimW = math.max(opts.rimW or 4, math.ceil(rimCut / 2))
	local inset = ow + rimW
	local face = Kit.clip(frame, inset, inset, w - 2 * inset, h - 2 * inset, z + 2, "Face")
	local faceFill = Kit.rect(face, 0, 0, w - 2 * inset, h - 2 * inset, opts.face, z + 2, "FaceFill")
	local light = nil
	if opts.faceLight then
		light = Kit.facet(face, w - 2 * inset, h - 2 * inset, opts.facetA or 0.75, opts.facetB or 0.25, opts.faceLight, z + 2)
	end
	if opts.bevel ~= false then
		-- top highlight edge on the rim, inner shadow at the bottom of the face
		Kit.rect(frame, ow + cut * 0.6, ow + 1, w - 2 * ow - cut * 1.2, math.max(2, rimW * 0.45), Kit.shade(opts.rim, 0.35), z + 1, "RimHighlight")
		local depthH = math.max(3, math.floor((h - 2 * inset) * 0.07))
		local inner = Kit.rect(face, 0, h - 2 * inset - depthH, w - 2 * inset, depthH, Color3.new(0, 0, 0), z + 9, "InnerShadow")
		inner.BackgroundTransparency = 0.78
		local top = Kit.rect(face, 0, 0, w - 2 * inset, 2, Color3.new(1, 1, 1), z + 9, "FaceHighlight")
		top.BackgroundTransparency = 0.6
	end
	return { frame = frame, face = face, rimPieces = rimPieces, outlinePieces = outlinePieces, faceFill = faceFill, light = light }
end

function Kit.text(parent: Instance, x: number, y: number, w: number, h: number, text: string, opts: { [string]: any }): TextLabel
	local label = new("TextLabel", {
		Name = opts.name or "Label",
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
		Text = text,
		FontFace = opts.font,
		TextSize = opts.size or 18,
		TextScaled = opts.scaled or false,
		TextWrapped = opts.wrapped or false,
		RichText = opts.rich or false,
		TextColor3 = opts.color or Color3.new(1, 1, 1),
		TextXAlignment = opts.alignX or Enum.TextXAlignment.Center,
		TextYAlignment = opts.alignY or Enum.TextYAlignment.Center,
		ZIndex = opts.z or 1,
	}, parent)
	if opts.stroke then
		new("UIStroke", { Thickness = opts.stroke, Color = opts.strokeColor or Color3.new(0, 0, 0), LineJoinMode = Enum.LineJoinMode.Miter }, label)
	end
	if opts.maxSize then
		new("UITextSizeConstraint", { MaxTextSize = opts.maxSize }, label)
	end
	return label
end

local HOVER = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PRESS = TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Gem button with tweened hover (grow + brighten) and press (shrink).
-- opts: color, outline, text, font, textSize, textColor, stroke, cut, z, onClick, name, rimW
function Kit.button(parent: Instance, x: number, y: number, w: number, h: number, opts: { [string]: any }): { [string]: any }
	local z = opts.z or 1
	local root = Kit.holder(parent, x, y, w, h, z, opts.name or "Button")
	local scale = new("UIScale", { Scale = 1 }, root)
	local base: Color3 = opts.color
	local rim = Kit.shade(base, -0.18)
	local g = Kit.gem(root, 0, 0, w, h, {
		cut = opts.cut or 8, outline = opts.outline or Color3.fromRGB(20, 20, 35), outlineW = opts.outlineW or 3,
		rim = rim, rimW = opts.rimW or 3, face = base, faceLight = Kit.shade(base, 0.16),
		facetA = 0.62, facetB = 0.38, z = z,
	})
	local label = nil
	if opts.text then
		label = Kit.text(root, 0, 0, w, h, opts.text, {
			font = opts.font, size = opts.textSize or 20, color = opts.textColor or Color3.new(1, 1, 1),
			stroke = opts.stroke, strokeColor = opts.strokeColor or Kit.shade(base, -0.55), z = z + 5,
			rich = opts.rich, name = "Text",
		})
	end
	local hit = new("TextButton", {
		Name = "Hitbox", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ZIndex = z + 6,
	}, root)

	local function paint(face: Color3)
		TweenService:Create(g.faceFill, HOVER, { BackgroundColor3 = face }):Play()
		if g.light then
			TweenService:Create(g.light, HOVER, { BackgroundColor3 = Kit.shade(face, 0.16) }):Play()
		end
	end
	hit.MouseEnter:Connect(function()
		TweenService:Create(scale, HOVER, { Scale = 1.06 }):Play()
		paint(Kit.shade(base, 0.12))
	end)
	hit.MouseLeave:Connect(function()
		TweenService:Create(scale, HOVER, { Scale = 1 }):Play()
		paint(base)
	end)
	hit.MouseButton1Down:Connect(function()
		TweenService:Create(scale, PRESS, { Scale = 0.94 }):Play()
	end)
	hit.MouseButton1Up:Connect(function()
		TweenService:Create(scale, HOVER, { Scale = 1.06 }):Play()
	end)
	if opts.onClick then
		hit.Activated:Connect(opts.onClick)
	end
	return { root = root, gem = g, label = label, hit = hit, scale = scale }
end

-- Low-poly icons. (cx, cy) is the centre, s the box size.
local ICON = {}

function ICON.gem(p: Instance, cx: number, cy: number, s: number, z: number, color: Color3)
	-- brilliant cut: dark outline, 4 shaded quadrants, inner table facets, glints
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconGem")
	local h = s / 2
	Kit.diamond(f, h, h, h, Kit.shade(color, -0.65), z, "Outline")
	local cols = { Kit.shade(color, 0.5), Kit.shade(color, 0.18), Kit.shade(color, -0.05), Kit.shade(color, -0.32) }
	local quads = { { 0, 0 }, { h, 0 }, { 0, h }, { h, h } }
	for i, q in quads do
		local c = Kit.clip(f, q[1], q[2], h, h, z + 1, "Facet")
		Kit.diamond(c, h - q[1], h - q[2], h * 0.86, cols[i], z + 1)
	end
	local inner = { Kit.shade(color, 0.32), Kit.shade(color, 0.05), Kit.shade(color, -0.15), Kit.shade(color, 0.12) }
	for i, q in quads do
		local c = Kit.clip(f, q[1], q[2], h, h, z + 2, "Table")
		Kit.diamond(c, h - q[1], h - q[2], h * 0.42, inner[i], z + 2)
	end
	Kit.diamond(f, h * 0.7, h * 0.6, s * 0.075, Color3.new(1, 1, 1), z + 3, "Shine")
	Kit.diamond(f, h * 1.32, h * 1.38, s * 0.035, Color3.new(1, 1, 1), z + 3, "Glint")
	return f
end

function ICON.coin(p: Instance, cx: number, cy: number, s: number, z: number)
	-- outlined octagon coin with ridged rim, lit top half and an 8-point star
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconCoin")
	local gold = Color3.fromRGB(255, 196, 46)
	Kit.octagon(f, 0, 0, s, s, s * 0.29, Color3.fromRGB(92, 58, 10), z)
	Kit.octagon(f, s * 0.05, s * 0.05, s * 0.9, s * 0.9, s * 0.26, Kit.shade(gold, -0.25), z + 1)
	Kit.octagon(f, s * 0.11, s * 0.11, s * 0.78, s * 0.78, s * 0.22, gold, z + 2)
	local c = Kit.clip(f, s * 0.11, s * 0.11, s * 0.78, s * 0.36, z + 3, "Top")
	Kit.octagon(c, 0, 0, s * 0.78, s * 0.78, s * 0.22, Kit.shade(gold, 0.28), z + 3)
	Kit.octagon(f, s * 0.24, s * 0.24, s * 0.52, s * 0.52, s * 0.15, Kit.shade(gold, -0.12), z + 4)
	Kit.diamond(f, s / 2, s / 2, s * 0.17, Kit.shade(gold, 0.35), z + 5, "Star")
	Kit.rect(f, s / 2 - s * 0.085, s / 2 - s * 0.085, s * 0.17, s * 0.17, Kit.shade(gold, 0.35), z + 5, "Star")
	Kit.diamond(f, s * 0.3, s * 0.26, s * 0.04, Color3.new(1, 1, 1), z + 6, "Glint")
	return f
end

function ICON.sword(p: Instance, cx: number, cy: number, s: number, z: number, color: Color3?)
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconSword")
	local inner = Kit.holder(f, 0, 0, s, s, z, "Rotated")
	inner.Rotation = 45
	local steel = color or Color3.fromRGB(196, 222, 255)
	local bw = s * 0.16
	Kit.rect(inner, s / 2 - bw / 2, s * 0.14, bw / 2, s * 0.52, Kit.shade(steel, 0.3), z, "BladeL")
	Kit.rect(inner, s / 2, s * 0.14, bw / 2, s * 0.52, Kit.shade(steel, -0.12), z, "BladeR")
	Kit.diamond(inner, s / 2, s * 0.14, bw / 2, Kit.shade(steel, 0.1), z, "Tip")
	Kit.rect(inner, s * 0.27, s * 0.66, s * 0.46, s * 0.07, Color3.fromRGB(255, 186, 60), z + 1, "Guard")
	Kit.rect(inner, s * 0.27, s * 0.69, s * 0.46, s * 0.04, Color3.fromRGB(214, 140, 30), z + 1, "GuardShade")
	Kit.rect(inner, s / 2 - s * 0.045, s * 0.73, s * 0.09, s * 0.15, Color3.fromRGB(120, 72, 44), z, "Grip")
	Kit.diamond(inner, s / 2, s * 0.9, s * 0.06, Color3.fromRGB(255, 186, 60), z + 1, "Pommel")
	return f
end

function ICON.potion(p: Instance, cx: number, cy: number, s: number, z: number, color: Color3)
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconPotion")
	Kit.rect(f, s * 0.4, s * 0.06, s * 0.2, s * 0.1, Color3.fromRGB(160, 104, 64), z + 1, "Cork")
	Kit.rect(f, s * 0.38, s * 0.15, s * 0.24, s * 0.18, Color3.fromRGB(214, 236, 255), z, "Neck")
	Kit.octagon(f, s * 0.14, s * 0.3, s * 0.72, s * 0.64, s * 0.22, Color3.fromRGB(214, 236, 255), z)
	Kit.octagon(f, s * 0.19, s * 0.42, s * 0.62, s * 0.47, s * 0.17, color, z + 1)
	local c = Kit.clip(f, s * 0.5, s * 0.42, s * 0.31, s * 0.47, z + 2, "Dark")
	Kit.octagon(c, -s * 0.31, 0, s * 0.62, s * 0.47, s * 0.17, Kit.shade(color, -0.2), z + 2)
	Kit.rect(f, s * 0.27, s * 0.48, s * 0.06, s * 0.2, Color3.new(1, 1, 1), z + 3, "Shine")
	return f
end

function ICON.egg(p: Instance, cx: number, cy: number, s: number, z: number, color: Color3)
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconEgg")
	local shell = Color3.fromRGB(255, 246, 226)
	Kit.octagon(f, s * 0.18, s * 0.04, s * 0.64, s * 0.92, s * 0.26, shell, z)
	local c = Kit.clip(f, s * 0.5, s * 0.04, s * 0.32, s * 0.92, z + 1, "Shade")
	Kit.octagon(c, -s * 0.32, 0, s * 0.64, s * 0.92, s * 0.26, Kit.shade(shell, -0.1), z + 1)
	Kit.diamond(f, s * 0.38, s * 0.36, s * 0.08, color, z + 2, "Spot")
	Kit.diamond(f, s * 0.62, s * 0.56, s * 0.11, color, z + 2, "Spot")
	Kit.diamond(f, s * 0.4, s * 0.72, s * 0.06, color, z + 2, "Spot")
	return f
end

function ICON.bolt(p: Instance, cx: number, cy: number, s: number, z: number, color: Color3)
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconBolt")
	local a = Kit.rect(f, s * 0.42, s * 0.02, s * 0.2, s * 0.52, color, z, "Upper")
	a.Rotation = 22
	local b = Kit.rect(f, s * 0.38, s * 0.46, s * 0.2, s * 0.52, Kit.shade(color, -0.15), z, "Lower")
	b.Rotation = 22
	Kit.rect(f, s * 0.28, s * 0.42, s * 0.44, s * 0.14, Kit.shade(color, 0.2), z + 1, "Bar")
	return f
end

function ICON.crown(p: Instance, cx: number, cy: number, s: number, z: number)
	-- outlined crown: shaded spikes with ball tips, two-tone band, jewels
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconCrown")
	local gold = Color3.fromRGB(255, 196, 46)
	local ink = Color3.fromRGB(92, 58, 10)
	local o = s * 0.035
	for _, sp in { { 0.17, 0.42, 0.16 }, { 0.5, 0.34, 0.2 }, { 0.83, 0.42, 0.16 } } do
		Kit.diamond(f, s * sp[1], s * sp[2], s * sp[3] + o * 1.4, ink, z, "SpikeOutline")
		Kit.diamond(f, s * sp[1], s * (sp[2] - sp[3]) - o * 0.2, s * 0.06 + o, ink, z, "TipOutline")
	end
	Kit.rect(f, s * 0.08 - o, s * 0.44 - o, s * 0.84 + 2 * o, s * 0.32 + 2 * o, ink, z, "BandOutline")
	for _, sp in { { 0.17, 0.42, 0.16 }, { 0.5, 0.34, 0.2 }, { 0.83, 0.42, 0.16 } } do
		Kit.diamond(f, s * sp[1], s * sp[2], s * sp[3], gold, z + 1, "Spike")
		local c = Kit.clip(f, s * sp[1], s * (sp[2] - sp[3]), s * sp[3], s * sp[3] * 2, z + 2, "SpikeShade")
		Kit.diamond(c, 0, s * sp[3], s * sp[3], Kit.shade(gold, -0.18), z + 2)
		Kit.diamond(f, s * sp[1], s * (sp[2] - sp[3]) - o * 0.2, s * 0.06, Kit.shade(gold, 0.4), z + 3, "Tip")
	end
	Kit.rect(f, s * 0.08, s * 0.44, s * 0.84, s * 0.32, gold, z + 3, "Band")
	Kit.rect(f, s * 0.08, s * 0.44, s * 0.84, s * 0.07, Kit.shade(gold, 0.35), z + 4, "BandLight")
	Kit.rect(f, s * 0.08, s * 0.66, s * 0.84, s * 0.1, Kit.shade(gold, -0.28), z + 4, "BandShade")
	Kit.icon("gem", f, s * 0.5, s * 0.58, s * 0.19, z + 5, Color3.fromRGB(255, 77, 141))
	Kit.icon("gem", f, s * 0.26, s * 0.58, s * 0.13, z + 5, Color3.fromRGB(63, 169, 245))
	Kit.icon("gem", f, s * 0.74, s * 0.58, s * 0.13, z + 5, Color3.fromRGB(92, 214, 92))
	return f
end

function ICON.chest(p: Instance, cx: number, cy: number, s: number, z: number)
	-- outlined chest: shaded lid, planked body, gold trim, corners and lock
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconChest")
	local wood = Color3.fromRGB(176, 104, 56)
	local gold = Color3.fromRGB(255, 196, 46)
	local ink = Color3.fromRGB(60, 30, 12)
	Kit.octagon(f, s * 0.04, s * 0.12, s * 0.92, s * 0.78, s * 0.1, ink, z)
	Kit.octagon(f, s * 0.08, s * 0.16, s * 0.84, s * 0.3, s * 0.08, Kit.shade(wood, 0.18), z + 1)
	Kit.rect(f, s * 0.08, s * 0.32, s * 0.84, s * 0.14, Kit.shade(wood, 0.04), z + 1, "LidShade")
	Kit.rect(f, s * 0.08, s * 0.46, s * 0.84, s * 0.4, wood, z + 1, "Body")
	Kit.rect(f, s * 0.08, s * 0.64, s * 0.84, s * 0.025, Kit.shade(wood, -0.3), z + 2, "Plank")
	Kit.rect(f, s * 0.08, s * 0.46, s * 0.84, s * 0.05, Kit.shade(wood, -0.45), z + 2, "Seam")
	for _, x in { 0.17, 0.75 } do
		Kit.rect(f, s * x, s * 0.16, s * 0.08, s * 0.7, gold, z + 3, "Band")
		Kit.rect(f, s * (x + 0.05), s * 0.16, s * 0.03, s * 0.7, Kit.shade(gold, -0.25), z + 3, "BandShade")
	end
	Kit.rect(f, s * 0.4, s * 0.42, s * 0.2, s * 0.18, gold, z + 4, "LockPlate")
	Kit.diamond(f, s * 0.5, s * 0.51, s * 0.06, ink, z + 5, "Keyhole")
	Kit.diamond(f, s * 0.43, s * 0.45, s * 0.025, Color3.new(1, 1, 1), z + 5, "Glint")
	return f
end

function ICON.shield(p: Instance, cx: number, cy: number, s: number, z: number, color: Color3)
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconShield")
	Kit.octagon(f, s * 0.14, s * 0.06, s * 0.72, s * 0.56, s * 0.12, color, z)
	Kit.diamond(f, s * 0.5, s * 0.58, s * 0.36, color, z, "Point")
	local c = Kit.clip(f, s * 0.5, 0, s * 0.5, s, z + 1, "Shade")
	Kit.octagon(c, -s * 0.36, s * 0.06, s * 0.72, s * 0.56, s * 0.12, Kit.shade(color, -0.2), z + 1)
	Kit.diamond(c, 0, s * 0.58, s * 0.36, Kit.shade(color, -0.2), z + 1, "Point")
	Kit.diamond(f, s * 0.5, s * 0.42, s * 0.14, Color3.fromRGB(255, 220, 110), z + 2, "Emblem")
	return f
end

-- Robux-style price mark: hexagon ring with a square core (built, not an asset).
function ICON.robux(p: Instance, cx: number, cy: number, s: number, z: number, color: Color3?)
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconRobux")
	-- `color` is the hole colour (normally a darker shade of the button)
	local c = Color3.new(1, 1, 1)
	local w = s * 0.9
	Kit.octagon(f, (s - w) / 2, 0, w, s, s * 0.3, c, z)
	local iw, ih = w * 0.6, s * 0.64
	Kit.octagon(f, (s - iw) / 2, (s - ih) / 2, iw, ih, s * 0.19, color or Color3.fromRGB(30, 30, 40), z + 1)
	Kit.rect(f, s * 0.38, s * 0.38, s * 0.24, s * 0.24, c, z + 2, "Core")
	return f
end

function ICON.clover(p: Instance, cx: number, cy: number, s: number, z: number, color: Color3?)
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconClover")
	local g = color or Color3.fromRGB(92, 214, 92)
	Kit.rect(f, s * 0.47, s * 0.5, s * 0.07, s * 0.42, Kit.shade(g, -0.35), z, "Stem")
	for i, o in { { 0.5, 0.27 }, { 0.27, 0.5 }, { 0.73, 0.5 }, { 0.5, 0.5 } } do
		if i < 4 then
			local leaf = Kit.icon("gem", f, s * o[1], s * o[2], s * 0.5, z + 1, g)
			leaf.Name = "Leaf"
		end
	end
	return f
end

function ICON.cash(p: Instance, cx: number, cy: number, s: number, z: number)
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconCash")
	local green = Color3.fromRGB(92, 200, 92)
	for i = 0, 2 do
		local y = s * (0.56 - i * 0.14)
		Kit.octagon(f, s * 0.08, y, s * 0.84, s * 0.3, s * 0.05, Kit.shade(green, -0.3), z + i * 3)
		Kit.octagon(f, s * 0.11, y + s * 0.03, s * 0.78, s * 0.24, s * 0.04, Kit.shade(green, 0.05 * i), z + i * 3 + 1)
	end
	Kit.rect(f, s * 0.44, s * 0.28, s * 0.12, s * 0.58, Color3.fromRGB(255, 210, 70), z + 9, "Band")
	return f
end

function Kit.icon(kind: string, parent: Instance, cx: number, cy: number, s: number, z: number, color: Color3?): Frame
	local fn = ICON[kind]
	assert(fn, "unknown icon " .. kind)
	return fn(parent, cx, cy, s, z, color)
end

-- Deterministic pseudo-random so every build looks the same.
local function rng(seed: number)
	local s = seed
	return function(): number
		s = (s * 16807) % 2147483647
		return s / 2147483647
	end
end

-- Low-poly triangle field: each cell is a base rect plus one shaded half,
-- with alternating diagonals and small lightness jitter. Put it in a clip.
function Kit.lowpoly(clip: Instance, w: number, h: number, base: Color3, opts: { [string]: any }?)
	local o = opts or {}
	local cell = o.cell or 90
	local jitter = o.jitter or 0.06
	local z = o.z or 1
	local rand = rng(o.seed or 11)
	local cols, rows = math.ceil(w / cell), math.ceil(h / cell)
	local cw, ch = w / cols, h / rows
	local field = Kit.holder(clip, 0, 0, w, h, z, "LowPoly")
	-- parameters let design tools regenerate the same field
	field:SetAttribute("lp", string.format("%g,%g,%.5f,%.5f,%.5f,%d,%g,%g,%g", w, h, base.R, base.G, base.B,
		o.seed or 11, cell, o.gradient or 0.12, jitter))
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local x, y = c * cw, r * ch
			-- vertical gradient: lighter at the top
			local t = (o.gradient or 0.12) * (0.5 - (r + 0.5) / rows)
			local a = Kit.shade(base, t + (rand() - 0.5) * jitter)
			local b = Kit.shade(base, t + 0.04 + (rand() - 0.5) * jitter)
			Kit.rect(field, x, y, cw + 1, ch + 1, a, z, "Cell")
			local corner = ((r + c) % 2 == 0) and "TL" or "TR"
			Kit.tri(field, x, y, cw + 1, ch + 1, corner, b, z)
		end
	end
	return field
end

-- Sunburst made of thin rotated bars from (cx, cy). Put it in a clip.
function Kit.rays(clip: Instance, cx: number, cy: number, count: number, len: number, width: number, color: Color3, transparency: number, z: number)
	local holder = Kit.holder(clip, 0, 0, 0, 0, z, "Rays")
	holder:SetAttribute("rays", string.format("%g,%g,%d,%g,%g,%.5f,%.5f,%.5f,%g", cx, cy, count, len, width,
		color.R, color.G, color.B, transparency))
	for i = 0, count - 1 do
		new("Frame", {
			Name = "Ray",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(cx, cy),
			Size = UDim2.fromOffset(width, len * 2),
			Rotation = i * 180 / count,
			BackgroundColor3 = color,
			BackgroundTransparency = transparency,
			BorderSizePixel = 0,
			ZIndex = z,
		}, holder)
	end
	return holder
end

-- Flat chamfered tag (safe to rotate: no clipped facets inside).
function Kit.tag(parent: Instance, x: number, y: number, w: number, h: number, text: string, opts: { [string]: any }): Frame
	local z = opts.z or 1
	local f = Kit.holder(parent, x, y, w, h, z, opts.name or "Tag")
	f.Rotation = opts.rotation or 0
	local ow = opts.outlineW or 3
	Kit.octagon(f, 0, 0, w, h, opts.cut or 6, opts.outline or Color3.fromRGB(20, 20, 35), z)
	Kit.octagon(f, ow, ow, w - 2 * ow, h - 2 * ow, (opts.cut or 6) - ow * 0.4, opts.color, z + 1)
	Kit.octagon(f, ow, ow, w - 2 * ow, (h - 2 * ow) * 0.45, (opts.cut or 6) - ow * 0.4, Kit.shade(opts.color, 0.14), z + 2)
	Kit.text(f, 0, 0, w, h, text, {
		font = opts.font, size = opts.size or 16, color = opts.textColor or Color3.new(1, 1, 1),
		stroke = opts.stroke, strokeColor = opts.strokeColor or Kit.shade(opts.color, -0.55), z = z + 4,
	})
	return f
end

-- Section header: chamfered pill with a line either side.
function Kit.sectionHeader(parent: Instance, x: number, y: number, w: number, text: string, opts: { [string]: any }): Frame
	local z = opts.z or 1
	local h = opts.height or 44
	local pw = opts.pillW or 300
	local f = Kit.holder(parent, x, y, w, h, z, "Section_" .. text)
	local lineC = opts.lineColor or Color3.fromRGB(70, 74, 110)
	Kit.rect(f, 0, h / 2 - 2, (w - pw) / 2 - 16, 4, lineC, z, "LineL")
	Kit.rect(f, (w + pw) / 2 + 16, h / 2 - 2, (w - pw) / 2 - 16, 4, lineC, z, "LineR")
	Kit.diamond(f, (w - pw) / 2 - 16, h / 2, 6, lineC, z, "CapL")
	Kit.diamond(f, (w + pw) / 2 + 16, h / 2, 6, lineC, z, "CapR")
	Kit.gem(f, (w - pw) / 2, 0, pw, h, {
		cut = 10, outline = opts.outline or Color3.fromRGB(16, 17, 32), outlineW = 3,
		rim = opts.rim or Color3.fromRGB(44, 48, 82), rimW = 3, face = opts.face or Color3.fromRGB(56, 61, 102),
		faceLight = Kit.shade(opts.face or Color3.fromRGB(56, 61, 102), 0.07), z = z,
	})
	Kit.text(f, (w - pw) / 2, 0, pw, h, text, {
		font = opts.font, size = opts.size or 26, color = Color3.new(1, 1, 1), stroke = 2,
		strokeColor = Color3.fromRGB(16, 17, 32), z = z + 6,
	})
	return f
end

-- Green Robux price button: [hex] 149
function Kit.priceButton(parent: Instance, x: number, y: number, w: number, h: number, price: string, opts: { [string]: any }): { [string]: any }
	local color = opts.color or Color3.fromRGB(98, 222, 66)
	local b = Kit.button(parent, x, y, w, h, {
		color = color, outline = opts.outline or Color3.fromRGB(20, 52, 20), cut = opts.cut or 8,
		z = opts.z, onClick = opts.onClick, name = opts.name or "BuyButton",
	})
	local z = (opts.z or 1) + 5
	local size = opts.textSize or math.floor(h * 0.58)
	local iconS = math.floor(size * 0.95)
	-- icon + number centred together by a horizontal list layout
	local row = Kit.holder(b.root, 0, 0, w, h, z, "PriceRow")
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	local iconBox = Kit.holder(row, 0, 0, iconS, iconS, z, "Icon")
	iconBox.LayoutOrder = 1
	Kit.icon("robux", iconBox, iconS / 2, iconS / 2, iconS, z, Kit.shade(color, -0.3))
	if opts.shine ~= false then
		Kit.shine(b.gem.face, w, h, opts.shinePeriod or 3.2, opts.shinePhase or (x * 0.013 + y * 0.007) % 3)
	end
	local label = Kit.text(row, 0, 0, 0, h, price, {
		font = opts.font, size = size, color = Color3.new(1, 1, 1), stroke = 2,
		strokeColor = Kit.shade(color, -0.6), z = z + 3, name = "Price",
	})
	label.AutomaticSize = Enum.AutomaticSize.X
	label.LayoutOrder = 2
	return b
end


--------------------------------------------------------------------- v2 effects
-- One Heartbeat loop drives every idle animation. Kit.anim.add(fn) where
-- fn(t, dt) runs each frame; t is seconds since the first effect was added.
local Anim = { items = {}, t = 0, conn = nil }
Kit.anim = Anim
function Anim.add(fn: (number, number) -> ())
	table.insert(Anim.items, fn)
	if not Anim.conn then
		Anim.conn = RunService.Heartbeat:Connect(function(dt)
			Anim.t += dt
			for _, f in Anim.items do
				f(Anim.t, dt)
			end
		end)
	end
end

-- Soft faceted glow: stacked translucent octagons (each solid inside a
-- CanvasGroup so it fades evenly). Returns the holder (scale it to pulse).
function Kit.glow(parent: Instance, cx: number, cy: number, r: number, color: Color3, z: number, layers: number?)
	local n = layers or 4
	local holder = Kit.holder(parent, cx - r, cy - r, 2 * r, 2 * r, z, "Glow")
	for i = 1, n do
		local rr = r * (1 - (i - 1) / (n + 0.5))
		local g = new("CanvasGroup", {
			Name = "GlowLayer", Position = UDim2.fromOffset(r - rr, r - rr), Size = UDim2.fromOffset(2 * rr, 2 * rr),
			BackgroundTransparency = 1, GroupTransparency = 0.8, ZIndex = z,
		}, holder)
		Kit.octagon(g, 0, 0, 2 * rr, 2 * rr, rr * 0.6, Kit.shade(color, 0.15 * (i - 1)), z)
	end
	return holder
end

-- Rays that slowly turn. Built like Kit.rays (put it in a clip).
function Kit.spinRays(clip: Instance, cx: number, cy: number, count: number, len: number, width: number, color: Color3, transparency: number, z: number, speed: number?)
	local holder = Kit.rays(clip, cx, cy, count, len, width, color, transparency, z)
	local rays = holder:GetChildren()
	local sp = speed or 10
	Anim.add(function(t)
		for i, ray in rays do
			ray.Rotation = (i - 1) * 180 / count + t * sp
		end
	end)
	return holder
end

-- Gentle vertical bob (pixels, seconds per cycle).
function Kit.bob(frame: GuiObject, amp: number, period: number, phase: number?)
	local base = frame.Position
	local ph = phase or 0
	Anim.add(function(t)
		frame.Position = base + UDim2.fromOffset(0, math.sin((t / period + ph) * 2 * math.pi) * amp)
	end)
end

-- Breathing scale between lo and hi.
function Kit.pulse(frame: GuiObject, lo: number, hi: number, period: number, phase: number?)
	local sc = frame:FindFirstChildOfClass("UIScale") or new("UIScale", {}, frame)
	local ph = phase or 0
	Anim.add(function(t)
		sc.Scale = lo + (hi - lo) * (0.5 + 0.5 * math.sin((t / period + ph) * 2 * math.pi))
	end)
	return sc
end

-- A slanted light bar that sweeps across a clipped face every `period` s.
function Kit.shine(clip: Frame, w: number, h: number, period: number, phase: number?, width: number?)
	local bw = width or math.max(14, h * 0.45)
	local bar = new("Frame", {
		Name = "Shine", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(bw, h * 2.4),
		Position = UDim2.fromOffset(-bw * 2, h / 2), Rotation = 22, BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 30,
	}, clip)
	local sweep = 0.55
	local ph = phase or 0
	Anim.add(function(t)
		local k = ((t + ph) % period) / sweep
		if k <= 1 then
			local e = k * k * (3 - 2 * k)
			bar.Position = UDim2.fromOffset(-bw * 2 + (w + bw * 4) * e, h / 2)
		else
			bar.Position = UDim2.fromOffset(-bw * 2, h / 2)
		end
	end)
	return bar
end

local function rainbowSequence(): ColorSequence
	local kps = {}
	for i = 0, 12 do
		local hue = (i % 6) / 6
		table.insert(kps, ColorSequenceKeypoint.new(i / 12, Color3.fromHSV(hue, 0.7, 1)))
	end
	return ColorSequence.new(kps)
end

-- Rainbow text: a repeating rainbow UIGradient scrolling through the label.
function Kit.rainbowText(label: TextLabel, speed: number?)
	label.TextColor3 = Color3.new(1, 1, 1)
	local g = new("UIGradient", { Color = rainbowSequence() }, label)
	local sp = speed or 0.25
	Anim.add(function(t)
		g.Offset = Vector2.new(-((t * sp) % 0.5), 0)
	end)
	return g
end

-- Rainbow border: an octagon cut into columns, rows and corners; every piece
-- takes the hue of its angle around the centre, and the hues rotate.
-- Draw the card on top of it (inset by `thick`) so only the ring shows.
function Kit.rainbowFrame(parent: Instance, x: number, y: number, w: number, h: number, cut: number, z: number, speed: number?)
	local holder = Kit.holder(parent, x, y, w, h, z, "RainbowFrame")
	local pieces, centers = {}, {}
	local function add(piece, cx, cy)
		table.insert(pieces, piece)
		table.insert(centers, (math.atan2(cy - h / 2, cx - w / 2) / (2 * math.pi)) % 1)
	end
	local cols = math.max(4, math.floor((w - 2 * cut) / 30))
	local cw = (w - 2 * cut) / cols
	for i = 0, cols - 1 do
		local cx = cut + (i + 0.5) * cw
		add(Kit.rect(holder, cut + i * cw, 0, cw + 1, h / 2 + 1, Color3.new(1, 1, 1), z, "Top"), cx, 0)
		add(Kit.rect(holder, cut + i * cw, h / 2, cw + 1, h / 2, Color3.new(1, 1, 1), z, "Bottom"), cx, h)
	end
	local rows = math.max(2, math.floor((h - 2 * cut) / 30))
	local rh = (h - 2 * cut) / rows
	for i = 0, rows - 1 do
		local cy = cut + (i + 0.5) * rh
		add(Kit.rect(holder, 0, cut + i * rh, cut + 1, rh + 1, Color3.new(1, 1, 1), z, "Left"), 0, cy)
		add(Kit.rect(holder, w - cut - 1, cut + i * rh, cut + 1, rh + 1, Color3.new(1, 1, 1), z, "Right"), w, cy)
	end
	for _, c in { { cut, cut }, { w - cut, cut }, { cut, h - cut }, { w - cut, h - cut } } do
		add(Kit.diamond(holder, c[1], c[2], cut, Color3.new(1, 1, 1), z, "Corner"), c[1], c[2])
	end
	local sp = speed or 0.18
	Anim.add(function(t)
		for i, p in pieces do
			p.BackgroundColor3 = Color3.fromHSV((centers[i] - t * sp) % 1, 0.72, 1)
		end
	end)
	return holder
end

-- Count a number label up from 0 to `target` over `duration` seconds.
function Kit.countUp(label: TextLabel, target: number, duration: number, delay: number?, prefix: string?)
	local start = nil
	local d = delay or 0
	local function fmt(n: number): string
		local s = tostring(math.floor(n))
		local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		if out:sub(1, 1) == "," then out = out:sub(2) end
		return out
	end
	local pre = prefix or ""
	label.Text = pre .. "0"
	local done = false
	Anim.add(function(t)
		if done then return end
		start = start or t
		local k = math.clamp((t - start - d) / duration, 0, 1)
		local e = 1 - (1 - k) ^ 3
		label.Text = pre .. fmt(target * e)
		done = k >= 1
	end)
end

-- Staggered entrance: each frame pops in from a smaller scale, one after another.
function Kit.stagger(frames: { GuiObject }, step: number?, startDelay: number?)
	for i, f in frames do
		-- grow from the centre: re-anchor offset-positioned frames at their middle
		if f.AnchorPoint == Vector2.new(0, 0) or (f.AnchorPoint.X == 0 and f.AnchorPoint.Y == 0) then
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = f.Position + UDim2.fromOffset(f.Size.X.Offset / 2, f.Size.Y.Offset / 2)
		end
		local sc = f:FindFirstChildOfClass("UIScale") or new("UIScale", {}, f)
		sc.Scale = 0.6
		TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false,
			(startDelay or 0.1) + (i - 1) * (step or 0.05)), { Scale = 1 }):Play()
	end
end

-- Fit a fixed-size design canvas to the screen (keeps the top-bar inset clear).
function Kit.fitScale(uiScale: UIScale, designW: number, designH: number, margin: number)
	local camera = workspace.CurrentCamera
	local function update()
		local vp = camera.ViewportSize
		local topInset = 58
		local sx = (vp.X * margin) / designW
		local sy = ((vp.Y - topInset) * margin) / designH
		uiScale.Scale = math.min(sx, sy, 1.25)
	end
	update()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	return uiScale.Scale
end
-------------------------------------------------------------------- end kit

local player = Players.LocalPlayer

--------------------------------------------------------------------- CONFIG
local CONFIG = {
	DesignSize = Vector2.new(1000, 600),
	ScreenMargin = 0.94,
	Fonts = {
		Title = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
		Body = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
	},
	Colors = {
		Dim = Color3.fromRGB(6, 8, 24),
		Outline = Color3.fromRGB(10, 12, 30),
		Bar = Color3.fromRGB(30, 36, 78),
		BarRim = Color3.fromRGB(19, 23, 54),
		TabIdle = Color3.fromRGB(170, 180, 230),
		TabActive = Color3.fromRGB(80, 200, 255),
		Buy = Color3.fromRGB(98, 222, 66),
		Close = Color3.fromRGB(255, 72, 88),
		Sale = Color3.fromRGB(255, 59, 92),
		Gem = Color3.fromRGB(205, 92, 255),
		Hero = Color3.fromRGB(36, 40, 120),
	},
	Slides = {
		{
			Title = "Galaxy Bundle", Subtitle = "VIP + Star Pet + 15,000 Gems + Space Trail",
			OldPrice = "2,499", Price = "999", Save = "SAVE 60%", Tag = "BEST DEAL",
			Art = { { "crown", 0, -48, 120 }, { "chest", -80, 34, 104 }, { "gem", 80, 40, 84 } },
			GlowColor = Color3.fromRGB(150, 200, 255), ProductId = 0,
		},
		{
			Title = "Dragon Bundle", Subtitle = "Dragon Pet + Flame Sword + 8,000 Coins",
			OldPrice = "1,799", Price = "749", Save = "SAVE 58%", Tag = "LIMITED",
			Art = { { "sword", -70, -20, 120 }, { "egg", 30, -30, 110 }, { "coin", 96, 50, 70 } },
			GlowColor = Color3.fromRGB(255, 170, 90), ProductId = 0,
		},
	},
	EndsInSeconds = 5 * 3600 + 32 * 60 + 47,
	Bundles = {
		{ Title = "Starter Bundle", Sub = "2,000 Gems + Potion", Price = "199", Color = Color3.fromRGB(26, 168, 158), Ribbon = "Popular", RibbonColor = Color3.fromRGB(26, 200, 190), Items = { { "chest", 0, 8, 96 }, { "gem", -54, 30, 58 }, { "potion", 56, 26, 60 } }, ProductId = 0 },
		{ Title = "Treasure Bundle", Sub = "6,000 Gems + Gold Chest", Price = "499", Color = Color3.fromRGB(232, 150, 24), Ribbon = "Best Value", RibbonColor = Color3.fromRGB(255, 154, 31), Items = { { "chest", -20, 6, 104 }, { "coin", 52, -24, 58 }, { "coin", 60, 34, 50 } }, ProductId = 0 },
		{ Title = "Hero Bundle", Sub = "Sword + Shield + Pet Egg", Price = "349", Color = Color3.fromRGB(232, 72, 150), Ribbon = "New", RibbonColor = Color3.fromRGB(255, 77, 141), Items = { { "shield", -40, 8, 90 }, { "sword", 40, -6, 90 }, { "egg", 0, 34, 58 } }, ProductId = 0 },
	},
	Gamepasses = {
		{ Title = "x2 Speed", Desc = "Run twice as fast, forever!", Price = "149", Icon = "bolt", IconColor = Color3.fromRGB(255, 220, 70), Color = Color3.fromRGB(40, 150, 255), Id = 0 },
		{ Title = "VIP", Desc = "Gold name tag + VIP lounge", Price = "349", Icon = "crown", Color = Color3.fromRGB(150, 80, 255), Id = 0 },
		{ Title = "x2 Coins", Desc = "Every coin counts twice", Price = "199", Icon = "coin", Color = Color3.fromRGB(255, 150, 30), Id = 0 },
		{ Title = "Lucky", Desc = "+50% chance for rare drops", Price = "249", Icon = "clover", IconColor = Color3.fromRGB(120, 240, 90), Color = Color3.fromRGB(30, 180, 110), Id = 0 },
	},
	PlayerGems = 3480,
}
local C = CONFIG.Colors
local F = CONFIG.Fonts

--------------------------------------------------------------------- helpers
local function promptPass(id: number)
	if id > 0 then
		MarketplaceService:PromptGamePassPurchase(player, id)
	end
end
local function promptProduct(id: number)
	if id > 0 then
		MarketplaceService:PromptProductPurchase(player, id)
	end
end
local function clock(sec: number): string
	sec = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
end

local entrance = {}

local function card(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 14, outline = C.Outline, outlineW = 4, rim = Kit.shade(color, -0.3), rimW = 6,
		face = color, z = z, name = name, shadow = 6,
	})
	local fw, fh = w - 20, h - 20
	Kit.lowpoly(g.face, fw, fh, color, { cell = 70, seed = seed, z = z + 2, gradient = 0.2 })
	table.insert(entrance, g.frame)
	return g, fw, fh
end

local SECTION = { face = C.Bar, rim = C.BarRim, outline = C.Outline, lineColor = Color3.fromRGB(46, 54, 104) }

--------------------------------------------------------------------- root
local gui = Kit.new("ScreenGui", {
	Name = "StoreUI", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

local dim = Kit.new("Frame", {
	Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Dim, BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, gui)

local W, H = CONFIG.DesignSize.X, CONFIG.DesignSize.Y
local store = Kit.new("Frame", {
	Name = "Store", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 29),
	Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1,
}, gui)
local uiScale = Kit.new("UIScale", {}, store)
local fitted = Kit.fitScale(uiScale, W, H, CONFIG.ScreenMargin)

--------------------------------------------------------------------- top bar
Kit.text(store, 0, 0, 180, 72, "Shop", {
	font = F.Title, size = 60, color = Color3.new(1, 1, 1), stroke = 4, strokeColor = C.Outline, z = 5,
	alignX = Enum.TextXAlignment.Left, name = "Title",
})

local scroller
local SECTION_Y = { Featured = 0, Bundles = 300, Passes = 656 }
local tabBar = Kit.gem(store, 184, 8, 440, 58, {
	cut = 12, outline = C.Outline, outlineW = 4, rim = C.BarRim, rimW = 4, face = C.Bar,
	faceLight = Kit.shade(C.Bar, 0.05), z = 2, name = "Tabs", shadow = 4,
})
local activePill = Kit.button(tabBar.frame, 12, 9, 136, 40, { color = C.TabActive, outline = C.Outline, cut = 8, z = 6, name = "ActivePill" })
activePill.hit.Visible = false
local tabs = {}
local TAB_SLIDE = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local function selectTab(name: string, instant: boolean?)
	for tabName, t in tabs do
		local active = tabName == name
		TweenService:Create(t.label, TweenInfo.new(0.2), { TextColor3 = active and Color3.new(1, 1, 1) or C.TabIdle }):Play()
		if active then
			if instant then
				activePill.root.Position = UDim2.fromOffset(t.x, 9)
			else
				TweenService:Create(activePill.root, TAB_SLIDE, { Position = UDim2.fromOffset(t.x, 9) }):Play()
			end
		end
	end
	if scroller and not instant then
		TweenService:Create(scroller, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			CanvasPosition = Vector2.new(0, SECTION_Y[name]),
		}):Play()
	end
end
for i, info in { { "Featured", "chest" }, { "Bundles", "gem" }, { "Passes", "crown" } } do
	local name, icon = info[1], info[2]
	local x = 12 + (i - 1) * 140
	local ic = Kit.icon(icon, tabBar.frame, x + 24, 29, 26, 14, C.Gem)
	local label = Kit.text(tabBar.frame, x + 40, 9, 92, 40, name, {
		font = F.Body, size = 20, color = C.TabIdle, stroke = 2, strokeColor = C.Outline, z = 14,
		alignX = Enum.TextXAlignment.Left,
	})
	local hit = Kit.new("TextButton", {
		Name = name .. "Tab", Position = UDim2.fromOffset(x, 9), Size = UDim2.fromOffset(136, 40),
		BackgroundTransparency = 1, Text = "", ZIndex = 20,
	}, tabBar.frame)
	local icScale = Kit.new("UIScale", {}, ic)
	hit.MouseEnter:Connect(function()
		TweenService:Create(icScale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1.25 }):Play()
	end)
	hit.MouseLeave:Connect(function()
		TweenService:Create(icScale, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end)
	hit.Activated:Connect(function()
		selectTab(name)
	end)
	tabs[name] = { label = label, x = x }
end

local cur = Kit.gem(store, 676, 10, 238, 54, {
	cut = 12, outline = C.Outline, outlineW = 4, rim = C.BarRim, rimW = 4, face = C.Bar, z = 2, name = "Currency", shadow = 4,
})
local curIcon = Kit.icon("gem", cur.frame, 32, 27, 36, 10, C.Gem)
Kit.pulse(curIcon, 0.92, 1.08, 1.6)
local amount = Kit.text(cur.frame, 56, 0, 120, 54, "0", {
	font = F.Body, size = 26, color = Color3.new(1, 1, 1), stroke = 2, strokeColor = C.Outline, z = 10,
	alignX = Enum.TextXAlignment.Left, name = "Amount",
})
Kit.countUp(amount, CONFIG.PlayerGems, 0.9, 0.25)
Kit.button(cur.frame, 190, 9, 38, 36, {
	color = C.Buy, outline = C.Outline, text = "+", font = F.Title, textSize = 28, stroke = 2, cut = 6, z = 10,
	name = "AddGemsTab", onClick = function()
		selectTab("Bundles")
	end,
})

Kit.button(store, 930, 4, 66, 64, {
	color = C.Close, outline = C.Outline, text = "X", font = F.Title, textSize = 40, stroke = 3, cut = 12, z = 5,
	name = "Close", onClick = function()
		TweenService:Create(uiScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Scale = fitted * 0.6,
		}):Play()
		TweenService:Create(dim, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
		task.delay(0.18, function()
			gui.Enabled = false
		end)
	end,
})

--------------------------------------------------------------------- content
scroller = Kit.new("ScrollingFrame", {
	Name = "Content", Position = UDim2.fromOffset(0, 84), Size = UDim2.fromOffset(W, H - 84),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 1020),
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.4,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2,
}, store)
local CW = W - 20
local canvas = Kit.holder(scroller, 0, 18, CW, 1000, 1, "Canvas")

-- hero carousel ------------------------------------------------------------
do
	local HW, HH = CW, 262
	local g, fw, fh = card(canvas, 0, 0, HW, HH, C.Hero, 2, 7, "Hero")
	Kit.rainbowFrame(g.frame, -9, -9, HW + 18, HH + 18, 22, 0)
	local artX = 640
	Kit.spinRays(g.face, artX, fh / 2, 16, 380, 30, Color3.new(1, 1, 1), 0.88, 4, 7)
	local glow = Kit.glow(g.face, artX, fh / 2 + 4, 140, CONFIG.Slides[1].GlowColor, 5, 5)
	Kit.pulse(glow, 0.92, 1.06, 2.2)
	Kit.shine(g.face, fw, fh, 5, 1.5, 70)
	-- a few faceted stars in the night sky
	for i, st in { { 470, 30, 7 }, { 560, 200, 5 }, { 820, 40, 6 }, { 760, 210, 4 }, { 900, 120, 5 } } do
		local s = Kit.diamond(g.face, st[1], st[2], st[3], Color3.fromRGB(255, 245, 200), 6, "Star")
		Kit.pulse(s, 0.4, 1.2, 1.4 + i * 0.2, i * 0.17)
	end
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 8, "Body")

	local tag = Kit.tag(body, 18, 14, 140, 32, CONFIG.Slides[1].Tag, { color = C.Sale, font = F.Body, size = 18, stroke = 2, z = 10 })
	Kit.pulse(tag, 0.95, 1.06, 1.2)
	local tagLabel = tag:FindFirstChildOfClass("TextLabel")
	local titleL = Kit.text(body, 18, 50, 440, 64, CONFIG.Slides[1].Title, {
		font = F.Title, size = 50, stroke = 4, strokeColor = C.Outline, z = 10, alignX = Enum.TextXAlignment.Left,
	})
	Kit.rainbowText(titleL, 0.22)
	local subL = Kit.text(body, 18, 110, 440, 26, CONFIG.Slides[1].Subtitle, {
		font = F.Body, size = 19, color = Color3.fromRGB(225, 232, 255), stroke = 2, strokeColor = C.Outline, z = 10,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 18, 142, 200, 30, 8, Color3.fromRGB(14, 16, 50), 9)
	local timer = Kit.text(body, 18, 142, 200, 30, "Ends in " .. clock(CONFIG.EndsInSeconds), {
		font = F.Body, size = 18, color = Color3.fromRGB(255, 225, 120), z = 10, name = "Countdown",
	})
	local left = CONFIG.EndsInSeconds
	Kit.anim.add(function(_, dt)
		left -= dt
		timer.Text = "Ends in " .. clock(left)
	end)
	local oldL = Kit.text(body, 18, 186, 86, 44, CONFIG.Slides[1].OldPrice, {
		font = F.Body, size = 24, color = Color3.fromRGB(255, 190, 200), stroke = 2, strokeColor = C.Outline, z = 10,
	})
	Kit.rect(body, 16, 206, 90, 4, C.Sale, 11, "Strike").Rotation = -8
	local buy = Kit.priceButton(body, 112, 178, 186, 58, CONFIG.Slides[1].Price, { color = C.Buy, font = F.Body, z = 10, shinePeriod = 2.6, onClick = function() end })
	local priceL = buy.root:FindFirstChild("PriceRow") and buy.root.PriceRow:FindFirstChild("Price")
	local save = Kit.tag(body, 306, 188, 120, 40, CONFIG.Slides[1].Save, { color = C.Sale, font = F.Body, size = 20, stroke = 2, rotation = -6, z = 14 })
	Kit.pulse(save, 0.94, 1.08, 0.9, 0.3)
	local saveLabel = save:FindFirstChildOfClass("TextLabel")

	-- one art cluster per slide; only the current one is visible
	local arts = {}
	for si, slide in CONFIG.Slides do
		local holder = Kit.holder(body, artX - 10 - 150, fh / 2 - 10 - 120, 300, 240, 10, "Art" .. si)
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromOffset(artX - 10, fh / 2 - 10)
		local sc = Kit.new("UIScale", { Scale = si == 1 and 1 or 0 }, holder)
		holder.Visible = si == 1
		for k, a in slide.Art do
			local ic = Kit.icon(a[1], holder, 150 + a[2], 120 + a[3], a[4], 10 + k, a[1] == "gem" and C.Gem or Color3.fromRGB(255, 120, 60))
			Kit.bob(ic, 6, 2.4, k * 0.3)
		end
		arts[si] = { holder = holder, scale = sc }
	end

	-- carousel controls (bottom right)
	local slide = 1
	local dots = {}
	local function show(n: number)
		if n == slide then return end
		local old, new = arts[slide], arts[n]
		TweenService:Create(old.scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
		task.delay(0.18, function()
			old.holder.Visible = false
		end)
		new.holder.Visible = true
		new.scale.Scale = 0
		TweenService:Create(new.scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.12), { Scale = 1 }):Play()
		local s = CONFIG.Slides[n]
		titleL.Text = s.Title
		subL.Text = s.Subtitle
		oldL.Text = s.OldPrice
		if priceL then priceL.Text = s.Price end
		if tagLabel then tagLabel.Text = s.Tag end
		if saveLabel then saveLabel.Text = s.Save end
		TweenService:Create(glow, TweenInfo.new(0.3), { Position = glow.Position }):Play()
		for i, d in dots do
			TweenService:Create(d, TweenInfo.new(0.2), {
				BackgroundColor3 = i == n and C.TabActive or Color3.fromRGB(90, 100, 160),
				Size = i == n and UDim2.fromOffset(15, 15) or UDim2.fromOffset(10, 10),
			}):Play()
		end
		slide = n
	end
	buy.hit.Activated:Connect(function()
		promptProduct(CONFIG.Slides[slide].ProductId)
	end)
	local cx = fw - 96
	Kit.octagon(body, cx - 86, fh - 52, 172, 42, 10, Color3.fromRGB(14, 16, 50), 9)
	Kit.button(body, cx - 82, fh - 48, 36, 34, {
		color = Color3.fromRGB(60, 70, 140), outline = C.Outline, text = "<", font = F.Title, textSize = 24, stroke = 2,
		cut = 6, z = 12, name = "PrevSlide", onClick = function()
			show(slide == 1 and #CONFIG.Slides or slide - 1)
		end,
	})
	Kit.button(body, cx + 46, fh - 48, 36, 34, {
		color = Color3.fromRGB(60, 70, 140), outline = C.Outline, text = ">", font = F.Title, textSize = 24, stroke = 2,
		cut = 6, z = 12, name = "NextSlide", onClick = function()
			show(slide % #CONFIG.Slides + 1)
		end,
	})
	for i = 1, #CONFIG.Slides do
		local d = Kit.diamond(body, cx - 10 + (i - 1) * 22, fh - 31, i == 1 and 7.5 or 5, i == 1 and C.TabActive or Color3.fromRGB(90, 100, 160), 12, "Dot")
		dots[i] = d
	end
	-- auto-advance every 6 s like a real carousel
	local acc = 0
	Kit.anim.add(function(_, dt)
		acc += dt
		if acc >= 6 then
			acc = 0
			show(slide % #CONFIG.Slides + 1)
		end
	end)
end

-- bundles: strong glow behind stacked items ---------------------------------
Kit.sectionHeader(canvas, 0, SECTION_Y.Bundles - 10, CW, "Bundles", { font = F.Body, pillW = 240, z = 1, face = SECTION.face, rim = SECTION.rim, outline = SECTION.outline, lineColor = SECTION.lineColor })
local bW = (CW - 2 * 20) / 3
for i, b in CONFIG.Bundles do
	local x = (i - 1) * (bW + 20)
	local g, fw, fh = card(canvas, x, SECTION_Y.Bundles + 56, bW, 272, b.Color, 1, 30 + i, "Bundle" .. i)
	Kit.spinRays(g.face, fw / 2, 92, 12, 200, 24, Color3.new(1, 1, 1), 0.85, 4, 8 + i * 2)
	local glow = Kit.glow(g.face, fw / 2, 92, 96, Color3.fromRGB(255, 250, 210), 5, 5)
	Kit.pulse(glow, 0.9, 1.08, 2, i * 0.25)
	Kit.shine(g.face, fw, fh, 5.5, i * 1.1, 46)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local stack = Kit.holder(body, 0, 0, fw, 180, 8, "Items")
	for k, it in b.Items do
		Kit.icon(it[1], stack, fw / 2 + it[2], 92 + it[3], it[4], 8 + k, it[1] == "gem" and C.Gem or Color3.fromRGB(255, 95, 160))
	end
	Kit.bob(stack, 5, 2.4, i * 0.3)
	Kit.text(body, 10, 150, fw - 20, 34, b.Title, { font = F.Title, size = 28, stroke = 3, strokeColor = C.Outline, z = 9 })
	Kit.text(body, 10, 182, fw - 20, 20, b.Sub, { font = F.Body, size = 16, color = Color3.fromRGB(255, 250, 235), stroke = 2, strokeColor = C.Outline, z = 9 })
	Kit.priceButton(body, 20, 208, fw - 40, 42, b.Price, { font = F.Body, z = 9, onClick = function()
		promptProduct(b.ProductId)
	end })
	local rib = Kit.tag(g.frame, bW / 2 - 70, -14, 140, 32, b.Ribbon, { color = b.RibbonColor, font = F.Body, size = 18, stroke = 2, z = 14 })
	Kit.pulse(rib, 0.95, 1.06, 1.3, i * 0.2)
end

-- gamepasses: 2x2, each its own color, icon on a glowing faceted disc --------
Kit.sectionHeader(canvas, 0, SECTION_Y.Passes - 10, CW, "Gamepasses", { font = F.Body, pillW = 280, z = 1, face = SECTION.face, rim = SECTION.rim, outline = SECTION.outline, lineColor = SECTION.lineColor })
local pW = (CW - 20) / 2
for i, p in CONFIG.Gamepasses do
	local col, row = (i - 1) % 2, (i - 1) // 2
	local x, y = col * (pW + 20), SECTION_Y.Passes + 52 + row * 146
	local g, fw, fh = card(canvas, x, y, pW, 132, p.Color, 1, 50 + i, "Pass" .. i)
	Kit.spinRays(g.face, 62, fh / 2, 10, 120, 18, Color3.new(1, 1, 1), 0.86, 4, 10 + i * 2)
	local glow = Kit.glow(g.face, 62, fh / 2, 54, Kit.shade(p.Color, 0.6), 5, 3)
	Kit.pulse(glow, 0.92, 1.08, 1.8, i * 0.2)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.octagon(body, 22, fh / 2 - 40, 80, 80, 24, Kit.shade(p.Color, 0.38), 7)
	Kit.octagon(body, 28, fh / 2 - 34, 68, 68, 20, Kit.shade(p.Color, 0.2), 7)
	local ic = Kit.icon(p.Icon, body, 62, fh / 2, 64, 8, p.IconColor)
	Kit.bob(ic, 4, 2.2, i * 0.27)
	Kit.text(body, 120, 8, fw - 270, 40, p.Title, {
		font = F.Title, size = 32, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 120, 48, fw - 270, 52, p.Desc, {
		font = F.Body, size = 18, wrapped = true, stroke = 2, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	}).TextWrapped = true
	Kit.priceButton(body, fw - 142, fh / 2 - 24, 130, 48, p.Price, { font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

--------------------------------------------------------------------- open
selectTab("Featured", true)
uiScale.Scale = fitted * 0.7
TweenService:Create(uiScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.4 }):Play()
Kit.stagger(entrance, 0.045, 0.12)
