--!strict
-- UI-02 result 4 - "Candy Pastel II" gamepass / product store (low-poly, v2)
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Light-theme framed modal: cream panel with a plum outline, pink faceted
-- header, a rainbow-framed "Sweet Bundle" special deal with a live countdown,
-- pastel pass cards (each its own color, glow, spinning rays, bobbing art),
-- coin tiers. Everything idles: shines, rays, bobbing, pulsing tags.
-- Built only from Frames. Replace the 0 ids in CONFIG with your real ids.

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
		Sale = Color3.fromRGB(255, 70, 120),
		CoinTierFace = Color3.fromRGB(216, 200, 255),
		Gem = Color3.fromRGB(205, 92, 255),
	},
	Deal = {
		Title = "Sweet Bundle",
		Subtitle = "VIP + Pet Slots + 25,000 Coins",
		OldPrice = "1,499", Price = "649", Save = "SAVE 55%",
		EndsInSeconds = 5 * 3600 + 32 * 60 + 47,
		Color = Color3.fromRGB(240, 150, 230), ProductId = 0,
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
		{ Amount = 5000, Price = "29", Coins = 1, ProductId = 0 },
		{ Amount = 15000, Price = "79", Coins = 3, Ribbon = "Good Value", RibbonColor = Color3.fromRGB(111, 168, 255), ProductId = 0 },
		{ Amount = 50000, Price = "199", Coins = 5, Ribbon = "Great Value", RibbonColor = Color3.fromRGB(255, 159, 67), ProductId = 0 },
		{ Amount = 150000, Price = "499", Coins = 8, Ribbon = "Most Value", RibbonColor = Color3.fromRGB(255, 95, 162), ProductId = 0 },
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

-- Icon with a plum outline behind eggs (the cream shell needs an edge on pastel faces).
local function icon(kind: string, parent: Instance, cx: number, cy: number, s: number, z: number, color: Color3?)
	if kind == "egg" then
		local o = math.max(3, s * 0.035)
		local holder = Kit.holder(parent, cx - s / 2, cy - s / 2, s, s, z, "EggOutline")
		Kit.octagon(holder, s * 0.18 - o, s * 0.04 - o, s * 0.64 + 2 * o, s * 0.92 + 2 * o, s * 0.26 + o * 0.4, C.Plum, z)
		Kit.icon("egg", holder, s / 2, s / 2, s, z + 1, color)
		return holder
	end
	return Kit.icon(kind, parent, cx, cy, s, z, color)
end

-- Outlined pastel low-poly card with a soft drop shadow and bevel.
local function card(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 14, outline = C.Plum, outlineW = 4, rim = Kit.shade(color, -0.16), rimW = 6, face = color, z = z,
		name = name, shadow = 5,
	})
	local fw, fh = w - 20, h - 20
	Kit.lowpoly(g.face, fw, fh, color, { cell = 70, seed = seed, z = z + 2, gradient = 0.16, jitter = 0.05 })
	table.insert(entrance, g.frame)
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

-- panel: plum outline > blush rim > cream face
local panel = Kit.gem(store, 0, 0, W, H, {
	cut = 24, outline = C.Plum, outlineW = 5, rim = C.CreamRim, rimW = 7, face = C.Cream,
	faceLight = Kit.shade(C.Cream, 0.4), facetA = 0.9, facetB = 0.55, z = 1, name = "Panel", shadow = 8, bevel = false,
})
local FW = W - 24 -- face width (outline 5 + rim 7 per side)

--------------------------------------------------------------------- header
local headerClip = Kit.clip(panel.face, 0, 0, FW, 84, 4, "HeaderStrip")
Kit.lowpoly(headerClip, FW, 84, C.Header, { cell = 64, seed = 9, z = 4, gradient = 0.18, jitter = 0.07 })
Kit.shine(headerClip, FW, 84, 6, 0.5, 70)
Kit.rect(panel.face, 0, 84, FW, 4, C.Plum, 5, "HeaderLine")

Kit.text(store, 34, 12, 220, 76, "Shop", {
	font = F.Title, size = 58, color = Color3.new(1, 1, 1), stroke = 4, strokeColor = C.Plum, z = 10,
	alignX = Enum.TextXAlignment.Left, name = "Title",
})

