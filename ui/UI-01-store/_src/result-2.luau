--!strict
-- UI-01 result 2 - "Meadow Modal" gamepass / product store
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- A framed modal with a faceted header and one scrolling column of sections
-- (Gamepasses, Coins, Lucky Spins). Built only from Frames (no image assets).
-- Replace the 0 ids in CONFIG with your real gamepass / developer product ids.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

--#include LowPolyKit

local player = Players.LocalPlayer

--------------------------------------------------------------------- CONFIG
local CONFIG = {
	DesignSize = Vector2.new(880, 600),
	ScreenMargin = 0.96,
	Font = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
	Colors = {
		Dim = Color3.fromRGB(10, 12, 18),
		Outline = Color3.fromRGB(18, 19, 24),
		PanelRim = Color3.fromRGB(46, 49, 61),
		PanelFace = Color3.fromRGB(35, 37, 47),
		Header = Color3.fromRGB(122, 76, 255),
		PillFace = Color3.fromRGB(58, 61, 76),
		PillRim = Color3.fromRGB(43, 45, 56),
		PillLine = Color3.fromRGB(74, 77, 92),
		AmountPill = Color3.fromRGB(22, 40, 26),
		TierFace = Color3.fromRGB(62, 158, 70),
		SpinFace = Color3.fromRGB(36, 112, 66),
		Clover = Color3.fromRGB(150, 240, 84),
		Buy = Color3.fromRGB(98, 222, 66),
		Gift = Color3.fromRGB(63, 169, 245),
		Close = Color3.fromRGB(255, 72, 88),
	},
	Gamepasses = {
		{ Title = "x2 Money", Desc = "Double money\nfrom every animal!", Price = "149", Icon = "cash", Color = Color3.fromRGB(62, 139, 255), Id = 0 },
		{ Title = "x2 Range", Desc = "Double range\nfrom every training!", Price = "149", Icon = "target", Color = Color3.fromRGB(155, 91, 255), Id = 0 },
	},
	Coins = {
		{ Amount = "+$50K", Price = "24", Piles = 1, ProductId = 0 },
		{ Amount = "+$100K", Price = "59", Piles = 2, Ribbon = "Good Value", RibbonColor = Color3.fromRGB(47, 107, 255), ProductId = 0 },
		{ Amount = "+$500K", Price = "79", Piles = 3, Ribbon = "Great Value", RibbonColor = Color3.fromRGB(255, 154, 31), ProductId = 0 },
		{ Amount = "+$1M", Price = "199", Piles = 5, Ribbon = "Most Value", RibbonColor = Color3.fromRGB(255, 77, 141), ProductId = 0 },
	},
	Spins = {
		{ Amount = "+1 Lucky Spin", Price = "14", Clovers = 1, ProductId = 0 },
		{ Amount = "+3 Lucky Spins", Price = "39", Clovers = 2, Ribbon = "Good Value", RibbonColor = Color3.fromRGB(47, 107, 255), ProductId = 0 },
		{ Amount = "+10 Lucky Spins", Price = "119", Clovers = 3, Ribbon = "Great Value", RibbonColor = Color3.fromRGB(255, 154, 31), ProductId = 0 },
		{ Amount = "+25 Lucky Spins", Price = "269", Clovers = 5, Ribbon = "Most Value", RibbonColor = Color3.fromRGB(255, 77, 141), ProductId = 0 },
	},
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

-- Low-poly target (crosshair) icon, local to this store.
local function targetIcon(p: Instance, cx: number, cy: number, s: number, z: number)
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconTarget")
	local red = Color3.fromRGB(240, 60, 60)
	Kit.octagon(f, 0, 0, s, s, s * 0.29, Kit.shade(red, -0.3), z)
	Kit.octagon(f, s * 0.06, s * 0.06, s * 0.88, s * 0.88, s * 0.26, red, z + 1)
	Kit.octagon(f, s * 0.2, s * 0.2, s * 0.6, s * 0.6, s * 0.18, Color3.new(1, 1, 1), z + 2)
	Kit.octagon(f, s * 0.32, s * 0.32, s * 0.36, s * 0.36, s * 0.1, red, z + 3)
	Kit.diamond(f, s / 2, s / 2, s * 0.09, Color3.new(1, 1, 1), z + 4, "Dot")
	Kit.rect(f, s * 0.47, -s * 0.06, s * 0.06, s * 0.2, Kit.shade(red, -0.3), z + 5, "TickN")
	Kit.rect(f, s * 0.47, s * 0.86, s * 0.06, s * 0.2, Kit.shade(red, -0.3), z + 5, "TickS")
	Kit.rect(f, -s * 0.06, s * 0.47, s * 0.2, s * 0.06, Kit.shade(red, -0.3), z + 5, "TickW")
	Kit.rect(f, s * 0.86, s * 0.47, s * 0.2, s * 0.06, Kit.shade(red, -0.3), z + 5, "TickE")
	return f
end

local function icon(kind: string, p: Instance, cx: number, cy: number, s: number, z: number, color: Color3?)
	if kind == "target" then
		return targetIcon(p, cx, cy, s, z)
	end
	return Kit.icon(kind, p, cx, cy, s, z, color)
end

-- Outlined low-poly card; returns gem, face width, face height.
local function card(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 12, outline = C.Outline, outlineW = 4, rim = Kit.shade(color, -0.3), rimW = 6,
		face = color, z = z, name = name,
	})
	local fw, fh = w - 20, h - 20
	Kit.lowpoly(g.face, fw, fh, color, { cell = 60, seed = seed, z = z + 2, gradient = 0.16 })
	return g, fw, fh
