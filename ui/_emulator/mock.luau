-- Roblox API stand-in for the UI emulator.
-- Implements just enough of the engine for GUI build scripts to run outside
-- Studio: Instances, UI datatypes, Enums, services and signals. Everything
-- runs on a virtual clock advanced by the driver (step): tweens interpolate
-- with Roblox easing, task.wait/delay resume on schedule, RunService events
-- fire each step, and the driver can fire input signals on buttons. The
-- PlayerGui tree is serialized to JSON (full, or as per-step property diffs).

local VIEWPORT_X, VIEWPORT_Y = ...

local function tagged(t: string, data: any, mt: any?)
	data.__t = t
	return setmetatable(data, mt)
end

------------------------------------------------------------------ datatypes
local UDimMT = {}
UDimMT.__index = UDimMT
local UDimLib = {}
function UDimLib.new(s: number?, o: number?)
	return tagged("UDim", { Scale = s or 0, Offset = o or 0 }, UDimMT)
end
UDimMT.__add = function(a, b) return UDimLib.new(a.Scale + b.Scale, a.Offset + b.Offset) end
UDimMT.__sub = function(a, b) return UDimLib.new(a.Scale - b.Scale, a.Offset - b.Offset) end

local UDim2MT = {}
UDim2MT.__index = function(self, k)
	if k == "Width" then return UDimLib.new(rawget(self, "xs"), rawget(self, "xo")) end
	if k == "Height" then return UDimLib.new(rawget(self, "ys"), rawget(self, "yo")) end
	if k == "X" then return UDimLib.new(rawget(self, "xs"), rawget(self, "xo")) end
	if k == "Y" then return UDimLib.new(rawget(self, "ys"), rawget(self, "yo")) end
	return UDim2MT[k]
end
local UDim2Lib = {}
function UDim2Lib.new(xs, xo, ys, yo)
	if type(xs) == "table" then -- UDim2.new(UDim, UDim)
		local x, y = xs, xo
		return tagged("UDim2", { xs = x.Scale, xo = x.Offset, ys = y.Scale, yo = y.Offset }, UDim2MT)
	end
	return tagged("UDim2", { xs = xs or 0, xo = xo or 0, ys = ys or 0, yo = yo or 0 }, UDim2MT)
end
function UDim2Lib.fromScale(x, y) return UDim2Lib.new(x, 0, y, 0) end
function UDim2Lib.fromOffset(x, y) return UDim2Lib.new(0, x, 0, y) end
UDim2MT.__add = function(a, b) return UDim2Lib.new(a.xs + b.xs, a.xo + b.xo, a.ys + b.ys, a.yo + b.yo) end
UDim2MT.__sub = function(a, b) return UDim2Lib.new(a.xs - b.xs, a.xo - b.xo, a.ys - b.ys, a.yo - b.yo) end
UDim2MT.__unm = function(a) return UDim2Lib.new(-a.xs, -a.xo, -a.ys, -a.yo) end
function UDim2MT.Lerp(a, b, t)
	return UDim2Lib.new(a.xs + (b.xs - a.xs) * t, a.xo + (b.xo - a.xo) * t, a.ys + (b.ys - a.ys) * t, a.yo + (b.yo - a.yo) * t)
end

local Vector2MT = {}
Vector2MT.__index = Vector2MT
local Vector2Lib = {}
function Vector2Lib.new(x, y) return tagged("Vector2", { X = x or 0, Y = y or 0 }, Vector2MT) end
Vector2Lib.zero = Vector2Lib.new(0, 0)
Vector2Lib.one = Vector2Lib.new(1, 1)
Vector2MT.__add = function(a, b) return Vector2Lib.new(a.X + b.X, a.Y + b.Y) end
Vector2MT.__sub = function(a, b) return Vector2Lib.new(a.X - b.X, a.Y - b.Y) end
Vector2MT.__mul = function(a, b)
	if type(b) == "number" then return Vector2Lib.new(a.X * b, a.Y * b) end
	if type(a) == "number" then return Vector2Lib.new(b.X * a, b.Y * a) end
	return Vector2Lib.new(a.X * b.X, a.Y * b.Y)
end
Vector2MT.__div = function(a, b)
	if type(b) == "number" then return Vector2Lib.new(a.X / b, a.Y / b) end
	return Vector2Lib.new(a.X / b.X, a.Y / b.Y)
end

