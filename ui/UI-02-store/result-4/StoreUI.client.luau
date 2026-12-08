--!strict
-- UI-02 result 4 - "Candy Pastel II" gamepass / product store (low-poly, v2)
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Light-theme framed modal: cream panel with a plum outline, pink faceted
-- header, a rainbow-framed "Sweet Bundle" special deal with a live countdown,
-- pastel pass cards (each its own color, glow, spinning rays, bobbing art),
-- coin tiers. Everything idles: shines, rays, bobbing, pulsing tags.
-- Built only from Frames. Replace the 0 ids in CONFIG with your real ids.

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
	DesignSize = Vector2.new(920, 600),
	ScreenMargin = 0.94,
	Fonts = {
		Title = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
		Body = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
	},
	Colors = {
		Dim = Color3.fromRGB(60, 30, 70),
		Plum = Color3.fromRGB(74, 43, 90),
		Cream = Color3.fromRGB(255, 246, 236),
		CreamRim = Color3.fromRGB(255, 222, 232),
		Header = Color3.fromRGB(255, 160, 200),
		TabIdle = Color3.fromRGB(255, 227, 239),
		TabActive = Color3.fromRGB(255, 95, 162),
		SectionFace = Color3.fromRGB(255, 141, 190),
		SectionLine = Color3.fromRGB(242, 198, 218),
		Buy = Color3.fromRGB(98, 222, 66),
		Close = Color3.fromRGB(255, 84, 120),
		Sale = Color3.fromRGB(255, 70, 120),
		CoinTierFace = Color3.fromRGB(216, 200, 255),
		Gem = Color3.fromRGB(205, 92, 255),
	},
	Deal = {
		Title = "Sweet Bundle",
		Subtitle = "VIP + Pet Slots + 25,000 Coins",
		OldPrice = "1,499", Price = "649", Save = "SAVE 55%",
		EndsInSeconds = 5 * 3600 + 32 * 60 + 47,
		Color = Color3.fromRGB(240, 150, 230), ProductId = 0,
	},
	Gamepasses = {
		{ Title = "VIP", Price = "399", Icon = "crown", Color = Color3.fromRGB(201, 179, 255), Id = 0 },
		{ Title = "x2 Speed", Price = "149", Icon = "bolt", IconColor = Color3.fromRGB(255, 201, 60), Color = Color3.fromRGB(166, 216, 255), Id = 0 },
		{ Title = "Lucky", Price = "249", Icon = "clover", IconColor = Color3.fromRGB(92, 200, 92), Color = Color3.fromRGB(255, 198, 160), Id = 0 },
		{ Title = "Auto Cash", Price = "299", Icon = "cash", Color = Color3.fromRGB(255, 179, 201), Id = 0 },
		{ Title = "Pet Slots", Price = "199", Icon = "egg", IconColor = Color3.fromRGB(176, 92, 255), Color = Color3.fromRGB(158, 235, 200), Id = 0 },
		{ Title = "x2 Gems", Price = "349", Icon = "gem", IconColor = Color3.fromRGB(205, 92, 255), Color = Color3.fromRGB(255, 233, 138), Id = 0 },
	},
	CoinTiers = {
		{ Amount = 5000, Price = "29", Coins = 1, ProductId = 0 },
		{ Amount = 15000, Price = "79", Coins = 3, Ribbon = "Good Value", RibbonColor = Color3.fromRGB(111, 168, 255), ProductId = 0 },
		{ Amount = 50000, Price = "199", Coins = 5, Ribbon = "Great Value", RibbonColor = Color3.fromRGB(255, 159, 67), ProductId = 0 },
		{ Amount = 150000, Price = "499", Coins = 8, Ribbon = "Most Value", RibbonColor = Color3.fromRGB(255, 95, 162), ProductId = 0 },
	},
	PlayerCoins = 12450,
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

local entrance = {} -- cards that pop in one after another on open

