--!strict
-- UI-03 result 4 - "Royal Showcase" gamepass / product store (low-poly, kit v3)
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Builds on UI-02 r5 (L6/F6): dark neutral framed modal, faceted violet ->
-- magenta header, tab pills with a sliding highlight. The special deal is a
-- wide hero split in two: the deal on the left (rainbow frame, countdown,
-- price) and a showcase stage on the right, where the bundle's items stand on
-- a glowing faceted pedestal. Then three daily deals with their own timers,
-- six individually colored gamepasses and coin tiers. Everything animates
-- while idle; price buttons burst on click.
-- Replace the 0 ids in CONFIG with your real gamepass / developer product ids.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

--#include LowPolyKit

local player = Players.LocalPlayer

--------------------------------------------------------------------- CONFIG
local CONFIG = {
	DesignSize = Vector2.new(980, 600),
	ScreenMargin = 0.94,
	Font = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
	Colors = {
		Dim = Color3.fromRGB(10, 8, 18),
		Outline = Color3.fromRGB(18, 16, 26),
		Panel = Color3.fromRGB(35, 36, 46),
		PanelRim = Color3.fromRGB(48, 48, 62),
		Header = Color3.fromRGB(122, 70, 255),
		HeaderHot = Color3.fromRGB(226, 70, 210),
		TabIdle = Color3.fromRGB(58, 58, 76),
		TabText = Color3.fromRGB(200, 198, 218),
		TabActive = Color3.fromRGB(176, 84, 255),
		Buy = Color3.fromRGB(98, 222, 66),
		Close = Color3.fromRGB(255, 72, 88),
		Sale = Color3.fromRGB(255, 59, 92),
		Pill = Color3.fromRGB(58, 58, 76),
		Gold = Color3.fromRGB(255, 196, 46),
	},
	PlayerCoins = 12450,
	Royal = {
		Title = "Royal Bundle",
		Subtitle = "VIP + Golden Dragon + 25,000 Coins",
		OldPrice = "1,799", Price = "699", Save = "SAVE 60%",
		EndsInSeconds = 5 * 3600 + 27 * 60 + 41,
		Color = Color3.fromRGB(132, 56, 222), Stage = Color3.fromRGB(82, 30, 150), ProductId = 0,
	},
	Daily = {
		{ Title = "Lucky Potion", Sub = "x3 luck for 30 min", Price = "49", OldPrice = "99", Icon = "potion", IconColor = Color3.fromRGB(255, 95, 170), Color = Color3.fromRGB(255, 128, 48), Timer = 3 * 3600 + 12 * 60, ProductId = 0 },
		{ Title = "Mystery Egg", Sub = "Epic pet or better", Price = "79", OldPrice = "149", Icon = "egg", IconColor = Color3.fromRGB(150, 70, 255), Color = Color3.fromRGB(24, 176, 168), Timer = 7 * 3600 + 48 * 60, ProductId = 0 },
		{ Title = "Gem Shield", Sub = "No loss on next death", Price = "29", OldPrice = "59", Icon = "shield", IconColor = Color3.fromRGB(80, 170, 255), Color = Color3.fromRGB(232, 64, 140), Timer = 11 * 3600 + 3 * 60, ProductId = 0 },
	},
	Gamepasses = {
		{ Title = "x2 Speed", Desc = "Run twice as fast!", Price = "149", Icon = "bolt", IconColor = Color3.fromRGB(255, 220, 70), Color = Color3.fromRGB(46, 130, 255), Id = 0 },
		{ Title = "Lucky", Desc = "+50% rare drops!", Price = "249", Icon = "clover", IconColor = Color3.fromRGB(130, 245, 100), Color = Color3.fromRGB(34, 172, 96), Id = 0 },
		{ Title = "Auto Cash", Desc = "Earn while away!", Price = "299", Icon = "cash", Color = Color3.fromRGB(255, 146, 30), Id = 0 },
		{ Title = "VIP", Desc = "Gold tag + VIP area!", Price = "399", Icon = "crown", Color = Color3.fromRGB(150, 70, 240), Id = 0 },
		{ Title = "x2 Damage", Desc = "Hit twice as hard!", Price = "199", Icon = "sword", IconColor = Color3.fromRGB(220, 236, 255), Color = Color3.fromRGB(228, 52, 64), Id = 0 },
		{ Title = "Pet Slots", Desc = "+3 pets equipped!", Price = "179", Icon = "egg", IconColor = Color3.fromRGB(255, 120, 60), Color = Color3.fromRGB(20, 168, 176), Id = 0 },
	},
	CoinTiers = {
		{ Amount = 5000, Price = "25", Coins = 1, ProductId = 0 },
		{ Amount = 15000, Price = "65", Coins = 3, Ribbon = "Good Value", RibbonColor = Color3.fromRGB(47, 107, 255), ProductId = 0 },
		{ Amount = 50000, Price = "149", Coins = 5, Ribbon = "Great Value", RibbonColor = Color3.fromRGB(255, 154, 31), ProductId = 0 },
		{ Amount = 150000, Price = "349", Coins = 8, Ribbon = "Most Value", RibbonColor = Color3.fromRGB(255, 77, 141), ProductId = 0 },
	},
	CoinTierColors = { Color3.fromRGB(122, 80, 240), Color3.fromRGB(146, 72, 236), Color3.fromRGB(176, 66, 224), Color3.fromRGB(214, 62, 200) },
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
	Kit.lowpoly(g.face, fw, fh, color, { cell = 64, seed = seed, z = z + 2, gradient = 0.2 })
	table.insert(entrance, g.frame)
	return g, fw, fh
end

local SECTION_STYLE = {
	font = FONT, z = 1, face = Color3.fromRGB(84, 50, 150), rim = Color3.fromRGB(56, 32, 104),
	outline = C.Outline, lineColor = Color3.fromRGB(90, 70, 130),
}
local function section(parent: Instance, y: number, w: number, text: string, pillW: number)
	local o = table.clone(SECTION_STYLE)
	o.pillW = pillW
	Kit.sectionHeader(parent, 0, y, w, text, o)
end

-- Faceted pedestal: shadowed base slab, gold trim ring, lit top plate.
local function pedestal(p: Instance, cx: number, baseY: number, w: number, z: number)
	local f = Kit.holder(p, cx - w / 2, baseY - w * 0.5, w, w * 0.56, z, "Pedestal")
	local stone = Color3.fromRGB(128, 84, 214)
	local ink = Color3.fromRGB(26, 12, 44)
	-- base slab
	Kit.octagon(f, 0, w * 0.3, w, w * 0.24, w * 0.1, ink, z)
	Kit.octagon(f, w * 0.02, w * 0.31, w * 0.96, w * 0.2, w * 0.09, Kit.shade(stone, -0.15), z + 1)
	local litBase = Kit.clip(f, w * 0.02, w * 0.31, w * 0.48, w * 0.2, z + 2, "BaseLit")
	Kit.octagon(litBase, 0, 0, w * 0.96, w * 0.2, w * 0.09, Kit.shade(stone, 0.05), z + 2)
	-- gold trim
	Kit.rect(f, w * 0.06, w * 0.29, w * 0.88, w * 0.035, C.Gold, z + 3, "Trim")
	Kit.rect(f, w * 0.06, w * 0.315, w * 0.88, w * 0.012, Kit.shade(C.Gold, -0.3), z + 3, "TrimShade")
	-- top plate
	Kit.octagon(f, w * 0.1, w * 0.12, w * 0.8, w * 0.2, w * 0.08, ink, z + 4)
	Kit.octagon(f, w * 0.12, w * 0.13, w * 0.76, w * 0.17, w * 0.07, stone, z + 5)
	local litTop = Kit.clip(f, w * 0.12, w * 0.13, w * 0.76, w * 0.08, z + 6, "TopLit")
	Kit.octagon(litTop, 0, 0, w * 0.76, w * 0.17, w * 0.07, Kit.shade(stone, 0.3), z + 6)
	-- inset gems on the base
	for i, gc in { Color3.fromRGB(255, 77, 141), Color3.fromRGB(63, 169, 245), Color3.fromRGB(92, 214, 92) } do
		Kit.icon("gem", f, w * (0.3 + (i - 1) * 0.2), w * 0.41, w * 0.07, z + 7, gc)
	end
	return f
end

--------------------------------------------------------------------- root
local gui = Kit.new("ScreenGui", {
	Name = "StoreUI", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

local dim = Kit.new("Frame", {
	Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Dim, BackgroundTransparency = 1, BorderSizePixel = 0,
}, gui)

local W, H = CONFIG.DesignSize.X, CONFIG.DesignSize.Y
local store = Kit.new("Frame", {
	Name = "Store", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 29),
	Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1,
}, gui)
local uiScale = Kit.new("UIScale", {}, store)
local fitted = Kit.fitScale(uiScale, W, H, CONFIG.ScreenMargin)

-- panel
Kit.gem(store, 0, 0, W, H, {
	cut = 24, outline = C.Outline, outlineW = 5, rim = C.PanelRim, rimW = 8, face = C.Panel,
	faceLight = Kit.shade(C.Panel, 0.03), z = 1, name = "Panel", shadow = 10, bevel = false,
})

--------------------------------------------------------------------- header
local HX, HY, HW, HH = 13, 13, W - 26, 86
local header = Kit.clip(store, HX, HY, HW, HH, 3, "Header")
Kit.lowpoly(header, HW, HH, C.Header, { cell = 62, seed = 9, z = 3, gradient = 0.18 })
local hot = Kit.holder(header, HW * 0.45, 0, HW * 0.55, HH, 4, "Hot")
Kit.tri(hot, 0, 0, HW * 0.2, HH, "BR", C.HeaderHot, 4, 0.35)
Kit.rect(hot, HW * 0.2, 0, HW * 0.35, HH, C.HeaderHot, 4, "HotFill").BackgroundTransparency = 0.35
Kit.shine(header, HW, HH, 6, 0.8, 70)
Kit.rect(store, HX, HY + HH, HW, 4, C.Outline, 5, "HeaderEdge")

Kit.text(store, 34, 16, 190, 80, "Shop", {
	font = FONT, size = 58, stroke = 4, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left, name = "Title",
})

-- coin pill (counts up on open)
local pill = Kit.gem(store, 560, 30, 230, 50, {
	cut = 10, outline = C.Outline, outlineW = 3, rim = Kit.shade(C.Pill, -0.2), rimW = 4, face = C.Pill, z = 6, name = "Coins",
})
local coinIcon = Kit.icon("coin", pill.frame, 28, 25, 36, 12)
Kit.pulse(coinIcon, 0.92, 1.08, 1.6)
local coinAmt = Kit.text(pill.frame, 54, 0, 120, 50, "0", {
	font = FONT, size = 24, stroke = 2, strokeColor = C.Outline, z = 14, alignX = Enum.TextXAlignment.Left, name = "Amount",
})
Kit.countUp(coinAmt, CONFIG.PlayerCoins, 0.9, 0.25)

local scroller -- forward
local SECTION_Y = { Deals = 0, Daily = 322, Passes = 572, Coins = 1036 }
local function scrollTo(name: string)
	if scroller then
		TweenService:Create(scroller, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			CanvasPosition = Vector2.new(0, SECTION_Y[name]),
		}):Play()
	end
end

Kit.button(pill.frame, 186, 8, 36, 34, {
	color = C.Buy, outline = C.Outline, text = "+", font = FONT, textSize = 28, stroke = 2, cut = 6, z = 16,
	name = "AddCoins", onClick = function()
		scrollTo("Coins")
	end,
})

Kit.button(store, W - 104, 24, 66, 62, {
	color = C.Close, outline = C.Outline, text = "X", font = FONT, textSize = 38, stroke = 3, cut = 12, z = 8,
	name = "Close", onClick = function()
		TweenService:Create(uiScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = fitted * 0.6 }):Play()
		TweenService:Create(dim, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
		task.delay(0.18, function()
			gui.Enabled = false
		end)
	end,
})

--------------------------------------------------------------------- tabs
local TAB_W, TAB_H, TAB_Y = 150, 42, 110
local TAB_ORDER = { { "Deals", "crown" }, { "Daily", "potion" }, { "Passes", "bolt" }, { "Coins", "coin" } }
local tabX = {}
for i, info in TAB_ORDER do
	local name = info[1]
	tabX[name] = 26 + (i - 1) * (TAB_W + 12)
	Kit.gem(store, tabX[name], TAB_Y, TAB_W, TAB_H, {
		cut = 8, outline = C.Outline, outlineW = 3, rim = Kit.shade(C.TabIdle, -0.2), rimW = 3, face = C.TabIdle, z = 4, name = name .. "Back",
	})
end
local slider = Kit.button(store, tabX.Deals, TAB_Y, TAB_W, TAB_H, { color = C.TabActive, outline = C.Outline, cut = 8, z = 6, name = "ActivePill" })
slider.hit.Visible = false
local tabs = {}
local function selectTab(name: string, instant: boolean?)
	for tabName, t in tabs do
		local active = tabName == name
		TweenService:Create(t.label, TweenInfo.new(0.2), { TextColor3 = active and Color3.new(1, 1, 1) or C.TabText }):Play()
	end
	if instant then
		slider.root.Position = UDim2.fromOffset(tabX[name], TAB_Y)
	else
		TweenService:Create(slider.root, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(tabX[name], TAB_Y),
		}):Play()
		scrollTo(name)
	end
