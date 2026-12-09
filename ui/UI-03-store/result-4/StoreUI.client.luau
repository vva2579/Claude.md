--!strict
-- UI-03 result 4 - "Royal Showcase" gamepass / product store (low-poly, kit v3)
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Builds on UI-02 r5 (L6/F6): dark neutral framed modal, faceted violet ->
-- magenta header, tab pills with a sliding highlight. The special deal is a
-- wide hero split in two: the deal on the left (rainbow frame, countdown,
-- price) and a showcase stage on the right, where the bundle's items stand on
-- a glowing faceted pedestal. Then three daily deals with their own timers,
-- six individually colored gamepasses and coin tiers. Everything animates
-- while idle; price buttons burst on click.
-- Replace the 0 ids in CONFIG with your real gamepass / developer product ids.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

--------------------------------------------------------------------------------
-- LowPolyKit v3 (UI-03): + purchase burst, side tab column. v2: faceted UI primitives built only from Frames (no image assets).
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
	b.hit.Activated:Connect(function()
		Kit.burst(b.root, w / 2, h / 2, { Color3.fromRGB(255, 230, 90), Color3.fromRGB(140, 255, 120), Color3.new(1, 1, 1) }, (opts.z or 1) + 20)
	end)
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


--------------------------------------------------------------------- v3 effects
-- Purchase burst: small faceted shards fly out from (cx, cy), spin and fade.
function Kit.burst(parent: Instance, cx: number, cy: number, colors: { Color3 }, z: number, count: number?)
	local n = count or 12
	for i = 1, n do
		local a = (i / n) * 2 * math.pi + (i % 3) * 0.2
		local dist = 46 + (i % 4) * 12
		local s = 9 + (i % 3) * 3
		local shard = new("Frame", {
			Name = "Shard", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
			Size = UDim2.fromOffset(s, s), Rotation = 45, BackgroundColor3 = colors[(i % #colors) + 1],
			BorderSizePixel = 0, ZIndex = z,
		}, parent)
		local info = TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		TweenService:Create(shard, info, {
			Position = UDim2.fromOffset(cx + math.cos(a) * dist, cy + math.sin(a) * dist - 10),
			Rotation = 45 + 220 * ((i % 2 == 0) and 1 or -1), BackgroundTransparency = 1,
			Size = UDim2.fromOffset(s * 0.4, s * 0.4),
		}):Play()
		task.delay(0.6, function()
			shard:Destroy()
		end)
	end
end

-- Vertical side tabs with one highlight that slides (Back ease) to the
-- selected tab, icons that pop on hover. items = { {name, icon}, ... }.
-- opts: font, active, idleText, outline, onSelect(name), z, tabH, gap, iconColor
function Kit.sideTabs(parent: Instance, x: number, y: number, w: number, items: { { string } }, opts: { [string]: any })
	local z = opts.z or 4
	local tabH, gap = opts.tabH or 52, opts.gap or 12
	local col = Kit.holder(parent, x, y, w, #items * (tabH + gap), z, "SideTabs")
	local pill = Kit.button(col, 0, 0, w, tabH, { color = opts.active, outline = opts.outline, cut = 10, z = z + 1, name = "ActivePill" })
	pill.hit.Visible = false
	local tabs = {}
	local api = {}
	for i, it in items do
		local name, icon = it[1], it[2]
		local ty = (i - 1) * (tabH + gap)
		local base = Kit.gem(col, 0, ty, w, tabH, {
			cut = 10, outline = opts.outline, outlineW = 3, rim = Kit.shade(opts.idle, -0.25), rimW = 3,
			face = opts.idle, faceLight = Kit.shade(opts.idle, 0.06), z = z - 1, name = name .. "Idle", shadow = 4,
		})
		local ic = Kit.icon(icon, col, 30, ty + tabH / 2, tabH * 0.56, z + 6, opts.iconColor)
		local icScale = new("UIScale", {}, ic)
		local label = Kit.text(col, 56, ty, w - 62, tabH, name, {
			font = opts.font, size = opts.textSize or 22, color = opts.idleText, stroke = 2,
			strokeColor = opts.outline, z = z + 6, alignX = Enum.TextXAlignment.Left,
		})
		local hit = new("TextButton", {
			Name = name .. "Tab", Position = UDim2.fromOffset(0, ty), Size = UDim2.fromOffset(w, tabH),
			BackgroundTransparency = 1, Text = "", ZIndex = z + 8,
		}, col)
		hit.MouseEnter:Connect(function()
			TweenService:Create(icScale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1.25 }):Play()
		end)
		hit.MouseLeave:Connect(function()
			TweenService:Create(icScale, TweenInfo.new(0.15), { Scale = 1 }):Play()
		end)
		hit.Activated:Connect(function()
			api.select(name)
		end)
		tabs[name] = { label = label, y = ty, idle = base.frame }
	end
	function api.select(name: string, instant: boolean?)
		for tabName, t in tabs do
			local active = tabName == name
			TweenService:Create(t.label, TweenInfo.new(0.2), { TextColor3 = active and Color3.new(1, 1, 1) or opts.idleText }):Play()
			if active then
				if instant then
					pill.root.Position = UDim2.fromOffset(0, t.y)
				else
					TweenService:Create(pill.root, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
						Position = UDim2.fromOffset(0, t.y),
					}):Play()
				end
			end
		end
		if opts.onSelect and not instant then opts.onSelect(name) end
	end
	return api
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
	DesignSize = Vector2.new(980, 600),
	ScreenMargin = 0.94,
	Font = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
	Colors = {
		Dim = Color3.fromRGB(10, 8, 18),
		Outline = Color3.fromRGB(18, 16, 26),
		Panel = Color3.fromRGB(35, 36, 46),
		PanelRim = Color3.fromRGB(48, 48, 62),
		Header = Color3.fromRGB(122, 70, 255),
		HeaderHot = Color3.fromRGB(226, 70, 210),
		TabIdle = Color3.fromRGB(58, 58, 76),
		TabText = Color3.fromRGB(200, 198, 218),
		TabActive = Color3.fromRGB(176, 84, 255),
		Buy = Color3.fromRGB(98, 222, 66),
		Close = Color3.fromRGB(255, 72, 88),
		Sale = Color3.fromRGB(255, 59, 92),
		Pill = Color3.fromRGB(58, 58, 76),
		Gold = Color3.fromRGB(255, 196, 46),
	},
	PlayerCoins = 12450,
	Royal = {
		Title = "Royal Bundle",
		Subtitle = "VIP + Golden Dragon + 25,000 Coins",
		OldPrice = "1,799", Price = "699", Save = "SAVE 60%",
		EndsInSeconds = 5 * 3600 + 27 * 60 + 41,
		Color = Color3.fromRGB(132, 56, 222), Stage = Color3.fromRGB(82, 30, 150), ProductId = 0,
	},
	Daily = {
		{ Title = "Lucky Potion", Sub = "x3 luck for 30 min", Price = "49", OldPrice = "99", Icon = "potion", IconColor = Color3.fromRGB(255, 95, 170), Color = Color3.fromRGB(255, 128, 48), Timer = 3 * 3600 + 12 * 60, ProductId = 0 },
		{ Title = "Mystery Egg", Sub = "Epic pet or better", Price = "79", OldPrice = "149", Icon = "egg", IconColor = Color3.fromRGB(150, 70, 255), Color = Color3.fromRGB(24, 176, 168), Timer = 7 * 3600 + 48 * 60, ProductId = 0 },
		{ Title = "Gem Shield", Sub = "No loss on next death", Price = "29", OldPrice = "59", Icon = "shield", IconColor = Color3.fromRGB(80, 170, 255), Color = Color3.fromRGB(232, 64, 140), Timer = 11 * 3600 + 3 * 60, ProductId = 0 },
	},
	Gamepasses = {
		{ Title = "x2 Speed", Desc = "Run twice as fast!", Price = "149", Icon = "bolt", IconColor = Color3.fromRGB(255, 220, 70), Color = Color3.fromRGB(46, 130, 255), Id = 0 },
		{ Title = "Lucky", Desc = "+50% rare drops!", Price = "249", Icon = "clover", IconColor = Color3.fromRGB(130, 245, 100), Color = Color3.fromRGB(34, 172, 96), Id = 0 },
		{ Title = "Auto Cash", Desc = "Earn while away!", Price = "299", Icon = "cash", Color = Color3.fromRGB(255, 146, 30), Id = 0 },
		{ Title = "VIP", Desc = "Gold tag + VIP area!", Price = "399", Icon = "crown", Color = Color3.fromRGB(150, 70, 240), Id = 0 },
		{ Title = "x2 Damage", Desc = "Hit twice as hard!", Price = "199", Icon = "sword", IconColor = Color3.fromRGB(220, 236, 255), Color = Color3.fromRGB(228, 52, 64), Id = 0 },
		{ Title = "Pet Slots", Desc = "+3 pets equipped!", Price = "179", Icon = "egg", IconColor = Color3.fromRGB(255, 120, 60), Color = Color3.fromRGB(20, 168, 176), Id = 0 },
	},
	CoinTiers = {
		{ Amount = 5000, Price = "25", Coins = 1, ProductId = 0 },
		{ Amount = 15000, Price = "65", Coins = 3, Ribbon = "Good Value", RibbonColor = Color3.fromRGB(47, 107, 255), ProductId = 0 },
		{ Amount = 50000, Price = "149", Coins = 5, Ribbon = "Great Value", RibbonColor = Color3.fromRGB(255, 154, 31), ProductId = 0 },
		{ Amount = 150000, Price = "349", Coins = 8, Ribbon = "Most Value", RibbonColor = Color3.fromRGB(255, 77, 141), ProductId = 0 },
	},
	CoinTierColors = { Color3.fromRGB(122, 80, 240), Color3.fromRGB(146, 72, 236), Color3.fromRGB(176, 66, 224), Color3.fromRGB(214, 62, 200) },
}
local C = CONFIG.Colors
local FONT = CONFIG.Font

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
	Kit.lowpoly(g.face, fw, fh, color, { cell = 64, seed = seed, z = z + 2, gradient = 0.2 })
	table.insert(entrance, g.frame)
	return g, fw, fh