-- Icon with a plum outline behind eggs (the cream shell needs an edge on pastel faces).
local function icon(kind: string, parent: Instance, cx: number, cy: number, s: number, z: number, color: Color3?)
	if kind == "egg" then
		local o = math.max(3, s * 0.035)
		local holder = Kit.holder(parent, cx - s / 2, cy - s / 2, s, s, z, "EggOutline")
		Kit.octagon(holder, s * 0.18 - o, s * 0.04 - o, s * 0.64 + 2 * o, s * 0.92 + 2 * o, s * 0.26 + o * 0.4, C.Plum, z)
		Kit.icon("egg", holder, s / 2, s / 2, s, z + 1, color)
		return holder
	end
	return Kit.icon(kind, parent, cx, cy, s, z, color)
end

-- Outlined pastel low-poly card with a soft drop shadow and bevel.
local function card(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 14, outline = C.Plum, outlineW = 4, rim = Kit.shade(color, -0.16), rimW = 6, face = color, z = z,
		name = name, shadow = 5,
	})
	local fw, fh = w - 20, h - 20
	Kit.lowpoly(g.face, fw, fh, color, { cell = 70, seed = seed, z = z + 2, gradient = 0.16, jitter = 0.05 })
	table.insert(entrance, g.frame)
	return g, fw, fh
end

-- Light-theme section header (pink pill, plum stroke, soft lines).
local function sectionHeader(parent: Instance, x: number, y: number, w: number, text: string, pw: number)
	local h = 44
	local f = Kit.holder(parent, x, y, w, h, 1, "Section_" .. text)
	local side = (w - pw) / 2 - 16
	Kit.rect(f, 0, h / 2 - 2, side, 4, C.SectionLine, 1, "LineL")
	Kit.rect(f, (w + pw) / 2 + 16, h / 2 - 2, side, 4, C.SectionLine, 1, "LineR")
	Kit.diamond(f, side, h / 2, 6, C.SectionLine, 1, "CapL")
	Kit.diamond(f, (w + pw) / 2 + 16, h / 2, 6, C.SectionLine, 1, "CapR")
	Kit.gem(f, (w - pw) / 2, 0, pw, h, {
		cut = 10, outline = C.Plum, outlineW = 3, rim = Kit.shade(C.SectionFace, -0.14), rimW = 3,
		face = C.SectionFace, faceLight = Kit.shade(C.SectionFace, 0.1), z = 1,
	})
	Kit.text(f, (w - pw) / 2, 0, pw, h, text, {
		font = F.Title, size = 26, color = Color3.new(1, 1, 1), stroke = 2, strokeColor = C.Plum, z = 7,
	})
	return f
end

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

-- panel: plum outline > blush rim > cream face
local panel = Kit.gem(store, 0, 0, W, H, {
	cut = 24, outline = C.Plum, outlineW = 5, rim = C.CreamRim, rimW = 7, face = C.Cream,
	faceLight = Kit.shade(C.Cream, 0.4), facetA = 0.9, facetB = 0.55, z = 1, name = "Panel", shadow = 8, bevel = false,
})
local FW = W - 24 -- face width (outline 5 + rim 7 per side)

--------------------------------------------------------------------- header
local headerClip = Kit.clip(panel.face, 0, 0, FW, 84, 4, "HeaderStrip")
Kit.lowpoly(headerClip, FW, 84, C.Header, { cell = 64, seed = 9, z = 4, gradient = 0.18, jitter = 0.07 })
Kit.shine(headerClip, FW, 84, 6, 0.5, 70)
Kit.rect(panel.face, 0, 84, FW, 4, C.Plum, 5, "HeaderLine")

Kit.text(store, 34, 12, 220, 76, "Shop", {
	font = F.Title, size = 58, color = Color3.new(1, 1, 1), stroke = 4, strokeColor = C.Plum, z = 10,
	alignX = Enum.TextXAlignment.Left, name = "Title",
})

