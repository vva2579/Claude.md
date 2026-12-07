--!strict
-- UI-01 result 5 - "Midnight" gamepass / product store
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Builds the whole ScreenGui from Frames (no image assets). Most restrained
-- palette of the set: dark navy low-poly surfaces everywhere, colour only on
-- icons, thin facet stripes, ribbons, the active tab and the price buttons.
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
	DesignSize = Vector2.new(1000, 600),
	ScreenMargin = 0.94,
	Fonts = {
		Title = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
		Body = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
	},
	Colors = {
		Dim = Color3.fromRGB(7, 10, 24),
		Outline = Color3.fromRGB(11, 15, 32),
		Navy = Color3.fromRGB(27, 36, 68),
		NavyRim = Color3.fromRGB(18, 26, 51),
		Bar = Color3.fromRGB(30, 40, 72),
		Muted = Color3.fromRGB(174, 182, 214),
		Accent = Color3.fromRGB(51, 214, 196),
		Buy = Color3.fromRGB(98, 222, 66),
		Close = Color3.fromRGB(255, 72, 88),
		Gem = Color3.fromRGB(51, 214, 196),
	},
	Hero = {
		Title = "Royal VIP Bundle",
		Subtitle = "VIP chat tag, x2 Coins and a golden trail",
		OldPrice = "999", Price = "599", ProductId = 0,
		Slides = 4, Slide = 1,
	},
	Gamepasses = {
		{ Title = "x2 Speed", Desc = "Run twice as fast, forever.", Price = "149", Icon = "bolt", Color = Color3.fromRGB(76, 141, 255), Id = 0 },
		{ Title = "VIP", Desc = "Gold name tag and VIP lounge.", Price = "349", Icon = "crown", Color = Color3.fromRGB(166, 107, 255), Id = 0 },
		{ Title = "x2 Coins", Desc = "Every coin you collect counts twice.", Price = "199", Icon = "coin", Color = Color3.fromRGB(255, 176, 46), Id = 0 },
		{ Title = "Lucky", Desc = "+50% chance for rare drops.", Price = "249", Icon = "clover", Color = Color3.fromRGB(255, 92, 154), Id = 0 },
	},
	Bundles = {
		{ Title = "Starter Pack", Contents = "2,000 Gems + Potion", Price = "99", Icons = { "gem", "potion" }, Ribbon = "Popular", RibbonColor = Color3.fromRGB(51, 214, 196), ProductId = 0 },
		{ Title = "Treasure Pack", Contents = "8,000 Gems + Chest", Price = "299", Icons = { "chest", "gem" }, Ribbon = "Best Value", RibbonColor = Color3.fromRGB(255, 176, 46), ProductId = 0 },
		{ Title = "Hero Pack", Contents = "Sword + Shield + Egg", Price = "499", Icons = { "sword", "shield" }, Ribbon = "Limited", RibbonColor = Color3.fromRGB(255, 92, 154), ProductId = 0 },
	},
	PlayerGems = "1,250",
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

-- Dark outlined low-poly card: returns the gem, face width and face height.
local function card(parent: Instance, x: number, y: number, w: number, h: number, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 14, outline = C.Outline, outlineW = 4, rim = C.NavyRim, rimW = 6, face = C.Navy, z = z, name = name,
	})
	local fw, fh = w - 20, h - 20 -- outline 4 + rim 6 on each side
	Kit.lowpoly(g.face, fw, fh, C.Navy, { cell = 70, seed = seed, z = z + 2, gradient = 0.1, jitter = 0.05 })
	return g, fw, fh
end

-- Translucent octagon without overlap seams: opaque pieces in a CanvasGroup.
local function softOctagon(parent: Instance, x: number, y: number, w: number, h: number, cut: number, color: Color3, transparency: number, z: number)
	local group = Kit.new("CanvasGroup", {
		Name = "Halo", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, GroupTransparency = transparency, ZIndex = z,
	}, parent)
	Kit.octagon(group, 0, 0, w, h, cut, color, z)
	return group
end

-- Coloured faceted icon tile (the only place a pass card gets its colour).
local function iconTile(parent: Instance, x: number, y: number, s: number, color: Color3, icon: string, z: number)
	local tile = Kit.gem(parent, x, y, s, s, {
		cut = 12, outline = C.Outline, outlineW = 3, rim = Kit.shade(color, -0.3), rimW = 5, face = color,
		faceLight = Kit.shade(color, 0.14), facetA = 0.7, facetB = 0.3, z = z, name = "IconTile",
	})
	local iconColor = icon == "bolt" and Color3.fromRGB(255, 220, 80) or Kit.shade(color, 0.25)
	if icon == "clover" then
		iconColor = Color3.fromRGB(120, 235, 110)
	end
	Kit.icon(icon, tile.frame, s / 2, s / 2, s * 0.68, z + 6, iconColor)
	return tile
end

