--!strict
-- UI-01 result 3 - "Ember Forge" gamepass / product store
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Framed modal with a left tab column and a scrolling list: featured banner,
-- gamepass rows, coin tiers. Built only from Frames (no image assets).
-- Replace the 0 ids in CONFIG with your real gamepass / developer product ids.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

--------------------------------------------------------------------------------
-- LowPolyKit: faceted UI primitives built only from Frames (no image assets).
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
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconGem")
	local h = s / 2
	local cols = { Kit.shade(color, 0.45), Kit.shade(color, 0.15), Kit.shade(color, -0.05), Kit.shade(color, -0.3) }
	local quads = { { 0, 0 }, { h, 0 }, { 0, h }, { h, h } }
	for i, q in quads do
		local c = Kit.clip(f, q[1], q[2], h, h, z, "Facet")
		Kit.diamond(c, h - q[1], h - q[2], h * 0.92, cols[i], z)
	end
	Kit.diamond(f, h * 0.72, h * 0.62, s * 0.07, Color3.new(1, 1, 1), z + 1, "Shine")
	return f
end

function ICON.coin(p: Instance, cx: number, cy: number, s: number, z: number)
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconCoin")
	local gold = Color3.fromRGB(255, 196, 46)
	Kit.octagon(f, 0, 0, s, s, s * 0.29, Kit.shade(gold, -0.35), z)
	Kit.octagon(f, s * 0.08, s * 0.08, s * 0.84, s * 0.84, s * 0.25, gold, z + 1)
	local c = Kit.clip(f, s * 0.08, s * 0.08, s * 0.84, s * 0.42, z + 2, "Top")
	Kit.octagon(c, 0, 0, s * 0.84, s * 0.84, s * 0.25, Kit.shade(gold, 0.25), z + 2)
	Kit.diamond(f, s / 2, s / 2, s * 0.2, Kit.shade(gold, -0.22), z + 3, "Emblem")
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
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconCrown")
	local gold = Color3.fromRGB(255, 196, 46)
	Kit.diamond(f, s * 0.16, s * 0.42, s * 0.16, gold, z, "Spike")
	Kit.diamond(f, s * 0.5, s * 0.34, s * 0.2, Kit.shade(gold, 0.15), z, "Spike")
	Kit.diamond(f, s * 0.84, s * 0.42, s * 0.16, gold, z, "Spike")
	Kit.rect(f, s * 0.08, s * 0.44, s * 0.84, s * 0.3, gold, z + 1, "Band")
	Kit.rect(f, s * 0.08, s * 0.64, s * 0.84, s * 0.1, Kit.shade(gold, -0.25), z + 1, "BandShade")
	Kit.diamond(f, s * 0.5, s * 0.55, s * 0.08, Color3.fromRGB(255, 77, 141), z + 2, "Jewel")
	Kit.diamond(f, s * 0.25, s * 0.55, s * 0.055, Color3.fromRGB(63, 169, 245), z + 2, "Jewel")
	Kit.diamond(f, s * 0.75, s * 0.55, s * 0.055, Color3.fromRGB(92, 214, 92), z + 2, "Jewel")
	return f
end