-- currency (counts up on open)
local cur = Kit.gem(store, 560, 26, 220, 52, {
	cut = 12, outline = C.Plum, outlineW = 4, rim = C.CreamRim, rimW = 4, face = Color3.new(1, 1, 1), z = 10,
	name = "Currency", shadow = 4,
})
local curIcon = Kit.icon("coin", cur.frame, 30, 26, 34, 20)
Kit.pulse(curIcon, 0.92, 1.08, 1.6)
local amount = Kit.text(cur.frame, 54, 0, 116, 52, "0", {
	font = F.Body, size = 26, color = C.Plum, z = 20, alignX = Enum.TextXAlignment.Left, name = "Amount",
})
Kit.countUp(amount, CONFIG.PlayerCoins, 0.9, 0.25)

local scroller -- forward
local SECTION_Y = { Deals = 0, Passes = 296, Coins = 852 }
local tabs = {}
local TAB_SLIDE = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local TAB_Y = 106
-- one pink pill that slides between the tabs
local activePill = Kit.button(store, 30, TAB_Y, 146, 44, { color = C.TabActive, outline = C.Plum, cut = 10, z = 8, name = "ActivePill" })
activePill.hit.Visible = false
local function selectTab(name: string, instant: boolean?)
	for tabName, t in tabs do
		local active = tabName == name
		TweenService:Create(t.label, TweenInfo.new(0.2), { TextColor3 = active and Color3.new(1, 1, 1) or C.Plum }):Play()
		local st = t.label:FindFirstChildOfClass("UIStroke")
		if st then
			TweenService:Create(st, TweenInfo.new(0.2), { Color = active and C.Plum or Color3.new(1, 1, 1) }):Play()
		end
		if active then
			if instant then
				activePill.root.Position = UDim2.fromOffset(t.x, TAB_Y)
			else
				TweenService:Create(activePill.root, TAB_SLIDE, { Position = UDim2.fromOffset(t.x, TAB_Y) }):Play()
			end
		end
	end
	if scroller and not instant then
		TweenService:Create(scroller, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			CanvasPosition = Vector2.new(0, SECTION_Y[name]),
		}):Play()
	end
end

Kit.button(cur.frame, 176, 8, 36, 36, {
	color = C.Buy, outline = C.Plum, text = "+", font = F.Title, textSize = 28, stroke = 2, cut = 6, z = 20,
	name = "AddCoinsTab", onClick = function()
		selectTab("Coins")
	end,
})

