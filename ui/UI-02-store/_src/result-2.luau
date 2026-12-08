--!strict
-- UI-02 result 2 - "Starlight Vault" gamepass / product store (low-poly, v2)
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Built only from Frames. No outer panel; navy night chrome. A full-width
-- hero carousel (rainbow frame, glowing art, countdown, real arrow paging),
-- glowing bundle cards and a 2x2 grid of colored gamepasses. Everything
-- animates while idle.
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
		Dim = Color3.fromRGB(6, 8, 24),
		Outline = Color3.fromRGB(10, 12, 30),
		Bar = Color3.fromRGB(30, 36, 78),
		BarRim = Color3.fromRGB(19, 23, 54),
		TabIdle = Color3.fromRGB(170, 180, 230),
		TabActive = Color3.fromRGB(80, 200, 255),
		Buy = Color3.fromRGB(98, 222, 66),
		Close = Color3.fromRGB(255, 72, 88),
		Sale = Color3.fromRGB(255, 59, 92),
		Gem = Color3.fromRGB(205, 92, 255),
		Hero = Color3.fromRGB(36, 40, 120),
	},
	Slides = {
		{
			Title = "Galaxy Bundle", Subtitle = "VIP + Star Pet + 15,000 Gems + Space Trail",
			OldPrice = "2,499", Price = "999", Save = "SAVE 60%", Tag = "BEST DEAL",
			Art = { { "crown", 0, -48, 120 }, { "chest", -80, 34, 104 }, { "gem", 80, 40, 84 } },
			GlowColor = Color3.fromRGB(150, 200, 255), ProductId = 0,
		},
		{
			Title = "Dragon Bundle", Subtitle = "Dragon Pet + Flame Sword + 8,000 Coins",
			OldPrice = "1,799", Price = "749", Save = "SAVE 58%", Tag = "LIMITED",
			Art = { { "sword", -70, -20, 120 }, { "egg", 30, -30, 110 }, { "coin", 96, 50, 70 } },
			GlowColor = Color3.fromRGB(255, 170, 90), ProductId = 0,
		},
	},
	EndsInSeconds = 5 * 3600 + 32 * 60 + 47,
	Bundles = {
		{ Title = "Starter Bundle", Sub = "2,000 Gems + Potion", Price = "199", Color = Color3.fromRGB(26, 168, 158), Ribbon = "Popular", RibbonColor = Color3.fromRGB(26, 200, 190), Items = { { "chest", 0, 8, 96 }, { "gem", -54, 30, 58 }, { "potion", 56, 26, 60 } }, ProductId = 0 },
		{ Title = "Treasure Bundle", Sub = "6,000 Gems + Gold Chest", Price = "499", Color = Color3.fromRGB(232, 150, 24), Ribbon = "Best Value", RibbonColor = Color3.fromRGB(255, 154, 31), Items = { { "chest", -20, 6, 104 }, { "coin", 52, -24, 58 }, { "coin", 60, 34, 50 } }, ProductId = 0 },
		{ Title = "Hero Bundle", Sub = "Sword + Shield + Pet Egg", Price = "349", Color = Color3.fromRGB(232, 72, 150), Ribbon = "New", RibbonColor = Color3.fromRGB(255, 77, 141), Items = { { "shield", -40, 8, 90 }, { "sword", 40, -6, 90 }, { "egg", 0, 34, 58 } }, ProductId = 0 },
	},
	Gamepasses = {
		{ Title = "x2 Speed", Desc = "Run twice as fast, forever!", Price = "149", Icon = "bolt", IconColor = Color3.fromRGB(255, 220, 70), Color = Color3.fromRGB(40, 150, 255), Id = 0 },
		{ Title = "VIP", Desc = "Gold name tag + VIP lounge", Price = "349", Icon = "crown", Color = Color3.fromRGB(150, 80, 255), Id = 0 },
		{ Title = "x2 Coins", Desc = "Every coin counts twice", Price = "199", Icon = "coin", Color = Color3.fromRGB(255, 150, 30), Id = 0 },
		{ Title = "Lucky", Desc = "+50% chance for rare drops", Price = "249", Icon = "clover", IconColor = Color3.fromRGB(120, 240, 90), Color = Color3.fromRGB(30, 180, 110), Id = 0 },
	},
	PlayerGems = 3480,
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

local entrance = {}