function ICON.chest(p: Instance, cx: number, cy: number, s: number, z: number)
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconChest")
	local wood = Color3.fromRGB(176, 104, 56)
	Kit.octagon(f, s * 0.08, s * 0.16, s * 0.84, s * 0.3, s * 0.08, Kit.shade(wood, 0.12), z)
	Kit.rect(f, s * 0.08, s * 0.44, s * 0.84, s * 0.42, wood, z, "Body")
	Kit.rect(f, s * 0.08, s * 0.44, s * 0.84, s * 0.06, Kit.shade(wood, -0.35), z + 1, "Seam")
	Kit.rect(f, s * 0.2, s * 0.16, s * 0.08, s * 0.7, Color3.fromRGB(255, 196, 46), z + 1, "Band")
	Kit.rect(f, s * 0.72, s * 0.16, s * 0.08, s * 0.7, Color3.fromRGB(255, 196, 46), z + 1, "Band")
	Kit.diamond(f, s * 0.5, s * 0.5, s * 0.1, Color3.fromRGB(255, 220, 110), z + 2, "Lock")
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
	local label = Kit.text(row, 0, 0, 0, h, price, {
		font = opts.font, size = size, color = Color3.new(1, 1, 1), stroke = 2,
		strokeColor = Kit.shade(color, -0.6), z = z + 3, name = "Price",
	})
	label.AutomaticSize = Enum.AutomaticSize.X
	label.LayoutOrder = 2
	return b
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
	DesignSize = Vector2.new(960, 600),
	ScreenMargin = 0.94,
	Fonts = {
		Title = Font.fromName("LuckiestGuy"), -- UPPERCASE text only
		Body = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
	},
	Colors = {
		Dim = Color3.fromRGB(20, 12, 8),
		Outline = Color3.fromRGB(26, 18, 16),
		PanelRim = Color3.fromRGB(58, 46, 42),
		PanelFace = Color3.fromRGB(42, 34, 32),
		RowFace = Color3.fromRGB(51, 41, 38),
		RowRim = Color3.fromRGB(64, 51, 46),
		TabIdle = Color3.fromRGB(62, 50, 46),
		TabIdleText = Color3.fromRGB(184, 167, 158),
		Accent = Color3.fromRGB(255, 138, 43),
		MutedText = Color3.fromRGB(214, 196, 186),
		Buy = Color3.fromRGB(98, 222, 66),
		Close = Color3.fromRGB(255, 72, 72),
		Sale = Color3.fromRGB(255, 59, 72),
		TierFace = Color3.fromRGB(66, 44, 34),
		Gold = Color3.fromRGB(255, 196, 46),
	},
	Featured = {
		Title = "FORGE BUNDLE",
		Subtitle = "Flame Sword + Auto Cash + 2,500 Coins",
		OldPrice = "899", Price = "599",
		Color = Color3.fromRGB(242, 84, 44), ProductId = 0,
	},
	Gamepasses = {
		{ Title = "X2 SPEED", Desc = "Run twice as fast, forever!", Price = "149", Icon = "bolt", IconColor = Color3.fromRGB(255, 214, 60), Color = Color3.fromRGB(62, 139, 255), Id = 0 },
		{ Title = "LUCKY", Desc = "+50% chance for rare drops!", Price = "249", Icon = "clover", IconColor = Color3.fromRGB(110, 230, 90), Color = Color3.fromRGB(46, 170, 90), Id = 0 },
		{ Title = "AUTO CASH", Desc = "Collect cash while you're away!", Price = "299", Icon = "cash", Color = Color3.fromRGB(255, 176, 32), Id = 0 },
		{ Title = "VIP", Desc = "Gold name tag and VIP-only area!", Price = "399", Icon = "crown", Color = Color3.fromRGB(155, 91, 255), Id = 0 },
	},
	CoinTiers = {
		{ Amount = "+5,000", Price = "49", Coins = 1, ProductId = 0 },
		{ Amount = "+15,000", Price = "129", Coins = 3, Ribbon = "GOOD VALUE", RibbonColor = Color3.fromRGB(255, 138, 43), ProductId = 0 },
		{ Amount = "+50,000", Price = "349", Coins = 6, Ribbon = "BEST VALUE", RibbonColor = Color3.fromRGB(255, 59, 72), ProductId = 0 },
	},
	PlayerCoins = "12,450",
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

-- Outlined low-poly card (outline 4 + rim 6): returns gem, face width, face height.
local function card(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 14, outline = C.Outline, outlineW = 4, rim = Kit.shade(color, -0.28), rimW = 6,
		face = color, z = z, name = name,
	})
	local fw, fh = w - 20, h - 20
	Kit.lowpoly(g.face, fw, fh, color, { cell = 70, seed = seed, z = z + 2, gradient = 0.16 })
	return g, fw, fh
end