-- close
Kit.button(store, 800, 20, 64, 62, {
	color = C.Close, outline = C.Plum, text = "X", font = F.Title, textSize = 38, stroke = 3, cut = 12, z = 10,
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

-- tabs: idle plates under the sliding pill
for i, info in { { "Deals", "chest" }, { "Passes", "crown" }, { "Coins", "coin" } } do
	local name, icon = info[1], info[2]
	local x = 30 + (i - 1) * 156
	Kit.octagon(store, x, TAB_Y, 146, 44, 10, C.Plum, 6)
	Kit.octagon(store, x + 3, TAB_Y + 3, 140, 38, 8, C.TabIdle, 7)
	local ic = Kit.icon(icon, store, x + 30, TAB_Y + 22, 28, 16, Color3.fromRGB(255, 201, 60))
	local label = Kit.text(store, x + 48, TAB_Y, 94, 44, name, {
		font = F.Body, size = 22, color = C.Plum, stroke = 2, strokeColor = C.Plum, z = 16,
		alignX = Enum.TextXAlignment.Left,
	})
	local hit = Kit.new("TextButton", {
		Name = name .. "Tab", Position = UDim2.fromOffset(x, TAB_Y), Size = UDim2.fromOffset(146, 44),
		BackgroundTransparency = 1, Text = "", ZIndex = 20,
	}, store)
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

--------------------------------------------------------------------- content
scroller = Kit.new("ScrollingFrame", {
	Name = "Content", Position = UDim2.fromOffset(16, 164), Size = UDim2.fromOffset(W - 32, H - 176),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 1210),
	ScrollBarThickness = 8, ScrollBarImageColor3 = C.Plum, ScrollBarImageTransparency = 0.3,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 5,
}, store)
local CW = W - 32 - 20 - 20 -- content width (scrollbar + rainbow ring room)
local canvas = Kit.holder(scroller, 12, 18, CW, 1190, 1, "Canvas")

-- special deal: rainbow ring, glow, spinning rays, bobbing art, countdown --
do
	local d = CONFIG.Deal
	local DH = 262
	local g, fw, fh = card(canvas, 0, 0, CW, DH, d.Color, 2, 5, "Deal")
	Kit.rainbowFrame(g.frame, -9, -9, CW + 18, DH + 18, 22, 0)
	Kit.spinRays(g.face, fw - 160, fh / 2, 14, 320, 30, Color3.new(1, 1, 1), 0.7, 4, 8)
	Kit.glow(g.face, fw - 160, fh / 2 + 6, 130, Color3.fromRGB(255, 210, 120), 5, 4)
	Kit.shine(g.face, fw, fh, 4.5, 1.2, 60)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 8, "Body")
	local best = Kit.tag(body, 18, 14, 140, 32, "BEST DEAL", {
		color = C.Sale, outline = C.Plum, font = F.Body, size = 18, stroke = 2, strokeColor = C.Plum, z = 10,
	})
	Kit.pulse(best, 0.95, 1.06, 1.2)
	local t = Kit.text(body, 18, 50, 440, 64, d.Title, {
		font = F.Title, size = 52, stroke = 4, strokeColor = C.Plum, z = 10, alignX = Enum.TextXAlignment.Left,
	})
	Kit.rainbowText(t, 0.22)
	Kit.text(body, 18, 110, 440, 26, d.Subtitle, {
		font = F.Body, size = 20, color = Color3.new(1, 1, 1), stroke = 2, strokeColor = C.Plum, z = 10,
		alignX = Enum.TextXAlignment.Left,
	})
	-- countdown chip
	Kit.octagon(body, 18, 142, 200, 30, 8, C.Plum, 9)
	local timer = Kit.text(body, 18, 142, 200, 30, "Ends in " .. clock(d.EndsInSeconds), {
		font = F.Body, size = 18, color = Color3.fromRGB(255, 230, 140), z = 10, name = "Countdown",
	})
	local left = d.EndsInSeconds
	Kit.anim.add(function(_, dt)
		left -= dt
		timer.Text = "Ends in " .. clock(left)
	end)
	Kit.text(body, 18, 186, 86, 44, d.OldPrice, {
		font = F.Body, size = 24, color = Color3.new(1, 1, 1), stroke = 2, strokeColor = C.Plum, z = 10,
	})
	Kit.rect(body, 16, 206, 90, 4, C.Sale, 11, "Strike").Rotation = -8
	Kit.priceButton(body, 112, 178, 186, 58, d.Price, { color = C.Buy, outline = C.Plum, font = F.Body, z = 10, shinePeriod = 2.6, onClick = function()
		promptProduct(d.ProductId)
	end })
	local save = Kit.tag(body, 308, 188, 124, 40, d.Save, {
		color = C.Sale, outline = C.Plum, font = F.Body, size = 20, stroke = 2, strokeColor = C.Plum, rotation = -6, z = 14,
	})
	Kit.pulse(save, 0.94, 1.08, 0.9, 0.3)
	local egg = icon("egg", body, fw - 240, 150, 110, 10, Color3.fromRGB(176, 92, 255))
	local crown = Kit.icon("crown", body, fw - 160, 80, 126, 11)
	local gem = Kit.icon("gem", body, fw - 80, 160, 88, 12, C.Gem)
	local coin = Kit.icon("coin", body, fw - 56, 54, 54, 12)
	Kit.bob(crown, 6, 2.4)
	Kit.bob(egg, 5, 2.4, 0.33)
	Kit.bob(gem, 5, 2.4, 0.66)
	Kit.bob(coin, 4, 1.8, 0.5)
end