--------------------------------------------------------------------- root
local gui = Kit.new("ScreenGui", {
	Name = "StoreUI", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

Kit.new("Frame", {
	Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Dim, BackgroundTransparency = 0.4,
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

local scroller -- forward
local SECTION_Y = { Featured = 0, Passes = 254, Bundles = 606 }
local tabBar = Kit.gem(store, 184, 8, 440, 58, {
	cut = 12, outline = C.Outline, outlineW = 4, rim = C.NavyRim, rimW = 4, face = C.Bar,
	faceLight = Kit.shade(C.Bar, 0.04), z = 2, name = "Tabs",
})
local tabs = {}
local function selectTab(name: string)
	for tabName, t in tabs do
		local active = tabName == name
		t.bg.root.Visible = active
		t.label.TextColor3 = active and Color3.new(1, 1, 1) or C.Muted
	end
	if scroller then
		TweenService:Create(scroller, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {
			CanvasPosition = Vector2.new(0, SECTION_Y[name]),
		}):Play()
	end
end
for i, info in { { "Featured", "chest" }, { "Passes", "crown" }, { "Bundles", "gem" } } do
	local name, icon = info[1], info[2]
	local x = 12 + (i - 1) * 140
	local bg = Kit.button(tabBar.frame, x, 9, 136, 40, { color = C.Accent, outline = C.Outline, cut = 8, z = 6, name = name .. "Active" })
	Kit.icon(icon, tabBar.frame, x + 24, 29, 26, 14, C.Gem)
	local label = Kit.text(tabBar.frame, x + 40, 9, 92, 40, name, {
		font = F.Body, size = 20, color = C.Muted, stroke = 2, strokeColor = C.Outline, z = 14,
		alignX = Enum.TextXAlignment.Left,
	})
	local hit = Kit.new("TextButton", {
		Name = name .. "Tab", Position = UDim2.fromOffset(x, 9), Size = UDim2.fromOffset(136, 40),
		BackgroundTransparency = 1, Text = "", ZIndex = 20,
	}, tabBar.frame)
	hit.Activated:Connect(function()
		selectTab(name)
	end)
	tabs[name] = { bg = bg, label = label }
end

-- currency
local cur = Kit.gem(store, 676, 10, 238, 54, {
	cut = 12, outline = C.Outline, outlineW = 4, rim = C.NavyRim, rimW = 4, face = C.Bar, z = 2, name = "Currency",
})
Kit.icon("gem", cur.frame, 32, 27, 34, 10, C.Gem)
Kit.text(cur.frame, 56, 0, 120, 54, CONFIG.PlayerGems, {
	font = F.Body, size = 26, color = Color3.new(1, 1, 1), stroke = 2, strokeColor = C.Outline, z = 10,
	alignX = Enum.TextXAlignment.Left, name = "Amount",
})
Kit.button(cur.frame, 190, 9, 38, 36, {
	color = C.Buy, outline = C.Outline, text = "+", font = F.Title, textSize = 28, stroke = 2, cut = 6, z = 10,
	name = "AddGems", onClick = function()
		selectTab("Bundles")
	end,
})

-- close
Kit.button(store, 930, 4, 66, 64, {
	color = C.Close, outline = C.Outline, text = "X", font = F.Title, textSize = 40, stroke = 3, cut = 12, z = 5,
	name = "Close", onClick = function()
		TweenService:Create(uiScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Scale = fitted * 0.85,
		}):Play()
		task.delay(0.15, function()
			gui.Enabled = false
		end)
	end,
})

--------------------------------------------------------------------- content
scroller = Kit.new("ScrollingFrame", {
	Name = "Content", Position = UDim2.fromOffset(0, 84), Size = UDim2.fromOffset(W, H - 84),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 936),
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.5,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2,
}, store)
local CW = W - 20 -- content width (room for the scrollbar)
-- 16px top margin so ribbons that poke above a card are not clipped
local canvas = Kit.holder(scroller, 0, 16, CW, 920, 1, "Canvas")

-- hero carousel -----------------------------------------------------------
do
	local hero = CONFIG.Hero
	local g, fw, fh = card(canvas, 0, 0, CW, 230, 1, 5, "Hero")
	local artX, artY = fw - 300, 92
	-- the single accent glow: teal rays + faceted halo behind the art
	Kit.rays(g.face, artX, artY, 12, 300, 22, C.Accent, 0.9, 4)
	softOctagon(g.face, artX - 82, artY - 82, 164, 164, 48, C.Accent, 0.86, 5)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.tag(body, 22, 18, 124, 30, "FEATURED", { color = C.Accent, font = F.Body, size = 17, stroke = 2, z = 8 })
	Kit.text(body, 22, 52, 520, 60, hero.Title, {
		font = F.Title, size = 48, stroke = 4, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 22, 108, 520, 28, hero.Subtitle, {
		font = F.Body, size = 21, color = C.Muted, stroke = 2, strokeColor = C.Outline, z = 8,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 22, 150, 70, 44, hero.OldPrice, {
		font = F.Body, size = 24, color = C.Muted, stroke = 2, strokeColor = C.Outline, z = 8,
	})
	Kit.rect(body, 20, 170, 74, 4, C.Close, 9, "Strike").Rotation = -8
	Kit.priceButton(body, 104, 142, 186, 58, hero.Price, { color = C.Buy, font = F.Body, z = 8, onClick = function()
		promptProduct(hero.ProductId)
	end })
	-- art
	Kit.icon("crown", body, artX, artY - 6, 140, 10)
	Kit.icon("gem", body, artX - 92, artY + 52, 54, 12, C.Gem)
	Kit.icon("coin", body, artX + 90, artY + 38, 48, 12)
	-- carousel controls (bottom right)
	local cx = fw - 186
	local cy = fh - 50
	Kit.button(body, cx, cy, 44, 40, {
		color = C.Bar, outline = C.Outline, text = "<", font = F.Title, textSize = 26, stroke = 2, cut = 8, z = 10, name = "Prev",
	})
	Kit.button(body, cx + 132, cy, 44, 40, {
		color = C.Bar, outline = C.Outline, text = ">", font = F.Title, textSize = 26, stroke = 2, cut = 8, z = 10, name = "Next",
	})
	for d = 1, hero.Slides do
		local active = d == hero.Slide
		local dx = cx + 66 + (d - 1) * 18
		Kit.diamond(body, dx, cy + 20, active and 7 or 5, active and C.Accent or C.Muted, 10, "Dot")
	end
end

-- gamepasses: 2x2 dark cards --------------------------------------------
Kit.sectionHeader(canvas, 0, 254, CW, "Gamepasses", {
	font = F.Body, pillW = 280, z = 1, face = C.Bar, rim = C.NavyRim, outline = C.Outline, lineColor = C.Bar,
})
local passW = (CW - 20) / 2
for i, p in CONFIG.Gamepasses do
	local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
	local x, y = col * (passW + 20), 314 + row * 146
	local g, fw, fh = card(canvas, x, y, passW, 130, 1, 40 + i, "Pass" .. i)
	-- thin coloured top facet stripe
	Kit.rect(g.face, 0, 0, fw, 6, p.Color, 5, "Stripe")
	Kit.tri(g.face, 0, 6, 90, 10, "TL", Kit.shade(p.Color, -0.25), 5)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	iconTile(body, 12, 16, 84, p.Color, p.Icon, 8)
	Kit.text(body, 112, 14, fw - 290, 40, p.Title, {
		font = F.Title, size = 30, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 112, 52, fw - 290, 48, p.Desc, {
		font = F.Body, size = 18, color = C.Muted, wrapped = true, stroke = 2, strokeColor = C.Outline, z = 8,
		alignX = Enum.TextXAlignment.Left, alignY = Enum.TextYAlignment.Top,
	})
	Kit.priceButton(body, fw - 164, fh / 2 - 23, 150, 46, p.Price, { font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- bundles ---------------------------------------------------------------
Kit.sectionHeader(canvas, 0, 606, CW, "Bundles", {
	font = F.Body, pillW = 240, z = 1, face = C.Bar, rim = C.NavyRim, outline = C.Outline, lineColor = C.Bar,
})
local bundleW = (CW - 2 * 20) / 3
for i, b in CONFIG.Bundles do
	local x, y = (i - 1) * (bundleW + 20), 670
	local g, fw, fh = card(canvas, x, y, bundleW, 230, 1, 70 + i, "Bundle" .. i)
	Kit.rect(g.face, 0, 0, fw, 6, b.RibbonColor, 5, "Stripe")
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	-- faceted halo behind the art, in the ribbon colour but faint
	softOctagon(body, fw / 2 - 64, 8, 128, 96, 28, b.RibbonColor, 0.82, 7)
	local second = b.Icons[2] == "potion" and Color3.fromRGB(255, 92, 154)
		or (b.Icons[2] == "shield" and Color3.fromRGB(76, 141, 255) or C.Gem)
	Kit.icon(b.Icons[1], body, fw / 2 - 26, 56, 84, 8, C.Gem)
	Kit.icon(b.Icons[2], body, fw / 2 + 42, 72, 58, 10, second)
	Kit.text(body, 10, 106, fw - 20, 30, b.Title, {
		font = F.Title, size = 26, stroke = 3, strokeColor = C.Outline, z = 8,
	})
	Kit.text(body, 10, 136, fw - 20, 22, b.Contents, {
		font = F.Body, size = 17, color = C.Muted, stroke = 2, strokeColor = C.Outline, z = 8,
	})
	Kit.priceButton(body, 12, 162, fw - 24, 42, b.Price, { font = F.Body, z = 8, onClick = function()
		promptProduct(b.ProductId)
	end })
	Kit.tag(g.frame, bundleW / 2 - 70, -14, 140, 32, b.Ribbon, {
		color = b.RibbonColor, font = F.Body, size = 18, stroke = 2, z = 12,
	})
end

--------------------------------------------------------------------- open
selectTab("Featured")
uiScale.Scale = fitted * 0.85
TweenService:Create(uiScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
