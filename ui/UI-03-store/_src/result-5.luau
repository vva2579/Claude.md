--!strict
-- UI-03 result 5 - "Neon Prism" gamepass / product store (low-poly, kit v3)
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- No outer panel (the layout of UI-02 r1), violet pushed harder: the chrome
-- is a two-tone violet/magenta faceted fill. Full-width special deal with the
-- biggest art cluster, 4 square gamepass tiles, gem tiers. Motion: cards
-- slide up and pop in, sliding tab pill, icons bounce when their price
-- button is hovered, click bursts, plus the kit's idle layer.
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
		Outline = Color3.fromRGB(28, 10, 46),
		ChromeA = Color3.fromRGB(206, 48, 190), -- magenta half
		ChromeB = Color3.fromRGB(116, 46, 214), -- violet half
		ChromeRim = Color3.fromRGB(70, 22, 120),
		TabIdle = Color3.fromRGB(246, 214, 255),
		TabActive = Color3.fromRGB(255, 214, 64),
		Buy = Color3.fromRGB(98, 222, 66),
		Close = Color3.fromRGB(255, 72, 88),
		Sale = Color3.fromRGB(255, 59, 92),
		Gem = Color3.fromRGB(205, 92, 255),
		PillFace = Color3.fromRGB(150, 50, 205),
	},
	Featured = {
		Title = "Neon Prism Mega Pack",
		Subtitle = "VIP + x2 Coins + 25,000 Gems + Prism Pet + Neon Trail",
		OldPrice = "2,499", Price = "999", Save = "SAVE 60%",
		EndsInSeconds = 5 * 3600 + 32 * 60 + 45,
		Color = Color3.fromRGB(140, 56, 236), ProductId = 0,
	},
	Gamepasses = {
		{ Title = "VIP", Price = "349", Icon = "crown", Color = Color3.fromRGB(236, 66, 120), Id = 0 },
		{ Title = "x2 Speed", Price = "149", Icon = "bolt", IconColor = Color3.fromRGB(255, 226, 70), Color = Color3.fromRGB(30, 156, 255), Id = 0 },
		{ Title = "Lucky", Price = "249", Icon = "clover", IconColor = Color3.fromRGB(130, 245, 96), Color = Color3.fromRGB(28, 182, 112), Id = 0 },
		{ Title = "Auto Cash", Price = "299", Icon = "cash", Color = Color3.fromRGB(255, 146, 30), Id = 0 },
	},
	GemTiers = {
		{ Amount = 500, Price = "49", Gems = 1, ProductId = 0 },
		{ Amount = 1200, Price = "99", Gems = 3, Ribbon = "Good Value", RibbonColor = Color3.fromRGB(47, 107, 255), ProductId = 0 },
		{ Amount = 3000, Price = "199", Gems = 5, Ribbon = "Great Value", RibbonColor = Color3.fromRGB(255, 154, 31), ProductId = 0 },
		{ Amount = 8000, Price = "449", Gems = 8, Ribbon = "Most Value", RibbonColor = Color3.fromRGB(255, 77, 141), ProductId = 0 },
	},
	GemTierColors = { Color3.fromRGB(46, 150, 236), Color3.fromRGB(84, 104, 245), Color3.fromRGB(146, 72, 240), Color3.fromRGB(224, 64, 196) },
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

local entrance = {} -- cards that slide up and pop in on open

-- Two-tone violet/magenta faceted chrome (tab bar, currency, section pills).
local function chrome(parent: Instance, x: number, y: number, w: number, h: number, z: number, name: string)
	return Kit.gem(parent, x, y, w, h, {
		cut = 12, outline = C.Outline, outlineW = 4, rim = C.ChromeRim, rimW = 4, face = C.ChromeA,
		faceLight = C.ChromeB, facetA = 1.15, facetB = -0.15, z = z, name = name, shadow = 4,
	})
end

local function card(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 14, outline = C.Outline, outlineW = 4, rim = Kit.shade(color, -0.28), rimW = 6,
		face = color, z = z, name = name, shadow = 6,
	})
	local fw, fh = w - 20, h - 20
	Kit.lowpoly(g.face, fw, fh, color, { cell = 70, seed = seed, z = z + 2, gradient = 0.2 })
	table.insert(entrance, g.frame)
	return g, fw, fh
end

-- Icon pops up while its price button is hovered.
local function bounceOnHover(icon: GuiObject, button: { [string]: any })
	local sc = icon:FindFirstChildOfClass("UIScale") or Kit.new("UIScale", {}, icon)
	button.hit.MouseEnter:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.14 }):Play()
	end)
	button.hit.MouseLeave:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
	end)
