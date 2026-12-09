--!strict
-- UI-03 result 1 - "Prism Deals II" gamepass / product store (low-poly, kit v3)
-- Refines UI-02 r1 (L6/F6): violet chrome instead of indigo, click bursts on
-- every price button, bigger special-deal art.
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
	DesignSize = Vector2.new(1000, 600),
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
local title = Kit.text(store, 0, 0, 180, 72, "Shop", {
	font = F.Title, size = 60, color = Color3.new(1, 1, 1), stroke = 4, strokeColor = C.Outline, z = 5,
	alignX = Enum.TextXAlignment.Left, name = "Title",
})

local scroller -- forward
local SECTION_Y = { Featured = 0, Passes = 282, Gems = 586 }
local tabBar = Kit.gem(store, 184, 8, 440, 58, {
	cut = 12, outline = C.Outline, outlineW = 4, rim = C.BarRim, rimW = 4, face = C.Bar,
	faceLight = Kit.shade(C.Bar, 0.05), z = 2, name = "Tabs", shadow = 4,
})
-- one active pill that slides between tabs
local activePill = Kit.button(tabBar.frame, 12, 9, 136, 40, { color = C.TabActive, outline = C.Outline, cut = 8, z = 6, name = "ActivePill" })
activePill.hit.Visible = false
local tabs = {}
local TAB_SLIDE = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local function selectTab(name: string, instant: boolean?)
	for tabName, t in tabs do
		local active = tabName == name
		TweenService:Create(t.label, TweenInfo.new(0.2), { TextColor3 = active and Color3.new(1, 1, 1) or C.TabIdle }):Play()
		if active then
			if instant then
				activePill.root.Position = UDim2.fromOffset(t.x, 9)
			else
				TweenService:Create(activePill.root, TAB_SLIDE, { Position = UDim2.fromOffset(t.x, 9) }):Play()
			end
		end
	end
	if scroller and not instant then
		TweenService:Create(scroller, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			CanvasPosition = Vector2.new(0, SECTION_Y[name]),
		}):Play()
	end
end
for i, info in { { "Featured", "chest" }, { "Passes", "crown" }, { "Gems", "gem" } } do
	local name, icon = info[1], info[2]
	local x = 12 + (i - 1) * 140
	local ic = Kit.icon(icon, tabBar.frame, x + 24, 29, 26, 14, C.Gem)
	local label = Kit.text(tabBar.frame, x + 40, 9, 92, 40, name, {
		font = F.Body, size = 20, color = C.TabIdle, stroke = 2, strokeColor = C.Outline, z = 14,
		alignX = Enum.TextXAlignment.Left,
	})
	local hit = Kit.new("TextButton", {
		Name = name .. "Tab", Position = UDim2.fromOffset(x, 9), Size = UDim2.fromOffset(136, 40),
		BackgroundTransparency = 1, Text = "", ZIndex = 20,
	}, tabBar.frame)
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

-- currency (counts up on open)
local cur = Kit.gem(store, 676, 10, 238, 54, {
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
	name = "AddGemsTab", onClick = function()
		selectTab("Gems")
	end,
})

