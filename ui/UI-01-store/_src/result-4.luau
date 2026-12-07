--!strict
-- UI-01 result 4 - "Candy Pastel" gamepass / product store
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Light-theme framed modal: cream panel with a plum outline, pastel low-poly
-- cards, pink header strip, scrolling sections, Robux price buttons. Built
-- only from Frames (no image assets).
-- Replace the 0 ids in CONFIG with your real gamepass / developer product ids.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

--#include LowPolyKit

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
		CoinTierFace = Color3.fromRGB(216, 200, 255),
		Gem = Color3.fromRGB(205, 92, 255),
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
		{ Amount = "+5,000", Price = "29", Coins = 1, ProductId = 0 },
		{ Amount = "+15,000", Price = "79", Coins = 3, Ribbon = "Good Value", RibbonColor = Color3.fromRGB(111, 168, 255), ProductId = 0 },
		{ Amount = "+50,000", Price = "199", Coins = 5, Ribbon = "Great Value", RibbonColor = Color3.fromRGB(255, 159, 67), ProductId = 0 },
		{ Amount = "+150,000", Price = "499", Coins = 8, Ribbon = "Most Value", RibbonColor = Color3.fromRGB(255, 95, 162), ProductId = 0 },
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

-- Outlined pastel low-poly card: returns the gem, face width and face height.
local function card(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 14, outline = C.Plum, outlineW = 4, rim = Kit.shade(color, -0.16), rimW = 6, face = color, z = z, name = name,
	})
	local fw, fh = w - 20, h - 20
	Kit.lowpoly(g.face, fw, fh, color, { cell = 70, seed = seed, z = z + 2, gradient = 0.14, jitter = 0.05 })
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

Kit.new("Frame", {
	Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Dim, BackgroundTransparency = 0.55,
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
	faceLight = Kit.shade(C.Cream, 0.4), facetA = 0.9, facetB = 0.55, z = 1, name = "Panel",
})
local FW = W - 24 -- face width (outline 5 + rim 7 per side)

--------------------------------------------------------------------- header
local headerClip = Kit.clip(panel.face, 0, 0, FW, 84, 4, "HeaderStrip")
Kit.lowpoly(headerClip, FW, 84, C.Header, { cell = 64, seed = 9, z = 4, gradient = 0.18, jitter = 0.07 })
Kit.rect(panel.face, 0, 84, FW, 4, C.Plum, 5, "HeaderLine")

Kit.text(store, 34, 12, 220, 76, "Shop", {
	font = F.Title, size = 58, color = Color3.new(1, 1, 1), stroke = 4, strokeColor = C.Plum, z = 10,
	alignX = Enum.TextXAlignment.Left, name = "Title",
})

-- currency
local cur = Kit.gem(store, 560, 26, 220, 52, {
	cut = 12, outline = C.Plum, outlineW = 4, rim = C.CreamRim, rimW = 4, face = Color3.new(1, 1, 1), z = 10,
	name = "Currency",
})
Kit.icon("coin", cur.frame, 30, 26, 32, 20)
Kit.text(cur.frame, 54, 0, 116, 52, CONFIG.PlayerCoins, {
	font = F.Body, size = 26, color = C.Plum, z = 20, alignX = Enum.TextXAlignment.Left, name = "Amount",
})

local scroller -- forward
local SECTION_Y = { Passes = 0, Boosts = 300, Coins = 560 }
local tabs = {}
local function selectTab(name: string)
	for tabName, t in tabs do
		local active = tabName == name
		t.bg.root.Visible = active
		t.label.TextColor3 = active and Color3.new(1, 1, 1) or C.Plum
		t.label:FindFirstChildOfClass("UIStroke").Enabled = active
	end
	if scroller then
		TweenService:Create(scroller, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {
			CanvasPosition = Vector2.new(0, SECTION_Y[name]),
		}):Play()
	end
end

Kit.button(cur.frame, 176, 8, 36, 36, {
	color = C.Buy, outline = C.Plum, text = "+", font = F.Title, textSize = 28, stroke = 2, cut = 6, z = 20,
	name = "AddCoins", onClick = function()
		selectTab("Coins")
	end,
})

-- close
Kit.button(store, 800, 20, 64, 62, {
	color = C.Close, outline = C.Plum, text = "X", font = F.Title, textSize = 38, stroke = 3, cut = 12, z = 10,
	name = "Close", onClick = function()
		TweenService:Create(uiScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Scale = fitted * 0.85,
		}):Play()
		task.delay(0.15, function()
			gui.Enabled = false
		end)
	end,
})