-- currency (counts up on open)
local cur = Kit.gem(store, 560, 26, 220, 52, {
	cut = 12, outline = C.Plum, outlineW = 4, rim = C.CreamRim, rimW = 4, face = Color3.new(1, 1, 1), z = 10,
	name = "Currency", shadow = 4,
})
local curIcon = Kit.icon("coin", cur.frame, 30, 26, 34, 20)
Kit.pulse(curIcon, 0.92, 1.08, 1.6)
local amount = Kit.text(cur.frame, 54, 0, 116, 52, "0", {
	font = F.Body, size = 26, color = C.Plum, z = 20, alignX = Enum.TextXAlignment.Left, name = "Amount",
})
Kit.countUp(amount, CONFIG.PlayerCoins, 0.9, 0.25)

local scroller -- forward
local SECTION_Y = { Deals = 0, Passes = 296, Coins = 852 }
local tabs = {}
local TAB_SLIDE = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local TAB_Y = 106
-- one pink pill that slides between the tabs
local activePill = Kit.button(store, 30, TAB_Y, 146, 44, { color = C.TabActive, outline = C.Plum, cut = 10, z = 8, name = "ActivePill" })
activePill.hit.Visible = false
local function selectTab(name: string, instant: boolean?)
	for tabName, t in tabs do
		local active = tabName == name
		TweenService:Create(t.label, TweenInfo.new(0.2), { TextColor3 = active and Color3.new(1, 1, 1) or C.Plum }):Play()
		local st = t.label:FindFirstChildOfClass("UIStroke")
		if st then
			TweenService:Create(st, TweenInfo.new(0.2), { Color = active and C.Plum or Color3.new(1, 1, 1) }):Play()
		end
		if active then
			if instant then
				activePill.root.Position = UDim2.fromOffset(t.x, TAB_Y)
			else
				TweenService:Create(activePill.root, TAB_SLIDE, { Position = UDim2.fromOffset(t.x, TAB_Y) }):Play()
			end
		end
	end
	if scroller and not instant then
		TweenService:Create(scroller, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			CanvasPosition = Vector2.new(0, SECTION_Y[name]),
		}):Play()
	end
end

Kit.button(cur.frame, 176, 8, 36, 36, {
	color = C.Buy, outline = C.Plum, text = "+", font = F.Title, textSize = 28, stroke = 2, cut = 6, z = 20,
	name = "AddCoinsTab", onClick = function()
		selectTab("Coins")
	end,
})