-- close
Kit.button(store, 930, 4, 66, 64, {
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
scroller = Kit.new("ScrollingFrame", {
	Name = "Content", Position = UDim2.fromOffset(0, 84), Size = UDim2.fromOffset(W, H - 84),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 960),
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.4,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2,
}, store)
local CW = W - 20
local canvas = Kit.holder(scroller, 0, 18, CW, 930, 1, "Canvas")

-- featured special deal: rainbow ring, glow, spinning rays, bobbing art, countdown
do
	local f = CONFIG.Featured
	local FW, FH = 640, 264
	local g, fw, fh = card(canvas, 0, 0, FW, FH, f.Color, 2, 3, "Featured")
	-- rainbow ring lives inside the card so it scales in with it
	Kit.rainbowFrame(g.frame, -9, -9, FW + 18, FH + 18, 22, 0)
	Kit.spinRays(g.face, fw - 120, fh / 2, 14, 300, 30, Color3.new(1, 1, 1), 0.86, 4, 8)
	Kit.glow(g.face, fw - 120, fh / 2 + 6, 120, Color3.fromRGB(255, 220, 120), 5, 4)
	Kit.shine(g.face, fw, fh, 4.5, 1.2, 60)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 8, "Body")
	local limited = Kit.tag(body, 18, 14, 150, 32, "LIMITED TIME", { color = C.Sale, font = F.Body, size = 18, stroke = 2, z = 10 })
	Kit.pulse(limited, 0.95, 1.06, 1.2)
	local t = Kit.text(body, 18, 50, 420, 64, f.Title, {
		font = F.Title, size = 48, stroke = 4, strokeColor = C.Outline, z = 10, alignX = Enum.TextXAlignment.Left,
	})
	Kit.rainbowText(t, 0.22)
	Kit.text(body, 18, 108, 420, 26, f.Subtitle, {
		font = F.Body, size = 19, color = Color3.fromRGB(240, 233, 255), stroke = 2, strokeColor = C.Outline, z = 10,
		alignX = Enum.TextXAlignment.Left,
	})
	-- countdown chip
	Kit.octagon(body, 18, 140, 196, 30, 8, Color3.fromRGB(30, 16, 70), 9)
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
	local chest = Kit.icon("chest", body, fw - 170, 160, 104, 10)
	local crown = Kit.icon("crown", body, fw - 110, 72, 132, 11)
	local gem = Kit.icon("gem", body, fw - 52, 168, 80, 12, C.Gem)
	Kit.bob(crown, 6, 2.4)
	Kit.bob(chest, 4, 2.4, 0.33)
	Kit.bob(gem, 5, 2.4, 0.66)
end

