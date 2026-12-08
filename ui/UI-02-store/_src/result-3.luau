--!strict
-- UI-02 result 3 - "Ember Forge II" gamepass / product store (low-poly, v2)
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Built only from Frames. Evolves UI-01 result 3: the LIMITED forge bundle is
-- the star (rainbow frame + title, fire face, glow, spinning rays, bobbing art,
-- live countdown); every gamepass is its own vivid color with glowing art;
-- the whole store animates while idle.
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
		Dim = Color3.fromRGB(20, 10, 6),
		Outline = Color3.fromRGB(26, 16, 12),
		PanelRim = Color3.fromRGB(64, 48, 42),
		PanelFace = Color3.fromRGB(42, 34, 32),
		TabIdle = Color3.fromRGB(70, 56, 50),
		TabText = Color3.fromRGB(214, 196, 186),
		Accent = Color3.fromRGB(255, 138, 43),
		Buy = Color3.fromRGB(98, 222, 66),
		Close = Color3.fromRGB(255, 72, 72),
		Sale = Color3.fromRGB(255, 59, 72),
		Gold = Color3.fromRGB(255, 196, 46),
		Line = Color3.fromRGB(86, 66, 58),
	},
	Featured = {
		Title = "FORGE BUNDLE",
		Subtitle = "Flame Sword + Auto Cash + 2,500 Coins",
		OldPrice = "1,299", Price = "599", Save = "SAVE 55%",
		EndsInSeconds = 5 * 3600 + 32 * 60 + 47,
		Color = Color3.fromRGB(236, 76, 38), ProductId = 0,
	},
	Gamepasses = {
		{ Title = "X2 SPEED", Desc = "Run twice as fast, forever!", Price = "149", Icon = "bolt", IconColor = Color3.fromRGB(255, 222, 70), Color = Color3.fromRGB(46, 128, 255), Id = 0 },
		{ Title = "LUCKY", Desc = "+50% rare drop chance!", Price = "249", Icon = "clover", IconColor = Color3.fromRGB(150, 245, 100), Color = Color3.fromRGB(36, 170, 88), Id = 0 },
		{ Title = "AUTO CASH", Desc = "Earn coins while you're away!", Price = "299", Icon = "cash", Color = Color3.fromRGB(236, 168, 20), Id = 0 },
		{ Title = "VIP", Desc = "Gold name tag + VIP-only area!", Price = "399", Icon = "crown", Color = Color3.fromRGB(150, 84, 255), Id = 0 },
		{ Title = "X2 DAMAGE", Desc = "Every swing hits 2x harder!", Price = "199", Icon = "sword", IconColor = Color3.fromRGB(220, 236, 255), Color = Color3.fromRGB(228, 52, 64), Id = 0 },
		{ Title = "PET SLOTS", Desc = "+3 pets equipped at once!", Price = "179", Icon = "egg", IconColor = Color3.fromRGB(40, 190, 180), Color = Color3.fromRGB(20, 168, 168), Id = 0 },
	},
	CoinTiers = {
		{ Amount = 5000, Price = "49", Coins = 1, Color = Color3.fromRGB(232, 120, 40), ProductId = 0 },
		{ Amount = 25000, Price = "199", Coins = 4, Ribbon = "GOOD VALUE", RibbonColor = Color3.fromRGB(47, 107, 255), Color = Color3.fromRGB(226, 84, 44), ProductId = 0 },
		{ Amount = 100000, Price = "599", Coins = 8, Ribbon = "BEST VALUE", RibbonColor = Color3.fromRGB(255, 77, 141), Color = Color3.fromRGB(200, 50, 70), ProductId = 0 },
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

local function card(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 14, outline = C.Outline, outlineW = 4, rim = Kit.shade(color, -0.3), rimW = 6,
		face = color, z = z, name = name, shadow = 6,
	})
	local fw, fh = w - 20, h - 20
	Kit.lowpoly(g.face, fw, fh, color, { cell = 64, seed = seed, z = z + 2, gradient = 0.22 })
	table.insert(entrance, g.frame)
	return g, fw, fh
end