end

local SECTION_STYLE = {
	font = FONT, z = 1, face = Color3.fromRGB(84, 50, 150), rim = Color3.fromRGB(56, 32, 104),
	outline = C.Outline, lineColor = Color3.fromRGB(90, 70, 130),
}
local function section(parent: Instance, y: number, w: number, text: string, pillW: number)
	local o = table.clone(SECTION_STYLE)
	o.pillW = pillW
	Kit.sectionHeader(parent, 0, y, w, text, o)
end

-- Faceted pedestal: shadowed base slab, gold trim ring, lit top plate.
local function pedestal(p: Instance, cx: number, baseY: number, w: number, z: number)
	local f = Kit.holder(p, cx - w / 2, baseY - w * 0.5, w, w * 0.56, z, "Pedestal")
	local stone = Color3.fromRGB(128, 84, 214)
	local ink = Color3.fromRGB(26, 12, 44)
	-- base slab
	Kit.octagon(f, 0, w * 0.3, w, w * 0.24, w * 0.1, ink, z)
	Kit.octagon(f, w * 0.02, w * 0.31, w * 0.96, w * 0.2, w * 0.09, Kit.shade(stone, -0.15), z + 1)
	local litBase = Kit.clip(f, w * 0.02, w * 0.31, w * 0.48, w * 0.2, z + 2, "BaseLit")
	Kit.octagon(litBase, 0, 0, w * 0.96, w * 0.2, w * 0.09, Kit.shade(stone, 0.05), z + 2)
	-- gold trim
	Kit.rect(f, w * 0.06, w * 0.29, w * 0.88, w * 0.035, C.Gold, z + 3, "Trim")
	Kit.rect(f, w * 0.06, w * 0.315, w * 0.88, w * 0.012, Kit.shade(C.Gold, -0.3), z + 3, "TrimShade")
	-- top plate
	Kit.octagon(f, w * 0.1, w * 0.12, w * 0.8, w * 0.2, w * 0.08, ink, z + 4)
	Kit.octagon(f, w * 0.12, w * 0.13, w * 0.76, w * 0.17, w * 0.07, stone, z + 5)
	local litTop = Kit.clip(f, w * 0.12, w * 0.13, w * 0.76, w * 0.08, z + 6, "TopLit")
	Kit.octagon(litTop, 0, 0, w * 0.76, w * 0.17, w * 0.07, Kit.shade(stone, 0.3), z + 6)
	-- inset gems on the base
	for i, gc in { Color3.fromRGB(255, 77, 141), Color3.fromRGB(63, 169, 245), Color3.fromRGB(92, 214, 92) } do
		Kit.icon("gem", f, w * (0.3 + (i - 1) * 0.2), w * 0.41, w * 0.07, z + 7, gc)
	end
	return f