--------------------------------------------------------------------- root
local gui = Kit.new("ScreenGui", {
	Name = "StoreUI", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

Kit.new("Frame", {
	Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Dim, BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
}, gui)

local W, H = CONFIG.DesignSize.X, CONFIG.DesignSize.Y
local store = Kit.new("Frame", {
	Name = "Store", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 29),
	Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1,
}, gui)
local uiScale = Kit.new("UIScale", {}, store)
local fitted = Kit.fitScale(uiScale, W, H, CONFIG.ScreenMargin)

-- panel
Kit.gem(store, 0, 30, W, H - 30, {
	cut = 22, outline = C.Outline, outlineW = 5, rim = C.PanelRim, rimW = 8, face = C.PanelFace,
	faceLight = Kit.shade(C.PanelFace, 0.03), facetA = 0.55, facetB = 0.3, z = 1, name = "Panel",
})

--------------------------------------------------------------------- top bar
Kit.text(store, 28, 0, 220, 72, "SHOP", {
	font = F.Title, size = 62, color = Color3.new(1, 1, 1), stroke = 4, strokeColor = C.Outline, z = 10,
	alignX = Enum.TextXAlignment.Left, name = "Title",
})

local cur = Kit.gem(store, 640, 6, 222, 52, {
	cut = 12, outline = C.Outline, outlineW = 4, rim = C.PanelRim, rimW = 4, face = C.RowFace, z = 10, name = "Currency",
})
Kit.icon("coin", cur.frame, 30, 26, 32, 20)
Kit.text(cur.frame, 54, 0, 120, 52, CONFIG.PlayerCoins, {
	font = F.Body, size = 26, color = Color3.new(1, 1, 1), stroke = 2, strokeColor = C.Outline, z = 20,
	alignX = Enum.TextXAlignment.Left, name = "Amount",
})

local scroller -- forward
local SECTION_Y = { Featured = 0, Passes = 244, Boosts = 460, Coins = 748 }
local tabs = {}
local function selectTab(name: string)
	for tabName, t in tabs do
		local active = tabName == name
		t.active.root.Visible = active
		t.idle.root.Visible = not active
		t.label.TextColor3 = active and Color3.new(1, 1, 1) or C.TabIdleText
	end
	if scroller then
		TweenService:Create(scroller, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {
			CanvasPosition = Vector2.new(0, SECTION_Y[name]),
		}):Play()
	end
end

Kit.button(cur.frame, 176, 8, 38, 36, {
	color = C.Buy, outline = C.Outline, text = "+", font = F.Title, textSize = 28, stroke = 2, cut = 6, z = 20,
	name = "AddCoins", onClick = function()
		selectTab("Coins")
	end,
})

Kit.button(store, 882, 0, 66, 64, {
	color = C.Close, outline = C.Outline, text = "X", font = F.Title, textSize = 40, stroke = 3, cut = 12, z = 10,
	name = "Close", onClick = function()
		TweenService:Create(uiScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Scale = fitted * 0.85,
		}):Play()
		task.delay(0.15, function()
			gui.Enabled = false
		end)
	end,
})

--------------------------------------------------------------------- tabs
local tabCol = Kit.holder(store, 26, 96, 184, 4 * 76, 10, "Tabs")
for i, info in { { "Featured", "chest" }, { "Passes", "crown" }, { "Boosts", "bolt" }, { "Coins", "coin" } } do
	local name, icon = info[1], info[2]
	local y = (i - 1) * 76
	local active = Kit.button(tabCol, 0, y, 184, 64, { color = C.Accent, outline = C.Outline, cut = 10, z = 1, name = name .. "Active" })
	local idle = Kit.button(tabCol, 0, y, 184, 64, { color = C.TabIdle, outline = C.Outline, cut = 10, z = 1, name = name .. "Idle" })
	Kit.icon(icon, tabCol, 36, y + 32, 34, 10, Color3.fromRGB(255, 214, 60))
	local label = Kit.text(tabCol, 62, y, 116, 64, name:upper(), {
		font = F.Title, size = 24, color = C.TabIdleText, stroke = 2, strokeColor = C.Outline, z = 12,
		alignX = Enum.TextXAlignment.Left,
	})
	local hit = Kit.new("TextButton", {
		Name = name .. "Tab", Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(184, 64),
		BackgroundTransparency = 1, Text = "", ZIndex = 20,
	}, tabCol)
	hit.Activated:Connect(function()
		selectTab(name)
	end)
	tabs[name] = { active = active, idle = idle, label = label }
end

--------------------------------------------------------------------- content
scroller = Kit.new("ScrollingFrame", {
	Name = "Content", Position = UDim2.fromOffset(226, 84), Size = UDim2.fromOffset(714, 498),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 1094),
	ScrollBarThickness = 8, ScrollBarImageColor3 = C.Accent, ScrollBarImageTransparency = 0.2,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 5,
}, store)
local CW = 694 -- content width (room for the scrollbar)
-- 16px top margin so ribbons and tags that poke above a card are not clipped
local canvas = Kit.holder(scroller, 0, 16, CW, 1070, 1, "Canvas")