-- side deals: each its own color, glowing bobbing icon
for i, d in CONFIG.SideDeals do
	local y = (i - 1) * 136
	local g, fw, fh = card(canvas, 656, y, CW - 656, 124, d.Color, 1, 20 + i, "Side" .. i)
	Kit.spinRays(g.face, 56, fh / 2, 8, 130, 18, Color3.new(1, 1, 1), 0.85, 4, -12)
	Kit.glow(g.face, 56, fh / 2, 50, Kit.shade(d.Color, 0.5), 5, 3)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local ic = Kit.icon(d.Icon, body, 56, fh / 2, 76, 8, d.IconColor or C.Gem)
	Kit.bob(ic, 4, 2, i * 0.3)
	Kit.text(body, 108, 2, fw - 116, 36, d.Title, {
		font = F.Title, size = 28, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	if d.Timer then
		Kit.octagon(body, 12, fh - 28, 88, 24, 6, Color3.fromRGB(70, 24, 10), 9)
		local chip = Kit.text(body, 12, fh - 28, 88, 24, clock(d.Timer), {
			font = F.Body, size = 15, color = Color3.fromRGB(255, 230, 140), z = 10, name = "Timer",
		})
		local left = d.Timer
		Kit.anim.add(function(_, dt)
			left -= dt
			chip.Text = clock(left)
		end)
	end
	local sub = Kit.text(body, 108, 32, fw - 116, 22, d.Sub, {
		font = F.Body, size = 16, color = Color3.fromRGB(255, 245, 230), stroke = 2, strokeColor = C.Outline, z = 8,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.priceButton(body, 108, 58, 150, 42, d.Price, { font = F.Body, z = 8, onClick = function()
		if d.GamepassId then promptPass(d.GamepassId) else promptProduct(d.ProductId) end
	end })
	if d.OldPrice then
		Kit.text(body, 262, 58, 50, 42, d.OldPrice, { font = F.Body, size = 18, color = Color3.fromRGB(255, 225, 225), stroke = 2, strokeColor = C.Outline, z = 8 })
		Kit.rect(body, 262, 78, 46, 3, C.Sale, 9, "Strike").Rotation = -10
		local tag = Kit.tag(g.frame, -8, -12, 84, 30, "-50%", { color = C.Sale, font = F.Body, size = 18, stroke = 2, rotation = -8, z = 14 })
		Kit.pulse(tag, 0.94, 1.08, 1.0)
	end
end

-- gamepasses: own color each, glow + spinning rays behind bobbing art
Kit.sectionHeader(canvas, 0, SECTION_Y.Passes - 10, CW, "Gamepasses", { font = F.Body, pillW = 280, z = 1, face = Color3.fromRGB(110, 54, 190), rim = Color3.fromRGB(70, 30, 128), outline = C.Outline, lineColor = Color3.fromRGB(120, 80, 190) })
local passW = (CW - 2 * 20) / 3
for i, p in CONFIG.Gamepasses do
	local x = (i - 1) * (passW + 20)
	local g, fw, fh = card(canvas, x, SECTION_Y.Passes + 50, passW, 214, p.Color, 1, 40 + i, "Pass" .. i)
	Kit.spinRays(g.face, 70, 116, 10, 150, 20, Color3.new(1, 1, 1), 0.86, 4, 9 + i * 2)
	Kit.glow(g.face, 70, 116, 62, Kit.shade(p.Color, 0.55), 5, 3)
	Kit.shine(g.face, fw, fh, 5, i * 1.3, 40)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.text(body, 14, 4, fw - 20, 42, p.Title, {
		font = F.Title, size = 32, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	local ic = Kit.icon(p.Icon, body, 70, 116, 92, 8, p.IconColor)
	Kit.bob(ic, 5, 2.2, i * 0.25)
	Kit.text(body, 136, 54, fw - 146, 70, p.Desc, {
		font = F.Body, size = 20, wrapped = true, stroke = 2, strokeColor = C.Outline, z = 8,
	}).TextWrapped = true
	Kit.priceButton(body, 138, 130, fw - 152, 48, p.Price, { font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- gem tiers: color steps up with value; "Most Value" ribbon in rainbow
Kit.sectionHeader(canvas, 0, SECTION_Y.Gems - 10, CW, "Gems", { font = F.Body, pillW = 220, z = 1, face = Color3.fromRGB(110, 54, 190), rim = Color3.fromRGB(70, 30, 128), outline = C.Outline, lineColor = Color3.fromRGB(120, 80, 190) })
local tierW = (CW - 3 * 16) / 4
local PILE = {
	[1] = { { 0, 0, 92 } },
	[3] = { { -34, 14, 64 }, { 34, 14, 64 }, { 0, -16, 74 } },
	[5] = { { -52, 22, 54 }, { 52, 22, 54 }, { -24, -10, 62 }, { 24, -10, 62 }, { 0, 26, 66 } },
	[8] = { { -62, 28, 48 }, { 62, 28, 48 }, { -40, -4, 54 }, { 40, -4, 54 }, { -18, 30, 56 }, { 18, 30, 56 }, { 0, -30, 62 }, { 0, 4, 64 } },
}
for i, t in CONFIG.GemTiers do
	local x = (i - 1) * (tierW + 16)
	local color = CONFIG.GemTierColors[i]
	local g, fw, fh = card(canvas, x, SECTION_Y.Gems + 62, tierW, 254, color, 1, 60 + i, "Tier" .. i)
	Kit.spinRays(g.face, fw / 2, 82, 10, 170, 22, Color3.new(1, 1, 1), 0.86, 4, 7)
	Kit.glow(g.face, fw / 2, 82, 58 + i * 6, Color3.fromRGB(255, 200, 255), 5, 3)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local pile = Kit.holder(body, 0, 0, fw, 140, 8, "Pile")
	for _, gem in PILE[t.Gems] do
		Kit.icon("gem", pile, fw / 2 + gem[1], 82 + gem[2], gem[3], 8, C.Gem)
	end
	Kit.bob(pile, 4, 2.6, i * 0.2)
	Kit.octagon(body, 10, 150, fw - 20, 32, 8, Color3.fromRGB(16, 22, 60), 7)
	Kit.icon("gem", body, 30, 166, 22, 8, C.Gem)
	local amt = Kit.text(body, 40, 150, fw - 60, 32, "+0", { font = F.Body, size = 22, stroke = 2, strokeColor = C.Outline, z = 8 })
	Kit.countUp(amt, t.Amount, 0.8, 0.3 + i * 0.08, "+")
	Kit.priceButton(body, 8, 188, fw - 16, 44, t.Price, { font = F.Body, z = 8, onClick = function()
		promptProduct(t.ProductId)
	end })
	if t.Ribbon then
		local rib = Kit.tag(g.frame, tierW / 2 - 78, -14, 156, 32, t.Ribbon, {
			color = t.RibbonColor, font = F.Body, size = 18, stroke = 2, z = 14,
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