local function card(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 14, outline = C.Outline, outlineW = 4, rim = Kit.shade(color, -0.3), rimW = 6,
		face = color, z = z, name = name, shadow = 6,
	})
	local fw, fh = w - 20, h - 20
	Kit.lowpoly(g.face, fw, fh, color, { cell = 70, seed = seed, z = z + 2, gradient = 0.2 })
	table.insert(entrance, g.frame)
	return g, fw, fh
end

local SECTION = { face = C.Bar, rim = C.BarRim, outline = C.Outline, lineColor = Color3.fromRGB(46, 54, 104) }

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
Kit.text(store, 0, 0, 180, 72, "Shop", {
	font = F.Title, size = 60, color = Color3.new(1, 1, 1), stroke = 4, strokeColor = C.Outline, z = 5,
	alignX = Enum.TextXAlignment.Left, name = "Title",
})

local scroller
local SECTION_Y = { Featured = 0, Bundles = 300, Passes = 656 }
local tabBar = Kit.gem(store, 184, 8, 440, 58, {
	cut = 12, outline = C.Outline, outlineW = 4, rim = C.BarRim, rimW = 4, face = C.Bar,
	faceLight = Kit.shade(C.Bar, 0.05), z = 2, name = "Tabs", shadow = 4,
})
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
for i, info in { { "Featured", "chest" }, { "Bundles", "gem" }, { "Passes", "crown" } } do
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
		selectTab("Bundles")
	end,
})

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
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 1020),
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.4,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2,
}, store)
local CW = W - 20
local canvas = Kit.holder(scroller, 0, 18, CW, 1000, 1, "Canvas")