local function header(parent: Instance, y: number, w: number, text: string, pillW: number)
	return Kit.sectionHeader(parent, 0, y, w, text, {
		font = F.Title, size = 24, pillW = pillW, z = 1, lineColor = C.Line, rim = C.PanelRim,
		face = Color3.fromRGB(78, 60, 52), outline = C.Outline,
	})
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

-- panel
Kit.gem(store, 0, 30, W, H - 30, {
	cut = 22, outline = C.Outline, outlineW = 5, rim = C.PanelRim, rimW = 8, face = C.PanelFace,
	faceLight = Kit.shade(C.PanelFace, 0.03), facetA = 0.55, facetB = 0.3, z = 1, name = "Panel", shadow = 8,
})

-- title
Kit.text(store, 22, -6, 220, 70, "SHOP", {
	font = F.Title, size = 62, color = Color3.new(1, 1, 1), stroke = 4, strokeColor = C.Outline, z = 12,
	alignX = Enum.TextXAlignment.Left, name = "Title",
})

-- currency (counts up on open)
local cur = Kit.gem(store, 640, 6, 222, 52, {
	cut = 12, outline = C.Outline, outlineW = 4, rim = C.PanelRim, rimW = 4, face = Color3.fromRGB(56, 44, 40),
	z = 10, name = "Currency", shadow = 4,
})
local coin = Kit.icon("coin", cur.frame, 30, 26, 34, 14)
Kit.pulse(coin, 0.92, 1.08, 1.6)
local amount = Kit.text(cur.frame, 54, 0, 120, 52, "0", {
	font = F.Body, size = 24, color = Color3.new(1, 1, 1), stroke = 2, strokeColor = C.Outline, z = 14,
	alignX = Enum.TextXAlignment.Left, name = "Amount",
})
Kit.countUp(amount, CONFIG.PlayerCoins, 0.9, 0.25)

local scroller -- forward
local SECTION_Y = { Featured = 0, Passes = 276, Boosts = 442, Coins = 828 }

-- left tab column with one sliding orange highlight
local tabCol = Kit.holder(store, 26, 96, 184, 4 * 76, 10, "Tabs")
local activePill = Kit.button(tabCol, 0, 0, 184, 64, { color = C.Accent, outline = C.Outline, cut = 10, z = 2, name = "ActivePill" })
activePill.hit.Visible = false
local tabs = {}
local TAB_SLIDE = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local function selectTab(name: string, instant: boolean?)
	for tabName, t in tabs do
		local active = tabName == name
		TweenService:Create(t.label, TweenInfo.new(0.2), { TextColor3 = active and Color3.new(1, 1, 1) or C.TabText }):Play()
		if active then
			if instant then
				activePill.root.Position = UDim2.fromOffset(0, t.y)
			else
				TweenService:Create(activePill.root, TAB_SLIDE, { Position = UDim2.fromOffset(0, t.y) }):Play()
			end
		end
	end
	if scroller and not instant then
		TweenService:Create(scroller, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			CanvasPosition = Vector2.new(0, SECTION_Y[name]),
		}):Play()
	end
end
for i, info in { { "Featured", "chest" }, { "Passes", "crown" }, { "Boosts", "bolt" }, { "Coins", "coin" } } do
	local name, icon = info[1], info[2]
	local y = (i - 1) * 76
	Kit.gem(tabCol, 0, y, 184, 64, {
		cut = 10, outline = C.Outline, outlineW = 3, rim = Kit.shade(C.TabIdle, -0.25), rimW = 3, face = C.TabIdle,
		faceLight = Kit.shade(C.TabIdle, 0.06), z = 1, name = name .. "Idle", shadow = 4,
	})
	local ic = Kit.icon(icon, tabCol, 36, y + 32, 34, 10, Color3.fromRGB(255, 214, 60))
	local label = Kit.text(tabCol, 62, y, 116, 64, name:upper(), {
		font = F.Title, size = 22, color = C.TabText, stroke = 2, strokeColor = C.Outline, z = 12,
		alignX = Enum.TextXAlignment.Left,
	})
	local hit = Kit.new("TextButton", {
		Name = name .. "Tab", Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(184, 64),
		BackgroundTransparency = 1, Text = "", ZIndex = 20,
	}, tabCol)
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
	tabs[name] = { label = label, y = y }
end