local Color3MT = {}
Color3MT.__index = Color3MT
local Color3Lib = {}
function Color3Lib.new(r, g, b) return tagged("Color3", { R = r or 0, G = g or 0, B = b or 0 }, Color3MT) end
function Color3Lib.fromRGB(r, g, b) return Color3Lib.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end
function Color3Lib.fromHex(hex: string)
	hex = hex:gsub("#", "")
	return Color3Lib.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
end
function Color3Lib.fromHSV(h, s, v)
	local i = math.floor(h * 6)
	local f = h * 6 - i
	local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	i = i % 6
	if i == 0 then return Color3Lib.new(v, t, p) elseif i == 1 then return Color3Lib.new(q, v, p)
	elseif i == 2 then return Color3Lib.new(p, v, t) elseif i == 3 then return Color3Lib.new(p, q, v)
	elseif i == 4 then return Color3Lib.new(t, p, v) end
	return Color3Lib.new(v, p, q)
end
function Color3MT.Lerp(a, b, t)
	return Color3Lib.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end
function Color3MT.ToHSV(c)
	local r, g, b = c.R, c.G, c.B
	local mx, mn = math.max(r, g, b), math.min(r, g, b)
	local d = mx - mn
	local h = 0
	if d > 0 then
		if mx == r then h = ((g - b) / d) % 6 elseif mx == g then h = (b - r) / d + 2 else h = (r - g) / d + 4 end
		h = h / 6
	end
	return h, mx == 0 and 0 or d / mx, mx
end
function Color3MT.ToHex(c)
	return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local ColorSequenceLib, ColorSequenceKeypointLib = {}, {}
function ColorSequenceKeypointLib.new(t, c) return tagged("CSK", { Time = t, Value = c }) end
function ColorSequenceLib.new(a, b)
	if type(a) == "table" and a.__t == "Color3" then
		local c1, c2 = a, b or a
		return tagged("ColorSequence", { Keypoints = { ColorSequenceKeypointLib.new(0, c1), ColorSequenceKeypointLib.new(1, c2) } })
	end
	return tagged("ColorSequence", { Keypoints = a })
end
local NumberSequenceLib, NumberSequenceKeypointLib = {}, {}
function NumberSequenceKeypointLib.new(t, v) return tagged("NSK", { Time = t, Value = v }) end
function NumberSequenceLib.new(a, b)
	if type(a) == "number" then
		return tagged("NumberSequence", { Keypoints = { NumberSequenceKeypointLib.new(0, a), NumberSequenceKeypointLib.new(1, b or a) } })
	end
	return tagged("NumberSequence", { Keypoints = a })
end
local NumberRangeLib = {}
function NumberRangeLib.new(a, b) return tagged("NumberRange", { Min = a, Max = b or a }) end

local TweenInfoLib = {}
function TweenInfoLib.new(time, style, dir, rep, rev, delay)
	return tagged("TweenInfo", { Time = time or 1, EasingStyle = style, EasingDirection = dir, RepeatCount = rep or 0, Reverses = rev or false, DelayTime = delay or 0 })
end

local enumCache = {}
local EnumLib = setmetatable({}, {
	__index = function(_, enumName)
		local items = enumCache[enumName]
		if not items then
			items = setmetatable({}, {
				__index = function(t, itemName)
					local item = tagged("Enum", { EnumType = enumName, Name = itemName, Value = 0 })
					rawset(t, itemName, item)
					return item
				end,
			})
			enumCache[enumName] = items
		end
		return items
	end,
})

local FontLib = {}
function FontLib.new(family, weight, style)
	return tagged("Font", { Family = family, Weight = weight or EnumLib.FontWeight.Regular, Style = style or EnumLib.FontStyle.Normal })
end
function FontLib.fromEnum(e) return tagged("Font", { Family = "enum:" .. e.Name, Weight = EnumLib.FontWeight.Regular, Style = EnumLib.FontStyle.Normal }) end
function FontLib.fromName(name, weight, style)
	return FontLib.new("rbxasset://fonts/families/" .. name .. ".json", weight, style)
end

------------------------------------------------------------------ signals
local spawnThread -- forward (task.spawn)
local function newSignal()
	local sig = { _handlers = {}, _waiting = {} }
	function sig:Connect(fn)
		local c = { Connected = true, _fn = fn }
		function c:Disconnect() self.Connected = false end
		table.insert(sig._handlers, c)
		return c
	end
	function sig:Once(fn)
		local c
		c = sig:Connect(function(...) c:Disconnect() fn(...) end)
		return c
	end
	sig.ConnectParallel = sig.Connect
	function sig:Wait()
		table.insert(sig._waiting, coroutine.running())
		return coroutine.yield()
	end
	function sig:Fire(...)
		for _, c in table.clone(sig._handlers) do
			if c.Connected then spawnThread(c._fn, ...) end
		end
		local w = sig._waiting
		sig._waiting = {}
		for _, co in w do spawnThread(co, ...) end
	end
	function sig:HasHandlers()
		for _, c in sig._handlers do if c.Connected then return true end end
		return false
	end
	return sig