-- hero carousel ------------------------------------------------------------
do
	local HW, HH = CW, 262
	local g, fw, fh = card(canvas, 0, 0, HW, HH, C.Hero, 2, 7, "Hero")
	Kit.rainbowFrame(g.frame, -9, -9, HW + 18, HH + 18, 22, 0)
	local artX = 640
	Kit.spinRays(g.face, artX, fh / 2, 16, 380, 30, Color3.new(1, 1, 1), 0.88, 4, 7)
	local glow = Kit.glow(g.face, artX, fh / 2 + 4, 140, CONFIG.Slides[1].GlowColor, 5, 5)
	Kit.pulse(glow, 0.92, 1.06, 2.2)
	Kit.shine(g.face, fw, fh, 5, 1.5, 70)
	-- a few faceted stars in the night sky
	for i, st in { { 470, 30, 7 }, { 560, 200, 5 }, { 820, 40, 6 }, { 760, 210, 4 }, { 900, 120, 5 } } do
		local s = Kit.diamond(g.face, st[1], st[2], st[3], Color3.fromRGB(255, 245, 200), 6, "Star")
		Kit.pulse(s, 0.4, 1.2, 1.4 + i * 0.2, i * 0.17)
	end
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 8, "Body")

	local tag = Kit.tag(body, 18, 14, 140, 32, CONFIG.Slides[1].Tag, { color = C.Sale, font = F.Body, size = 18, stroke = 2, z = 10 })
	Kit.pulse(tag, 0.95, 1.06, 1.2)
	local tagLabel = tag:FindFirstChildOfClass("TextLabel")
	local titleL = Kit.text(body, 18, 50, 440, 64, CONFIG.Slides[1].Title, {
		font = F.Title, size = 50, stroke = 4, strokeColor = C.Outline, z = 10, alignX = Enum.TextXAlignment.Left,
	})
	Kit.rainbowText(titleL, 0.22)
	local subL = Kit.text(body, 18, 110, 440, 26, CONFIG.Slides[1].Subtitle, {
		font = F.Body, size = 19, color = Color3.fromRGB(225, 232, 255), stroke = 2, strokeColor = C.Outline, z = 10,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 18, 142, 200, 30, 8, Color3.fromRGB(14, 16, 50), 9)
	local timer = Kit.text(body, 18, 142, 200, 30, "Ends in " .. clock(CONFIG.EndsInSeconds), {
		font = F.Body, size = 18, color = Color3.fromRGB(255, 225, 120), z = 10, name = "Countdown",
	})
	local left = CONFIG.EndsInSeconds
	Kit.anim.add(function(_, dt)
		left -= dt
		timer.Text = "Ends in " .. clock(left)
	end)
	local oldL = Kit.text(body, 18, 186, 86, 44, CONFIG.Slides[1].OldPrice, {
		font = F.Body, size = 24, color = Color3.fromRGB(255, 190, 200), stroke = 2, strokeColor = C.Outline, z = 10,
	})
	Kit.rect(body, 16, 206, 90, 4, C.Sale, 11, "Strike").Rotation = -8
	local buy = Kit.priceButton(body, 112, 178, 186, 58, CONFIG.Slides[1].Price, { color = C.Buy, font = F.Body, z = 10, shinePeriod = 2.6, onClick = function() end })
	local priceL = buy.root:FindFirstChild("PriceRow") and buy.root.PriceRow:FindFirstChild("Price")
	local save = Kit.tag(body, 306, 188, 120, 40, CONFIG.Slides[1].Save, { color = C.Sale, font = F.Body, size = 20, stroke = 2, rotation = -6, z = 14 })
	Kit.pulse(save, 0.94, 1.08, 0.9, 0.3)
	local saveLabel = save:FindFirstChildOfClass("TextLabel")

	-- one art cluster per slide; only the current one is visible
	local arts = {}
	for si, slide in CONFIG.Slides do
		local holder = Kit.holder(body, artX - 10 - 150, fh / 2 - 10 - 120, 300, 240, 10, "Art" .. si)
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromOffset(artX - 10, fh / 2 - 10)
		local sc = Kit.new("UIScale", { Scale = si == 1 and 1 or 0 }, holder)
		holder.Visible = si == 1
		for k, a in slide.Art do
			local ic = Kit.icon(a[1], holder, 150 + a[2], 120 + a[3], a[4], 10 + k, a[1] == "gem" and C.Gem or Color3.fromRGB(255, 120, 60))
			Kit.bob(ic, 6, 2.4, k * 0.3)
		end
		arts[si] = { holder = holder, scale = sc }
	end

	-- carousel controls (bottom right)
	local slide = 1
	local dots = {}
	local function show(n: number)
		if n == slide then return end
		local old, new = arts[slide], arts[n]
		TweenService:Create(old.scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
		task.delay(0.18, function()
			old.holder.Visible = false
		end)
		new.holder.Visible = true
		new.scale.Scale = 0
		TweenService:Create(new.scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.12), { Scale = 1 }):Play()
		local s = CONFIG.Slides[n]
		titleL.Text = s.Title
		subL.Text = s.Subtitle
		oldL.Text = s.OldPrice
		if priceL then priceL.Text = s.Price end
		if tagLabel then tagLabel.Text = s.Tag end
		if saveLabel then saveLabel.Text = s.Save end
		TweenService:Create(glow, TweenInfo.new(0.3), { Position = glow.Position }):Play()
		for i, d in dots do
			TweenService:Create(d, TweenInfo.new(0.2), {
				BackgroundColor3 = i == n and C.TabActive or Color3.fromRGB(90, 100, 160),
				Size = i == n and UDim2.fromOffset(15, 15) or UDim2.fromOffset(10, 10),
			}):Play()
		end
		slide = n
	end
	buy.hit.Activated:Connect(function()
		promptProduct(CONFIG.Slides[slide].ProductId)
	end)
	local cx = fw - 96
	Kit.octagon(body, cx - 86, fh - 52, 172, 42, 10, Color3.fromRGB(14, 16, 50), 9)
	Kit.button(body, cx - 82, fh - 48, 36, 34, {
		color = Color3.fromRGB(60, 70, 140), outline = C.Outline, text = "<", font = F.Title, textSize = 24, stroke = 2,
		cut = 6, z = 12, name = "PrevSlide", onClick = function()
			show(slide == 1 and #CONFIG.Slides or slide - 1)
		end,
	})
	Kit.button(body, cx + 46, fh - 48, 36, 34, {
		color = Color3.fromRGB(60, 70, 140), outline = C.Outline, text = ">", font = F.Title, textSize = 24, stroke = 2,
		cut = 6, z = 12, name = "NextSlide", onClick = function()
			show(slide % #CONFIG.Slides + 1)
		end,
	})
	for i = 1, #CONFIG.Slides do
		local d = Kit.diamond(body, cx - 10 + (i - 1) * 22, fh - 31, i == 1 and 7.5 or 5, i == 1 and C.TabActive or Color3.fromRGB(90, 100, 160), 12, "Dot")
		dots[i] = d
	end
	-- auto-advance every 6 s like a real carousel
	local acc = 0
	Kit.anim.add(function(_, dt)
		acc += dt
		if acc >= 6 then
			acc = 0
			show(slide % #CONFIG.Slides + 1)
		end
	end)
end

-- bundles: strong glow behind stacked items ---------------------------------
Kit.sectionHeader(canvas, 0, SECTION_Y.Bundles - 10, CW, "Bundles", { font = F.Body, pillW = 240, z = 1, face = SECTION.face, rim = SECTION.rim, outline = SECTION.outline, lineColor = SECTION.lineColor })
local bW = (CW - 2 * 20) / 3
for i, b in CONFIG.Bundles do
	local x = (i - 1) * (bW + 20)
	local g, fw, fh = card(canvas, x, SECTION_Y.Bundles + 56, bW, 272, b.Color, 1, 30 + i, "Bundle" .. i)
	Kit.spinRays(g.face, fw / 2, 92, 12, 200, 24, Color3.new(1, 1, 1), 0.85, 4, 8 + i * 2)
	local glow = Kit.glow(g.face, fw / 2, 92, 96, Color3.fromRGB(255, 250, 210), 5, 5)
	Kit.pulse(glow, 0.9, 1.08, 2, i * 0.25)
	Kit.shine(g.face, fw, fh, 5.5, i * 1.1, 46)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local stack = Kit.holder(body, 0, 0, fw, 180, 8, "Items")
	for k, it in b.Items do
		Kit.icon(it[1], stack, fw / 2 + it[2], 92 + it[3], it[4], 8 + k, it[1] == "gem" and C.Gem or Color3.fromRGB(255, 95, 160))
	end
	Kit.bob(stack, 5, 2.4, i * 0.3)
	Kit.text(body, 10, 150, fw - 20, 34, b.Title, { font = F.Title, size = 28, stroke = 3, strokeColor = C.Outline, z = 9 })
	Kit.text(body, 10, 182, fw - 20, 20, b.Sub, { font = F.Body, size = 16, color = Color3.fromRGB(255, 250, 235), stroke = 2, strokeColor = C.Outline, z = 9 })
	Kit.priceButton(body, 20, 208, fw - 40, 42, b.Price, { font = F.Body, z = 9, onClick = function()
		promptProduct(b.ProductId)
	end })
	local rib = Kit.tag(g.frame, bW / 2 - 70, -14, 140, 32, b.Ribbon, { color = b.RibbonColor, font = F.Body, size = 18, stroke = 2, z = 14 })
	Kit.pulse(rib, 0.95, 1.06, 1.3, i * 0.2)
end

-- gamepasses: 2x2, each its own color, icon on a glowing faceted disc --------
Kit.sectionHeader(canvas, 0, SECTION_Y.Passes - 10, CW, "Gamepasses", { font = F.Body, pillW = 280, z = 1, face = SECTION.face, rim = SECTION.rim, outline = SECTION.outline, lineColor = SECTION.lineColor })
local pW = (CW - 20) / 2
for i, p in CONFIG.Gamepasses do
	local col, row = (i - 1) % 2, (i - 1) // 2
	local x, y = col * (pW + 20), SECTION_Y.Passes + 52 + row * 146
	local g, fw, fh = card(canvas, x, y, pW, 132, p.Color, 1, 50 + i, "Pass" .. i)
	Kit.spinRays(g.face, 62, fh / 2, 10, 120, 18, Color3.new(1, 1, 1), 0.86, 4, 10 + i * 2)
	local glow = Kit.glow(g.face, 62, fh / 2, 54, Kit.shade(p.Color, 0.6), 5, 3)
	Kit.pulse(glow, 0.92, 1.08, 1.8, i * 0.2)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.octagon(body, 22, fh / 2 - 40, 80, 80, 24, Kit.shade(p.Color, 0.38), 7)
	Kit.octagon(body, 28, fh / 2 - 34, 68, 68, 20, Kit.shade(p.Color, 0.2), 7)
	local ic = Kit.icon(p.Icon, body, 62, fh / 2, 64, 8, p.IconColor)
	Kit.bob(ic, 4, 2.2, i * 0.27)
	Kit.text(body, 120, 8, fw - 270, 40, p.Title, {
		font = F.Title, size = 32, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 120, 48, fw - 270, 52, p.Desc, {
		font = F.Body, size = 18, wrapped = true, stroke = 2, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	}).TextWrapped = true
	Kit.priceButton(body, fw - 142, fh / 2 - 24, 130, 48, p.Price, { font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

--------------------------------------------------------------------- open
selectTab("Featured", true)
uiScale.Scale = fitted * 0.7
TweenService:Create(uiScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.4 }):Play()
Kit.stagger(entrance, 0.045, 0.12)
