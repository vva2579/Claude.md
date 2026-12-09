--!strict
-- UI-03 result 3 - "Prism Side" gamepass / product store (low-poly, kit v3)
-- UI-02 r1's no-panel layout (L6/F6) with UI-02 r3's sliding side tabs (F7):
-- a left tab column, a rainbow-framed special deal, glowing bundles, colored
-- passes and gem tiers. Violet lead, Fredoka One.
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Built only from Frames. Follows the UI-01 lessons: the special deal is the
-- star (rainbow frame, glow, spinning rays, countdown), every pass has its
-- own color and art, and the whole store animates while idle.
-- Replace the 0 ids in CONFIG with your real gamepass / developer product ids.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

--#include LowPolyKit

local player = Players.LocalPlayer

--------------------------------------------------------------------- CONFIG
local CONFIG = {
	DesignSize = Vector2.new(1060, 600),
	ScreenMargin = 0.94,
	Fonts = {
		Title = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
		Body = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
	},
	Colors = {
		Dim = Color3.fromRGB(24, 8, 40),
		Outline = Color3.fromRGB(28, 12, 48),
		Bar = Color3.fromRGB(96, 46, 168),
		BarRim = Color3.fromRGB(64, 28, 118),
		TabIdle = Color3.fromRGB(222, 200, 255),
		TabActive = Color3.fromRGB(255, 92, 200),
		Buy = Color3.fromRGB(98, 222, 66),
		Close = Color3.fromRGB(255, 72, 88),
		Sale = Color3.fromRGB(255, 59, 92),
		Gem = Color3.fromRGB(205, 92, 255),
	},
	Featured = {
		Title = "Mega Starter Pack",
		Subtitle = "VIP + x2 Coins + 10,000 Gems + Golden Pet",
		OldPrice = "1,999", Price = "799", Save = "SAVE 60%",
		EndsInSeconds = 2 * 3600 + 14 * 60 + 9,
		Color = Color3.fromRGB(140, 60, 235), ProductId = 0,
	},
	Bundles = {
		{ Title = "Starter", Sub = "Pet + 2,000 Gems", Price = "199", Ribbon = "Popular", Color = Color3.fromRGB(28, 176, 170), Glow = Color3.fromRGB(150, 255, 240), Icons = { "egg", "gem" }, ProductId = 0 },
		{ Title = "Treasure", Sub = "Chest + 6,000 Gems", Price = "449", Ribbon = "Best Value", Color = Color3.fromRGB(236, 150, 30), Glow = Color3.fromRGB(255, 230, 120), Icons = { "chest", "coin" }, ProductId = 0 },
		{ Title = "Hero", Sub = "Sword + Shield + Egg", Price = "649", Ribbon = "New", Color = Color3.fromRGB(232, 70, 150), Glow = Color3.fromRGB(255, 170, 220), Icons = { "sword", "shield" }, ProductId = 0 },
	},
	SideDeals = {
		{ Title = "Daily Deal", Sub = "x3 Lucky Potions", Price = "99", OldPrice = "199", Icon = "potion", IconColor = Color3.fromRGB(255, 95, 160), Color = Color3.fromRGB(255, 122, 60), ProductId = 0, Timer = 9 * 3600 + 41 * 60 },
		{ Title = "VIP Pass", Sub = "Chat tag + VIP area", Price = "349", Icon = "crown", Color = Color3.fromRGB(46, 132, 255), GamepassId = 0 },
	},
	Gamepasses = {
		{ Title = "x2 Speed", Desc = "Run twice as fast, forever!", Price = "149", Icon = "bolt", IconColor = Color3.fromRGB(255, 220, 70), Color = Color3.fromRGB(36, 170, 255), Id = 0 },
		{ Title = "Lucky", Desc = "+50% chance for rare drops!", Price = "249", Icon = "clover", IconColor = Color3.fromRGB(120, 240, 90), Color = Color3.fromRGB(40, 190, 110), Id = 0 },
		{ Title = "Auto Cash", Desc = "Collect cash while you're away!", Price = "299", Icon = "cash", Color = Color3.fromRGB(255, 150, 40), Id = 0 },
	},
	GemTiers = {
		{ Amount = 500, Price = "49", Gems = 1, ProductId = 0 },
		{ Amount = 1200, Price = "99", Gems = 3, Ribbon = "Good Value", RibbonColor = Color3.fromRGB(47, 107, 255), ProductId = 0 },
		{ Amount = 3000, Price = "199", Gems = 5, Ribbon = "Great Value", RibbonColor = Color3.fromRGB(255, 154, 31), ProductId = 0 },
		{ Amount = 8000, Price = "449", Gems = 8, Ribbon = "Most Value", RibbonColor = Color3.fromRGB(255, 77, 141), ProductId = 0 },
	},
	GemTierColors = { Color3.fromRGB(40, 150, 230), Color3.fromRGB(70, 110, 245), Color3.fromRGB(140, 80, 240), Color3.fromRGB(220, 70, 200) },
	PlayerGems = 1250,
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

-- Outlined low-poly card with drop shadow and bevel; returns gem + face size.
local function card(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 14, outline = C.Outline, outlineW = 4, rim = Kit.shade(color, -0.28), rimW = 6,
		face = color, z = z, name = name, shadow = 6,
	})
	local fw, fh = w - 20, h - 20
	Kit.lowpoly(g.face, fw, fh, color, { cut = 70, cell = 70, seed = seed, z = z + 2, gradient = 0.2 })
	table.insert(entrance, g.frame)
	return g, fw, fh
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