end

------------------------------------------------------------------ instances
local DEFAULTS: { [string]: { [string]: any } } = {}
local GUI_BASE = {
	Size = UDim2Lib.new(0, 0, 0, 0), Position = UDim2Lib.new(0, 0, 0, 0), AnchorPoint = Vector2Lib.new(0, 0),
	BackgroundColor3 = Color3Lib.fromRGB(163, 162, 165), BackgroundTransparency = 0, BorderSizePixel = 1,
	BorderColor3 = Color3Lib.fromRGB(27, 42, 53), Rotation = 0, ZIndex = 1, LayoutOrder = 0, Visible = true,
	ClipsDescendants = false, AutomaticSize = EnumLib.AutomaticSize.None, Active = false,
}
local TEXT_BASE = {
	Text = "Label", TextColor3 = Color3Lib.fromRGB(27, 42, 53), TextSize = 14, TextScaled = false, TextWrapped = false,
	TextTransparency = 0, TextStrokeTransparency = 1, TextStrokeColor3 = Color3Lib.new(0, 0, 0),
	TextXAlignment = EnumLib.TextXAlignment.Center, TextYAlignment = EnumLib.TextYAlignment.Center,
	Font = EnumLib.Font.Legacy, RichText = false, LineHeight = 1,
}
local function merge(...)
	local out = {}
	for _, t in { ... } do for k, v in t do out[k] = v end end
	return out
end
DEFAULTS.Frame = merge(GUI_BASE)
DEFAULTS.CanvasGroup = merge(GUI_BASE, { GroupTransparency = 0, GroupColor3 = Color3Lib.new(1, 1, 1) })
DEFAULTS.ScrollingFrame = merge(GUI_BASE, { CanvasSize = UDim2Lib.new(0, 0, 2, 0), ScrollBarThickness = 12,
	ScrollBarImageColor3 = Color3Lib.new(0, 0, 0), ScrollBarImageTransparency = 0, ScrollingDirection = EnumLib.ScrollingDirection.XY,
	AutomaticCanvasSize = EnumLib.AutomaticSize.None, CanvasPosition = Vector2Lib.new(0, 0) })
DEFAULTS.TextLabel = merge(GUI_BASE, TEXT_BASE)
DEFAULTS.TextButton = merge(GUI_BASE, TEXT_BASE, { Text = "Button", AutoButtonColor = true })
DEFAULTS.TextBox = merge(GUI_BASE, TEXT_BASE, { Text = "TextBox", PlaceholderText = "" })
DEFAULTS.ImageLabel = merge(GUI_BASE, { Image = "", ImageColor3 = Color3Lib.new(1, 1, 1), ImageTransparency = 0 })
DEFAULTS.ImageButton = merge(DEFAULTS.ImageLabel, { AutoButtonColor = true })
DEFAULTS.ScreenGui = { Enabled = true, IgnoreGuiInset = false, ResetOnSpawn = true, DisplayOrder = 0,
	ZIndexBehavior = EnumLib.ZIndexBehavior.Sibling }
DEFAULTS.UICorner = { CornerRadius = UDimLib.new(0, 8) }
DEFAULTS.UIStroke = { Color = Color3Lib.new(0, 0, 0), Thickness = 1, Transparency = 0,
	ApplyStrokeMode = EnumLib.ApplyStrokeMode.Contextual, LineJoinMode = EnumLib.LineJoinMode.Round, Enabled = true }
DEFAULTS.UIGradient = { Color = ColorSequenceLib.new(Color3Lib.new(1, 1, 1)), Transparency = NumberSequenceLib.new(0),
	Rotation = 0, Offset = Vector2Lib.new(0, 0), Enabled = true }
DEFAULTS.UIPadding = { PaddingTop = UDimLib.new(), PaddingBottom = UDimLib.new(), PaddingLeft = UDimLib.new(), PaddingRight = UDimLib.new() }
DEFAULTS.UIListLayout = { FillDirection = EnumLib.FillDirection.Vertical, Padding = UDimLib.new(),
	HorizontalAlignment = EnumLib.HorizontalAlignment.Left, VerticalAlignment = EnumLib.VerticalAlignment.Top,
	SortOrder = EnumLib.SortOrder.Name, Wraps = false }