-- gamepasses: each its own pastel, glow + spinning rays behind bobbing art --
sectionHeader(canvas, 0, SECTION_Y.Passes, CW, "Gamepasses", 260)
local passW = (CW - 2 * 18) / 3
for i, p in CONFIG.Gamepasses do
	local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
	local x, y = col * (passW + 18), SECTION_Y.Passes + 62 + row * 244
	local g, fw, fh = card(canvas, x, y, passW, 226, p.Color, 1, 70 + i, "Pass" .. i)
	Kit.spinRays(g.face, fw / 2, 66, 12, 160, 18, Color3.new(1, 1, 1), 0.55, 4, 8 + i * 2)
	Kit.glow(g.face, fw / 2, 66, 64, Color3.new(1, 1, 1), 5, 3)
	Kit.shine(g.face, fw, fh, 5, i * 0.9, 40)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local ic = icon(p.Icon, body, fw / 2, 64, 98, 8, p.IconColor)
	Kit.bob(ic, 5, 2.2, i * 0.17)
	Kit.text(body, 0, 116, fw, 36, p.Title, {
		font = F.Title, size = 28, color = C.Plum, stroke = 2, strokeColor = Color3.new(1, 1, 1), z = 8,
	})
	Kit.priceButton(body, fw / 2 - 82, 156, 164, 44, p.Price, { color = C.Buy, outline = C.Plum, font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- coins -----------------------------------------------------------------
sectionHeader(canvas, 0, SECTION_Y.Coins, CW, "Coins", 200)
local tierW = (CW - 3 * 16) / 4
local PILE = {
	[1] = { { 0, 0, 80 } },
	[3] = { { -30, 14, 56 }, { 30, 14, 56 }, { 0, -14, 64 } },
	[5] = { { -46, 20, 48 }, { 46, 20, 48 }, { -22, -12, 54 }, { 22, -12, 54 }, { 0, 22, 58 } },
	[8] = { { -56, 26, 42 }, { 56, 26, 42 }, { -36, -6, 46 }, { 36, -6, 46 }, { -16, 28, 50 }, { 16, 28, 50 }, { 0, -30, 54 }, { 0, 2, 56 } },
}
for i, t in CONFIG.CoinTiers do
	local x = (i - 1) * (tierW + 16)
	local g, fw, fh = card(canvas, x, SECTION_Y.Coins + 68, tierW, 240, C.CoinTierFace, 1, 90 + i, "Tier" .. i)
	Kit.spinRays(g.face, fw / 2, 74, 10, 150, 18, Color3.new(1, 1, 1), 0.6, 4, 7)
	Kit.glow(g.face, fw / 2, 74, 50 + i * 6, Color3.fromRGB(255, 240, 170), 5, 3)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local pile = Kit.holder(body, 0, 0, fw, 130, 8, "Pile")
	for _, coin in PILE[t.Coins] do
		Kit.icon("coin", pile, fw / 2 + coin[1], 74 + coin[2], coin[3], 8)
	end
	Kit.bob(pile, 4, 2.6, i * 0.2)
	Kit.octagon(body, 8, 136, fw - 16, 32, 8, C.Plum, 7)
	Kit.icon("coin", body, 26, 152, 22, 8)
	local amt = Kit.text(body, 36, 136, fw - 52, 32, "+0", { font = F.Body, size = 21, z = 8 })
	Kit.countUp(amt, t.Amount, 0.8, 0.3 + i * 0.08, "+")
	Kit.priceButton(body, 8, 174, fw - 16, 42, t.Price, { color = C.Buy, outline = C.Plum, font = F.Body, z = 8, onClick = function()
		promptProduct(t.ProductId)
	end })
	if t.Ribbon then
		local rib = Kit.tag(g.frame, tierW / 2 - 74, -14, 148, 32, t.Ribbon, {
			color = t.RibbonColor, outline = C.Plum, font = F.Body, size = 18, stroke = 2, strokeColor = C.Plum, z = 12,
		})
		Kit.pulse(rib, 0.96, 1.05, 1.4, i * 0.2)
	end
end

--------------------------------------------------------------------- open
selectTab("Deals", true)
uiScale.Scale = fitted * 0.7
TweenService:Create(uiScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.55 }):Play()
Kit.stagger(entrance, 0.04, 0.12)