--------------------------------------------------------------------- top bar
Kit.text(store, 6, 0, 200, 72, "Shop", {
	font = F.Title, size = 60, color = Color3.new(1, 1, 1), stroke = 4, strokeColor = C.Outline, z = 5,
	alignX = Enum.TextXAlignment.Left, name = "Title",
})

local scroller -- forward
local SECTION_Y = { Featured = 0, Bundles = 292, Passes = 600, Gems = 900 }
local SIDE_W = 190
local tabs = Kit.sideTabs(store, 0, 92, SIDE_W, {
	{ "Featured", "chest" }, { "Bundles", "crown" }, { "Passes", "bolt" }, { "Gems", "gem" },
}, {
	font = F.Body, active = C.TabActive, idle = Color3.fromRGB(104, 50, 178), idleText = C.TabIdle,
	outline = C.Outline, z = 4, tabH = 58, gap = 14, iconColor = Color3.fromRGB(255, 220, 70),
	onSelect = function(name)
		if scroller then
			TweenService:Create(scroller, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				CanvasPosition = Vector2.new(0, SECTION_Y[name]),
			}):Play()
		end
	end,
})

-- currency (counts up on open)
local cur = Kit.gem(store, W - 324, 10, 238, 54, {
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
	name = "AddGems", onClick = function()
		tabs.select("Gems")
	end,
})