end

local function section(parent: Instance, y: number, w: number, text: string, pillW: number)
	Kit.sectionHeader(parent, 0, y, w, text, {
		font = FONT, pillW = pillW, z = 1, face = C.PillFace, rim = C.PillRim, lineColor = C.PillLine, outline = C.Outline,
	})
end

local function amountPill(p: Instance, x: number, y: number, w: number, h: number, text: string, kind: string, z: number)
	Kit.octagon(p, x, y, w, h, 8, C.AmountPill, z)
	icon(kind, p, x + 18, y + h / 2, h - 8, z + 1)
	Kit.text(p, x + 30, y, w - 36, h, text, { font = FONT, size = 18, stroke = 2, strokeColor = C.Outline, z = z + 2, name = "Amount" })
end

--------------------------------------------------------------------- root
local gui = Kit.new("ScreenGui", {
	Name = "StoreUI", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

Kit.new("Frame", {
	Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Dim, BackgroundTransparency = 0.5, BorderSizePixel = 0,
}, gui)

local W, H = CONFIG.DesignSize.X, CONFIG.DesignSize.Y
local store = Kit.new("Frame", {
	Name = "Store", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 29),
	Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1,
}, gui)
local uiScale = Kit.new("UIScale", {}, store)
local fitted = Kit.fitScale(uiScale, W, H, CONFIG.ScreenMargin)

local panel = Kit.gem(store, 0, 0, W, H, {
	cut = 22, outline = C.Outline, outlineW = 5, rim = C.PanelRim, rimW = 8, face = C.PanelFace,
	faceLight = Kit.shade(C.PanelFace, 0.03), facetA = 0.55, facetB = 0.2, z = 1, name = "Panel",
})
local INSET = 13

--------------------------------------------------------------------- header
local HEADER_H = 74
local header = Kit.clip(panel.frame, INSET, INSET, W - 2 * INSET, HEADER_H, 4, "Header")
Kit.lowpoly(header, W - 2 * INSET, HEADER_H, C.Header, { cell = 64, seed = 5, z = 4, gradient = 0.2 })
Kit.rect(panel.frame, INSET, INSET + HEADER_H, W - 2 * INSET, 4, C.Outline, 6, "HeaderEdge")
Kit.text(panel.frame, INSET + 22, INSET, 200, HEADER_H, "Shop", {
	font = FONT, size = 52, stroke = 4, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left, name = "Title",
})

local gift = Kit.button(panel.frame, W - INSET - 210, INSET + 13, 128, 48, {
	color = C.Gift, outline = C.Outline, cut = 8, z = 8, name = "Gift",
})
Kit.icon("chest", gift.root, 30, 24, 32, 14)
Kit.text(gift.root, 46, 0, 76, 48, "Gift!", { font = FONT, size = 24, stroke = 2, strokeColor = Kit.shade(C.Gift, -0.6), z = 14 })

Kit.button(panel.frame, W - INSET - 70, INSET + 9, 58, 56, {
	color = C.Close, outline = C.Outline, text = "X", font = FONT, textSize = 34, stroke = 3, cut = 10, z = 8,
	name = "Close", onClick = function()
		TweenService:Create(uiScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Scale = fitted * 0.85,
		}):Play()
		task.delay(0.15, function()
			gui.Enabled = false
		end)
	end,
})