DEFAULTS.UIGridLayout = { CellSize = UDim2Lib.new(0, 100, 0, 100), CellPadding = UDim2Lib.new(0, 5, 0, 5),
	FillDirection = EnumLib.FillDirection.Horizontal, FillDirectionMaxCells = 0,
	HorizontalAlignment = EnumLib.HorizontalAlignment.Left, VerticalAlignment = EnumLib.VerticalAlignment.Top,
	SortOrder = EnumLib.SortOrder.Name, StartCorner = EnumLib.StartCorner.TopLeft }
DEFAULTS.UIAspectRatioConstraint = { AspectRatio = 1, AspectType = EnumLib.AspectType.FitWithinMaxSize,
	DominantAxis = EnumLib.DominantAxis.Width }
DEFAULTS.UISizeConstraint = { MinSize = Vector2Lib.new(0, 0), MaxSize = Vector2Lib.new(math.huge, math.huge) }
DEFAULTS.UITextSizeConstraint = { MinTextSize = 1, MaxTextSize = 100 }
DEFAULTS.UIScale = { Scale = 1 }

local IS_A = {
	GuiObject = { Frame = true, CanvasGroup = true, ScrollingFrame = true, TextLabel = true, TextButton = true,
		TextBox = true, ImageLabel = true, ImageButton = true },
	GuiButton = { TextButton = true, ImageButton = true },
	LayerCollector = { ScreenGui = true },
	UIComponent = {},
}

local Instance = {}
local InstanceMT = {}
local nextId = 0
local camera -- forward
local METHODS = {}
local EVENTS = {}
for _, e in { "Changed", "AncestryChanged", "Destroying", "Activated", "FocusLost", "Focused", "Heartbeat",
	"RenderStepped", "Stepped", "PreRender", "PreSimulation", "PostSimulation", "Event", "OnClientEvent",
	"OnServerEvent", "PlayerAdded", "PlayerRemoving", "CharacterAdded", "LastInputTypeChanged", "WindowFocused",
	"Completed", "SelectionGained", "SelectionLost" } do
	EVENTS[e] = true
end

REGISTRY = {}
TRACK = { on = false, dirty = {}, structural = false }
local function newInstance(className: string, isService: boolean?)
	nextId += 1
	local obj = {
		__t = "Instance",
		_class = className,
		_id = nextId,
		_props = { Name = className },
		_children = {},
		_parent = nil,
		_attrs = {},
		_signals = {},
	}
	for k, v in DEFAULTS[className] or {} do obj._props[k] = v end
	REGISTRY[nextId] = obj
	return setmetatable(obj, InstanceMT)
end

InstanceMT.__index = function(self, key)
	if key == "ClassName" then return rawget(self, "_class") end
	if key == "Parent" then return rawget(self, "_parent") end
	local m = METHODS[key]
	if m then return m end
	local props = rawget(self, "_props")
	local v = props[key]
	if v ~= nil then return v end
	if key == "AbsoluteSize" then
		if rawget(self, "_class") == "ScreenGui" or rawget(self, "_class") == "PlayerGui" then
			return Vector2Lib.new(VIEWPORT_X, VIEWPORT_Y)
		end
		return Vector2Lib.new(0, 0)
	end
	if key == "AbsolutePosition" then return Vector2Lib.new(0, 0) end
	if key == "ViewportSize" and rawget(self, "_class") == "Camera" then return Vector2Lib.new(VIEWPORT_X, VIEWPORT_Y) end
	if key == "CurrentCamera" then return camera end
	-- children by name
	for _, c in rawget(self, "_children") do
		if c._props.Name == key then return c end
	end
	-- anything else that looks like an event becomes a signal
	if type(key) == "string" and (key:match("^Mouse") or key:match("^Input") or key:match("^Touch") or key:match("^Child")
		or key:match("^Descendant") or key:match("^Prompt") or EVENTS[key]) then
		local sigs = rawget(self, "_signals")
		sigs[key] = sigs[key] or newSignal()
		return sigs[key]
	end
	return nil
end