end
for _, info in TAB_ORDER do
	local name = info[1]
	local x = tabX[name]
	local ic = Kit.icon(info[2], store, x + 26, TAB_Y + TAB_H / 2, 26, 12, Color3.fromRGB(255, 120, 190))
	local icScale = Kit.new("UIScale", {}, ic)
	local label = Kit.text(store, x + 44, TAB_Y, TAB_W - 50, TAB_H, name, {
		font = FONT, size = 21, color = C.TabText, stroke = 2, strokeColor = C.Outline, z = 12,
		alignX = Enum.TextXAlignment.Left, name = name .. "Label",
	})
	local hit = Kit.new("TextButton", {
		Name = name .. "Tab", Position = UDim2.fromOffset(x, TAB_Y), Size = UDim2.fromOffset(TAB_W, TAB_H),
		BackgroundTransparency = 1, Text = "", ZIndex = 20,
	}, store)
	hit.MouseEnter:Connect(function()
		TweenService:Create(icScale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1.25 }):Play()
	end)
	hit.MouseLeave:Connect(function()
		TweenService:Create(icScale, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end)
	hit.Activated:Connect(function()
		selectTab(name)
	end)
	tabs[name] = { label = label }
end

--------------------------------------------------------------------- content
local SX, SY = 16, 162
scroller = Kit.new("ScrollingFrame", {
	Name = "Content", Position = UDim2.fromOffset(SX, SY), Size = UDim2.fromOffset(W - 2 * SX, H - SY - 16),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 1340),
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.5,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3,
}, store)
local CW = W - 2 * SX - 34
local canvas = Kit.holder(scroller, 12, 16, CW, 1310, 1, "Canvas")