--------------------------------------------------------------------- body
local BODY_Y = INSET + HEADER_H + 4
local BODY_W = W - 2 * INSET
local scroller = Kit.new("ScrollingFrame", {
	Name = "Content", Position = UDim2.fromOffset(INSET, BODY_Y), Size = UDim2.fromOffset(BODY_W, H - BODY_Y - INSET),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 924),
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.5,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3,
}, panel.frame)
local CW = BODY_W - 24 -- leaves room for the scrollbar
local canvas = Kit.holder(scroller, 8, 0, CW, 924, 1, "Canvas")

-- gamepasses ------------------------------------------------------------
section(canvas, 14, CW, "Gamepasses", 260)
local passW = (CW - 16) / 2
for i, p in CONFIG.Gamepasses do
	local x = (i - 1) * (passW + 16)
	local g, fw, fh = card(canvas, x, 72, passW, 184, p.Color, 1, 10 + i, "Pass" .. i)
	Kit.rays(g.face, 70, 104, 10, 140, 18, Color3.new(1, 1, 1), 0.88, 4)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.text(body, 14, 2, fw - 24, 42, p.Title, {
		font = FONT, size = 32, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 12, 44, 112, 112, 32, Kit.shade(p.Color, 0.35), 7)
	Kit.octagon(body, 20, 52, 96, 96, 27, Kit.shade(p.Color, 0.18), 7)
	icon(p.Icon, body, 68, 100, 72, 8, nil)
	Kit.text(body, 138, 40, fw - 150, 60, p.Desc, {
		font = FONT, size = 21, stroke = 2, strokeColor = C.Outline, z = 8,
	})
	Kit.priceButton(body, 142, 106, fw - 158, 46, p.Price, { font = FONT, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- tier rows ---------------------------------------------------------------
local tierW = (CW - 3 * 14) / 4
local PILES = { -- (dx, dy, size) around the pile centre
	[1] = { { 0, 0, 82 } },
	[2] = { { -20, 8, 70 }, { 22, -10, 70 } },
	[3] = { { -34, 12, 62 }, { 34, 12, 62 }, { 0, -14, 70 } },
	[4] = { { -36, 14, 56 }, { 36, 14, 56 }, { -18, -16, 60 }, { 20, -16, 60 } },
	[5] = { { -44, 18, 54 }, { 44, 18, 54 }, { -22, -12, 58 }, { 22, -12, 58 }, { 0, 20, 62 } },
}
local function tierRow(y: number, rows: { any }, kind: string, countKey: string, h: number, seed: number, withOdds: boolean, face: Color3)
	for i, t in rows do
		local x = (i - 1) * (tierW + 14)
		local g, fw, fh = card(canvas, x, y, tierW, h, face, 1, seed + i, kind .. i)
		Kit.rays(g.face, fw / 2, 72, 10, 150, 18, Color3.new(1, 1, 1), 0.86, 4)
		local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
		for _, o in PILES[t[countKey]] do
			icon(kind, body, fw / 2 + o[1], 74 + o[2], o[3], 8, C.Clover)
		end
		if withOdds then
			local odds = Kit.button(body, 6, 6, 58, 26, { color = Color3.fromRGB(40, 42, 52), outline = C.Outline, cut = 6, z = 20, name = "Odds" })
			Kit.text(odds.root, 0, 0, 58, 26, "ODDS", { font = FONT, size = 15, z = 30 })
		end
		amountPill(body, 6, fh - 82, fw - 12, 30, t.Amount, kind, 7)
		Kit.priceButton(body, 4, fh - 46, fw - 8, 42, t.Price, { font = FONT, z = 8, onClick = function()
			promptProduct(t.ProductId)
		end })
		if t.Ribbon then
			Kit.tag(g.frame, tierW / 2 - 72, -14, 144, 30, t.Ribbon, {
				color = t.RibbonColor, font = FONT, size = 18, stroke = 2, z = 12,
			})
		end
	end
end

section(canvas, 282, CW, "Coins", 200)
tierRow(352, CONFIG.Coins, "cash", "Piles", 230, 30, false, C.TierFace)
section(canvas, 606, CW, "Lucky Spins", 260)
tierRow(676, CONFIG.Spins, "clover", "Clovers", 230, 50, true, C.SpinFace)

--------------------------------------------------------------------- open
uiScale.Scale = fitted * 0.85
TweenService:Create(uiScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