InstanceMT.__newindex = function(self, key, value)
	if key == "Parent" then
		local old = rawget(self, "_parent")
		if old then
			local kids = rawget(old, "_children")
			local i = table.find(kids, self)
			if i then table.remove(kids, i) end
		end
		rawset(self, "_parent", value)
		if value then table.insert(rawget(value, "_children"), self) end
		if TRACK.on then TRACK.structural = true end
		return
	end
	rawget(self, "_props")[key] = value
	if TRACK.on then
		local id = rawget(self, "_id")
		TRACK.dirty[id] = TRACK.dirty[id] or {}
		TRACK.dirty[id][key] = true
	end
end
InstanceMT.__tostring = function(self) return rawget(self, "_props").Name end

function METHODS.IsA(self, cls)
	local c = rawget(self, "_class")
	if c == cls or cls == "Instance" then return true end
	local set = IS_A[cls]
	if set and set[c] then return true end
	if cls == "UIComponent" and c:sub(1, 2) == "UI" then return true end
	return false
end
function METHODS.GetChildren(self) return table.clone(rawget(self, "_children")) end
function METHODS.GetDescendants(self)
	local out = {}
	local function walk(n) for _, c in rawget(n, "_children") do table.insert(out, c); walk(c) end end
	walk(self)
	return out
end
function METHODS.FindFirstChild(self, name, recursive)
	for _, c in rawget(self, "_children") do if c._props.Name == name then return c end end
	if recursive then
		for _, c in rawget(self, "_children") do local f = METHODS.FindFirstChild(c, name, true) if f then return f end end
	end
	return nil
end
function METHODS.WaitForChild(self, name)
	local c = METHODS.FindFirstChild(self, name)
	if c then return c end
	-- create on demand so scripts that wait for engine-provided children keep running
	local n = newInstance(name == "PlayerGui" and "PlayerGui" or "Folder")
	n._props.Name = name
	n.Parent = self
	return n
end
function METHODS.FindFirstChildOfClass(self, cls)
	for _, c in rawget(self, "_children") do if rawget(c, "_class") == cls then return c end end
	return nil
end
function METHODS.FindFirstChildWhichIsA(self, cls)
	for _, c in rawget(self, "_children") do if METHODS.IsA(c, cls) then return c end end
	return nil
end
function METHODS.FindFirstAncestorOfClass(self, cls)
	local p = rawget(self, "_parent")
	while p do if rawget(p, "_class") == cls then return p end p = rawget(p, "_parent") end
	return nil
end
function METHODS.FindFirstAncestorWhichIsA(self, cls)
	local p = rawget(self, "_parent")
	while p do if METHODS.IsA(p, cls) then return p end p = rawget(p, "_parent") end
	return nil
end
function METHODS.Destroy(self)
	self.Parent = nil
	for _, c in table.clone(rawget(self, "_children")) do METHODS.Destroy(c) end
end
function METHODS.ClearAllChildren(self)
	for _, c in table.clone(rawget(self, "_children")) do METHODS.Destroy(c) end
end
function METHODS.Clone(self)
	local n = newInstance(rawget(self, "_class"))
	for k, v in rawget(self, "_props") do n._props[k] = v end
	for k, v in rawget(self, "_attrs") do n._attrs[k] = v end
	for _, c in rawget(self, "_children") do METHODS.Clone(c).Parent = n end
	return n
end
function METHODS.SetAttribute(self, k, v) rawget(self, "_attrs")[k] = v end
function METHODS.GetAttribute(self, k) return rawget(self, "_attrs")[k] end
function METHODS.GetAttributes(self) return table.clone(rawget(self, "_attrs")) end
function METHODS.GetPropertyChangedSignal(_self, _prop) return newSignal() end
function METHODS.GetAttributeChangedSignal(_self, _prop) return newSignal() end
function METHODS.GetFullName(self) return self._props.Name end
function METHODS.TweenSize(self, size) self._props.Size = size return true end
function METHODS.TweenPosition(self, pos) self._props.Position = pos return true end
function METHODS.TweenSizeAndPosition(self, size, pos) self._props.Size = size self._props.Position = pos return true end

function Instance.new(className: string, parent: any?)
	local obj = newInstance(className)
	if parent then obj.Parent = parent end
	return obj
end

------------------------------------------------------------------ services
local game = newInstance("DataModel")
local workspace = newInstance("Workspace")
workspace.Parent = game
camera = newInstance("Camera")
camera.Name = "Camera"
camera.Parent = workspace

local services = { Workspace = workspace }
local Players = newInstance("Players")
Players.Name = "Players"
local LocalPlayer = newInstance("Player")
LocalPlayer.Name = "Player1"
LocalPlayer.DisplayName = "Player1"
LocalPlayer.UserId = 1
LocalPlayer.Parent = Players
local PlayerGui = newInstance("PlayerGui")
PlayerGui.Name = "PlayerGui"
PlayerGui.Parent = LocalPlayer
Players.LocalPlayer = LocalPlayer
services.Players = Players

