--!strict
-- UI-03 result 2 - "Arcade Royale II" gamepass / product store (low-poly, kit v3)
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Evolves UI-02 r5 (L6/F6): same framed charcoal modal + violet->magenta
-- header, but navigation is a LEFT side tab column (Kit.sideTabs) whose
-- highlight slides between tabs (UI-02 r3's side tabs scored F7). The Royal Bundle special deal is
-- the star (rainbow frame, glow, spinning rays, bobbing art, countdown), each
-- gamepass has its own color and art, and the whole store animates while idle.
-- Replace the 0 ids in CONFIG with your real gamepass / developer product ids.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

--#include LowPolyKit

local player = Players.LocalPlayer

--------------------------------------------------------------------- CONFIG
local CONFIG = {
	DesignSize = Vector2.new(960, 600),
	ScreenMargin = 0.94,
	Font = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
	Colors = {
		Dim = Color3.fromRGB(10, 10, 16),
		Outline = Color3.fromRGB(18, 19, 24),
		Panel = Color3.fromRGB(35, 37, 47),
		PanelRim = Color3.fromRGB(46, 49, 61),
		Header = Color3.fromRGB(122, 76, 255),
		HeaderHot = Color3.fromRGB(226, 70, 220),
		TabIdle = Color3.fromRGB(52, 55, 68),
		TabText = Color3.fromRGB(200, 182, 236),
		TabActive = Color3.fromRGB(255, 70, 190),
		Buy = Color3.fromRGB(98, 222, 66),
		Gift = Color3.fromRGB(63, 169, 245),
		Close = Color3.fromRGB(255, 72, 88),
		Sale = Color3.fromRGB(255, 59, 92),
		Pill = Color3.fromRGB(58, 61, 76),
	},
	PlayerCash = 12450,
	Royal = {
		Title = "Royal Bundle",
		Subtitle = "VIP + x2 Money + $500K Cash",
		OldPrice = "1,499", Price = "599", Save = "SAVE 60%",
		EndsInSeconds = 5 * 3600 + 27 * 60 + 41,
		Color = Color3.fromRGB(128, 52, 214), ProductId = 0,
	},
	Gamepasses = {
		{ Title = "x2 Money", Desc = "Double money\nfrom every animal!", Price = "149", Icon = "cash", Color = Color3.fromRGB(62, 139, 255), Id = 0 },
		{ Title = "x2 Range", Desc = "Double range from\nevery training!", Price = "149", Icon = "target", Color = Color3.fromRGB(155, 91, 255), Id = 0 },
		{ Title = "VIP", Desc = "Gold name tag +\nVIP-only area!", Price = "349", Icon = "crown", Color = Color3.fromRGB(255, 150, 30), Id = 0 },
		{ Title = "Lucky", Desc = "+50% chance for\nrare animals!", Price = "249", Icon = "clover", IconColor = Color3.fromRGB(130, 245, 100), Color = Color3.fromRGB(34, 176, 104), Id = 0 },
	},
	Gift = { Title = "Gift a Pass", Desc = "Surprise a friend with any gamepass!", Color = Color3.fromRGB(232, 64, 160) },
	CoinTiers = {
		{ Amount = 50000, Price = "24", Piles = 1, ProductId = 0 },
		{ Amount = 100000, Price = "59", Piles = 2, Ribbon = "Good Value", RibbonColor = Color3.fromRGB(47, 107, 255), ProductId = 0 },
		{ Amount = 500000, Price = "79", Piles = 4, Ribbon = "Great Value", RibbonColor = Color3.fromRGB(255, 154, 31), ProductId = 0 },
		{ Amount = 1000000, Price = "199", Piles = 6, Ribbon = "Most Value", RibbonColor = Color3.fromRGB(255, 77, 141), ProductId = 0 },
	},
	CoinTierColors = { Color3.fromRGB(56, 168, 72), Color3.fromRGB(96, 180, 56), Color3.fromRGB(168, 180, 40), Color3.fromRGB(226, 166, 36) },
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

-- Local icon: low-poly target (red/white rings, crosshair).
local function targetIcon(p: Instance, cx: number, cy: number, s: number, z: number): Frame
	local f = Kit.holder(p, cx - s / 2, cy - s / 2, s, s, z, "IconTarget")
	local red = Color3.fromRGB(235, 52, 52)
	Kit.rect(f, s * 0.47, 0, s * 0.06, s, Color3.fromRGB(60, 16, 16), z, "CrossV")
	Kit.rect(f, 0, s * 0.47, s, s * 0.06, Color3.fromRGB(60, 16, 16), z, "CrossH")
	local rings = { { 0.84, Color3.fromRGB(60, 16, 16) }, { 0.76, red }, { 0.56, Color3.new(1, 1, 1) }, { 0.38, red }, { 0.18, Color3.new(1, 1, 1) } }
	for i, r in rings do
		local d = s * r[1]
		Kit.octagon(f, (s - d) / 2, (s - d) / 2, d, d, d * 0.29, r[2], z + i)
	end
	local c = Kit.clip(f, s * 0.12, s * 0.12, s * 0.76, s * 0.3, z + 6, "Lit")
	local lit = Kit.rect(c, 0, 0, s * 0.76, s * 0.3, Color3.new(1, 1, 1), z + 6, "Light")
	lit.BackgroundTransparency = 0.82
	return f
end

local function icon(kind: string, p: Instance, cx: number, cy: number, s: number, z: number, color: Color3?): Frame
	if kind == "target" then
		return targetIcon(p, cx, cy, s, z)
	end
	return Kit.icon(kind, p, cx, cy, s, z, color)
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
local panel = Kit.gem(store, 0, 0, W, H, {
	cut = 24, outline = C.Outline, outlineW = 5, rim = C.PanelRim, rimW = 8, face = C.Panel,
	faceLight = Kit.shade(C.Panel, 0.03), z = 1, name = "Panel", shadow = 10,
})

--------------------------------------------------------------------- header
local HX, HY, HW, HH = 13, 13, W - 26, 86
local header = Kit.clip(store, HX, HY, HW, HH, 3, "Header")
Kit.lowpoly(header, HW, HH, C.Header, { cell = 62, seed = 7, z = 3, gradient = 0.18 })
-- violet -> magenta: translucent hot triangle field on the right half
local hot = Kit.holder(header, HW * 0.45, 0, HW * 0.55, HH, 4, "Hot")
Kit.tri(hot, 0, 0, HW * 0.2, HH, "BR", C.HeaderHot, 4, 0.35)
Kit.rect(hot, HW * 0.2, 0, HW * 0.35, HH, C.HeaderHot, 4, "HotFill").BackgroundTransparency = 0.35
Kit.shine(header, HW, HH, 6, 0.8, 70)
Kit.rect(store, HX, HY + HH, HW, 4, C.Outline, 5, "HeaderEdge")

Kit.text(store, 34, 16, 190, 80, "Shop", {
	font = FONT, size = 58, stroke = 4, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left, name = "Title",
})

-- cash pill (counts up on open)
local pill = Kit.gem(store, 232, 30, 214, 50, {
	cut = 10, outline = C.Outline, outlineW = 3, rim = Kit.shade(C.Pill, -0.2), rimW = 4, face = C.Pill, z = 6, name = "Cash",
})
local cashIcon = Kit.icon("cash", pill.frame, 30, 25, 40, 12)
Kit.pulse(cashIcon, 0.92, 1.08, 1.6)
local cashAmt = Kit.text(pill.frame, 56, 0, 150, 50, "$0", {
	font = FONT, size = 24, stroke = 2, strokeColor = C.Outline, z = 14, alignX = Enum.TextXAlignment.Left, name = "Amount",
})
Kit.countUp(cashAmt, CONFIG.PlayerCash, 0.9, 0.25, "$")

local gift = Kit.button(store, W - 260, 28, 136, 54, {
	color = C.Gift, outline = C.Outline, text = "Gift!", font = FONT, textSize = 26, stroke = 2, cut = 10, z = 8, name = "Gift",
})
Kit.icon("chest", gift.root, 24, 26, 34, 20)
gift.label.Position = UDim2.fromOffset(18, 0)
Kit.pulse(gift.root, 0.97, 1.03, 1.8)

local fittedRef = fitted
Kit.button(store, W - 104, 24, 66, 62, {
	color = C.Close, outline = C.Outline, text = "X", font = FONT, textSize = 38, stroke = 3, cut = 12, z = 8,
	name = "Close", onClick = function()
		TweenService:Create(uiScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = fittedRef * 0.6 }):Play()
		TweenService:Create(dim, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
		task.delay(0.18, function()
			gui.Enabled = false
		end)
	end,
})

--------------------------------------------------------------------- tabs
local scroller -- forward
local SECTION_Y = { Deals = 0, Passes = 282, Coins = 774, Gifts = 1380 }
local TABS_X, TABS_Y, TABS_W = 26, 118, 168
local sideTabs = Kit.sideTabs(store, TABS_X, TABS_Y, TABS_W, {
	{ "Deals", "crown" }, { "Passes", "bolt" }, { "Coins", "coin" }, { "Gifts", "chest" },
}, {
	font = FONT, active = C.TabActive, idle = C.TabIdle, idleText = C.TabText, outline = C.Outline,
	iconColor = Color3.fromRGB(255, 214, 60), z = 6, tabH = 54, gap = 14, textSize = 23,
	onSelect = function(name)
		if scroller then
			TweenService:Create(scroller, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				CanvasPosition = Vector2.new(0, SECTION_Y[name]),
			}):Play()
		end
	end,
})
local function selectTab(name: string, instant: boolean?)
	sideTabs.select(name, instant)
end

--------------------------------------------------------------------- content
local SX, SY = 208, 110
scroller = Kit.new("ScrollingFrame", {
	Name = "Content", Position = UDim2.fromOffset(SX, SY), Size = UDim2.fromOffset(W - SX - 16, H - SY - 18),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 1640),
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.5,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3,
}, store)
local CW = W - SX - 16 - 34 -- content width
local canvas = Kit.holder(scroller, 12, 16, CW, 1600, 1, "Canvas")