-- tabs
for i, info in { { "Passes", "crown" }, { "Boosts", "bolt" }, { "Coins", "coin" } } do
	local name, icon = info[1], info[2]
	local x = 30 + (i - 1) * 156
	local y = 106
	Kit.octagon(store, x, y, 146, 44, 10, C.Plum, 6)
	Kit.octagon(store, x + 3, y + 3, 140, 38, 8, C.TabIdle, 7)
	local bg = Kit.button(store, x, y, 146, 44, { color = C.TabActive, outline = C.Plum, cut = 10, z = 8, name = name .. "Active" })
	Kit.icon(icon, store, x + 30, y + 22, 26, 16, Color3.fromRGB(255, 201, 60))
	local label = Kit.text(store, x + 48, y, 94, 44, name, {
		font = F.Body, size = 22, color = C.Plum, stroke = 2, strokeColor = C.Plum, z = 16,
		alignX = Enum.TextXAlignment.Left,
	})
	local hit = Kit.new("TextButton", {
		Name = name .. "Tab", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(146, 44),
		BackgroundTransparency = 1, Text = "", ZIndex = 20,
	}, store)
	hit.Activated:Connect(function()
		selectTab(name)
	end)
	tabs[name] = { bg = bg, label = label }
end

--------------------------------------------------------------------- content
scroller = Kit.new("ScrollingFrame", {
	Name = "Content", Position = UDim2.fromOffset(16, 164), Size = UDim2.fromOffset(W - 32, H - 176),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 910),
	ScrollBarThickness = 8, ScrollBarImageColor3 = C.Plum, ScrollBarImageTransparency = 0.3,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 5,
}, store)
local CW = W - 32 - 20 -- content width (room for the scrollbar)
local canvas = Kit.holder(scroller, 4, 8, CW, 900, 1, "Canvas")

-- gamepasses -----------------------------------------------------------
sectionHeader(canvas, 0, 0, CW, "Gamepasses", 260)
local passW = (CW - 2 * 18) / 3
for i, p in CONFIG.Gamepasses do
	local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
	local x, y = col * (passW + 18), 60 + row * 244
	local g, fw, fh = card(canvas, x, y, passW, 226, p.Color, 1, 70 + i, "Pass" .. i)
	Kit.rays(g.face, fw / 2, 66, 10, 150, 18, Color3.new(1, 1, 1), 0.6, 4)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.icon(p.Icon, body, fw / 2, 64, 96, 8, p.IconColor)
	Kit.text(body, 0, 116, fw, 36, p.Title, {
		font = F.Title, size = 28, color = C.Plum, stroke = 2, strokeColor = Color3.new(1, 1, 1), z = 8,
	})
	Kit.priceButton(body, fw / 2 - 82, 156, 164, 44, p.Price, { color = C.Buy, font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- coins ------------------------------------------------------------------
sectionHeader(canvas, 0, 560, CW, "Coins", 200)
local tierW = (CW - 3 * 16) / 4
local PILE = { -- coin offsets (x, y, size) per pile size, relative to pile centre
	[1] = { { 0, 0, 80 } },
	[3] = { { -30, 14, 56 }, { 30, 14, 56 }, { 0, -14, 64 } },
	[5] = { { -46, 20, 48 }, { 46, 20, 48 }, { -22, -12, 54 }, { 22, -12, 54 }, { 0, 22, 58 } },
	[8] = { { -56, 26, 42 }, { 56, 26, 42 }, { -36, -6, 46 }, { 36, -6, 46 }, { -16, 28, 50 }, { 16, 28, 50 }, { 0, -30, 54 }, { 0, 2, 56 } },
}
for i, t in CONFIG.CoinTiers do
	local x = (i - 1) * (tierW + 16)
	local y = 626
	local g, fw, fh = card(canvas, x, y, tierW, 240, C.CoinTierFace, 1, 90 + i, "Tier" .. i)
	Kit.rays(g.face, fw / 2, 74, 10, 150, 18, Color3.new(1, 1, 1), 0.6, 4)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	for _, coin in PILE[t.Coins] do
		Kit.icon("coin", body, fw / 2 + coin[1], 74 + coin[2], coin[3], 8)
	end
	-- amount pill
	Kit.octagon(body, 8, 136, fw - 16, 32, 8, C.Plum, 7)
	Kit.icon("coin", body, 26, 152, 22, 8)
	Kit.text(body, 36, 136, fw - 52, 32, t.Amount, { font = F.Body, size = 21, z = 8 })
	Kit.priceButton(body, 8, 174, fw - 16, 42, t.Price, { color = C.Buy, font = F.Body, z = 8, onClick = function()
		promptProduct(t.ProductId)
	end })
	if t.Ribbon then
		Kit.tag(g.frame, tierW / 2 - 74, -14, 148, 32, t.Ribbon, {
			color = t.RibbonColor, outline = C.Plum, font = F.Body, size = 18, stroke = 2, strokeColor = C.Plum, z = 12,
		})
	end
end

--------------------------------------------------------------------- open
selectTab("Passes")
uiScale.Scale = fitted * 0.85
TweenService:Create(uiScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
