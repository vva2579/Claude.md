--!strict
-- UI-01 result 5 - "Midnight" gamepass / product store
-- LocalScript: put in StarterPlayer > StarterPlayerScripts (or StarterGui).
-- Builds the whole ScreenGui from Frames (no image assets). Most restrained
-- palette of the set: dark navy low-poly surfaces everywhere, colour only on
-- icons, thin facet stripes, ribbons, the active tab and the price buttons.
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
		Dim = Color3.fromRGB(7, 10, 24),
		Outline = Color3.fromRGB(11, 15, 32),
		Navy = Color3.fromRGB(27, 36, 68),
		NavyRim = Color3.fromRGB(18, 26, 51),
		Bar = Color3.fromRGB(30, 40, 72),
		Muted = Color3.fromRGB(174, 182, 214),
		Accent = Color3.fromRGB(51, 214, 196),
		Buy = Color3.fromRGB(98, 222, 66),
		Close = Color3.fromRGB(255, 72, 88),
		Gem = Color3.fromRGB(51, 214, 196),
	},
	Hero = {
		Title = "Royal VIP Bundle",
		Subtitle = "VIP chat tag, x2 Coins and a golden trail",
		OldPrice = "999", Price = "599", ProductId = 0,
		Slides = 4, Slide = 1,
	},
	Gamepasses = {
		{ Title = "x2 Speed", Desc = "Run twice as fast, forever.", Price = "149", Icon = "bolt", Color = Color3.fromRGB(76, 141, 255), Id = 0 },
		{ Title = "VIP", Desc = "Gold name tag and VIP lounge.", Price = "349", Icon = "crown", Color = Color3.fromRGB(166, 107, 255), Id = 0 },
		{ Title = "x2 Coins", Desc = "Every coin you collect counts twice.", Price = "199", Icon = "coin", Color = Color3.fromRGB(255, 176, 46), Id = 0 },
		{ Title = "Lucky", Desc = "+50% chance for rare drops.", Price = "249", Icon = "clover", Color = Color3.fromRGB(255, 92, 154), Id = 0 },
	},
	Bundles = {
		{ Title = "Starter Pack", Contents = "2,000 Gems + Potion", Price = "99", Icons = { "gem", "potion" }, Ribbon = "Popular", RibbonColor = Color3.fromRGB(51, 214, 196), ProductId = 0 },
		{ Title = "Treasure Pack", Contents = "8,000 Gems + Chest", Price = "299", Icons = { "chest", "gem" }, Ribbon = "Best Value", RibbonColor = Color3.fromRGB(255, 176, 46), ProductId = 0 },
		{ Title = "Hero Pack", Contents = "Sword + Shield + Egg", Price = "499", Icons = { "sword", "shield" }, Ribbon = "Limited", RibbonColor = Color3.fromRGB(255, 92, 154), ProductId = 0 },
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

-- Dark outlined low-poly card: returns the gem, face width and face height.
local function card(parent: Instance, x: number, y: number, w: number, h: number, z: number, seed: number, name: string)
	local g = Kit.gem(parent, x, y, w, h, {
		cut = 14, outline = C.Outline, outlineW = 4, rim = C.NavyRim, rimW = 6, face = C.Navy, z = z, name = name,
	})
	local fw, fh = w - 20, h - 20 -- outline 4 + rim 6 on each side
	Kit.lowpoly(g.face, fw, fh, C.Navy, { cell = 70, seed = seed, z = z + 2, gradient = 0.1, jitter = 0.05 })
	return g, fw, fh
end

-- Translucent octagon without overlap seams: opaque pieces in a CanvasGroup.
local function softOctagon(parent: Instance, x: number, y: number, w: number, h: number, cut: number, color: Color3, transparency: number, z: number)
	local group = Kit.new("CanvasGroup", {
		Name = "Halo", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, GroupTransparency = transparency, ZIndex = z,
	}, parent)
	Kit.octagon(group, 0, 0, w, h, cut, color, z)
	return group
end

-- Coloured faceted icon tile (the only place a pass card gets its colour).
local function iconTile(parent: Instance, x: number, y: number, s: number, color: Color3, icon: string, z: number)
	local tile = Kit.gem(parent, x, y, s, s, {
		cut = 12, outline = C.Outline, outlineW = 3, rim = Kit.shade(color, -0.3), rimW = 5, face = color,
		faceLight = Kit.shade(color, 0.14), facetA = 0.7, facetB = 0.3, z = z, name = "IconTile",
	})
	local iconColor = icon == "bolt" and Color3.fromRGB(255, 220, 80) or Kit.shade(color, 0.25)
	if icon == "clover" then
		iconColor = Color3.fromRGB(120, 235, 110)
	end
	Kit.icon(icon, tile.frame, s / 2, s / 2, s * 0.68, z + 6, iconColor)
	return tile
end

--------------------------------------------------------------------- root
local gui = Kit.new("ScreenGui", {
	Name = "StoreUI", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

Kit.new("Frame", {
	Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Dim, BackgroundTransparency = 0.4,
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
local SECTION_Y = { Featured = 0, Passes = 254, Bundles = 606 }
local tabBar = Kit.gem(store, 184, 8, 440, 58, {
	cut = 12, outline = C.Outline, outlineW = 4, rim = C.NavyRim, rimW = 4, face = C.Bar,
	faceLight = Kit.shade(C.Bar, 0.04), z = 2, name = "Tabs",
})
local tabs = {}
local function selectTab(name: string)
	for tabName, t in tabs do
		local active = tabName == name
		t.bg.root.Visible = active
		t.label.TextColor3 = active and Color3.new(1, 1, 1) or C.Muted
	end
	if scroller then
		TweenService:Create(scroller, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {
			CanvasPosition = Vector2.new(0, SECTION_Y[name]),
		}):Play()
	end
end
for i, info in { { "Featured", "chest" }, { "Passes", "crown" }, { "Bundles", "gem" } } do
	local name, icon = info[1], info[2]
	local x = 12 + (i - 1) * 140
	local bg = Kit.button(tabBar.frame, x, 9, 136, 40, { color = C.Accent, outline = C.Outline, cut = 8, z = 6, name = name .. "Active" })
	Kit.icon(icon, tabBar.frame, x + 24, 29, 26, 14, C.Gem)
	local label = Kit.text(tabBar.frame, x + 40, 9, 92, 40, name, {
		font = F.Body, size = 20, color = C.Muted, stroke = 2, strokeColor = C.Outline, z = 14,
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
	cut = 12, outline = C.Outline, outlineW = 4, rim = C.NavyRim, rimW = 4, face = C.Bar, z = 2, name = "Currency",
})
Kit.icon("gem", cur.frame, 32, 27, 34, 10, C.Gem)
Kit.text(cur.frame, 56, 0, 120, 54, CONFIG.PlayerGems, {
	font = F.Body, size = 26, color = Color3.new(1, 1, 1), stroke = 2, strokeColor = C.Outline, z = 10,
	alignX = Enum.TextXAlignment.Left, name = "Amount",
})
Kit.button(cur.frame, 190, 9, 38, 36, {
	color = C.Buy, outline = C.Outline, text = "+", font = F.Title, textSize = 28, stroke = 2, cut = 6, z = 10,
	name = "AddGems", onClick = function()
		selectTab("Bundles")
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
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 936),
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.5,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2,
}, store)
local CW = W - 20 -- content width (room for the scrollbar)
-- 16px top margin so ribbons that poke above a card are not clipped
local canvas = Kit.holder(scroller, 0, 16, CW, 920, 1, "Canvas")

-- hero carousel -----------------------------------------------------------
do
	local hero = CONFIG.Hero
	local g, fw, fh = card(canvas, 0, 0, CW, 230, 1, 5, "Hero")
	local artX, artY = fw - 300, 92
	-- the single accent glow: teal rays + faceted halo behind the art
	Kit.rays(g.face, artX, artY, 12, 300, 22, C.Accent, 0.9, 4)
	softOctagon(g.face, artX - 82, artY - 82, 164, 164, 48, C.Accent, 0.86, 5)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	Kit.tag(body, 22, 18, 124, 30, "FEATURED", { color = C.Accent, font = F.Body, size = 17, stroke = 2, z = 8 })
	Kit.text(body, 22, 52, 520, 60, hero.Title, {
		font = F.Title, size = 48, stroke = 4, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 22, 108, 520, 28, hero.Subtitle, {
		font = F.Body, size = 21, color = C.Muted, stroke = 2, strokeColor = C.Outline, z = 8,
		alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 22, 150, 70, 44, hero.OldPrice, {
		font = F.Body, size = 24, color = C.Muted, stroke = 2, strokeColor = C.Outline, z = 8,
	})
	Kit.rect(body, 20, 170, 74, 4, C.Close, 9, "Strike").Rotation = -8
	Kit.priceButton(body, 104, 142, 186, 58, hero.Price, { color = C.Buy, font = F.Body, z = 8, onClick = function()
		promptProduct(hero.ProductId)
	end })
	-- art
	Kit.icon("crown", body, artX, artY - 6, 140, 10)
	Kit.icon("gem", body, artX - 92, artY + 52, 54, 12, C.Gem)
	Kit.icon("coin", body, artX + 90, artY + 38, 48, 12)
	-- carousel controls (bottom right)
	local cx = fw - 186
	local cy = fh - 50
	Kit.button(body, cx, cy, 44, 40, {
		color = C.Bar, outline = C.Outline, text = "<", font = F.Title, textSize = 26, stroke = 2, cut = 8, z = 10, name = "Prev",
	})
	Kit.button(body, cx + 132, cy, 44, 40, {
		color = C.Bar, outline = C.Outline, text = ">", font = F.Title, textSize = 26, stroke = 2, cut = 8, z = 10, name = "Next",
	})
	for d = 1, hero.Slides do
		local active = d == hero.Slide
		local dx = cx + 66 + (d - 1) * 18
		Kit.diamond(body, dx, cy + 20, active and 7 or 5, active and C.Accent or C.Muted, 10, "Dot")
	end
end

-- gamepasses: 2x2 dark cards --------------------------------------------
Kit.sectionHeader(canvas, 0, 254, CW, "Gamepasses", {
	font = F.Body, pillW = 280, z = 1, face = C.Bar, rim = C.NavyRim, outline = C.Outline, lineColor = C.Bar,
})
local passW = (CW - 20) / 2
for i, p in CONFIG.Gamepasses do
	local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
	local x, y = col * (passW + 20), 314 + row * 146
	local g, fw, fh = card(canvas, x, y, passW, 130, 1, 40 + i, "Pass" .. i)
	-- thin coloured top facet stripe
	Kit.rect(g.face, 0, 0, fw, 6, p.Color, 5, "Stripe")
	Kit.tri(g.face, 0, 6, 90, 10, "TL", Kit.shade(p.Color, -0.25), 5)
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	iconTile(body, 12, 16, 84, p.Color, p.Icon, 8)
	Kit.text(body, 112, 14, fw - 290, 40, p.Title, {
		font = F.Title, size = 30, stroke = 3, strokeColor = C.Outline, z = 8, alignX = Enum.TextXAlignment.Left,
	})
	Kit.text(body, 112, 52, fw - 290, 48, p.Desc, {
		font = F.Body, size = 18, color = C.Muted, wrapped = true, stroke = 2, strokeColor = C.Outline, z = 8,
		alignX = Enum.TextXAlignment.Left, alignY = Enum.TextYAlignment.Top,
	})
	Kit.priceButton(body, fw - 164, fh / 2 - 23, 150, 46, p.Price, { font = F.Body, z = 8, onClick = function()
		promptPass(p.Id)
	end })
end

-- bundles ---------------------------------------------------------------
Kit.sectionHeader(canvas, 0, 606, CW, "Bundles", {
	font = F.Body, pillW = 240, z = 1, face = C.Bar, rim = C.NavyRim, outline = C.Outline, lineColor = C.Bar,
})
local bundleW = (CW - 2 * 20) / 3
for i, b in CONFIG.Bundles do
	local x, y = (i - 1) * (bundleW + 20), 670
	local g, fw, fh = card(canvas, x, y, bundleW, 230, 1, 70 + i, "Bundle" .. i)
	Kit.rect(g.face, 0, 0, fw, 6, b.RibbonColor, 5, "Stripe")
	local body = Kit.holder(g.frame, 10, 10, fw, fh, 6, "Body")
	-- faceted halo behind the art, in the ribbon colour but faint
	softOctagon(body, fw / 2 - 64, 8, 128, 96, 28, b.RibbonColor, 0.82, 7)
	local second = b.Icons[2] == "potion" and Color3.fromRGB(255, 92, 154)
		or (b.Icons[2] == "shield" and Color3.fromRGB(76, 141, 255) or C.Gem)
	Kit.icon(b.Icons[1], body, fw / 2 - 26, 56, 84, 8, C.Gem)
	Kit.icon(b.Icons[2], body, fw / 2 + 42, 72, 58, 10, second)
	Kit.text(body, 10, 106, fw - 20, 30, b.Title, {
		font = F.Title, size = 26, stroke = 3, strokeColor = C.Outline, z = 8,
	})
	Kit.text(body, 10, 136, fw - 20, 22, b.Contents, {
		font = F.Body, size = 17, color = C.Muted, stroke = 2, strokeColor = C.Outline, z = 8,
	})
	Kit.priceButton(body, 12, 162, fw - 24, 42, b.Price, { font = F.Body, z = 8, onClick = function()
		promptProduct(b.ProductId)
	end })
	Kit.tag(g.frame, bundleW / 2 - 70, -14, 140, 32, b.Ribbon, {
		color = b.RibbonColor, font = F.Body, size = 18, stroke = 2, z = 12,
	})
end

--------------------------------------------------------------------- open
selectTab("Featured")
uiScale.Scale = fitted * 0.85
TweenService:Create(uiScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitted }):Play()