-- royal bundle special deal --------------------------------------------
do
	local r = CONFIG.Royal
	local RW, RH = CW, 252
	local g, fw, fh = card(canvas, 0, 0, RW, RH, r.Color, 2, 5, "Royal")
	Kit.rainbowFrame(g.frame, -8, -8, RW + 16, RH + 16, 22, 0)
	Kit.spinRays(g.face, fw - 120, fh / 2, 14, 320, 30, Color3.fromRGB(255, 230, 150), 0.84, 4, 8)
	Kit.glow(g.face, fw - 120, fh / 2 + 8, 124, Color3.fromRGB(255, 205, 80), 5, 4)
	Kit.shine(g.face, fw, fh, 4.5, 1.0, 64)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 8, "Body")
	local limited = Kit.tag(body, 18, 14, 132, 32, "LIMITED!", { color = C.Sale, font = FONT, size = 19, stroke = 2, rotation = -5, z = 12 })
	Kit.pulse(limited, 0.94, 1.07, 1.2)
	local title = Kit.text(body, 18, 50, 380, 62, r.Title, {
		font = FONT, size = 50, stroke = 4, strokeColor = C.Outline, z = 10, alignX = Enum.TextXAlignment.Left,
	})
	Kit.rainbowText(title, 0.22)
	Kit.text(body, 18, 108, 420, 26, r.Subtitle, {
		font = FONT, size = 20, color = Color3.fromRGB(255, 240, 200), stroke = 2, strokeColor = C.Outline, z = 10,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 18, 140, 196, 30, 8, Color3.fromRGB(40, 14, 70), 9)
	local timer = Kit.text(body, 18, 140, 196, 30, "Ends in " .. clock(r.EndsInSeconds), {
		font = FONT, size = 18, color = Color3.fromRGB(255, 220, 110), z = 10, name = "Countdown",
	})
	local left = r.EndsInSeconds
	Kit.anim.add(function(_, dt)
		left -= dt
		timer.Text = "Ends in " .. clock(left)
	end)
	Kit.text(body, 18, 180, 86, 44, r.OldPrice, {
		font = FONT, size = 24, color = Color3.fromRGB(255, 200, 210), stroke = 2, strokeColor = C.Outline, z = 10,
	})
	Kit.rect(body, 16, 200, 90, 4, C.Sale, 11, "Strike").Rotation = -8
	Kit.priceButton(body, 112, 172, 186, 56, r.Price, { color = C.Buy, font = FONT, z = 10, shinePeriod = 2.6, onClick = function()
		promptProduct(r.ProductId)
	end })
	local save = Kit.tag(body, 308, 182, 124, 40, r.Save, { color = C.Sale, font = FONT, size = 20, stroke = 2, rotation = -6, z = 14 })
	Kit.pulse(save, 0.94, 1.08, 0.9, 0.3)
	-- art cluster
	local chest = Kit.icon("chest", body, fw - 176, 162, 100, 10)
	local crown = Kit.icon("crown", body, fw - 118, 74, 124, 11)
	local coinA = Kit.icon("coin", body, fw - 56, 170, 68, 12)
	local coinB = Kit.icon("coin", body, fw - 34, 52, 46, 12)
	local coinC = Kit.icon("coin", body, fw - 216, 64, 40, 12)
	Kit.bob(crown, 6, 2.4)
	Kit.bob(chest, 4, 2.4, 0.33)
	Kit.bob(coinA, 5, 2.0, 0.6)
	Kit.bob(coinB, 6, 1.8, 0.15)
	Kit.bob(coinC, 5, 2.2, 0.8)
end

-- gamepasses ------------------------------------------------------------
Kit.sectionHeader(canvas, 0, SECTION_Y.Passes - 6, CW, "Gamepasses", {
	font = FONT, pillW = 260, z = 1, face = Color3.fromRGB(58, 61, 76), rim = Color3.fromRGB(43, 45, 56),
	outline = C.Outline, lineColor = Color3.fromRGB(74, 77, 92),
})
local passW = (CW - 20) / 2
for i, p in CONFIG.Gamepasses do
	local x = ((i - 1) % 2) * (passW + 20)
	local y = SECTION_Y.Passes + 54 + ((i - 1) // 2) * 214
	local g, fw, fh = card(canvas, x, y, passW, 194, p.Color, 1, 30 + i, "Pass" .. i)
	Kit.spinRays(g.face, 74, 106, 10, 150, 20, Color3.new(1, 1, 1), 0.86, 4, 9 + i * 3)
	Kit.glow(g.face, 74, 106, 64, Kit.shade(p.Color, 0.55), 5, 3)
	Kit.shine(g.face, fw, fh, 5, i * 1.4, 44)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.text(body, 14, 2, fw - 20, 44, p.Title, {
		font = FONT, size = 34, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.octagon(body, 22, 54, 104, 104, 30, Kit.shade(p.Color, 0.32), 7)
	local ic = icon(p.Icon, body, 74, 106, 84, 8, p.IconColor)
	Kit.bob(ic, 5, 2.2, i * 0.35)
	Kit.text(body, 136, 46, fw - 142, 64, p.Desc, {
		font = FONT, size = 19, stroke = 2, strokeColor = C.Outline, z = 8,
	})
	Kit.priceButton(body, 144, 116, fw - 156, 48, p.Price, { font = FONT, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- coin tiers ------------------------------------------------------------
Kit.sectionHeader(canvas, 0, SECTION_Y.Coins - 6, CW, "Coins", {
	font = FONT, pillW = 200, z = 1, face = Color3.fromRGB(58, 61, 76), rim = Color3.fromRGB(43, 45, 56),
	outline = C.Outline, lineColor = Color3.fromRGB(74, 77, 92),
})
local tierW = (CW - 20) / 2
local PILES = { -- cash stacks (dx, dy, size) relative to pile centre
	[1] = { { 0, 4, 84 } },
	[2] = { { -24, 10, 66 }, { 22, -8, 70 } },
	[4] = { { -36, 16, 56 }, { 34, 16, 56 }, { -14, -10, 58 }, { 18, -4, 62 } },
	[6] = { { -46, 22, 50 }, { 46, 22, 50 }, { -22, 2, 54 }, { 22, 2, 54 }, { 0, -22, 58 }, { 0, 26, 60 } },
}
for i, t in CONFIG.CoinTiers do
	local x = ((i - 1) % 2) * (tierW + 20)
	local y = SECTION_Y.Coins + 66 + ((i - 1) // 2) * 262
	local color = CONFIG.CoinTierColors[i]
	local g, fw, fh = card(canvas, x, y, tierW, 238, color, 1, 50 + i, "Tier" .. i)
	Kit.spinRays(g.face, fw / 2, 74, 10, 160, 20, Color3.new(1, 1, 1), 0.86, 4, 7)
	Kit.glow(g.face, fw / 2, 74, 50 + i * 6, Color3.fromRGB(255, 240, 160), 5, 3)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local pile = Kit.holder(body, 0, 0, fw, 140, 8, "Pile")
	for k, c in PILES[t.Piles] do
		Kit.icon("cash", pile, fw / 2 + c[1], 74 + c[2], c[3], 8 + k * 10)
	end
	Kit.bob(pile, 4, 2.6, i * 0.2)
	Kit.octagon(body, 40, 136, fw - 80, 32, 8, Color3.fromRGB(18, 40, 20), 7)
	Kit.icon("cash", body, 60, 152, 24, 70)
	local amt = Kit.text(body, 70, 136, fw - 120, 32, "+$0", { font = FONT, size = 20, stroke = 2, strokeColor = C.Outline, z = 80, name = "Amount" })
	Kit.countUp(amt, t.Amount, 0.8, 0.3 + i * 0.08, "+$")
	Kit.priceButton(body, 40, 174, fw - 80, 44, t.Price, { font = FONT, z = 80, onClick = function()
		promptProduct(t.ProductId)
	end })
	if t.Ribbon then
		local rib = Kit.tag(g.frame, tierW / 2 - 74, -14, 148, 30, t.Ribbon, {
			color = t.RibbonColor, font = FONT, size = 17, stroke = 2, z = 90,
		})
		Kit.pulse(rib, 0.96, 1.05, 1.4, i * 0.2)
	end
end

-- gifts ------------------------------------------------------------------
Kit.sectionHeader(canvas, 0, SECTION_Y.Gifts - 6, CW, "Gifts", {
	font = FONT, pillW = 200, z = 1, face = Color3.fromRGB(58, 61, 76), rim = Color3.fromRGB(43, 45, 56),
	outline = C.Outline, lineColor = Color3.fromRGB(74, 77, 92),
})
do
	local gf = CONFIG.Gift
	local g, fw, fh = card(canvas, 0, SECTION_Y.Gifts + 54, CW, 150, gf.Color, 1, 90, "GiftCard")
	Kit.spinRays(g.face, 80, fh / 2, 10, 160, 20, Color3.new(1, 1, 1), 0.85, 4, -9)
	Kit.glow(g.face, 80, fh / 2, 64, Color3.fromRGB(255, 200, 240), 5, 3)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	local ic = Kit.icon("chest", body, 80, fh / 2, 96, 8)
	Kit.bob(ic, 5, 2.2)
	Kit.text(body, 150, 14, fw - 330, 44, gf.Title, {
		font = FONT, size = 34, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 150, 58, fw - 330, 50, gf.Desc, {
		font = FONT, size = 19, stroke = 2, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left, wrapped = true,
	}).TextWrapped = true
	Kit.button(body, fw - 170, fh / 2 - 27, 156, 54, {
		color = C.Gift, outline = C.Outline, text = "Pick Pass", font = FONT, textSize = 22, stroke = 2, cut = 10, z = 10,
		name = "PickGift",
	})
end

--------------------------------------------------------------------- open
selectTab("Deals", true)
uiScale.Scale = fitted * 0.7
TweenService:Create(uiScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.5 }):Play()
Kit.stagger(entrance, 0.05, 0.14)