end

local function sectionPill(parent: Instance, y: number, w: number, text: string, pillW: number)
	local h = 44
	local f = Kit.holder(parent, 0, y, w, h, 1, "Section_" .. text)
	local lineC = Color3.fromRGB(170, 90, 220)
	Kit.rect(f, 0, h / 2 - 2, (w - pillW) / 2 - 16, 4, lineC, 1, "LineL")
	Kit.rect(f, (w + pillW) / 2 + 16, h / 2 - 2, (w - pillW) / 2 - 16, 4, lineC, 1, "LineR")
	Kit.diamond(f, (w - pillW) / 2 - 16, h / 2, 6, lineC, 1, "CapL")
	Kit.diamond(f, (w + pillW) / 2 + 16, h / 2, 6, lineC, 1, "CapR")
	local g = chrome(f, (w - pillW) / 2, 0, pillW, h, 1, "Pill")
	Kit.shine(g.face, pillW - 14, h - 14, 5.5, 2, 24)
	Kit.text(f, (w - pillW) / 2, 0, pillW, h, text, {
		font = F.Body, size = 26, color = Color3.new(1, 1, 1), stroke = 2, strokeColor = C.Outline, z = 12,
	})
	return f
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
Kit.text(store, 0, 0, 180, 72, "Shop", {
	font = F.Title, size = 60, color = Color3.new(1, 1, 1), stroke = 4, strokeColor = C.Outline, z = 5,
	alignX = Enum.TextXAlignment.Left, name = "Title",
})

local scroller -- forward
local SECTION_Y = { Featured = 0, Passes = 300, Gems = 622 }
local tabBar = chrome(store, 184, 8, 440, 58, 2, "Tabs")
Kit.shine(tabBar.face, 440 - 14, 44, 6, 0.5, 30)
local activePill = Kit.button(tabBar.frame, 12, 9, 136, 40, { color = C.TabActive, outline = C.Outline, cut = 8, z = 6, name = "ActivePill" })
activePill.hit.Visible = false
local tabs = {}
local TAB_SLIDE = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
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
local cur = chrome(store, 676, 10, 238, 54, 2, "Currency")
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
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 1000),
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.4,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2,
}, store)
local CW = W - 20
local canvas = Kit.holder(scroller, 0, 18, CW, 970, 1, "Canvas")