-- close
Kit.button(store, 886, 2, 66, 62, {
	color = C.Close, outline = C.Outline, text = "X", font = F.Title, textSize = 40, stroke = 3, cut = 12, z = 15,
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
	Name = "Content", Position = UDim2.fromOffset(226, 84), Size = UDim2.fromOffset(714, 498),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 1150),
	ScrollBarThickness = 8, ScrollBarImageColor3 = C.Accent, ScrollBarImageTransparency = 0.2,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 5,
}, store)
local CW = 690
local canvas = Kit.holder(scroller, 4, 16, CW, 1130, 1, "Canvas")

-- LIMITED forge bundle: rainbow frame + title, fire face, rays, glow, bobbing art
do
	local f = CONFIG.Featured
	local FW, FH = CW, 246
	local g, fw, fh = card(canvas, 0, 0, FW, FH, f.Color, 2, 7, "Featured")
	Kit.rainbowFrame(g.frame, -9, -9, FW + 18, FH + 18, 22, 0)
	Kit.spinRays(g.face, fw - 150, fh / 2, 14, 300, 30, Color3.fromRGB(255, 236, 180), 0.84, 4, 8)
	Kit.glow(g.face, fw - 150, fh / 2 + 4, 118, Color3.fromRGB(255, 214, 110), 5, 4)
	Kit.shine(g.face, fw, fh, 4.5, 1.2, 60)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 8, "Body")
	local limited = Kit.tag(body, 16, 14, 132, 32, "LIMITED!", {
		color = C.Sale, font = F.Title, size = 20, stroke = 2, rotation = -5, z = 12,
	})
	Kit.pulse(limited, 0.94, 1.07, 1.1)
	local t = Kit.text(body, 18, 50, 400, 58, f.Title, {
		font = F.Title, size = 50, stroke = 4, strokeColor = C.Outline, z = 10, alignX = Enum.TextXAlignment.Left,
	})
	Kit.rainbowText(t, 0.22)
	Kit.text(body, 18, 104, 400, 26, f.Subtitle, {
		font = F.Body, size = 18, color = Color3.fromRGB(255, 240, 225), stroke = 2, strokeColor = C.Outline, z = 10,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 18, 136, 190, 28, 8, Color3.fromRGB(70, 20, 10), 9)
	local timer = Kit.text(body, 18, 136, 190, 28, "Ends in " .. clock(f.EndsInSeconds), {
		font = F.Body, size = 17, color = Color3.fromRGB(255, 225, 120), z = 10, name = "Countdown",
	})
	local left = f.EndsInSeconds
	Kit.anim.add(function(_, dt)
		left -= dt
		timer.Text = "Ends in " .. clock(left)
	end)
	Kit.text(body, 16, 174, 86, 44, f.OldPrice, {
		font = F.Body, size = 24, color = Color3.fromRGB(255, 205, 190), stroke = 2, strokeColor = C.Outline, z = 10,
	})
	Kit.rect(body, 14, 194, 90, 4, Color3.fromRGB(40, 10, 10), 11, "Strike").Rotation = -8
	Kit.priceButton(body, 110, 168, 180, 56, f.Price, { color = C.Buy, font = F.Body, z = 10, shinePeriod = 2.6, onClick = function()
		promptProduct(f.ProductId)
	end })
	local save = Kit.tag(body, 298, 176, 116, 38, f.Save, { color = C.Gold, font = F.Title, size = 19, stroke = 2, rotation = -6, z = 14, textColor = Color3.new(1, 1, 1) })
	Kit.pulse(save, 0.94, 1.08, 0.9, 0.3)
	local chest = Kit.icon("chest", body, fw - 196, 158, 100, 10)
	local sword = Kit.icon("sword", body, fw - 128, 96, 150, 11, Color3.fromRGB(230, 240, 255))
	local coinA = Kit.icon("coin", body, fw - 64, 168, 66, 12)
	local coinB = Kit.icon("coin", body, fw - 40, 54, 46, 12)
	Kit.bob(sword, 7, 2.4)
	Kit.bob(chest, 4, 2.4, 0.33)
	Kit.bob(coinA, 5, 2.0, 0.66)
	Kit.bob(coinB, 6, 1.8, 0.15)
end

-- gamepasses: 2-column grid, each card its own vivid color with glowing art
header(canvas, SECTION_Y.Passes - 4, CW, "GAMEPASSES", 260)
local passW, passH = (CW - 16) / 2, 150
for i, p in CONFIG.Gamepasses do
	local col, row = (i - 1) % 2, (i - 1) // 2
	local x, y = col * (passW + 16), SECTION_Y.Passes + 56 + row * (passH + 16)
	local g, fw, fh = card(canvas, x, y, passW, passH, p.Color, 1, 30 + i, "Pass" .. i)
	Kit.spinRays(g.face, 58, fh / 2, 10, 130, 18, Color3.new(1, 1, 1), 0.86, 4, 8 + i)
	Kit.glow(g.face, 58, fh / 2, 52, Kit.shade(p.Color, 0.55), 5, 3)
	Kit.shine(g.face, fw, fh, 5, i * 0.9, 36)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local ic = Kit.icon(p.Icon, body, 58, fh / 2, 84, 8, p.IconColor)
	Kit.bob(ic, 5, 2.2, i * 0.17)
	Kit.text(body, 120, 4, fw - 128, 34, p.Title, {
		font = F.Title, size = 28, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	local d = Kit.text(body, 120, 36, fw - 128, 42, p.Desc, {
		font = F.Body, size = 16, stroke = 2, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
		alignY = Enum.TextYAlignment.Top,
	})
	d.TextWrapped = true
	Kit.priceButton(body, 120, 82, 150, 42, p.Price, { font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- coin tiers: growing piles, pulsing value ribbons
header(canvas, SECTION_Y.Coins - 4, CW, "COINS", 200)
local tierW = (CW - 2 * 16) / 3
local PILE = {
	[1] = { { 0, 0, 86 } },
	[4] = { { -34, 16, 62 }, { 34, 16, 62 }, { -16, -18, 62 }, { 22, -14, 58 } },
	[8] = { { -60, 24, 50 }, { 60, 24, 50 }, { -30, 26, 56 }, { 30, 26, 56 }, { 0, 30, 58 }, { -30, -10, 54 }, { 30, -10, 54 }, { 0, -24, 60 } },
}
for i, t in CONFIG.CoinTiers do
	local x = (i - 1) * (tierW + 16)
	local g, fw, fh = card(canvas, x, SECTION_Y.Coins + 62, tierW, 240, t.Color, 1, 60 + i, "Tier" .. i)
	Kit.spinRays(g.face, fw / 2, 78, 10, 160, 22, Color3.fromRGB(255, 240, 190), 0.85, 4, 7)
	Kit.glow(g.face, fw / 2, 78, 56 + i * 8, Color3.fromRGB(255, 220, 120), 5, 3)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local pile = Kit.holder(body, 0, 0, fw, 140, 8, "Pile")
	for _, c in PILE[t.Coins] do
		Kit.icon("coin", pile, fw / 2 + c[1], 78 + c[2], c[3], 8)
	end
	Kit.bob(pile, 4, 2.6, i * 0.2)
	Kit.octagon(body, 10, 140, fw - 20, 32, 8, Color3.fromRGB(50, 18, 12), 7)
	Kit.icon("coin", body, 30, 156, 22, 8)
	local amt = Kit.text(body, 40, 140, fw - 60, 32, "+0", { font = F.Body, size = 21, stroke = 2, strokeColor = C.Outline, z = 8 })
	Kit.countUp(amt, t.Amount, 0.8, 0.3 + i * 0.08, "+")
	Kit.priceButton(body, 8, 178, fw - 16, 42, t.Price, { font = F.Body, z = 8, onClick = function()
		promptProduct(t.ProductId)
	end })
	if t.Ribbon then
		local rib = Kit.tag(g.frame, tierW / 2 - 76, -14, 152, 32, t.Ribbon, {
			color = t.RibbonColor, font = F.Title, size = 18, stroke = 2, z = 14,
		})
		Kit.pulse(rib, 0.96, 1.05, 1.4, i * 0.2)
	end
end

--------------------------------------------------------------------- open
selectTab("Featured", true)
uiScale.Scale = fitted * 0.7
TweenService:Create(uiScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.45 }):Play()
Kit.stagger(entrance, 0.045, 0.12)