end

--------------------------------------------------------------------- root
local gui = Kit.new("ScreenGui", {
	Name = "StoreUI", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

local dim = Kit.new("Frame", {
	Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Dim, BackgroundTransparency = 1, BorderSizePixel = 0,
}, gui)

local W, H = CONFIG.DesignSize.X, CONFIG.DesignSize.Y
local store = Kit.new("Frame", {
	Name = "Store", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 29),
	Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1,
}, gui)
local uiScale = Kit.new("UIScale", {}, store)
local fitted = Kit.fitScale(uiScale, W, H, CONFIG.ScreenMargin)

-- panel
Kit.gem(store, 0, 0, W, H, {
	cut = 24, outline = C.Outline, outlineW = 5, rim = C.PanelRim, rimW = 8, face = C.Panel,
	faceLight = Kit.shade(C.Panel, 0.03), z = 1, name = "Panel", shadow = 10, bevel = false,
})

--------------------------------------------------------------------- header
local HX, HY, HW, HH = 13, 13, W - 26, 86
local header = Kit.clip(store, HX, HY, HW, HH, 3, "Header")
Kit.lowpoly(header, HW, HH, C.Header, { cell = 62, seed = 9, z = 3, gradient = 0.18 })
local hot = Kit.holder(header, HW * 0.45, 0, HW * 0.55, HH, 4, "Hot")
Kit.tri(hot, 0, 0, HW * 0.2, HH, "BR", C.HeaderHot, 4, 0.35)
Kit.rect(hot, HW * 0.2, 0, HW * 0.35, HH, C.HeaderHot, 4, "HotFill").BackgroundTransparency = 0.35
Kit.shine(header, HW, HH, 6, 0.8, 70)
Kit.rect(store, HX, HY + HH, HW, 4, C.Outline, 5, "HeaderEdge")

Kit.text(store, 34, 16, 190, 80, "Shop", {
	font = FONT, size = 58, stroke = 4, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left, name = "Title",
})

-- coin pill (counts up on open)
local pill = Kit.gem(store, 560, 30, 230, 50, {
	cut = 10, outline = C.Outline, outlineW = 3, rim = Kit.shade(C.Pill, -0.2), rimW = 4, face = C.Pill, z = 6, name = "Coins",
})
local coinIcon = Kit.icon("coin", pill.frame, 28, 25, 36, 12)
Kit.pulse(coinIcon, 0.92, 1.08, 1.6)
local coinAmt = Kit.text(pill.frame, 54, 0, 120, 50, "0", {
	font = FONT, size = 24, stroke = 2, strokeColor = C.Outline, z = 14, alignX = Enum.TextXAlignment.Left, name = "Amount",
})
Kit.countUp(coinAmt, CONFIG.PlayerCoins, 0.9, 0.25)

local scroller -- forward
local SECTION_Y = { Deals = 0, Daily = 322, Passes = 572, Coins = 1036 }
local function scrollTo(name: string)
	if scroller then
		TweenService:Create(scroller, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			CanvasPosition = Vector2.new(0, SECTION_Y[name]),
		}):Play()
	end