local TweenService = newInstance("TweenService")
ACTIVE_TWEENS = {}
function METHODS.Create(self, target, info, goals)
	if rawget(self, "_class") ~= "TweenService" then error("Create called on " .. rawget(self, "_class")) end
	local tween = { PlaybackState = EnumLib.PlaybackState.Begin, Completed = newSignal(), _target = target,
		_info = info or TweenInfoLib.new(), _goals = goals }
	function tween:Play()
		-- a newer tween on the same property takes it over
		for _, other in ACTIVE_TWEENS do
			if other._target == target and other ~= self then
				for k in goals do other._live[k] = nil end
			end
		end
		self._live = table.clone(goals)
		self._start = NOW_T() + (self._info.DelayTime or 0)
		self._from = nil
		self.PlaybackState = EnumLib.PlaybackState.Playing
		if not table.find(ACTIVE_TWEENS, self) then table.insert(ACTIVE_TWEENS, self) end
	end
	function tween:Cancel()
		local i = table.find(ACTIVE_TWEENS, self)
		if i then table.remove(ACTIVE_TWEENS, i) end
		self.PlaybackState = EnumLib.PlaybackState.Cancelled
	end
	tween.Pause = tween.Cancel
	function tween:Destroy() self:Cancel() end
	return tween
end
services.TweenService = TweenService

local UserInputService = newInstance("UserInputService")
UserInputService.TouchEnabled = VIEWPORT_X < 1000
UserInputService.KeyboardEnabled = VIEWPORT_X >= 1000
UserInputService.MouseEnabled = VIEWPORT_X >= 1000
UserInputService.GamepadEnabled = false
services.UserInputService = UserInputService

local GuiService = newInstance("GuiService")
function METHODS.GetGuiInset(_self) return Vector2Lib.new(0, 58), Vector2Lib.new(0, 0) end
services.GuiService = GuiService

local MarketplaceService = newInstance("MarketplaceService")
function METHODS.PromptProductPurchase() end
function METHODS.PromptGamePassPurchase() end
function METHODS.UserOwnsGamePassAsync() return false end
services.MarketplaceService = MarketplaceService

function METHODS.GetService(_self, name)
	local s = services[name]
	if not s then
		s = newInstance(name)
		s.Name = name
		s.Parent = game
		services[name] = s
	end
	return s
end
METHODS.FindService = METHODS.GetService

