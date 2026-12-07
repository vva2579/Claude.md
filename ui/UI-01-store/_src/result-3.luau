--!strict
-- UI-01 result 3 - "Ember Forge" gamepass / product store
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Framed modal with a left tab column and a scrolling list: featured banner,
-- gamepass rows, coin tiers. Built only from Frames (no image assets).
-- Replace the 0 ids in CONFIG with your real gamepass / developer product ids.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

--#include LowPolyKit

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