-- close
Kit.button(store, 800, 20, 64, 62, {
	color = C.Close, outline = C.Plum, text = "X", font = F.Title, textSize = 38, stroke = 3, cut = 12, z = 10,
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

-- tabs: idle plates under the sliding pill
for i, info in { { "Deals", "chest" }, { "Passes", "crown" }, { "Coins", "coin" } } do
	local name, icon = info[1], info[2]
	local x = 30 + (i - 1) * 156
	Kit.octagon(store, x, TAB_Y, 146, 44, 10, C.Plum, 6)
	Kit.octagon(store, x + 3, TAB_Y + 3, 140, 38, 8, C.TabIdle, 7)
	local ic = Kit.icon(icon, store, x + 30, TAB_Y + 22, 28, 16, Color3.fromRGB(255, 201, 60))
	local label = Kit.text(store, x + 48, TAB_Y, 94, 44, name, {
		font = F.Body, size = 22, color = C.Plum, stroke = 2, strokeColor = C.Plum, z = 16,
		alignX = Enum.TextXAlignment.Left,
	})
	local hit = Kit.new("TextButton", {
		Name = name .. "Tab", Position = UDim2.fromOffset(x, TAB_Y), Size = UDim2.fromOffset(146, 44),
		BackgroundTransparency = 1, Text = "", ZIndex = 20,
	}, store)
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

--------------------------------------------------------------------- content
scroller = Kit.new("ScrollingFrame", {
	Name = "Content", Position = UDim2.fromOffset(16, 164), Size = UDim2.fromOffset(W - 32, H - 176),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 1210),
	ScrollBarThickness = 8, ScrollBarImageColor3 = C.Plum, ScrollBarImageTransparency = 0.3,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 5,
}, store)
local CW = W - 32 - 20 - 20 -- content width (scrollbar + rainbow ring room)
local canvas = Kit.holder(scroller, 12, 18, CW, 1190, 1, "Canvas")

-- special deal: rainbow ring, glow, spinning rays, bobbing art, countdown --
do
	local d = CONFIG.Deal
	local DH = 262
	local g, fw, fh = card(canvas, 0, 0, CW, DH, d.Color, 2, 5, "Deal")
	Kit.rainbowFrame(g.frame, -9, -9, CW + 18, DH + 18, 22, 0)
	Kit.spinRays(g.face, fw - 160, fh / 2, 14, 320, 30, Color3.new(1, 1, 1), 0.7, 4, 8)
	Kit.glow(g.face, fw - 160, fh / 2 + 6, 130, Color3.fromRGB(255, 210, 120), 5, 4)
	Kit.shine(g.face, fw, fh, 4.5, 1.2, 60)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 8, "Body")
	local best = Kit.tag(body, 18, 14, 140, 32, "BEST DEAL", {
		color = C.Sale, outline = C.Plum, font = F.Body, size = 18, stroke = 2, strokeColor = C.Plum, z = 10,
	})
	Kit.pulse(best, 0.95, 1.06, 1.2)
	local t = Kit.text(body, 18, 50, 440, 64, d.Title, {
		font = F.Title, size = 52, stroke = 4, strokeColor = C.Plum, z = 10, alignX = Enum.TextXAlignment.Left,
	})
	Kit.rainbowText(t, 0.22)
	Kit.text(body, 18, 110, 440, 26, d.Subtitle, {
		font = F.Body, size = 20, color = Color3.new(1, 1, 1), stroke = 2, strokeColor = C.Plum, z = 10,
		alignX = Enum.TextXAlignment.Left,
	})
	-- countdown chip
	Kit.octagon(body, 18, 142, 200, 30, 8, C.Plum, 9)
	local timer = Kit.text(body, 18, 142, 200, 30, "Ends in " .. clock(d.EndsInSeconds), {
		font = F.Body, size = 18, color = Color3.fromRGB(255, 230, 140), z = 10, name = "Countdown",
	})
	local left = d.EndsInSeconds
	Kit.anim.add(function(_, dt)
		left -= dt
		timer.Text = "Ends in " .. clock(left)
	end)
	Kit.text(body, 18, 186, 86, 44, d.OldPrice, {
		font = F.Body, size = 24, color = Color3.new(1, 1, 1), stroke = 2, strokeColor = C.Plum, z = 10,
	})
	Kit.rect(body, 16, 206, 90, 4, C.Sale, 11, "Strike").Rotation = -8
	Kit.priceButton(body, 112, 178, 186, 58, d.Price, { color = C.Buy, outline = C.Plum, font = F.Body, z = 10, shinePeriod = 2.6, onClick = function()
		promptProduct(d.ProductId)
	end })
	local save = Kit.tag(body, 308, 188, 124, 40, d.Save, {
		color = C.Sale, outline = C.Plum, font = F.Body, size = 20, stroke = 2, strokeColor = C.Plum, rotation = -6, z = 14,
	})
	Kit.pulse(save, 0.94, 1.08, 0.9, 0.3)
	local egg = icon("egg", body, fw - 240, 150, 110, 10, Color3.fromRGB(176, 92, 255))
	local crown = Kit.icon("crown", body, fw - 160, 80, 126, 11)
	local gem = Kit.icon("gem", body, fw - 80, 160, 88, 12, C.Gem)
	local coin = Kit.icon("coin", body, fw - 56, 54, 54, 12)
	Kit.bob(crown, 6, 2.4)
	Kit.bob(egg, 5, 2.4, 0.33)
	Kit.bob(gem, 5, 2.4, 0.66)
	Kit.bob(coin, 4, 1.8, 0.5)
end