------------------------------------------------------------------ task / misc
local NOW = 0
function NOW_T() return NOW end
local queue = {}
local function resumeCo(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then print("[script error] " .. tostring(err)) end
end
spawnThread = function(fn, ...)
	local co = type(fn) == "thread" and fn or coroutine.create(fn)
	resumeCo(co, ...)
	return co
end
local taskLib = {}
function taskLib.wait(t)
	local co = coroutine.running()
	local start = NOW
	table.insert(queue, { t = NOW + math.max(t or 0, 1 / 60), co = co })
	coroutine.yield()
	return NOW - start
end
taskLib.spawn = spawnThread
taskLib.defer = spawnThread
function taskLib.delay(t, fn, ...)
	local co = coroutine.create(fn)
	table.insert(queue, { t = NOW + (t or 0), co = co, args = table.pack(...) })
	return co
end
function taskLib.cancel(co)
	for i = #queue, 1, -1 do if queue[i].co == co then table.remove(queue, i) end end
end

local env = {
	game = game, workspace = workspace, Workspace = workspace, script = newInstance("LocalScript"),
	Instance = Instance, UDim = UDimLib, UDim2 = UDim2Lib, Vector2 = Vector2Lib, Color3 = Color3Lib,
	ColorSequence = ColorSequenceLib, ColorSequenceKeypoint = ColorSequenceKeypointLib,
	NumberSequence = NumberSequenceLib, NumberSequenceKeypoint = NumberSequenceKeypointLib,
	NumberRange = NumberRangeLib, TweenInfo = TweenInfoLib, Enum = EnumLib, Font = FontLib, task = taskLib,
	wait = function(t) return taskLib.wait(t) end, spawn = taskLib.spawn, delay = taskLib.delay,
	tick = function() return NOW end, time = function() return NOW end, os = setmetatable({ clock = function() return NOW end }, { __index = os }),
	warn = function(...) print("[warn]", ...) end,
}
env.script.Parent = PlayerGui

------------------------------------------------------------------ serialize
local function encStr(s: string)
	return '"' .. s:gsub('[%c"\\]', function(c)
		if c == '"' then return '\\"' elseif c == "\\" then return "\\\\" elseif c == "\n" then return "\\n" end
		return string.format("\\u%04x", string.byte(c))
	end) .. '"'
end
local encode
local function encNum(n)
	if n ~= n then return "0" end
	if n == math.huge then return "1e300" end
	if n == -math.huge then return "-1e300" end
	return string.format("%.6g", n)
end
encode = function(v)
	local tv = type(v)
	if tv == "number" then return encNum(v) end
	if tv == "string" then return encStr(v) end
	if tv == "boolean" then return tostring(v) end
	if tv == "table" then
		local t = rawget(v, "__t")
		if t == "Instance" then return "null" end
		if t == "Enum" then return encStr(v.EnumType .. "." .. v.Name) end
		local parts = {}
		if #v > 0 then
			for _, x in ipairs(v) do table.insert(parts, encode(x)) end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		for k, x in pairs(v) do
			if type(k) == "string" then table.insert(parts, encStr(k) .. ":" .. encode(x)) end
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return "null"
end
local function serialize(inst)
	local parts = { '"class":' .. encStr(rawget(inst, "_class")), '"id":' .. rawget(inst, "_id") }
	local props = {}
	for k, v in rawget(inst, "_props") do
		if type(v) ~= "function" then table.insert(props, encStr(k) .. ":" .. encode(v)) end
	end
	table.insert(parts, '"props":{' .. table.concat(props, ",") .. "}")
	local attrs = {}
	for k, v in rawget(inst, "_attrs") do
		table.insert(attrs, encStr(k) .. ":" .. encode(v))
	end
	table.insert(parts, '"attrs":{' .. table.concat(attrs, ",") .. "}")
	local kids = {}
	for _, c in rawget(inst, "_children") do table.insert(kids, serialize(c)) end
	table.insert(parts, '"children":[' .. table.concat(kids, ",") .. "]")
	return "{" .. table.concat(parts, ",") .. "}"
end

local function finishAll()
	local guis = {}
	for _, c in rawget(PlayerGui, "_children") do
		if rawget(c, "_class") == "ScreenGui" then table.insert(guis, serialize(c)) end
	end
	return "[" .. table.concat(guis, ",") .. "]"
end

local function ease(style: string, dir: string, a: number): number
	local function inF(x)
		if style == "Linear" then return x
		elseif style == "Quad" then return x * x
		elseif style == "Cubic" then return x ^ 3
		elseif style == "Quart" then return x ^ 4
		elseif style == "Quint" then return x ^ 5
		elseif style == "Sine" then return 1 - math.cos(x * math.pi / 2)
		elseif style == "Exponential" then return x == 0 and 0 or 2 ^ (10 * x - 10)
		elseif style == "Circular" then return 1 - math.sqrt(1 - x * x)
		elseif style == "Back" then local c = 1.70158 return (c + 1) * x ^ 3 - c * x * x
		elseif style == "Elastic" then
			if x == 0 or x == 1 then return x end
			return -(2 ^ (10 * x - 10)) * math.sin((x * 10 - 10.75) * (2 * math.pi / 3))
		elseif style == "Bounce" then
			local function out(y)
				local n, d = 7.5625, 2.75
				if y < 1 / d then return n * y * y
				elseif y < 2 / d then y -= 1.5 / d return n * y * y + 0.75
				elseif y < 2.5 / d then y -= 2.25 / d return n * y * y + 0.9375 end
				y -= 2.625 / d return n * y * y + 0.984375
			end
			return 1 - out(1 - x)
		end
		return x * x
	end
	if dir == "In" then return inF(a) end
	if dir == "Out" then return 1 - inF(1 - a) end
	if a < 0.5 then return inF(a * 2) / 2 end
	return 1 - inF((1 - a) * 2) / 2
end

local function lerpValue(a, b, t)
	local ta = type(a)
	if ta == "number" then return a + (b - a) * t end
	if ta == "table" then
		local k = rawget(a, "__t")
		if k == "UDim2" then return UDim2Lib.new(a.xs + (b.xs - a.xs) * t, a.xo + (b.xo - a.xo) * t, a.ys + (b.ys - a.ys) * t, a.yo + (b.yo - a.yo) * t) end
		if k == "UDim" then return UDimLib.new(a.Scale + (b.Scale - a.Scale) * t, a.Offset + (b.Offset - a.Offset) * t) end
		if k == "Color3" then return Color3Lib.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end
		if k == "Vector2" then return Vector2Lib.new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t) end
	end
	return t >= 1 and b or a
