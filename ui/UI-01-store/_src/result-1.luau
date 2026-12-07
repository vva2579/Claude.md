--!strict
-- UI-01 result 1 - "Frost Crystal" gamepass / product store
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Builds the whole ScreenGui from Frames (no image assets): low-poly faceted
-- cards, chamfered corners, scrolling sections, Robux price buttons.
-- Replace the 0 ids in CONFIG with your real gamepass / developer product ids.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

--#include LowPolyKit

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
		Dim = Color3.fromRGB(11, 10, 30),
		Outline = Color3.fromRGB(21, 17, 46),
		Bar = Color3.fromRGB(58, 49, 112),
		BarRim = Color3.fromRGB(42, 35, 80),
		TabIdle = Color3.fromRGB(185, 179, 230),
		TabActive = Color3.fromRGB(95, 212, 255),
		Buy = Color3.fromRGB(98, 222, 66),
		Close = Color3.fromRGB(255, 72, 88),
		Sale = Color3.fromRGB(255, 59, 92),
		GemTierFace = Color3.fromRGB(53, 178, 232),
		Gem = Color3.fromRGB(205, 92, 255),
	},
	Featured = {
		Title = "Starter Bundle!",
		Subtitle = "VIP + x2 Coins + 5,000 Gems",
		OldPrice = "1,299", Price = "799", Save = "SAVE 40%",
		Color = Color3.fromRGB(138, 77, 255), ProductId = 0,
	},
	SideDeals = {
		{ Title = "VIP Pass", Price = "349", Icon = "crown", Color = Color3.fromRGB(61, 123, 255), Tag = "SALE!", GamepassId = 0 },
		{ Title = "x2 Coins", Price = "199", Icon = "coin", Color = Color3.fromRGB(25, 182, 160), GamepassId = 0 },
	},
	Gamepasses = {
		{ Title = "x2 Speed", Desc = "Run twice as fast, forever!", Price = "149", Icon = "bolt", IconColor = Color3.fromRGB(255, 214, 60), Color = Color3.fromRGB(62, 139, 255), Id = 0 },
		{ Title = "Lucky", Desc = "+50% chance for rare drops!", Price = "249", Icon = "clover", IconColor = Color3.fromRGB(110, 230, 90), Color = Color3.fromRGB(155, 91, 255), Id = 0 },
		{ Title = "Auto Cash", Desc = "Collect cash while you're away!", Price = "299", Icon = "cash", Color = Color3.fromRGB(255, 138, 43), Id = 0 },
	},
	GemTiers = {
		{ Amount = "+500", Price = "49", Gems = 1, ProductId = 0 },
		{ Amount = "+1,200", Price = "99", Gems = 3, Ribbon = "Good Value", RibbonColor = Color3.fromRGB(47, 107, 255), ProductId = 0 },
		{ Amount = "+3,000", Price = "199", Gems = 5, Ribbon = "Great Value", RibbonColor = Color3.fromRGB(255, 154, 31), ProductId = 0 },
		{ Amount = "+8,000", Price = "449", Gems = 8, Ribbon = "Most Value", RibbonColor = Color3.fromRGB(255, 77, 141), ProductId = 0 },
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

-- Outlined low-poly card: returns the card holder and its clipped face.
local function card(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 14, outline = C.Outline, outlineW = 4, rim = Kit.shade(color, -0.28), rimW = 6,
		face = color, z = z, name = name,
	})
	local fw, fh = w - 20, h - 20 -- face size (outline 4 + rim 6 on each side)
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

--------------------------------------------------------------------- top bar
Kit.text(store, 0, 0, 180, 72, "Shop", {
	font = F.Title, size = 60, color = Color3.new(1, 1, 1), stroke = 4, strokeColor = C.Outline, z = 5,
	alignX = Enum.TextXAlignment.Left, name = "Title",
})

local scroller -- forward
local SECTION_Y = { Featured = 0, Passes = 262, Gems = 546 }
local tabBar = Kit.gem(store, 184, 8, 440, 58, {
	cut = 12, outline = C.Outline, outlineW = 4, rim = C.BarRim, rimW = 4, face = C.Bar,
	faceLight = Kit.shade(C.Bar, 0.05), z = 2, name = "Tabs",
})
local tabs = {}
local function selectTab(name: string)
	for tabName, t in tabs do
		local active = tabName == name
		t.bg.root.Visible = active
		t.label.TextColor3 = active and Color3.new(1, 1, 1) or C.TabIdle
	end
	if scroller then
		TweenService:Create(scroller, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {
			CanvasPosition = Vector2.new(0, SECTION_Y[name]),
		}):Play()
	end