-- featured banner -------------------------------------------------------
do
	local f = CONFIG.Featured
	local g, fw, fh = card(canvas, 0, 0, CW, 220, f.Color, 1, 5, "Featured")
	Kit.rays(g.face, fw - 150, fh / 2, 12, 280, 26, Color3.fromRGB(255, 230, 160), 0.86, 4)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.text(body, 20, 24, 420, 60, f.Title, {
		font = F.Title, size = 48, stroke = 4, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 20, 80, 420, 28, f.Subtitle, {
		font = F.Body, size = 20, color = Color3.fromRGB(255, 236, 222), stroke = 2, strokeColor = C.Outline, z = 8,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 20, 132, 70, 44, f.OldPrice, {
		font = F.Body, size = 26, color = Color3.fromRGB(255, 205, 190), stroke = 2, strokeColor = C.Outline, z = 8,
	})
	Kit.rect(body, 18, 152, 74, 4, C.Outline, 9, "Strike").Rotation = -10
	Kit.priceButton(body, 100, 124, 190, 58, f.Price, { color = C.Buy, font = F.Body, z = 8, onClick = function()
		promptProduct(f.ProductId)
	end })
	Kit.icon("sword", body, fw - 220, 96, 150, 8)
	Kit.icon("chest", body, fw - 96, 128, 104, 9)
	Kit.icon("coin", body, fw - 58, 46, 58, 10)
	Kit.icon("coin", body, fw - 130, 52, 40, 10)
	Kit.tag(g.frame, -8, -12, 116, 34, "LIMITED!", {
		color = C.Sale, font = F.Title, size = 20, stroke = 2, rotation = -8, z = 14,
	})
end

-- gamepass rows ---------------------------------------------------------
Kit.sectionHeader(canvas, 0, 244, CW, "GAMEPASSES", {
	font = F.Title, size = 24, pillW = 260, z = 1, lineColor = C.RowRim, rim = C.PanelRim, face = C.RowRim, outline = C.Outline,
})
for i, p in CONFIG.Gamepasses do
	local y = 304 + (i - 1) * 108
	local row = Kit.gem(canvas, 0, y, CW, 96, {
		cut = 12, outline = C.Outline, outlineW = 4, rim = C.RowRim, rimW = 6, face = C.RowFace,
		faceLight = Kit.shade(C.RowFace, 0.04), facetA = 0.7, facetB = 0.2, z = 1, name = "Pass" .. i,
	})
	local fw, fh = CW - 20, 76
	-- accent stripe on the left edge of the face
	Kit.rect(row.face, 0, 0, 8, fh, p.Color, 4, "Stripe")
	-- faceted icon tile
	local tile = Kit.gem(row.frame, 26, 10, 76, 76, {
		cut = 10, outline = C.Outline, outlineW = 3, rim = Kit.shade(p.Color, -0.3), rimW = 5,
		face = p.Color, faceLight = Kit.shade(p.Color, 0.18), z = 6, name = "IconTile",
	})
	Kit.icon(p.Icon, tile.frame, 38, 38, 50, 12, p.IconColor)
	Kit.text(row.frame, 118, 12, 360, 38, p.Title, {
		font = F.Title, size = 30, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(row.frame, 118, 50, 380, 28, p.Desc, {
		font = F.Body, size = 19, color = C.MutedText, stroke = 2, strokeColor = C.Outline, z = 8,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.priceButton(row.frame, CW - 196, 22, 176, 52, p.Price, { font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- coin tiers ------------------------------------------------------------
Kit.sectionHeader(canvas, 0, 748, CW, "COINS", {
	font = F.Title, size = 24, pillW = 200, z = 1, lineColor = C.RowRim, rim = C.PanelRim, face = C.RowRim, outline = C.Outline,
})
local tierW = (CW - 2 * 20) / 3
local PILE = { -- coin offsets (x, y, size) per pile size, relative to pile centre
	[1] = { { 0, 0, 86 } },
	[3] = { { -34, 16, 62 }, { 34, 16, 62 }, { 0, -14, 70 } },
	[6] = { { -56, 26, 52 }, { 56, 26, 52 }, { -28, 0, 58 }, { 28, 0, 58 }, { 0, 30, 60 }, { 0, -30, 64 } },
}
for i, t in CONFIG.CoinTiers do
	local x = (i - 1) * (tierW + 20)
	local g, fw, fh = card(canvas, x, 808, tierW, 240, C.TierFace, 1, 70 + i, "Tier" .. i)
	Kit.rays(g.face, fw / 2, 78, 10, 160, 20, C.Gold, 0.84, 4)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	for _, coin in PILE[t.Coins] do
		Kit.icon("coin", body, fw / 2 + coin[1], 78 + coin[2], coin[3], 8)
	end
	Kit.octagon(body, 10, 140, fw - 20, 32, 8, Color3.fromRGB(28, 20, 16), 7)
	Kit.icon("coin", body, 30, 156, 22, 8)
	Kit.text(body, 40, 140, fw - 60, 32, t.Amount, { font = F.Body, size = 22, stroke = 2, strokeColor = C.Outline, z = 8 })
	Kit.priceButton(body, 8, 176, fw - 16, 44, t.Price, { font = F.Body, z = 8, onClick = function()
		promptProduct(t.ProductId)
	end })
	if t.Ribbon then
		Kit.tag(g.frame, tierW / 2 - 80, -14, 160, 32, t.Ribbon, {
			color = t.RibbonColor, font = F.Title, size = 18, stroke = 2, z = 12,
		})
	end
end

--------------------------------------------------------------------- open
selectTab("Featured")
uiScale.Scale = fitted * 0.85
TweenService:Create(uiScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