end

local function updateTweens()
	for i = #ACTIVE_TWEENS, 1, -1 do
		local tw = ACTIVE_TWEENS[i]
		if tw and NOW >= tw._start then
			local info = tw._info
			if not tw._from then
				tw._from = {}
				for k in tw._live do tw._from[k] = tw._target[k] end
			end
			local dur = math.max(info.Time or 0, 1e-6)
			local period = dur * (info.Reverses and 2 or 1)
			local elapsed = NOW - tw._start
			local cycle = math.floor(elapsed / period)
			local rep = info.RepeatCount or 0
			local done = rep >= 0 and cycle > rep
			local a
			if done then
				a = info.Reverses and 0 or 1
			else
				local ph = elapsed - cycle * period
				a = math.clamp(ph / dur, 0, 2)
				if a > 1 then a = 2 - a end
			end
			local style = info.EasingStyle and info.EasingStyle.Name or "Quad"
			local dir = info.EasingDirection and info.EasingDirection.Name or "Out"
			local e = ease(style, dir, a)
			for k, goal in tw._live do
				if tw._from[k] ~= nil then tw._target[k] = lerpValue(tw._from[k], goal, e) end
			end
			if done then
				table.remove(ACTIVE_TWEENS, i)
				tw.PlaybackState = EnumLib.PlaybackState.Completed
				tw.Completed:Fire(EnumLib.PlaybackState.Completed)
			end
		end
	end
end

local function step(dt: number)
	NOW += dt
	table.sort(queue, function(a, b) return a.t < b.t end)
	while queue[1] and queue[1].t <= NOW + 1e-9 do
		local item = table.remove(queue, 1)
		if item.args then resumeCo(item.co, table.unpack(item.args, 1, item.args.n)) else resumeCo(item.co, NOW) end
	end
	local rs = services.RunService
	if rs then
		for _, ev in { "Heartbeat", "RenderStepped", "PreRender", "Stepped" } do
			local sig = rawget(rs, "_signals")[ev]
			if sig then sig:Fire(dt) end
		end
	end
	updateTweens()
end

local function ancestry(inst)
	local names = {}
	local p = inst
	while p and rawget(p, "_class") ~= "PlayerGui" do
		table.insert(names, 1, rawget(p, "_props").Name)
		p = rawget(p, "_parent")
	end
	return table.concat(names, "/")
end

return {
	env = env,
	finish = finishAll,
	run = function(fn)
		spawnThread(fn)
		TRACK.on = true
	end,
	step = step,
	now = function() return NOW end,
	diff = function()
		if TRACK.structural then
			TRACK.structural = false
			TRACK.dirty = {}
			return '{"full":' .. finishAll() .. "}"
		end
		local parts = {}
		for id, keys in TRACK.dirty do
			local obj = REGISTRY[id]
			local props = {}
			for k in keys do
				local v = rawget(obj, "_props")[k]
				table.insert(props, encStr(k) .. ":" .. (v == nil and "null" or encode(v)))
			end
			table.insert(parts, '"' .. id .. '":{' .. table.concat(props, ",") .. "}")
		end
		TRACK.dirty = {}
		return '{"d":{' .. table.concat(parts, ",") .. "}}"
	end,
	buttons = function()
		local out = {}
		local function walk(n)
			for _, c in rawget(n, "_children") do
				local cls = rawget(c, "_class")
				if cls == "TextButton" or cls == "ImageButton" then
					local sigs = rawget(c, "_signals")
					local live = false
					for _, sg in sigs do if sg:HasHandlers() then live = true end end
					if live then table.insert(out, '{"id":' .. rawget(c, "_id") .. ',"path":' .. encStr(ancestry(c)) .. "}") end
				end
				walk(c)
			end
		end
		walk(PlayerGui)
		return "[" .. table.concat(out, ",") .. "]"
	end,
	-- set a ScrollingFrame's CanvasPosition.Y (live viewer wheel / drag)
	scroll = function(id, y)
		local obj = REGISTRY[id]
		if not obj then return false end
		obj.CanvasPosition = Vector2Lib.new(0, math.max(0, y))
		return true
	end,
	fire = function(id, event)
		local obj = REGISTRY[id]
		if not obj then return false end
		local sig = rawget(obj, "_signals")[event]
		if sig then sig:Fire() end
		return true
	end,
}