-- royal bundle: deal (left) + showcase stage (right) ------------------
do
	local r = CONFIG.Royal
	local RW, RH = CW, 290
	local g, fw, fh = card(canvas, 0, 0, RW, RH, r.Color, 2, 5, "Royal")
	Kit.rainbowFrame(g.frame, -8, -8, RW + 16, RH + 16, 22, 0)
	Kit.shine(g.face, fw, fh, 5, 1.0, 64)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 8, "Body")

	-- left: the deal
	local limited = Kit.tag(body, 18, 14, 132, 32, "LIMITED!", { color = C.Sale, font = FONT, size = 19, stroke = 2, rotation = -5, z = 12 })
	Kit.pulse(limited, 0.94, 1.07, 1.2)
	local title = Kit.text(body, 18, 52, 440, 62, r.Title, {
		font = FONT, size = 54, stroke = 4, strokeColor = C.Outline, z = 10, alignX = Enum.TextXAlignment.Left,
	})
	Kit.rainbowText(title, 0.22)
	Kit.text(body, 18, 112, 440, 26, r.Subtitle, {
		font = FONT, size = 19, color = Color3.fromRGB(255, 240, 210), stroke = 2, strokeColor = C.Outline, z = 10,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 18, 148, 200, 30, 8, Color3.fromRGB(40, 14, 70), 9)
	local timer = Kit.text(body, 18, 148, 200, 30, "Ends in " .. clock(r.EndsInSeconds), {
		font = FONT, size = 18, color = Color3.fromRGB(255, 220, 110), z = 10, name = "Countdown",
	})
	local left = r.EndsInSeconds
	Kit.anim.add(function(_, dt)
		left -= dt
		timer.Text = "Ends in " .. clock(left)
	end)
	Kit.text(body, 18, 202, 86, 44, r.OldPrice, {
		font = FONT, size = 24, color = Color3.fromRGB(255, 200, 210), stroke = 2, strokeColor = C.Outline, z = 10,
	})
	Kit.rect(body, 16, 222, 90, 4, C.Sale, 11, "Strike").Rotation = -8
	Kit.priceButton(body, 112, 194, 190, 58, r.Price, { color = C.Buy, font = FONT, z = 10, shinePeriod = 2.6, onClick = function()
		promptProduct(r.ProductId)
	end })
	local save = Kit.tag(body, 314, 204, 124, 40, r.Save, { color = C.Sale, font = FONT, size = 20, stroke = 2, rotation = -6, z = 14 })
	Kit.pulse(save, 0.94, 1.08, 0.9, 0.3)

	-- right: the showcase stage
	local stW, stH = 400, fh - 20
	local stX = fw - stW - 10
	local stage = Kit.gem(body, stX, 10, stW, stH, {
		cut = 16, outline = C.Outline, outlineW = 3, rim = Kit.shade(r.Stage, -0.3), rimW = 4,
		face = r.Stage, z = 9, name = "Stage",
	})
	local sw, sh = stW - 14, stH - 14
	Kit.lowpoly(stage.face, sw, sh, r.Stage, { cell = 56, seed = 21, z = 11, gradient = 0.3 })
	Kit.spinRays(stage.face, sw / 2, sh * 0.55, 16, 280, 26, Color3.fromRGB(255, 225, 140), 0.82, 12, 10)
	Kit.glow(stage.face, sw / 2, sh * 0.5, 120, Color3.fromRGB(255, 205, 90), 13, 5)
	local floor = pedestal(stage.face, sw / 2, sh + 2, 280, 14)
	floor.Name = "Pedestal"
	-- items standing on the pedestal's top plate
	local items = Kit.holder(stage.face, 0, 0, sw, sh, 30, "Items")
	local crown = Kit.icon("crown", items, sw / 2, 64, 120, 40)
	local chest = Kit.icon("chest", items, sw / 2 - 112, 116, 90, 36)
	local egg = Kit.icon("egg", items, sw / 2 + 112, 114, 86, 36, Color3.fromRGB(255, 170, 40))
	local gemA = Kit.icon("gem", items, sw / 2 - 150, 46, 50, 44, Color3.fromRGB(205, 92, 255))
	local coinA = Kit.icon("coin", items, sw / 2 + 150, 42, 48, 44)
	local coinB = Kit.icon("coin", items, sw / 2, 150, 42, 46)
	Kit.bob(crown, 7, 2.6)
	Kit.bob(chest, 4, 2.6, 0.3)
	Kit.bob(egg, 5, 2.6, 0.55)
	Kit.bob(gemA, 6, 2.0, 0.2)
	Kit.bob(coinA, 6, 1.8, 0.7)
	Kit.bob(coinB, 4, 2.2, 0.4)
	-- twinkling sparkles
	for i, sp in { { -0.3, 0.3 }, { 0.3, 0.12 }, { 0.44, 0.48 }, { -0.44, 0.5 }, { 0.12, 0.05 } } do
		local s = Kit.diamond(items, sw / 2 + sw * sp[1], sh * sp[2], 7, Color3.new(1, 1, 1), 50, "Sparkle")
		Kit.pulse(s, 0.4, 1.3, 1.1 + i * 0.17, i * 0.21)
	end
	local inside = Kit.tag(stage.frame, 12, 12, 132, 28, "5 ITEMS INSIDE", {
		color = Color3.fromRGB(255, 170, 40), font = FONT, size = 15, stroke = 2, z = 60,
	})
	Kit.pulse(inside, 0.96, 1.05, 1.6)
end

-- daily deals: own color and timer each ---------------------------------
section(canvas, SECTION_Y.Daily - 6, CW, "Daily Deals", 260)
local dailyW = (CW - 2 * 18) / 3
for i, d in CONFIG.Daily do
	local x = (i - 1) * (dailyW + 18)
	local g, fw, fh = card(canvas, x, SECTION_Y.Daily + 50, dailyW, 176, d.Color, 1, 70 + i, "Daily" .. i)
	Kit.spinRays(g.face, 62, 84, 10, 130, 18, Color3.new(1, 1, 1), 0.85, 4, -10 + i * 4)
	Kit.glow(g.face, 62, 84, 54, Kit.shade(d.Color, 0.55), 5, 3)
	Kit.shine(g.face, fw, fh, 5.5, i * 1.1, 40)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local ic = Kit.icon(d.Icon, body, 62, 78, 82, 8, d.IconColor)
	Kit.bob(ic, 5, 2.1, i * 0.3)
	Kit.text(body, 118, 4, fw - 124, 34, d.Title, {
		font = FONT, size = 25, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 118, 36, fw - 124, 22, d.Sub, {
		font = FONT, size = 15, color = Color3.fromRGB(255, 245, 235), stroke = 2, strokeColor = C.Outline, z = 8,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 12, fh - 30, 100, 24, 6, Color3.fromRGB(30, 12, 40), 9)
	local chip = Kit.text(body, 12, fh - 30, 100, 24, clock(d.Timer), {
		font = FONT, size = 15, color = Color3.fromRGB(255, 230, 140), z = 10, name = "Timer",
	})
	local left = d.Timer
	Kit.anim.add(function(_, dt)
		left -= dt
		chip.Text = clock(left)
	end)
	Kit.text(body, 118, 66, 54, 30, d.OldPrice, {
		font = FONT, size = 18, color = Color3.fromRGB(255, 225, 225), stroke = 2, strokeColor = C.Outline, z = 8,
	})
	Kit.rect(body, 120, 80, 50, 3, C.Sale, 9, "Strike").Rotation = -10
	Kit.priceButton(body, 118, 100, fw - 128, 46, d.Price, { font = FONT, z = 8, onClick = function()
		promptProduct(d.ProductId)
	end })
	local tag = Kit.tag(g.frame, dailyW - 62, -18, 72, 26, "-50%", { color = C.Sale, font = FONT, size = 17, stroke = 2, rotation = 6, z = 14 })
	Kit.pulse(tag, 0.94, 1.08, 1.0, i * 0.25)
end

-- gamepasses: 3 x 2, each its own color ---------------------------------
section(canvas, SECTION_Y.Passes - 6, CW, "Gamepasses", 260)
local passW = (CW - 2 * 18) / 3
for i, p in CONFIG.Gamepasses do
	local col, row = (i - 1) % 3, (i - 1) // 3
	local x = col * (passW + 18)
	local y = SECTION_Y.Passes + 50 + row * 206
	local g, fw, fh = card(canvas, x, y, passW, 190, p.Color, 1, 30 + i, "Pass" .. i)
	Kit.spinRays(g.face, 62, 100, 10, 140, 18, Color3.new(1, 1, 1), 0.86, 4, 8 + i * 2)
	Kit.glow(g.face, 62, 100, 56, Kit.shade(p.Color, 0.55), 5, 3)
	Kit.shine(g.face, fw, fh, 5, i * 0.9, 40)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.text(body, 12, 2, fw - 18, 38, p.Title, {
		font = FONT, size = 28, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 18, 54, 88, 88, 26, Kit.shade(p.Color, 0.3), 7)
	local ic = Kit.icon(p.Icon, body, 62, 98, 74, 8, p.IconColor)
	Kit.bob(ic, 5, 2.2, i * 0.27)
	Kit.text(body, 116, 46, fw - 122, 50, p.Desc, {
		font = FONT, size = 17, stroke = 2, strokeColor = C.Outline, z = 8, wrapped = true,
	}).TextWrapped = true
	Kit.priceButton(body, 116, 108, fw - 126, 44, p.Price, { font = FONT, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- coin tiers ------------------------------------------------------------
section(canvas, SECTION_Y.Coins - 6, CW, "Coins", 200)
local tierW = (CW - 3 * 14) / 4
local PILE = {
	[1] = { { 0, 0, 86 } },
	[3] = { { -32, 14, 60 }, { 32, 14, 60 }, { 0, -14, 70 } },
	[5] = { { -48, 20, 52 }, { 48, 20, 52 }, { -22, -8, 58 }, { 22, -8, 58 }, { 0, 24, 62 } },
	[8] = { { -58, 26, 46 }, { 58, 26, 46 }, { -38, -2, 50 }, { 38, -2, 50 }, { -16, 28, 52 }, { 16, 28, 52 }, { 0, -28, 58 }, { 0, 6, 60 } },
}
for i, t in CONFIG.CoinTiers do
	local x = (i - 1) * (tierW + 14)
	local color = CONFIG.CoinTierColors[i]
	local g, fw, fh = card(canvas, x, SECTION_Y.Coins + 66, tierW, 238, color, 1, 50 + i, "Tier" .. i)
	Kit.spinRays(g.face, fw / 2, 74, 10, 160, 20, Color3.new(1, 1, 1), 0.86, 4, 7)
	Kit.glow(g.face, fw / 2, 74, 50 + i * 6, Color3.fromRGB(255, 230, 140), 5, 3)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local pile = Kit.holder(body, 0, 0, fw, 140, 8, "Pile")
	for k, c in PILE[t.Coins] do
		Kit.icon("coin", pile, fw / 2 + c[1], 74 + c[2], c[3], 8 + k * 8)
	end
	Kit.bob(pile, 4, 2.6, i * 0.2)
	Kit.octagon(body, 8, 136, fw - 16, 32, 8, Color3.fromRGB(34, 16, 56), 7)
	Kit.icon("coin", body, 26, 152, 24, 70)
	local amt = Kit.text(body, 36, 136, fw - 48, 32, "+0", { font = FONT, size = 19, stroke = 2, strokeColor = C.Outline, z = 80, name = "Amount" })
	Kit.countUp(amt, t.Amount, 0.8, 0.3 + i * 0.08, "+")
	Kit.priceButton(body, 6, 174, fw - 12, 44, t.Price, { font = FONT, z = 80, onClick = function()
		promptProduct(t.ProductId)
	end })
	if t.Ribbon then
		local rib = Kit.tag(g.frame, tierW / 2 - 74, -14, 148, 30, t.Ribbon, {
			color = t.RibbonColor, font = FONT, size = 17, stroke = 2, z = 90,
		})
		Kit.pulse(rib, 0.96, 1.05, 1.4, i * 0.2)
	end
end

--------------------------------------------------------------------- open
selectTab("Deals", true)
uiScale.Scale = fitted * 0.7
TweenService:Create(uiScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.5 }):Play()
Kit.stagger(entrance, 0.05, 0.14)