end
for i, info in { { "Featured", "chest" }, { "Passes", "crown" }, { "Gems", "gem" } } do
	local name, icon = info[1], info[2]
	local x = 12 + (i - 1) * 140
	local bg = Kit.button(tabBar.frame, x, 9, 136, 40, { color = C.TabActive, outline = C.Outline, cut = 8, z = 6, name = name .. "Active" })
	Kit.icon(icon, tabBar.frame, x + 24, 29, 26, 14, C.Gem)
	local label = Kit.text(tabBar.frame, x + 40, 9, 92, 40, name, {
		font = F.Body, size = 20, color = C.TabIdle, stroke = 2, strokeColor = C.Outline, z = 14,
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
	cut = 12, outline = C.Outline, outlineW = 4, rim = C.BarRim, rimW = 4, face = C.Bar, z = 2, name = "Currency",
})
Kit.icon("gem", cur.frame, 32, 27, 34, 10, C.Gem)
Kit.text(cur.frame, 56, 0, 120, 54, CONFIG.PlayerGems, {
	font = F.Body, size = 26, color = Color3.new(1, 1, 1), stroke = 2, strokeColor = C.Outline, z = 10,
	alignX = Enum.TextXAlignment.Left, name = "Amount",
})
Kit.button(cur.frame, 190, 9, 38, 36, {
	color = C.Buy, outline = C.Outline, text = "+", font = F.Title, textSize = 28, stroke = 2, cut = 6, z = 10,
	name = "AddGems", onClick = function()
		selectTab("Gems")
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
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 900),
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.4,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2,
}, store)
local CW = W - 20 -- content width (room for the scrollbar)
-- 16px top margin so ribbons and tags that poke above a card are not clipped
local canvas = Kit.holder(scroller, 0, 16, CW, 880, 1, "Canvas")