-- close
Kit.button(store, W - 70, 4, 66, 64, {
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
local CX = SIDE_W + 20
scroller = Kit.new("ScrollingFrame", {
	Name = "Content", Position = UDim2.fromOffset(CX, 84), Size = UDim2.fromOffset(W - CX, H - 84),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 1220),
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.4,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2,
}, store)
local CW = W - CX - 22
local canvas = Kit.holder(scroller, 10, 18, CW, 1190, 1, "Canvas")
local PILL = { font = F.Body, z = 1, face = Color3.fromRGB(110, 54, 190), rim = Color3.fromRGB(70, 30, 128), outline = C.Outline, lineColor = Color3.fromRGB(120, 80, 190) }
local function pill(y: number, text: string, w: number)
	local o = table.clone(PILL)
	o.pillW = w
	Kit.sectionHeader(canvas, 0, y, CW, text, o)
end

-- featured special deal: full content width, rainbow ring, glow, rays, countdown
do
	local f = CONFIG.Featured
	local FW, FH = CW, 262
	local g, fw, fh = card(canvas, 0, 0, FW, FH, f.Color, 2, 3, "Featured")
	Kit.rainbowFrame(g.frame, -9, -9, FW + 18, FH + 18, 22, 0)
	Kit.spinRays(g.face, fw - 150, fh / 2, 14, 320, 30, Color3.new(1, 1, 1), 0.86, 4, 8)
	Kit.glow(g.face, fw - 150, fh / 2 + 6, 130, Color3.fromRGB(255, 220, 120), 5, 4)
	Kit.shine(g.face, fw, fh, 4.5, 1.2, 60)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 8, "Body")
	local limited = Kit.tag(body, 18, 14, 150, 32, "LIMITED TIME", { color = C.Sale, font = F.Body, size = 18, stroke = 2, z = 10 })
	Kit.pulse(limited, 0.95, 1.06, 1.2)
	local t = Kit.text(body, 18, 50, 460, 64, f.Title, {
		font = F.Title, size = 50, stroke = 4, strokeColor = C.Outline, z = 10, alignX = Enum.TextXAlignment.Left,
	})
	Kit.rainbowText(t, 0.22)
	Kit.text(body, 18, 108, 460, 26, f.Subtitle, {
		font = F.Body, size = 19, color = Color3.fromRGB(240, 233, 255), stroke = 2, strokeColor = C.Outline, z = 10,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 18, 140, 196, 30, 8, Color3.fromRGB(40, 14, 80), 9)
	local timer = Kit.text(body, 18, 140, 196, 30, "Ends in " .. clock(f.EndsInSeconds), {
		font = F.Body, size = 18, color = Color3.fromRGB(255, 225, 120), z = 10, name = "Countdown",
	})
	local left = f.EndsInSeconds
	Kit.anim.add(function(_, dt)
		left -= dt
		timer.Text = "Ends in " .. clock(left)
	end)
	Kit.text(body, 18, 184, 86, 44, f.OldPrice, {
		font = F.Body, size = 24, color = Color3.fromRGB(255, 190, 200), stroke = 2, strokeColor = C.Outline, z = 10,
	})
	Kit.rect(body, 16, 204, 90, 4, C.Sale, 11, "Strike").Rotation = -8
	Kit.priceButton(body, 112, 176, 186, 58, f.Price, { color = C.Buy, font = F.Body, z = 10, shinePeriod = 2.6, onClick = function()
		promptProduct(f.ProductId)
	end })
	local save = Kit.tag(body, 306, 186, 120, 40, f.Save, { color = C.Sale, font = F.Body, size = 20, stroke = 2, rotation = -6, z = 14 })
	Kit.pulse(save, 0.94, 1.08, 0.9, 0.3)
	local chest = Kit.icon("chest", body, fw - 210, 164, 110, 10)
	local crown = Kit.icon("crown", body, fw - 140, 74, 136, 11)
	local gem = Kit.icon("gem", body, fw - 70, 170, 86, 12, C.Gem)
	Kit.bob(crown, 6, 2.4)
	Kit.bob(chest, 4, 2.4, 0.33)
	Kit.bob(gem, 5, 2.4, 0.66)
end

-- bundles: three glowing bundle cards
pill(SECTION_Y.Bundles - 10, "Bundles", 240)
local bW = (CW - 2 * 18) / 3
for i, b in CONFIG.Bundles do
	local x = (i - 1) * (bW + 18)
	local g, fw, fh = card(canvas, x, SECTION_Y.Bundles + 56, bW, 236, b.Color, 1, 80 + i, "Bundle" .. i)
	Kit.spinRays(g.face, fw / 2, 78, 10, 170, 22, Color3.new(1, 1, 1), 0.85, 4, 8 + i)
	local glow = Kit.glow(g.face, fw / 2, 78, 76, b.Glow, 5, 5)
	Kit.pulse(glow, 0.9, 1.08, 2, i * 0.3)
	Kit.shine(g.face, fw, fh, 5.5, i * 1.1, 40)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local art = Kit.holder(body, 0, -6, fw, 150, 8, "Art")
	Kit.icon(b.Icons[1], art, fw / 2 - 26, 80, 92, 8, C.Gem)
	Kit.icon(b.Icons[2], art, fw / 2 + 36, 98, 62, 9, Color3.fromRGB(60, 170, 255))
	Kit.bob(art, 5, 2.3, i * 0.3)
	Kit.text(body, 10, 122, fw - 20, 30, b.Title, { font = F.Title, size = 26, stroke = 3, strokeColor = C.Outline, z = 9 })
	Kit.text(body, 10, 150, fw - 20, 20, b.Sub, { font = F.Body, size = 15, color = Color3.fromRGB(255, 248, 235), stroke = 2, strokeColor = C.Outline, z = 9 })
	Kit.priceButton(body, 14, 176, fw - 28, 36, b.Price, { font = F.Body, z = 9, onClick = function()
		promptProduct(b.ProductId)
	end })
	local rib = Kit.tag(g.frame, bW / 2 - 70, -14, 140, 30, b.Ribbon, { color = Kit.shade(b.Color, -0.1), font = F.Body, size = 17, stroke = 2, z = 14 })
	Kit.pulse(rib, 0.96, 1.05, 1.4, i * 0.2)
end

-- gamepasses: own color each, glow + spinning rays behind bobbing art
pill(SECTION_Y.Passes - 10, "Gamepasses", 280)
local passW = (CW - 2 * 18) / 3
for i, p in CONFIG.Gamepasses do
	local x = (i - 1) * (passW + 18)
	local g, fw, fh = card(canvas, x, SECTION_Y.Passes + 50, passW, 236, p.Color, 1, 40 + i, "Pass" .. i)
	Kit.spinRays(g.face, fw / 2, 92, 10, 150, 20, Color3.new(1, 1, 1), 0.86, 4, 9 + i * 2)
	Kit.glow(g.face, fw / 2, 92, 62, Kit.shade(p.Color, 0.55), 5, 3)
	Kit.shine(g.face, fw, fh, 5, i * 1.3, 40)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.text(body, 12, 2, fw - 24, 38, p.Title, {
		font = F.Title, size = 28, stroke = 3, strokeColor = C.Outline, z = 8,
	})
	local ic = Kit.icon(p.Icon, body, fw / 2, 90, 84, 8, p.IconColor)
	Kit.bob(ic, 5, 2.2, i * 0.25)
	Kit.text(body, 10, 132, fw - 20, 40, p.Desc, {
		font = F.Body, size = 16, wrapped = true, stroke = 2, strokeColor = C.Outline, z = 8,
	}).TextWrapped = true
	Kit.priceButton(body, 14, 174, fw - 28, 42, p.Price, { font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- gem tiers: color steps up with value
pill(SECTION_Y.Gems - 10, "Gems", 220)
local tierW = (CW - 3 * 14) / 4
local PILE = {
	[1] = { { 0, 0, 80 } },
	[3] = { { -30, 12, 56 }, { 30, 12, 56 }, { 0, -14, 64 } },
	[5] = { { -44, 20, 46 }, { 44, 20, 46 }, { -20, -8, 54 }, { 20, -8, 54 }, { 0, 22, 56 } },
	[8] = { { -52, 24, 40 }, { 52, 24, 40 }, { -34, -4, 46 }, { 34, -4, 46 }, { -15, 26, 48 }, { 15, 26, 48 }, { 0, -26, 52 }, { 0, 4, 54 } },
}
for i, t in CONFIG.GemTiers do
	local x = (i - 1) * (tierW + 14)
	local color = CONFIG.GemTierColors[i]
	local g, fw, fh = card(canvas, x, SECTION_Y.Gems + 62, tierW, 240, color, 1, 60 + i, "Tier" .. i)
	Kit.spinRays(g.face, fw / 2, 76, 10, 160, 20, Color3.new(1, 1, 1), 0.86, 4, 7)
	Kit.glow(g.face, fw / 2, 76, 50 + i * 6, Color3.fromRGB(255, 200, 255), 5, 3)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local pileF = Kit.holder(body, 0, 0, fw, 130, 8, "Pile")
	for _, gem in PILE[t.Gems] do
		Kit.icon("gem", pileF, fw / 2 + gem[1], 76 + gem[2], gem[3], 8, C.Gem)
	end
	Kit.bob(pileF, 4, 2.6, i * 0.2)
	Kit.octagon(body, 8, 138, fw - 16, 30, 8, Color3.fromRGB(30, 14, 60), 7)
	Kit.icon("gem", body, 24, 153, 20, 8, C.Gem)
	local amt = Kit.text(body, 34, 138, fw - 50, 30, "+0", { font = F.Body, size = 20, stroke = 2, strokeColor = C.Outline, z = 8 })
	Kit.countUp(amt, t.Amount, 0.8, 0.3 + i * 0.08, "+")
	Kit.priceButton(body, 6, 174, fw - 12, 42, t.Price, { font = F.Body, z = 8, onClick = function()
		promptProduct(t.ProductId)
	end })
	if t.Ribbon then
		local rib = Kit.tag(g.frame, tierW / 2 - 66, -14, 132, 30, t.Ribbon, {
			color = t.RibbonColor, font = F.Body, size = 16, stroke = 2, z = 14,
		})
		Kit.pulse(rib, 0.96, 1.05, 1.4, i * 0.2)
	end
end

--------------------------------------------------------------------- open
tabs.select("Featured", true)
uiScale.Scale = fitted * 0.7
TweenService:Create(uiScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.45 }):Play()
Kit.stagger(entrance, 0.045, 0.12)