-- full-width special deal ------------------------------------------------
do
	local f = CONFIG.Featured
	local FW, FH = CW, 270
	local g, fw, fh = card(canvas, 0, 0, FW, FH, f.Color, 2, 3, "Featured")
	Kit.rainbowFrame(g.frame, -9, -9, FW + 18, FH + 18, 22, 0)
	Kit.spinRays(g.face, fw - 190, fh / 2, 16, 340, 32, Color3.new(1, 1, 1), 0.86, 4, 7)
	Kit.glow(g.face, fw - 190, fh / 2 + 6, 150, Color3.fromRGB(255, 220, 140), 5, 4)
	Kit.shine(g.face, fw, fh, 4.5, 1.2, 64)
	Kit.shine(g.face, fw, fh, 4.5, 3.4, 26)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 8, "Body")
	local limited = Kit.tag(body, 18, 14, 150, 32, "LIMITED TIME", { color = C.Sale, font = F.Body, size = 18, stroke = 2, z = 10 })
	Kit.pulse(limited, 0.95, 1.06, 1.2)
	local t = Kit.text(body, 18, 52, 560, 64, f.Title, {
		font = F.Title, size = 50, stroke = 4, strokeColor = C.Outline, z = 10, alignX = Enum.TextXAlignment.Left,
	})
	Kit.rainbowText(t, 0.22)
	Kit.text(body, 18, 112, 560, 26, f.Subtitle, {
		font = F.Body, size = 20, color = Color3.fromRGB(244, 234, 255), stroke = 2, strokeColor = C.Outline, z = 10,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 18, 146, 210, 32, 8, Color3.fromRGB(40, 14, 80), 9)
	local timer = Kit.text(body, 18, 146, 210, 32, "Ends in " .. clock(f.EndsInSeconds), {
		font = F.Body, size = 19, color = Color3.fromRGB(255, 225, 120), z = 10, name = "Countdown",
	})
	local left = f.EndsInSeconds
	Kit.anim.add(function(_, dt)
		left -= dt
		timer.Text = "Ends in " .. clock(left)
	end)
	Kit.text(body, 18, 192, 86, 44, f.OldPrice, {
		font = F.Body, size = 24, color = Color3.fromRGB(255, 190, 200), stroke = 2, strokeColor = C.Outline, z = 10,
	})
	Kit.rect(body, 16, 212, 90, 4, C.Sale, 11, "Strike").Rotation = -8
	local buy = Kit.priceButton(body, 112, 184, 200, 60, f.Price, { color = C.Buy, font = F.Body, z = 10, shinePeriod = 2.6, onClick = function()
		promptProduct(f.ProductId)
	end })
	local save = Kit.tag(body, 324, 194, 124, 42, f.Save, { color = C.Sale, font = F.Body, size = 21, stroke = 2, rotation = -6, z = 14 })
	Kit.pulse(save, 0.94, 1.08, 0.9, 0.3)
	-- biggest art cluster: crown on top, chest, egg, gem pile, coins
	local ax = fw - 190
	local chest = Kit.icon("chest", body, ax - 70, 176, 118, 10)
	local egg = Kit.icon("egg", body, ax + 82, 168, 96, 10, Color3.fromRGB(200, 80, 255))
	local crown = Kit.icon("crown", body, ax, 78, 146, 12)
	local gemA = Kit.icon("gem", body, ax + 2, 196, 84, 13, C.Gem)
	local gemB = Kit.icon("gem", body, ax - 132, 104, 56, 11, Color3.fromRGB(80, 200, 255))
	local coin = Kit.icon("coin", body, ax + 140, 80, 58, 11)
	Kit.bob(crown, 6, 2.4)
	Kit.bob(chest, 4, 2.4, 0.33)
	Kit.bob(egg, 5, 2.4, 0.5)
	Kit.bob(gemA, 5, 2.4, 0.66)
	Kit.bob(gemB, 6, 3.0, 0.2)
	Kit.bob(coin, 6, 2.8, 0.8)
	bounceOnHover(crown, buy)
end

-- gamepass tiles: square, each its own color --------------------------------
sectionPill(canvas, SECTION_Y.Passes - 8, CW, "Gamepasses", 280)
local tileW = (CW - 3 * 16) / 4
for i, p in CONFIG.Gamepasses do
	local x = (i - 1) * (tileW + 16)
	local g, fw, fh = card(canvas, x, SECTION_Y.Passes + 50, tileW, 244, p.Color, 1, 40 + i, "Pass" .. i)
	Kit.spinRays(g.face, fw / 2, 92, 10, 170, 22, Color3.new(1, 1, 1), 0.86, 4, 9 + i * 2)
	Kit.glow(g.face, fw / 2, 92, 64, Kit.shade(p.Color, 0.55), 5, 3)
	Kit.shine(g.face, fw, fh, 5, i * 1.1, 40)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.text(body, 0, 4, fw, 36, p.Title, {
		font = F.Title, size = 28, stroke = 3, strokeColor = C.Outline, z = 8,
	})
	local ic = Kit.icon(p.Icon, body, fw / 2, 100, 104, 8, p.IconColor)
	Kit.bob(ic, 5, 2.2, i * 0.25)
	local buy = Kit.priceButton(body, 12, fh - 58, fw - 24, 48, p.Price, { font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
	bounceOnHover(ic, buy)
end

-- gem tiers -----------------------------------------------------------------
sectionPill(canvas, SECTION_Y.Gems - 10, CW, "Gems", 220)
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
	Kit.octagon(body, 10, 150, fw - 20, 32, 8, Color3.fromRGB(30, 12, 60), 7)
	Kit.icon("gem", body, 30, 166, 22, 8, C.Gem)
	local amt = Kit.text(body, 40, 150, fw - 60, 32, "+0", { font = F.Body, size = 22, stroke = 2, strokeColor = C.Outline, z = 8 })
	Kit.countUp(amt, t.Amount, 0.8, 0.3 + i * 0.08, "+")
	local buy = Kit.priceButton(body, 8, 188, fw - 16, 44, t.Price, { font = F.Body, z = 8, onClick = function()
		promptProduct(t.ProductId)
	end })
	bounceOnHover(pile, buy)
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
local STEP, START = 0.045, 0.12
Kit.stagger(entrance, STEP, START)
-- slide each card up 24px while it pops in
for i, f in entrance do
	local target = f.Position
	f.Position = target + UDim2.fromOffset(0, 24)
	TweenService:Create(f, TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, START + (i - 1) * STEP), {
		Position = target,
	}):Play()
end