end

Kit.button(pill.frame, 186, 8, 36, 34, {
	color = C.Buy, outline = C.Outline, text = "+", font = FONT, textSize = 28, stroke = 2, cut = 6, z = 16,
	name = "AddCoins", onClick = function()
		scrollTo("Coins")
	end,
})

Kit.button(store, W - 104, 24, 66, 62, {
	color = C.Close, outline = C.Outline, text = "X", font = FONT, textSize = 38, stroke = 3, cut = 12, z = 8,
	name = "Close", onClick = function()
		TweenService:Create(uiScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = fitted * 0.6 }):Play()
		TweenService:Create(dim, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
		task.delay(0.18, function()
			gui.Enabled = false
		end)
	end,
})

--------------------------------------------------------------------- tabs
local TAB_W, TAB_H, TAB_Y = 150, 42, 110
local TAB_ORDER = { { "Deals", "crown" }, { "Daily", "potion" }, { "Passes", "bolt" }, { "Coins", "coin" } }
local tabX = {}
for i, info in TAB_ORDER do
	local name = info[1]
	tabX[name] = 26 + (i - 1) * (TAB_W + 12)
	Kit.gem(store, tabX[name], TAB_Y, TAB_W, TAB_H, {
		cut = 8, outline = C.Outline, outlineW = 3, rim = Kit.shade(C.TabIdle, -0.2), rimW = 3, face = C.TabIdle, z = 4, name = name .. "Back",
	})