-- featured banner -------------------------------------------------------
do
	local f = CONFIG.Featured
	local g, fw, fh = card(canvas, 0, 0, 640, 240, f.Color, 1, 3, "Featured")
	Kit.rays(g.face, fw - 100, fh / 2, 12, 260, 26, Color3.new(1, 1, 1), 0.88, 4)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.tag(body, 18, 14, 124, 30, "BEST DEAL", { color = Color3.fromRGB(255, 77, 141), font = F.Body, size = 17, stroke = 2, z = 8 })
	Kit.text(body, 18, 48, 400, 64, f.Title, {
		font = F.Title, size = 50, stroke = 4, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 18, 108, 420, 28, f.Subtitle, {
		font = F.Body, size = 21, color = Color3.fromRGB(240, 233, 255), stroke = 2, strokeColor = C.Outline, z = 8,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 18, 158, 86, 44, f.OldPrice, {
		font = F.Body, size = 24, color = Color3.fromRGB(255, 190, 200), stroke = 2, strokeColor = C.Outline, z = 8,
	})
	Kit.rect(body, 16, 178, 90, 4, C.Sale, 9, "Strike").Rotation = -8
	Kit.priceButton(body, 112, 150, 186, 58, f.Price, { color = C.Buy, font = F.Body, z = 8, onClick = function()
		promptProduct(f.ProductId)
	end })
	Kit.icon("chest", body, fw - 140, 148, 104, 8)
	Kit.icon("crown", body, fw - 92, 66, 112, 9)
	Kit.icon("gem", body, fw - 50, 160, 76, 10, C.Gem)
	Kit.tag(body, 306, 160, 116, 40, f.Save, { color = C.Sale, font = F.Body, size = 20, stroke = 2, rotation = -6, z = 12 })
end

-- side deals ------------------------------------------------------------
for i, d in CONFIG.SideDeals do
	local y = (i - 1) * 128
	local g, fw, fh = card(canvas, 656, y, CW - 656, 112, d.Color, 1, 20 + i, "Side" .. i)
	Kit.rays(g.face, 56, fh / 2, 8, 120, 16, Color3.new(1, 1, 1), 0.85, 4)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.icon(d.Icon, body, 56, fh / 2, 78, 8, C.Gem)
	Kit.text(body, 108, 4, fw - 116, 40, d.Title, {
		font = F.Title, size = 32, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.priceButton(body, 108, 44, 150, 42, d.Price, { font = F.Body, z = 8, onClick = function()
		promptPass(d.GamepassId)
	end })
	if d.Tag then
		Kit.tag(g.frame, -8, -10, 74, 30, d.Tag, { color = C.Sale, font = F.Body, size = 17, stroke = 2, rotation = -8, z = 12 })
	end
end

-- gamepasses ------------------------------------------------------------
Kit.sectionHeader(canvas, 0, 262, CW, "Gamepasses", { font = F.Body, pillW = 280, z = 1 })
local passW = (CW - 2 * 20) / 3
for i, p in CONFIG.Gamepasses do
	local x = (i - 1) * (passW + 20)
	local g, fw, fh = card(canvas, x, 322, passW, 204, p.Color, 1, 40 + i, "Pass" .. i)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.text(body, 14, 4, fw - 20, 42, p.Title, {
		font = F.Title, size = 32, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	-- faceted disc behind the icon
	Kit.octagon(body, 12, 52, 116, 116, 34, Kit.shade(p.Color, 0.35), 7)
	Kit.octagon(body, 20, 60, 100, 100, 29, Kit.shade(p.Color, 0.18), 7)
	Kit.icon(p.Icon, body, 70, 110, 82, 8, p.IconColor)
	local desc = Kit.text(body, 136, 50, fw - 146, 70, p.Desc, {
		font = F.Body, size = 20, wrapped = true, stroke = 2, strokeColor = C.Outline, z = 8,
	})
	desc.TextWrapped = true
	Kit.priceButton(body, 138, 124, fw - 152, 46, p.Price, { font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- gem tiers -------------------------------------------------------------
Kit.sectionHeader(canvas, 0, 546, CW, "Gems", { font = F.Body, pillW = 220, z = 1 })
local tierW = (CW - 3 * 16) / 4
local PILE = { -- gem offsets (x, y, size) per pile size, relative to pile centre
	[1] = { { 0, 0, 92 } },
	[3] = { { -34, 14, 64 }, { 34, 14, 64 }, { 0, -16, 74 } },
	[5] = { { -52, 22, 54 }, { 52, 22, 54 }, { -24, -10, 62 }, { 24, -10, 62 }, { 0, 26, 66 } },
	[8] = { { -62, 28, 48 }, { 62, 28, 48 }, { -40, -4, 54 }, { 40, -4, 54 }, { -18, 30, 56 }, { 18, 30, 56 }, { 0, -30, 62 }, { 0, 4, 64 } },
}
for i, t in CONFIG.GemTiers do
	local x = (i - 1) * (tierW + 16)
	local y = 612
	local g, fw, fh = card(canvas, x, y, tierW, 250, C.GemTierFace, 1, 60 + i, "Tier" .. i)
	Kit.rays(g.face, fw / 2, 80, 10, 160, 20, Color3.new(1, 1, 1), 0.86, 4)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	for _, gem in PILE[t.Gems] do
		Kit.icon("gem", body, fw / 2 + gem[1], 80 + gem[2], gem[3], 8, C.Gem)
	end
	-- amount pill
	Kit.octagon(body, 10, 146, fw - 20, 32, 8, Color3.fromRGB(16, 40, 70), 7)
	Kit.icon("gem", body, 30, 162, 22, 8, C.Gem)
	Kit.text(body, 40, 146, fw - 60, 32, t.Amount, { font = F.Body, size = 22, stroke = 2, strokeColor = C.Outline, z = 8 })
	Kit.priceButton(body, 8, 184, fw - 16, 44, t.Price, { font = F.Body, z = 8, onClick = function()
		promptProduct(t.ProductId)
	end })
	if t.Ribbon then
		Kit.tag(g.frame, tierW / 2 - 78, -14, 156, 32, t.Ribbon, {
			color = t.RibbonColor, font = F.Body, size = 18, stroke = 2, z = 12,
		})
	end
end

--------------------------------------------------------------------- open
selectTab("Featured")
uiScale.Scale = fitted * 0.85
TweenService:Create(uiScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