-- gamepasses: each its own pastel, glow + spinning rays behind bobbing art --
sectionHeader(canvas, 0, SECTION_Y.Passes, CW, "Gamepasses", 260)
local passW = (CW - 2 * 18) / 3
for i, p in CONFIG.Gamepasses do
	local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
	local x, y = col * (passW + 18), SECTION_Y.Passes + 62 + row * 244
	local g, fw, fh = card(canvas, x, y, passW, 226, p.Color, 1, 70 + i, "Pass" .. i)
	Kit.spinRays(g.face, fw / 2, 66, 12, 160, 18, Color3.new(1, 1, 1), 0.55, 4, 8 + i * 2)
	Kit.glow(g.face, fw / 2, 66, 64, Color3.new(1, 1, 1), 5, 3)
	Kit.shine(g.face, fw, fh, 5, i * 0.9, 40)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local ic = icon(p.Icon, body, fw / 2, 64, 98, 8, p.IconColor)
	Kit.bob(ic, 5, 2.2, i * 0.17)
	Kit.text(body, 0, 116, fw, 36, p.Title, {
		font = F.Title, size = 28, color = C.Plum, stroke = 2, strokeColor = Color3.new(1, 1, 1), z = 8,
	})
	Kit.priceButton(body, fw / 2 - 82, 156, 164, 44, p.Price, { color = C.Buy, outline = C.Plum, font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- coins -----------------------------------------------------------------
sectionHeader(canvas, 0, SECTION_Y.Coins, CW, "Coins", 200)
local tierW = (CW - 3 * 16) / 4
local PILE = {
	[1] = { { 0, 0, 80 } },
	[3] = { { -30, 14, 56 }, { 30, 14, 56 }, { 0, -14, 64 } },
	[5] = { { -46, 20, 48 }, { 46, 20, 48 }, { -22, -12, 54 }, { 22, -12, 54 }, { 0, 22, 58 } },
	[8] = { { -56, 26, 42 }, { 56, 26, 42 }, { -36, -6, 46 }, { 36, -6, 46 }, { -16, 28, 50 }, { 16, 28, 50 }, { 0, -30, 54 }, { 0, 2, 56 } },
}
for i, t in CONFIG.CoinTiers do
	local x = (i - 1) * (tierW + 16)
	local g, fw, fh = card(canvas, x, SECTION_Y.Coins + 68, tierW, 240, C.CoinTierFace, 1, 90 + i, "Tier" .. i)
	Kit.spinRays(g.face, fw / 2, 74, 10, 150, 18, Color3.new(1, 1, 1), 0.6, 4, 7)
	Kit.glow(g.face, fw / 2, 74, 50 + i * 6, Color3.fromRGB(255, 240, 170), 5, 3)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local pile = Kit.holder(body, 0, 0, fw, 130, 8, "Pile")
	for _, coin in PILE[t.Coins] do
		Kit.icon("coin", pile, fw / 2 + coin[1], 74 + coin[2], coin[3], 8)
	end
	Kit.bob(pile, 4, 2.6, i * 0.2)
	Kit.octagon(body, 8, 136, fw - 16, 32, 8, C.Plum, 7)
	Kit.icon("coin", body, 26, 152, 22, 8)
	local amt = Kit.text(body, 36, 136, fw - 52, 32, "+0", { font = F.Body, size = 21, z = 8 })
	Kit.countUp(amt, t.Amount, 0.8, 0.3 + i * 0.08, "+")
	Kit.priceButton(body, 8, 174, fw - 16, 42, t.Price, { color = C.Buy, outline = C.Plum, font = F.Body, z = 8, onClick = function()
		promptProduct(t.ProductId)
	end })
	if t.Ribbon then
		local rib = Kit.tag(g.frame, tierW / 2 - 74, -14, 148, 32, t.Ribbon, {
			color = t.RibbonColor, outline = C.Plum, font = F.Body, size = 18, stroke = 2, strokeColor = C.Plum, z = 12,
		})
		Kit.pulse(rib, 0.96, 1.05, 1.4, i * 0.2)
	end
end

--------------------------------------------------------------------- open
selectTab("Deals", true)
uiScale.Scale = fitted * 0.7
TweenService:Create(uiScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.55 }):Play()
Kit.stagger(entrance, 0.04, 0.12)