end
local slider = Kit.button(store, tabX.Deals, TAB_Y, TAB_W, TAB_H, { color = C.TabActive, outline = C.Outline, cut = 8, z = 6, name = "ActivePill" })
slider.hit.Visible = false
local tabs = {}
local function selectTab(name: string, instant: boolean?)
	for tabName, t in tabs do
		local active = tabName == name
		TweenService:Create(t.label, TweenInfo.new(0.2), { TextColor3 = active and Color3.new(1, 1, 1) or C.TabText }):Play()
	end
	if instant then
		slider.root.Position = UDim2.fromOffset(tabX[name], TAB_Y)
	else
		TweenService:Create(slider.root, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(tabX[name], TAB_Y),
		}):Play()
		scrollTo(name)
	end
end
for _, info in TAB_ORDER do
	local name = info[1]
	local x = tabX[name]
	local ic = Kit.icon(info[2], store, x + 26, TAB_Y + TAB_H / 2, 26, 12, Color3.fromRGB(255, 120, 190))
	local icScale = Kit.new("UIScale", {}, ic)
	local label = Kit.text(store, x + 44, TAB_Y, TAB_W - 50, TAB_H, name, {
		font = FONT, size = 21, color = C.TabText, stroke = 2, strokeColor = C.Outline, z = 12,
		alignX = Enum.TextXAlignment.Left, name = name .. "Label",
	})
	local hit = Kit.new("TextButton", {
		Name = name .. "Tab", Position = UDim2.fromOffset(x, TAB_Y), Size = UDim2.fromOffset(TAB_W, TAB_H),
		BackgroundTransparency = 1, Text = "", ZIndex = 20,
	}, store)
	hit.MouseEnter:Connect(function()
		TweenService:Create(icScale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1.25 }):Play()
	end)
	hit.MouseLeave:Connect(function()
		TweenService:Create(icScale, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end)
	hit.Activated:Connect(function()
		selectTab(name)
	end)
	tabs[name] = { label = label }
end

--------------------------------------------------------------------- content
local SX, SY = 16, 162
scroller = Kit.new("ScrollingFrame", {
	Name = "Content", Position = UDim2.fromOffset(SX, SY), Size = UDim2.fromOffset(W - 2 * SX, H - SY - 16),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 1340),
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.5,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3,
}, store)
local CW = W - 2 * SX - 34
local canvas = Kit.holder(scroller, 12, 16, CW, 1310, 1, "Canvas")

-- royal bundle: deal (left) + showcase stage (right) ------------------
do
	local r = CONFIG.Royal
	local RW, RH = CW, 290
	local g, fw, fh = card(canvas, 0, 0, RW, RH, r.Color, 2, 5, "Royal")
	Kit.rainbowFrame(g.frame, -8, -8, RW + 16, RH + 16, 22, 0)
	Kit.shine(g.face, fw, fh, 5, 1.0, 64)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 8, "Body")

	-- left: the deal
	local limited = Kit.tag(body, 18, 14, 132, 32, "LIMITED!", { color = C.Sale, font = FONT, size = 19, stroke = 2, rotation = -5, z = 12 })
	Kit.pulse(limited, 0.94, 1.07, 1.2)
	local title = Kit.text(body, 18, 52, 440, 62, r.Title, {
		font = FONT, size = 54, stroke = 4, strokeColor = C.Outline, z = 10, alignX = Enum.TextXAlignment.Left,
	})
	Kit.rainbowText(title, 0.22)
	Kit.text(body, 18, 112, 440, 26, r.Subtitle, {
		font = FONT, size = 19, color = Color3.fromRGB(255, 240, 210), stroke = 2, strokeColor = C.Outline, z = 10,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 18, 148, 200, 30, 8, Color3.fromRGB(40, 14, 70), 9)
	local timer = Kit.text(body, 18, 148, 200, 30, "Ends in " .. clock(r.EndsInSeconds), {
		font = FONT, size = 18, color = Color3.fromRGB(255, 220, 110), z = 10, name = "Countdown",
	})
	local left = r.EndsInSeconds
	Kit.anim.add(function(_, dt)
		left -= dt
		timer.Text = "Ends in " .. clock(left)
	end)
	Kit.text(body, 18, 202, 86, 44, r.OldPrice, {
		font = FONT, size = 24, color = Color3.fromRGB(255, 200, 210), stroke = 2, strokeColor = C.Outline, z = 10,
	})
	Kit.rect(body, 16, 222, 90, 4, C.Sale, 11, "Strike").Rotation = -8
	Kit.priceButton(body, 112, 194, 190, 58, r.Price, { color = C.Buy, font = FONT, z = 10, shinePeriod = 2.6, onClick = function()
		promptProduct(r.ProductId)
	end })
	local save = Kit.tag(body, 314, 204, 124, 40, r.Save, { color = C.Sale, font = FONT, size = 20, stroke = 2, rotation = -6, z = 14 })
	Kit.pulse(save, 0.94, 1.08, 0.9, 0.3)

	-- right: the showcase stage
	local stW, stH = 400, fh - 20
	local stX = fw - stW - 10
	local stage = Kit.gem(body, stX, 10, stW, stH, {
		cut = 16, outline = C.Outline, outlineW = 3, rim = Kit.shade(r.Stage, -0.3), rimW = 4,
		face = r.Stage, z = 9, name = "Stage",
	})
	local sw, sh = stW - 14, stH - 14
	Kit.lowpoly(stage.face, sw, sh, r.Stage, { cell = 56, seed = 21, z = 11, gradient = 0.3 })
	Kit.spinRays(stage.face, sw / 2, sh * 0.55, 16, 280, 26, Color3.fromRGB(255, 225, 140), 0.82, 12, 10)
	Kit.glow(stage.face, sw / 2, sh * 0.5, 120, Color3.fromRGB(255, 205, 90), 13, 5)
	local floor = pedestal(stage.face, sw / 2, sh + 2, 280, 14)
	floor.Name = "Pedestal"
	-- items standing on the pedestal's top plate
	local items = Kit.holder(stage.face, 0, 0, sw, sh, 30, "Items")
	local crown = Kit.icon("crown", items, sw / 2, 64, 120, 40)
	local chest = Kit.icon("chest", items, sw / 2 - 112, 116, 90, 36)
	local egg = Kit.icon("egg", items, sw / 2 + 112, 114, 86, 36, Color3.fromRGB(255, 170, 40))
	local gemA = Kit.icon("gem", items, sw / 2 - 150, 46, 50, 44, Color3.fromRGB(205, 92, 255))
	local coinA = Kit.icon("coin", items, sw / 2 + 150, 42, 48, 44)
	local coinB = Kit.icon("coin", items, sw / 2, 150, 42, 46)
	Kit.bob(crown, 7, 2.6)
	Kit.bob(chest, 4, 2.6, 0.3)
	Kit.bob(egg, 5, 2.6, 0.55)
	Kit.bob(gemA, 6, 2.0, 0.2)
	Kit.bob(coinA, 6, 1.8, 0.7)
	Kit.bob(coinB, 4, 2.2, 0.4)
	-- twinkling sparkles
	for i, sp in { { -0.3, 0.3 }, { 0.3, 0.12 }, { 0.44, 0.48 }, { -0.44, 0.5 }, { 0.12, 0.05 } } do
		local s = Kit.diamond(items, sw / 2 + sw * sp[1], sh * sp[2], 7, Color3.new(1, 1, 1), 50, "Sparkle")
		Kit.pulse(s, 0.4, 1.3, 1.1 + i * 0.17, i * 0.21)
	end
	local inside = Kit.tag(stage.frame, 12, 12, 132, 28, "5 ITEMS INSIDE", {
		color = Color3.fromRGB(255, 170, 40), font = FONT, size = 15, stroke = 2, z = 60,
	})
	Kit.pulse(inside, 0.96, 1.05, 1.6)
end

-- daily deals: own color and timer each ---------------------------------
section(canvas, SECTION_Y.Daily - 6, CW, "Daily Deals", 260)
local dailyW = (CW - 2 * 18) / 3
for i, d in CONFIG.Daily do
	local x = (i - 1) * (dailyW + 18)
	local g, fw, fh = card(canvas, x, SECTION_Y.Daily + 50, dailyW, 176, d.Color, 1, 70 + i, "Daily" .. i)
	Kit.spinRays(g.face, 62, 84, 10, 130, 18, Color3.new(1, 1, 1), 0.85, 4, -10 + i * 4)
	Kit.glow(g.face, 62, 84, 54, Kit.shade(d.Color, 0.55), 5, 3)
	Kit.shine(g.face, fw, fh, 5.5, i * 1.1, 40)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local ic = Kit.icon(d.Icon, body, 62, 78, 82, 8, d.IconColor)
	Kit.bob(ic, 5, 2.1, i * 0.3)
	Kit.text(body, 118, 4, fw - 124, 34, d.Title, {
		font = FONT, size = 25, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 118, 36, fw - 124, 22, d.Sub, {
		font = FONT, size = 15, color = Color3.fromRGB(255, 245, 235), stroke = 2, strokeColor = C.Outline, z = 8,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 12, fh - 30, 100, 24, 6, Color3.fromRGB(30, 12, 40), 9)
	local chip = Kit.text(body, 12, fh - 30, 100, 24, clock(d.Timer), {
		font = FONT, size = 15, color = Color3.fromRGB(255, 230, 140), z = 10, name = "Timer",
	})
	local left = d.Timer
	Kit.anim.add(function(_, dt)
		left -= dt
		chip.Text = clock(left)
	end)
	Kit.text(body, 118, 66, 54, 30, d.OldPrice, {
		font = FONT, size = 18, color = Color3.fromRGB(255, 225, 225), stroke = 2, strokeColor = C.Outline, z = 8,
	})
	Kit.rect(body, 120, 80, 50, 3, C.Sale, 9, "Strike").Rotation = -10
	Kit.priceButton(body, 118, 100, fw - 128, 46, d.Price, { font = FONT, z = 8, onClick = function()
		promptProduct(d.ProductId)
	end })
	local tag = Kit.tag(g.frame, dailyW - 62, -18, 72, 26, "-50%", { color = C.Sale, font = FONT, size = 17, stroke = 2, rotation = 6, z = 14 })
	Kit.pulse(tag, 0.94, 1.08, 1.0, i * 0.25)
end

-- gamepasses: 3 x 2, each its own color ---------------------------------
section(canvas, SECTION_Y.Passes - 6, CW, "Gamepasses", 260)
local passW = (CW - 2 * 18) / 3
for i, p in CONFIG.Gamepasses do
	local col, row = (i - 1) % 3, (i - 1) // 3
	local x = col * (passW + 18)
	local y = SECTION_Y.Passes + 50 + row * 206
	local g, fw, fh = card(canvas, x, y, passW, 190, p.Color, 1, 30 + i, "Pass" .. i)
	Kit.spinRays(g.face, 62, 100, 10, 140, 18, Color3.new(1, 1, 1), 0.86, 4, 8 + i * 2)
	Kit.glow(g.face, 62, 100, 56, Kit.shade(p.Color, 0.55), 5, 3)
	Kit.shine(g.face, fw, fh, 5, i * 0.9, 40)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.text(body, 12, 2, fw - 18, 38, p.Title, {
		font = FONT, size = 28, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 18, 54, 88, 88, 26, Kit.shade(p.Color, 0.3), 7)
	local ic = Kit.icon(p.Icon, body, 62, 98, 74, 8, p.IconColor)
	Kit.bob(ic, 5, 2.2, i * 0.27)
	Kit.text(body, 116, 46, fw - 122, 50, p.Desc, {
		font = FONT, size = 17, stroke = 2, strokeColor = C.Outline, z = 8, wrapped = true,
	}).TextWrapped = true
	Kit.priceButton(body, 116, 108, fw - 126, 44, p.Price, { font = FONT, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- coin tiers ------------------------------------------------------------
section(canvas, SECTION_Y.Coins - 6, CW, "Coins", 200)
local tierW = (CW - 3 * 14) / 4
local PILE = {
	[1] = { { 0, 0, 86 } },
	[3] = { { -32, 14, 60 }, { 32, 14, 60 }, { 0, -14, 70 } },
	[5] = { { -48, 20, 52 }, { 48, 20, 52 }, { -22, -8, 58 }, { 22, -8, 58 }, { 0, 24, 62 } },
	[8] = { { -58, 26, 46 }, { 58, 26, 46 }, { -38, -2, 50 }, { 38, -2, 50 }, { -16, 28, 52 }, { 16, 28, 52 }, { 0, -28, 58 }, { 0, 6, 60 } },
}
for i, t in CONFIG.CoinTiers do
	local x = (i - 1) * (tierW + 14)
	local color = CONFIG.CoinTierColors[i]
	local g, fw, fh = card(canvas, x, SECTION_Y.Coins + 66, tierW, 238, color, 1, 50 + i, "Tier" .. i)
	Kit.spinRays(g.face, fw / 2, 74, 10, 160, 20, Color3.new(1, 1, 1), 0.86, 4, 7)
	Kit.glow(g.face, fw / 2, 74, 50 + i * 6, Color3.fromRGB(255, 230, 140), 5, 3)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local pile = Kit.holder(body, 0, 0, fw, 140, 8, "Pile")
	for k, c in PILE[t.Coins] do
		Kit.icon("coin", pile, fw / 2 + c[1], 74 + c[2], c[3], 8 + k * 8)
	end
	Kit.bob(pile, 4, 2.6, i * 0.2)
	Kit.octagon(body, 8, 136, fw - 16, 32, 8, Color3.fromRGB(34, 16, 56), 7)
	Kit.icon("coin", body, 26, 152, 24, 70)
	local amt = Kit.text(body, 36, 136, fw - 48, 32, "+0", { font = FONT, size = 19, stroke = 2, strokeColor = C.Outline, z = 80, name = "Amount" })
	Kit.countUp(amt, t.Amount, 0.8, 0.3 + i * 0.08, "+")
	Kit.priceButton(body, 6, 174, fw - 12, 44, t.Price, { font = FONT, z = 80, onClick = function()
		promptProduct(t.ProductId)
	end })
	if t.Ribbon then
		local rib = Kit.tag(g.frame, tierW / 2 - 74, -14, 148, 30, t.Ribbon, {
			color = t.RibbonColor, font = FONT, size = 17, stroke = 2, z = 90,
		})
		Kit.pulse(rib, 0.96, 1.05, 1.4, i * 0.2)
	end
end

--------------------------------------------------------------------- open
selectTab("Deals", true)
uiScale.Scale = fitted * 0.7
TweenService:Create(uiScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.5 }):Play()
Kit.stagger(entrance, 0.05, 0.14)
