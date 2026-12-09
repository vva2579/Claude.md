-- Roblox API stand-in for the 3D emulator.
-- Implements enough of the engine for model build scripts and their tool
-- animation scripts to run outside Studio: Vector3/CFrame math with Roblox
-- conventions, Instances with property bags, Welds/Motor6Ds solved into
-- world CFrames every step, Tools that equip into an R6 rig (RightGrip weld,
-- default "toolnone" hold pose), particles/lights/trails as data, signals,
-- TweenService, task.* and RunService on a virtual clock.
-- The driver (run.mjs) calls MOCK.step(dt) and reads MOCK.snapshot().

------------------------------------------------------------------ helpers
local function tagged(t: string, data: any, mt: any?)
	data.__t = t
	return setmetatable(data, mt)
end
local function typeOfValue(v)
	if type(v) == "table" then return rawget(v, "__t") end
	return nil
end

------------------------------------------------------------------ Vector3
local V3 = {}
local V3MT = {}
local function v3(x, y, z) return tagged("Vector3", { X = x or 0, Y = y or 0, Z = z or 0 }, V3MT) end
V3MT.__index = function(self, k)
	if k == "Magnitude" then return math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2) end
	if k == "Unit" then
		local m = math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2)
		if m == 0 then return v3(0, 0, 0) end
		return v3(self.X / m, self.Y / m, self.Z / m)
	end
	if k == "x" then return self.X elseif k == "y" then return self.Y elseif k == "z" then return self.Z end
	return V3[k]
end
V3MT.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3MT.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3MT.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V3MT.__mul = function(a, b)
	if type(a) == "number" then return v3(b.X * a, b.Y * a, b.Z * a) end
	if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3MT.__div = function(a, b)
	if type(b) == "number" then return v3(a.X / b, a.Y / b, a.Z / b) end
	return v3(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
end
V3MT.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V3MT.__tostring = function(a) return string.format("%g, %g, %g", a.X, a.Y, a.Z) end
function V3.new(x, y, z) return v3(x, y, z) end
function V3.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function V3.Cross(a, b) return v3(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function V3.Lerp(a, b, t) return v3(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t) end
function V3.Abs(a) return v3(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) end
function V3.Min(a, b) return v3(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z)) end
function V3.Max(a, b) return v3(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z)) end
function V3.FuzzyEq(a, b, eps) return (a - b).Magnitude <= (eps or 1e-5) end
local Vector3Lib = {
	new = V3.new,
	zero = v3(0, 0, 0), one = v3(1, 1, 1),
	xAxis = v3(1, 0, 0), yAxis = v3(0, 1, 0), zAxis = v3(0, 0, 1),
}

------------------------------------------------------------------ CFrame
-- Stored as position + row-major rotation (same order as GetComponents).
local CF = {}
local CFMT = {}
local function cf(x, y, z, a, b, c, d, e, f, g, h, i)
	return tagged("CFrame", {
		x = x, y = y, z = z,
		r00 = a, r01 = b, r02 = c, r10 = d, r11 = e, r12 = f, r20 = g, r21 = h, r22 = i,
	}, CFMT)
end
local function cfIdentity() return cf(0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) end
local function mulCF(a, b)
	return cf(
		a.r00 * b.x + a.r01 * b.y + a.r02 * b.z + a.x,
		a.r10 * b.x + a.r11 * b.y + a.r12 * b.z + a.y,
		a.r20 * b.x + a.r21 * b.y + a.r22 * b.z + a.z,
		a.r00 * b.r00 + a.r01 * b.r10 + a.r02 * b.r20,
		a.r00 * b.r01 + a.r01 * b.r11 + a.r02 * b.r21,
		a.r00 * b.r02 + a.r01 * b.r12 + a.r02 * b.r22,
		a.r10 * b.r00 + a.r11 * b.r10 + a.r12 * b.r20,
		a.r10 * b.r01 + a.r11 * b.r11 + a.r12 * b.r21,
		a.r10 * b.r02 + a.r11 * b.r12 + a.r12 * b.r22,
		a.r20 * b.r00 + a.r21 * b.r10 + a.r22 * b.r20,
		a.r20 * b.r01 + a.r21 * b.r11 + a.r22 * b.r21,
		a.r20 * b.r02 + a.r21 * b.r12 + a.r22 * b.r22
	)
end
local function rotVec(a, v) -- rotation only
	return v3(
		a.r00 * v.X + a.r01 * v.Y + a.r02 * v.Z,
		a.r10 * v.X + a.r11 * v.Y + a.r12 * v.Z,
		a.r20 * v.X + a.r21 * v.Y + a.r22 * v.Z
	)
end
local function invCF(a)
	local x, y, z = a.x, a.y, a.z
	return cf(
		-(a.r00 * x + a.r10 * y + a.r20 * z),
		-(a.r01 * x + a.r11 * y + a.r21 * z),
		-(a.r02 * x + a.r12 * y + a.r22 * z),
		a.r00, a.r10, a.r20,
		a.r01, a.r11, a.r21,
		a.r02, a.r12, a.r22
	)
end
local function rx(t) local c, s = math.cos(t), math.sin(t) return cf(0, 0, 0, 1, 0, 0, 0, c, -s, 0, s, c) end
local function ry(t) local c, s = math.cos(t), math.sin(t) return cf(0, 0, 0, c, 0, s, 0, 1, 0, -s, 0, c) end
local function rz(t) local c, s = math.cos(t), math.sin(t) return cf(0, 0, 0, c, -s, 0, s, c, 0, 0, 0, 1) end

local function toQuat(a)
	local tr = a.r00 + a.r11 + a.r22
	local w, x, y, z
	if tr > 0 then
		local s = math.sqrt(tr + 1) * 2
		w = 0.25 * s; x = (a.r21 - a.r12) / s; y = (a.r02 - a.r20) / s; z = (a.r10 - a.r01) / s
	elseif a.r00 > a.r11 and a.r00 > a.r22 then
		local s = math.sqrt(1 + a.r00 - a.r11 - a.r22) * 2
		w = (a.r21 - a.r12) / s; x = 0.25 * s; y = (a.r01 + a.r10) / s; z = (a.r02 + a.r20) / s
	elseif a.r11 > a.r22 then
		local s = math.sqrt(1 + a.r11 - a.r00 - a.r22) * 2
		w = (a.r02 - a.r20) / s; x = (a.r01 + a.r10) / s; y = 0.25 * s; z = (a.r12 + a.r21) / s
	else
		local s = math.sqrt(1 + a.r22 - a.r00 - a.r11) * 2
		w = (a.r10 - a.r01) / s; x = (a.r02 + a.r20) / s; y = (a.r12 + a.r21) / s; z = 0.25 * s
	end
	return w, x, y, z
end
local function fromQuat(px, py, pz, w, x, y, z)
	local n = math.sqrt(w * w + x * x + y * y + z * z)
	w, x, y, z = w / n, x / n, y / n, z / n
	return cf(px, py, pz,
		1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w),
		2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w),
		2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y))
end

CFMT.__index = function(self, k)
	if k == "Position" or k == "p" then return v3(self.x, self.y, self.z) end
	if k == "X" then return self.x elseif k == "Y" then return self.y elseif k == "Z" then return self.z end
	if k == "LookVector" or k == "lookVector" then return v3(-self.r02, -self.r12, -self.r22) end
	if k == "RightVector" or k == "rightVector" or k == "XVector" then return v3(self.r00, self.r10, self.r20) end
	if k == "UpVector" or k == "upVector" or k == "YVector" then return v3(self.r01, self.r11, self.r21) end
	if k == "ZVector" then return v3(self.r02, self.r12, self.r22) end
	if k == "Rotation" then
		return cf(0, 0, 0, self.r00, self.r01, self.r02, self.r10, self.r11, self.r12, self.r20, self.r21, self.r22)
	end
	return CF[k]
end
CFMT.__mul = function(a, b)
	if typeOfValue(b) == "Vector3" then
		local r = rotVec(a, b)
		return v3(r.X + a.x, r.Y + a.y, r.Z + a.z)
	end
	return mulCF(a, b)
end
CFMT.__add = function(a, b)
	return cf(a.x + b.X, a.y + b.Y, a.z + b.Z, a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22)
end
CFMT.__sub = function(a, b)
	return cf(a.x - b.X, a.y - b.Y, a.z - b.Z, a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22)
end
CFMT.__tostring = function(a)
	return string.format("%g, %g, %g, %g, %g, %g, %g, %g, %g, %g, %g, %g",
		a.x, a.y, a.z, a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22)
end
function CF.Inverse(a) return invCF(a) end
function CF.ToWorldSpace(a, b) return mulCF(a, b) end
function CF.ToObjectSpace(a, b) return mulCF(invCF(a), b) end
function CF.PointToWorldSpace(a, v) return a * v end
function CF.PointToObjectSpace(a, v) return invCF(a) * v end
function CF.VectorToWorldSpace(a, v) return rotVec(a, v) end
function CF.VectorToObjectSpace(a, v) return rotVec(invCF(a), v) end
function CF.GetComponents(a)
	return a.x, a.y, a.z, a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22
end
CF.components = CF.GetComponents
function CF.ToEulerAnglesXYZ(a)
	local ryv = math.asin(math.clamp(a.r02, -1, 1))
	return math.atan2(-a.r12, a.r22), ryv, math.atan2(-a.r01, a.r00)
end
function CF.ToEulerAnglesYXZ(a)
	local rxv = math.asin(math.clamp(-a.r12, -1, 1))
	return rxv, math.atan2(a.r02, a.r22), math.atan2(a.r10, a.r11)
end
CF.ToOrientation = CF.ToEulerAnglesYXZ
function CF.Lerp(a, b, t)
	local aw, ax, ay, az = toQuat(a)
	local bw, bx, by, bz = toQuat(b)
	local d = aw * bw + ax * bx + ay * by + az * bz
	if d < 0 then bw, bx, by, bz, d = -bw, -bx, -by, -bz, -d end
	local k0, k1
	if d > 0.9995 then
		k0, k1 = 1 - t, t
	else
		local th = math.acos(d)
		local s = math.sin(th)
		k0, k1 = math.sin((1 - t) * th) / s, math.sin(t * th) / s
	end
	return fromQuat(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t,
		aw * k0 + bw * k1, ax * k0 + bx * k1, ay * k0 + by * k1, az * k0 + bz * k1)
end
function CF.FuzzyEq(a, b, eps)
	eps = eps or 1e-5
	local ca = { a:GetComponents() }
	local cb = { b:GetComponents() }
	for i = 1, 12 do if math.abs(ca[i] - cb[i]) > eps then return false end end
	return true
end

local CFrameLib = {}
function CFrameLib.new(...)
	local n = select("#", ...)
	local a = { ... }
	if n == 0 then return cfIdentity() end
	if n == 1 then local p = a[1] return cf(p.X, p.Y, p.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1) end
	if n == 2 and typeOfValue(a[1]) == "Vector3" then return CFrameLib.lookAt(a[1], a[2]) end
	if n == 3 then return cf(a[1], a[2], a[3], 1, 0, 0, 0, 1, 0, 0, 0, 1) end
	if n == 7 then -- position + quaternion
		return fromQuat(a[1], a[2], a[3], a[7], a[4], a[5], a[6])
	end
	if n == 12 then return cf(a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12]) end
	error("CFrame.new: unsupported argument count " .. n)
end
function CFrameLib.Angles(x, y, z) return mulCF(mulCF(rx(x or 0), ry(y or 0)), rz(z or 0)) end
CFrameLib.fromEulerAnglesXYZ = CFrameLib.Angles
function CFrameLib.fromEulerAnglesYXZ(x, y, z) return mulCF(mulCF(ry(y or 0), rx(x or 0)), rz(z or 0)) end
CFrameLib.fromOrientation = CFrameLib.fromEulerAnglesYXZ
function CFrameLib.fromEulerAngles(x, y, z, order)
	return CFrameLib.Angles(x, y, z)
end
function CFrameLib.fromAxisAngle(axis, a)
	local u = axis.Unit
	local c, s = math.cos(a), math.sin(a)
	local t = 1 - c
	local x, y, z = u.X, u.Y, u.Z
	return cf(0, 0, 0,
		t * x * x + c, t * x * y - s * z, t * x * z + s * y,
		t * x * y + s * z, t * y * y + c, t * y * z - s * x,
		t * x * z - s * y, t * y * z + s * x, t * z * z + c)
end
function CFrameLib.lookAt(at, target, up)
	up = up or v3(0, 1, 0)
	local back = (at - target).Unit
	local right = V3.Cross(up, back)
	if right.Magnitude < 1e-6 then right = V3.Cross(v3(0, 0, 1), back) end
	right = right.Unit
	local upv = V3.Cross(back, right)
	return cf(at.X, at.Y, at.Z, right.X, upv.X, back.X, right.Y, upv.Y, back.Y, right.Z, upv.Z, back.Z)
end
function CFrameLib.lookAlong(at, dir, up) return CFrameLib.lookAt(at, at + dir, up) end
function CFrameLib.fromMatrix(p, vx, vy, vz)
	vz = vz or V3.Cross(vx, vy)
	return cf(p.X, p.Y, p.Z, vx.X, vy.X, vz.X, vx.Y, vy.Y, vz.Y, vx.Z, vy.Z, vz.Z)
end
CFrameLib.identity = cfIdentity()

------------------------------------------------------------------ other datatypes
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
function Color3MT.Lerp(a, b, t) return Color3Lib.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end
function Color3MT.ToHSV(c)
	local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
	local d = mx - mn
	local h = 0
	if d > 0 then
		if mx == c.R then h = ((c.G - c.B) / d) % 6 elseif mx == c.G then h = (c.B - c.R) / d + 2 else h = (c.R - c.G) / d + 4 end
		h = h / 6
	end
	return h, mx == 0 and 0 or d / mx, mx
end
Color3MT.__eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B end

local Vector2MT = {}
Vector2MT.__index = Vector2MT
local Vector2Lib = {}
function Vector2Lib.new(x, y) return tagged("Vector2", { X = x or 0, Y = y or 0 }, Vector2MT) end
Vector2Lib.zero = Vector2Lib.new(0, 0)

local NumberRangeLib = {}
function NumberRangeLib.new(a, b) return tagged("NumberRange", { Min = a, Max = b or a }) end

local function makeSeq(kind, ctorKp)
	local lib = {}
	function lib.new(a, b)
		if type(a) == "table" and rawget(a, "__t") == nil then
			return tagged(kind, { Keypoints = a })
		end
		b = b == nil and a or b
		return tagged(kind, { Keypoints = { ctorKp(0, a), ctorKp(1, b) } })
	end
	return lib
end
local NumberSequenceKeypointLib = {}
function NumberSequenceKeypointLib.new(t, v, e) return tagged("NumberSequenceKeypoint", { Time = t, Value = v, Envelope = e or 0 }) end
local ColorSequenceKeypointLib = {}
function ColorSequenceKeypointLib.new(t, c) return tagged("ColorSequenceKeypoint", { Time = t, Value = c }) end
local NumberSequenceLib = makeSeq("NumberSequence", NumberSequenceKeypointLib.new)
local ColorSequenceLib = makeSeq("ColorSequence", ColorSequenceKeypointLib.new)

local TweenInfoLib = {}
function TweenInfoLib.new(time, style, dir, repeatCount, reverses, delayTime)
	return tagged("TweenInfo", {
		Time = time or 1, EasingStyle = style, EasingDirection = dir,
		RepeatCount = repeatCount or 0, Reverses = reverses or false, DelayTime = delayTime or 0,
	})
end

-- Enum.<Type>.<Item> -> { EnumType, Name }
local enumCache = {}
local EnumLib = setmetatable({}, {
	__index = function(_, typeName)
		local t = enumCache[typeName]
		if not t then
			t = setmetatable({}, {
				__index = function(tt, item)
					local e = tagged("Enum", { EnumType = typeName, Name = item, Value = 0 })
					rawset(tt, item, e)
					return e
				end,
			})
			enumCache[typeName] = t
		end
		return t
	end,
})

------------------------------------------------------------------ signals / scheduler
local NOW = 0
local queue = {}
local errors = {}
local function resumeCo(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		local msg = "[script error] " .. tostring(err)
		print(msg)
		table.insert(errors, msg)
	end
end
local function spawnThread(fn, ...)
	local co = type(fn) == "thread" and fn or coroutine.create(fn)
	resumeCo(co, ...)
	return co
end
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
	return sig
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
function taskLib.defer(fn, ...)
	local co = type(fn) == "thread" and fn or coroutine.create(fn)
	table.insert(queue, { t = NOW, co = co, args = table.pack(...) })
	return co
end
function taskLib.delay(t, fn, ...)
	local co = coroutine.create(fn)
	table.insert(queue, { t = NOW + (t or 0), co = co, args = table.pack(...) })
	return co
end
function taskLib.cancel(co)
	for i = #queue, 1, -1 do if queue[i].co == co then table.remove(queue, i) end end
end

------------------------------------------------------------------ instances
local CLASS_PARENTS = {
	Part = "BasePart", WedgePart = "BasePart", CornerWedgePart = "BasePart", TrussPart = "BasePart",
	MeshPart = "BasePart", UnionOperation = "BasePart",
	Weld = "JointInstance", Motor6D = "JointInstance", Motor = "JointInstance", Snap = "JointInstance",
	WeldConstraint = "Constraint",
	PointLight = "Light", SpotLight = "Light", SurfaceLight = "Light",
	LocalScript = "BaseScript", Script = "BaseScript", ModuleScript = "LuaSourceContainer",
	BaseScript = "LuaSourceContainer",
	Tool = "BackpackItem", BackpackItem = "Model",
	StringValue = "ValueBase", NumberValue = "ValueBase", BoolValue = "ValueBase", IntValue = "ValueBase",
	ObjectValue = "ValueBase", CFrameValue = "ValueBase", Vector3Value = "ValueBase", Color3Value = "ValueBase",
	Workspace = "Model", Model = "PVInstance", BasePart = "PVInstance",
}
local function isA(class: string, target: string): boolean
	if target == "Instance" then return true end
	local c = class
	while c do
		if c == target then return true end
		c = CLASS_PARENTS[c]
	end
	return false
end

local function defaults(class: string)
	local d: { [string]: any } = {}
	if isA(class, "BasePart") then
		d.Size = class == "Part" and v3(4, 1, 2) or v3(4, 1, 2)
		d.CFrame = cfIdentity()
		d.Color = Color3Lib.fromRGB(163, 162, 165)
		d.Material = EnumLib.Material.Plastic
		d.Transparency = 0
		d.Reflectance = 0
		d.Anchored = false
		d.CanCollide = true
		d.CanTouch = true
		d.CanQuery = true
		d.CastShadow = true
		d.Massless = false
		d.Locked = false
		d.Shape = EnumLib.PartType.Block
		d.LocalTransparencyModifier = 0
		d.TopSurface = EnumLib.SurfaceType.Smooth
		d.BottomSurface = EnumLib.SurfaceType.Smooth
	elseif isA(class, "JointInstance") then
		d.C0 = cfIdentity(); d.C1 = cfIdentity(); d.Enabled = true
		if class == "Motor6D" or class == "Motor" then d.Transform = cfIdentity(); d.MaxVelocity = 0.1; d.DesiredAngle = 0; d.CurrentAngle = 0 end
	elseif class == "WeldConstraint" then
		d.Enabled = true
	elseif class == "Attachment" then
		d.CFrame = cfIdentity(); d.Visible = false
	elseif isA(class, "Light") then
		d.Brightness = 1; d.Range = 8; d.Color = Color3Lib.new(1, 1, 1); d.Enabled = true; d.Shadows = false
		if class ~= "PointLight" then d.Angle = 90; d.Face = EnumLib.NormalId.Front end
	elseif class == "ParticleEmitter" then
		d.Enabled = true; d.Rate = 20; d.Lifetime = NumberRangeLib.new(5, 10); d.Speed = NumberRangeLib.new(5, 5)
		d.SpreadAngle = Vector2Lib.new(0, 0); d.Color = ColorSequenceLib.new(Color3Lib.new(1, 1, 1))
		d.Size = NumberSequenceLib.new(1); d.Transparency = NumberSequenceLib.new(0)
		d.LightEmission = 0; d.LightInfluence = 1; d.Brightness = 1
		d.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		d.Acceleration = v3(0, 0, 0); d.Drag = 0; d.EmissionDirection = EnumLib.NormalId.Top
		d.LockedToPart = false; d.Rotation = NumberRangeLib.new(0, 0); d.RotSpeed = NumberRangeLib.new(0, 0)
		d.ZOffset = 0; d.Shape = EnumLib.ParticleEmitterShape.Box; d.ShapeStyle = EnumLib.ParticleEmitterShapeStyle.Volume
		d.VelocityInheritance = 0; d.TimeScale = 1; d.Squash = NumberSequenceLib.new(0)
		d.Orientation = EnumLib.ParticleOrientation.FacingCamera
	elseif class == "Trail" then
		d.Enabled = true; d.Lifetime = 2; d.Color = ColorSequenceLib.new(Color3Lib.new(1, 1, 1))
		d.Transparency = NumberSequenceLib.new(0.5); d.LightEmission = 0; d.LightInfluence = 1; d.Brightness = 1
		d.WidthScale = NumberSequenceLib.new(1); d.FaceCamera = false; d.MinLength = 0.1; d.MaxLength = 0
		d.Texture = ""
	elseif class == "Tool" then
		d.Grip = cfIdentity(); d.RequiresHandle = true; d.CanBeDropped = true; d.Enabled = true
		d.ManualActivationOnly = false; d.ToolTip = ""; d.TextureId = ""
	elseif class == "Model" then
		d.PrimaryPart = nil
	elseif class == "Sound" then
		d.SoundId = ""; d.Volume = 0.5; d.PlaybackSpeed = 1; d.Looped = false; d.Playing = false
	elseif class == "Humanoid" then
		d.RigType = EnumLib.HumanoidRigType.R6; d.Health = 100; d.MaxHealth = 100; d.WalkSpeed = 16
		d.JumpPower = 50; d.MoveDirection = v3(0, 0, 0)
	elseif isA(class, "LuaSourceContainer") then
		d.Source = ""; d.Disabled = false; d.Enabled = true
	elseif class == "Camera" then
		d.CFrame = cfIdentity(); d.FieldOfView = 70
	elseif class == "Highlight" then
		d.FillColor = Color3Lib.new(1, 0, 0); d.OutlineColor = Color3Lib.new(1, 1, 1)
		d.FillTransparency = 0.5; d.OutlineTransparency = 0; d.Enabled = true
	elseif isA(class, "ValueBase") then
		d.Value = nil
	end
	return d
end

local nextId = 0
local allInstances = {}
local Instance = {}
local METHODS = {}
local InstMT = {}
local SIGNAL_NAMES = {
	ChildAdded = true, ChildRemoved = true, DescendantAdded = true, DescendantRemoving = true,
	AncestryChanged = true, Changed = true, Destroying = true, AttributeChanged = true,
	Equipped = true, Unequipped = true, Activated = true, Deactivated = true,
	Touched = true, TouchEnded = true, Died = true, CharacterAdded = true, CharacterRemoving = true,
	Heartbeat = true, RenderStepped = true, Stepped = true, PreRender = true, PreSimulation = true,
	PostSimulation = true, Completed = true, Ended = true, Played = true,
}

local onToolReparent -- forward

local function newInstance(class: string)
	nextId += 1
	local inst = {
		__t = "Instance", _class = class, _id = nextId, _props = defaults(class), _children = {},
		_parent = nil, _name = class, _signals = {}, _propSignals = {}, _attrs = {}, _destroyed = false,
	}
	setmetatable(inst, InstMT)
	allInstances[nextId] = inst
	return inst
end

local function getSignal(inst, name)
	local s = rawget(inst, "_signals")[name]
	if not s then
		s = newSignal()
		rawget(inst, "_signals")[name] = s
	end
	return s
end

InstMT.__index = function(self, k)
	if k == "Parent" then return rawget(self, "_parent") end
	if k == "Name" then return rawget(self, "_name") end
	if k == "ClassName" then return rawget(self, "_class") end
	local props = rawget(self, "_props")
	local class = rawget(self, "_class")
	if isA(class, "BasePart") then
		if k == "Position" then local c = props.CFrame return v3(c.x, c.y, c.z) end
		if k == "Orientation" then
			local x, y, z = props.CFrame:ToOrientation()
			return v3(math.deg(x), math.deg(y), math.deg(z))
		end
		if k == "Rotation" then
			local x, y, z = props.CFrame:ToEulerAnglesXYZ()
			return v3(math.deg(x), math.deg(y), math.deg(z))
		end
		if k == "BrickColor" then return { Name = "Custom", Color = props.Color } end
		if k == "AssemblyLinearVelocity" or k == "Velocity" then return v3(0, 0, 0) end
	end
	if class == "Attachment" then
		if k == "Position" then return props.CFrame.Position end
		if k == "WorldCFrame" or k == "WorldPosition" then
			local p = rawget(self, "_parent")
			local base = (p and isA(rawget(p, "_class"), "BasePart")) and rawget(p, "_props").CFrame or cfIdentity()
			local w = base * props.CFrame
			return k == "WorldCFrame" and w or w.Position
		end
	end
	local v = props[k]
	if v ~= nil then return v end
	if SIGNAL_NAMES[k] then return getSignal(self, k) end
	local m = METHODS[k]
	if m then return m end
	-- children by name (Roblox lets you index a child by name)
	for _, c in rawget(self, "_children") do
		if rawget(c, "_name") == k then return c end
	end
	return nil
end

local function fireProp(self, k)
	local s = rawget(self, "_propSignals")[k]
	if s then s:Fire() end
	local ch = rawget(self, "_signals").Changed
	if ch then ch:Fire(k) end
end

InstMT.__newindex = function(self, k, v)
	if k == "Parent" then
		local old = rawget(self, "_parent")
		if old == v then return end
		if old then
			local kids = rawget(old, "_children")
			local i = table.find(kids, self)
			if i then table.remove(kids, i) end
			local s = rawget(old, "_signals").ChildRemoved
			if s then s:Fire(self) end
		end
		rawset(self, "_parent", v)
		if v then
			table.insert(rawget(v, "_children"), self)
			local s = rawget(v, "_signals").ChildAdded
			if s then s:Fire(self) end
		end
		local s = rawget(self, "_signals").AncestryChanged
		if s then s:Fire(self, v) end
		if onToolReparent and rawget(self, "_class") == "Tool" then onToolReparent(self, old, v) end
		return
	end
	if k == "Name" then rawset(self, "_name", tostring(v)) fireProp(self, k) return end
	local props = rawget(self, "_props")
	local class = rawget(self, "_class")
	if isA(class, "BasePart") then
		if k == "Position" then
			local c = props.CFrame
			props.CFrame = cf(v.X, v.Y, v.Z, c.r00, c.r01, c.r02, c.r10, c.r11, c.r12, c.r20, c.r21, c.r22)
			fireProp(self, "CFrame")
			return
		end
		if k == "Orientation" then
			local p = props.CFrame
			props.CFrame = CFrameLib.fromOrientation(math.rad(v.X), math.rad(v.Y), math.rad(v.Z)) + p.Position
			return
		end
		if k == "BrickColor" then props.Color = v.Color or props.Color return end
	end
	if class == "Attachment" then
		if k == "Position" then
			local c = props.CFrame
			props.CFrame = cf(v.X, v.Y, v.Z, c.r00, c.r01, c.r02, c.r10, c.r11, c.r12, c.r20, c.r21, c.r22)
			return
		end
		if k == "Orientation" then
			props.CFrame = CFrameLib.fromOrientation(math.rad(v.X), math.rad(v.Y), math.rad(v.Z)) + props.CFrame.Position
			return
		end
		if k == "WorldCFrame" or k == "WorldPosition" then
			local p = rawget(self, "_parent")
			local base = p and rawget(p, "_props").CFrame or cfIdentity()
			local w = k == "WorldCFrame" and v or (CFrameLib.new(v) * props.CFrame.Rotation)
			props.CFrame = base:ToObjectSpace(w)
			return
		end
	end
	props[k] = v
	if (class == "Weld" or class == "Motor6D" or class == "WeldConstraint") and (k == "Part0" or k == "Part1") then
		rawset(self, "_rel", nil) -- WeldConstraint re-captures its offset
	end
	if class == "Tool" and k == "Grip" then
		local h = props.Handle
		local par = rawget(self, "_parent")
		if par then
			local arm = par:FindFirstChild("Right Arm")
			local grip = arm and arm:FindFirstChild("RightGrip")
			if grip then rawget(grip, "_props").C1 = v end
		end
	end
	fireProp(self, k)
end
InstMT.__tostring = function(self) return rawget(self, "_name") end

function METHODS.GetChildren(self) return table.clone(rawget(self, "_children")) end
function METHODS.GetDescendants(self)
	local out = {}
	local function walk(n)
		for _, c in rawget(n, "_children") do table.insert(out, c) walk(c) end
	end
	walk(self)
	return out
end
function METHODS.FindFirstChild(self, name, recursive)
	for _, c in rawget(self, "_children") do
		if rawget(c, "_name") == name then return c end
	end
	if recursive then
		for _, c in rawget(self, "_children") do
			local r = METHODS.FindFirstChild(c, name, true)
			if r then return r end
		end
	end
	return nil
end
function METHODS.FindFirstChildOfClass(self, class)
	for _, c in rawget(self, "_children") do if rawget(c, "_class") == class then return c end end
	return nil
end
function METHODS.FindFirstChildWhichIsA(self, class, recursive)
	for _, c in rawget(self, "_children") do if isA(rawget(c, "_class"), class) then return c end end
	if recursive then
		for _, c in rawget(self, "_children") do
			local r = METHODS.FindFirstChildWhichIsA(c, class, true)
			if r then return r end
		end
	end
	return nil
end
function METHODS.FindFirstAncestor(self, name)
	local p = rawget(self, "_parent")
	while p do
		if rawget(p, "_name") == name then return p end
		p = rawget(p, "_parent")
	end
	return nil
end
function METHODS.FindFirstAncestorOfClass(self, class)
	local p = rawget(self, "_parent")
	while p do
		if rawget(p, "_class") == class then return p end
		p = rawget(p, "_parent")
	end
	return nil
end
function METHODS.FindFirstAncestorWhichIsA(self, class)
	local p = rawget(self, "_parent")
	while p do
		if isA(rawget(p, "_class"), class) then return p end
		p = rawget(p, "_parent")
	end
	return nil
end
function METHODS.IsDescendantOf(self, other)
	local p = rawget(self, "_parent")
	while p do
		if p == other then return true end
		p = rawget(p, "_parent")
	end
	return false
end
function METHODS.IsAncestorOf(self, other) return METHODS.IsDescendantOf(other, self) end
function METHODS.WaitForChild(self, name, timeout)
	local c = METHODS.FindFirstChild(self, name)
	local start = NOW
	while not c do
		taskLib.wait(1 / 60)
		c = METHODS.FindFirstChild(self, name)
		if not c and NOW - start > (timeout or 5) then
			if not timeout then print("[warn] Infinite yield possible on WaitForChild(" .. name .. ")") end
			if timeout then return nil end
			start = math.huge
		end
	end
	return c
end
function METHODS.IsA(self, class) return isA(rawget(self, "_class"), class) end
function METHODS.Destroy(self)
	rawset(self, "_destroyed", true)
	local s = rawget(self, "_signals").Destroying
	if s then s:Fire() end
	for _, c in table.clone(rawget(self, "_children")) do METHODS.Destroy(c) end
	self.Parent = nil
end
METHODS.Remove = METHODS.Destroy
function METHODS.ClearAllChildren(self)
	for _, c in table.clone(rawget(self, "_children")) do METHODS.Destroy(c) end
end
function METHODS.GetAttribute(self, k) return rawget(self, "_attrs")[k] end
function METHODS.SetAttribute(self, k, v)
	rawget(self, "_attrs")[k] = v
	local s = rawget(self, "_signals").AttributeChanged
	if s then s:Fire(k) end
end
function METHODS.GetAttributes(self) return table.clone(rawget(self, "_attrs")) end
function METHODS.GetPropertyChangedSignal(self, k)
	local ps = rawget(self, "_propSignals")
	if not ps[k] then ps[k] = newSignal() end
	return ps[k]
end
function METHODS.GetAttributeChangedSignal(self, k) return METHODS.GetPropertyChangedSignal(self, "@" .. k) end
function METHODS.GetFullName(self)
	local names = {}
	local p = self
	while p and rawget(p, "_class") ~= "DataModel" do
		table.insert(names, 1, rawget(p, "_name"))
		p = rawget(p, "_parent")
	end
	return table.concat(names, ".")
end
function METHODS.Clone(self)
	local map = {}
	local function copy(n)
		local c = newInstance(rawget(n, "_class"))
		rawset(c, "_name", rawget(n, "_name"))
		for k, v in rawget(n, "_props") do rawget(c, "_props")[k] = v end
		for k, v in rawget(n, "_attrs") do rawget(c, "_attrs")[k] = v end
		map[n] = c
		for _, ch in rawget(n, "_children") do
			local cc = copy(ch)
			rawset(cc, "_parent", c)
			table.insert(rawget(c, "_children"), cc)
		end
		return c
	end
	local root = copy(self)
	-- remap instance references inside the clone
	for _, c in map do
		local props = rawget(c, "_props")
		for k, v in props do
			if typeOfValue(v) == "Instance" and map[v] then props[k] = map[v] end
		end
	end
	return root
end
-- PVInstance
function METHODS.GetPivot(self)
	local class = rawget(self, "_class")
	if isA(class, "BasePart") then return rawget(self, "_props").CFrame end
	local pp = rawget(self, "_props").PrimaryPart
	if pp then return rawget(pp, "_props").CFrame end
	for _, d in METHODS.GetDescendants(self) do
		if isA(rawget(d, "_class"), "BasePart") then return rawget(d, "_props").CFrame end
	end
	return cfIdentity()
end
function METHODS.PivotTo(self, target)
	local class = rawget(self, "_class")
	if isA(class, "BasePart") then self.CFrame = target return end
	local cur = METHODS.GetPivot(self)
	local delta = target * cur:Inverse()
	for _, d in METHODS.GetDescendants(self) do
		if isA(rawget(d, "_class"), "BasePart") then
			local p = rawget(d, "_props")
			p.CFrame = delta * p.CFrame
		end
	end
end
METHODS.SetPrimaryPartCFrame = METHODS.PivotTo
function METHODS.GetPrimaryPartCFrame(self) return METHODS.GetPivot(self) end
function METHODS.GetExtentsSize(self) return v3(4, 4, 4) end
function METHODS.GetBoundingBox(self) return METHODS.GetPivot(self), v3(4, 4, 4) end
-- effects
local emitLog = {}
function METHODS.Emit(self, n)
	table.insert(emitLog, { id = rawget(self, "_id"), n = n or 16 })
end
function METHODS.Clear(self)
	table.insert(emitLog, { id = rawget(self, "_id"), clear = true })
end
local soundLog = {}
function METHODS.Play(self)
	if rawget(self, "_class") == "Sound" then
		rawget(self, "_props").Playing = true
		table.insert(soundLog, { t = NOW, id = rawget(self, "_props").SoundId, name = rawget(self, "_name") })
		return
	end
	local tw = rawget(self, "_tween")
	if tw then tw.play() end
end
function METHODS.Stop(self)
	if rawget(self, "_class") == "Sound" then rawget(self, "_props").Playing = false return end
	local tw = rawget(self, "_tween")
	if tw then tw.cancel() end
end
METHODS.Cancel = METHODS.Stop
function METHODS.Pause(self) METHODS.Stop(self) end
-- Humanoid
function METHODS.LoadAnimation(self, anim)
	local track = newInstance("AnimationTrack")
	rawget(track, "_props").Length = 1
	rawget(track, "_props").IsPlaying = false
	return track
end
function METHODS.GetState(self) return EnumLib.HumanoidStateType.Running end
function METHODS.TakeDamage(self, n) self.Health = math.max(0, (self.Health or 100) - n) end
function METHODS.GetPlayingAnimationTracks() return {} end
-- misc services
function METHODS.AddItem(_self, inst, t)
	taskLib.delay(t or 10, function() if not rawget(inst, "_destroyed") then METHODS.Destroy(inst) end end)
end
function METHODS.IsClient() return true end
function METHODS.IsServer() return false end
function METHODS.IsStudio() return true end
function METHODS.IsRunning() return true end
function METHODS.SetWaypoint() end
function METHODS.TryBeginRecording() return "rec" end
function METHODS.FinishRecording() end
function METHODS.Set() end
function METHODS.Get() return {} end
function METHODS.GetTagged() return {} end
function METHODS.AddTag(self, tag) rawget(self, "_attrs")["__tag_" .. tag] = true end
function METHODS.HasTag(self, tag) return rawget(self, "_attrs")["__tag_" .. tag] == true end
function METHODS.RemoveTag(self, tag) rawget(self, "_attrs")["__tag_" .. tag] = nil end
function METHODS.BindAction() end
function METHODS.UnbindAction() end
function METHODS.GetMouse() return newInstance("Mouse") end
function METHODS.GetPlayerFromCharacter(_self, char)
	local lp = rawget(_self, "_props").LocalPlayer
	if lp and lp.Character == char then return lp end
	return nil
end
function METHODS.GetPlayers(_self) return { rawget(_self, "_props").LocalPlayer } end
function METHODS.FireServer() end
function METHODS.FireAllClients() end
function METHODS.FireClient() end
function METHODS.Raycast() return nil end
function METHODS.GetPartBoundsInBox() return {} end
function METHODS.GetPartBoundsInRadius() return {} end
function METHODS.GetPartsInPart() return {} end

function Instance.new(class: string, parent)
	local inst = newInstance(class)
	if class == "RemoteEvent" or class == "BindableEvent" or class == "UnreliableRemoteEvent" then
		rawget(inst, "_signals").OnServerEvent = newSignal()
		rawget(inst, "_signals").OnClientEvent = newSignal()
		rawget(inst, "_signals").Event = newSignal()
		rawget(inst, "_props").OnServerEvent = rawget(inst, "_signals").OnServerEvent
		rawget(inst, "_props").OnClientEvent = rawget(inst, "_signals").OnClientEvent
		rawget(inst, "_props").Event = rawget(inst, "_signals").Event
		rawget(inst, "_props").Fire = function(_s, ...) rawget(inst, "_signals").Event:Fire(...) end
	end
	if parent then inst.Parent = parent end
	return inst
end

------------------------------------------------------------------ TweenService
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
				y -= 2.625 / d
				return n * y * y + 0.984375
			end
			return 1 - out(1 - x)
		end
		return x
	end
	if dir == "In" then return inF(a)
	elseif dir == "Out" then return 1 - inF(1 - a) end
	if a < 0.5 then return inF(a * 2) / 2 end
	return 1 - inF((1 - a) * 2) / 2
end

local function lerpValue(a, b, t)
	local ta = typeOfValue(a)
	if type(a) == "number" then return a + (b - a) * t end
	if ta == "CFrame" then return a:Lerp(b, t) end
	if ta == "Vector3" then return a:Lerp(b, t) end
	if ta == "Color3" then return a:Lerp(b, t) end
	if ta == "Vector2" then return Vector2Lib.new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t) end
	return t < 1 and a or b
end

local activeTweens = {}
local TweenService = newInstance("TweenService")
rawset(TweenService, "_name", "TweenService")
function METHODS.Create(_self, inst, info, goals)
	local tw = newInstance("Tween")
	rawget(tw, "_props").PlaybackState = EnumLib.PlaybackState.Begin
	local state = { start = 0, from = {}, running = false }
	local style = info.EasingStyle and info.EasingStyle.Name or "Quad"
	local dir = info.EasingDirection and info.EasingDirection.Name or "Out"
	local function finish(status)
		state.running = false
		activeTweens[tw] = nil
		rawget(tw, "_props").PlaybackState = status
		getSignal(tw, "Completed"):Fire(status)
	end
	local ctrl = {}
	function ctrl.play()
		state.start = NOW + (info.DelayTime or 0)
		for k in goals do state.from[k] = inst[k] end
		state.running = true
		state.loops = 0
		rawget(tw, "_props").PlaybackState = EnumLib.PlaybackState.Playing
		activeTweens[tw] = function()
			if NOW < state.start then return end
			local dur = math.max(info.Time, 1e-6)
			local el = NOW - state.start
			local cycle = info.Reverses and dur * 2 or dur
			local loops = info.RepeatCount or 0
			local done = loops >= 0 and el >= cycle * (loops + 1)
			local local_t = done and cycle or (el % cycle)
			local a = local_t / dur
			if info.Reverses and a > 1 then a = 2 - a elseif a > 1 then a = 1 end
			if done then a = info.Reverses and 0 or 1 end
			local e = ease(style, dir, math.clamp(a, 0, 1))
			for k, goal in goals do inst[k] = lerpValue(state.from[k], goal, e) end
			if done then finish(EnumLib.PlaybackState.Completed) end
		end
	end
	function ctrl.cancel()
		if state.running then finish(EnumLib.PlaybackState.Cancelled) end
	end
	rawset(tw, "_tween", ctrl)
	return tw
end
function METHODS.GetValue(_self, a, style, dir)
	return ease(style.Name, dir.Name, a)
end

------------------------------------------------------------------ data model
local game = newInstance("DataModel")
rawset(game, "_name", "Game")
local services = {}
local function service(name, inst)
	inst = inst or newInstance(name)
	rawset(inst, "_name", name)
	rawset(inst, "_parent", game)
	table.insert(rawget(game, "_children"), inst)
	services[name] = inst
	return inst
end
local workspace = service("Workspace")
local camera = Instance.new("Camera", workspace)
camera.Name = "Camera"
rawget(workspace, "_props").CurrentCamera = camera
rawget(workspace, "_props").Gravity = 196.2
local RunService = service("RunService")
local Players = service("Players")
service("StarterPack")
service("ServerStorage")
service("ReplicatedStorage")
service("ServerScriptService")
service("StarterPlayer")
service("Lighting")
service("SoundService")
service("Debris")
service("UserInputService")
service("ContextActionService")
service("CollectionService")
service("ChangeHistoryService")
service("Selection")
service("TweenService", TweenService)
function METHODS.GetService(_self, name)
	local s = services[name]
	if not s then s = service(name) end
	return s
end
METHODS.FindService = METHODS.GetService

local player = newInstance("Player")
rawset(player, "_name", "Player1")
player.Parent = Players
local backpack = Instance.new("Backpack", player)
backpack.Name = "Backpack"
rawget(Players, "_props").LocalPlayer = player
rawget(player, "_props").UserId = 1

------------------------------------------------------------------ R6 rig
local function rigPart(name, size, color, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = EnumLib.Material.SmoothPlastic
	p.Parent = parent
	return p
end
local function motor(name, p0, p1, c0, c1, parent)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = c0
	m.C1 = c1
	m.Parent = parent
	return m
end
local function makeR6(rootCF)
	local char = Instance.new("Model")
	char.Name = "Player1"
	local skin = Color3Lib.fromRGB(234, 184, 146)
	local hrp = rigPart("HumanoidRootPart", v3(2, 2, 1), skin, char)
	hrp.Transparency = 1
	hrp.Anchored = true
	hrp.CFrame = rootCF
	local torso = rigPart("Torso", v3(2, 2, 1), Color3Lib.fromRGB(52, 98, 160), char)
	local head = rigPart("Head", v3(2, 1, 1), skin, char)
	local la = rigPart("Left Arm", v3(1, 2, 1), skin, char)
	local ra = rigPart("Right Arm", v3(1, 2, 1), skin, char)
	local ll = rigPart("Left Leg", v3(1, 2, 1), Color3Lib.fromRGB(58, 62, 74), char)
	local rl = rigPart("Right Leg", v3(1, 2, 1), Color3Lib.fromRGB(58, 62, 74), char)
	local face = Instance.new("Decal", head)
	face.Name = "face"
	head:SetAttribute("__face", true)
	local C = CFrameLib.new
	motor("RootJoint", hrp, torso, C(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), C(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), hrp)
	motor("Neck", torso, head, C(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), C(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), torso)
	motor("Right Shoulder", torso, ra, C(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), C(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), torso)
	motor("Left Shoulder", torso, la, C(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), C(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), torso)
	motor("Right Hip", torso, rl, C(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), C(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), torso)
	motor("Left Hip", torso, ll, C(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), C(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), torso)
	local hum = Instance.new("Humanoid", char)
	Instance.new("Animator", hum)
	rawget(char, "_props").PrimaryPart = hrp
	rawget(player, "_props").Character = char
	char.Parent = workspace
	return char
end

------------------------------------------------------------------ tools
-- Mirrors the engine: a Tool parented to a character gets a RightGrip weld
-- (Right Arm -> Handle, C0 at the hand, C1 = Tool.Grip). The default R6
-- Animate script then plays "toolnone" (right arm raised forward, ~90 deg)
-- with a 0.1 s fade; MOCK.toolnone carries that weight for the solver.
local toolState = { tool = nil, since = 0, weight = 0 }
onToolReparent = function(tool, old, new)
	if old and rawget(old, "_class") == "Model" and old:FindFirstChildOfClass("Humanoid") then
		local arm = old:FindFirstChild("Right Arm")
		local g = arm and arm:FindFirstChild("RightGrip")
		if g then METHODS.Destroy(g) end
		if toolState.tool == tool then toolState.tool = nil toolState.since = NOW end
		getSignal(tool, "Unequipped"):Fire()
	end
	if new and rawget(new, "_class") == "Model" and new:FindFirstChildOfClass("Humanoid") then
		local arm = new:FindFirstChild("Right Arm")
		local handle = tool:FindFirstChild("Handle")
		if arm and handle then
			local w = Instance.new("Weld")
			w.Name = "RightGrip"
			w.Part0 = arm
			w.Part1 = handle
			w.C0 = CFrameLib.new(0, -1, 0, 1, 0, -0, 0, 0, 1, 0, -1, -0)
			w.C1 = tool.Grip
			w.Parent = arm
		end
		toolState.tool = tool
		toolState.since = NOW
		getSignal(tool, "Equipped"):Fire(newInstance("Mouse"))
	end
end

------------------------------------------------------------------ solver
local function isPart(i) return isA(rawget(i, "_class"), "BasePart") end
local function solve(dt)
	dt = dt or 1 / 30
	-- toolnone fade (0.1 s), mirrors the R6 Animate script
	local target = toolState.tool and 1 or 0
	local w = toolState.weight
	local stepW = dt / 0.1
	if w < target then w = math.min(target, w + stepW) elseif w > target then w = math.max(target, w - stepW) end
	toolState.weight = w
	local char = rawget(player, "_props").Character
	if char then
		local torso = char:FindFirstChild("Torso")
		local rs = torso and torso:FindFirstChild("Right Shoulder")
		if rs then rawget(rs, "_props").Transform = CFrameLib.Angles(0, 0, math.pi / 2 * w) end
	end
	-- gather joints in the workspace
	local joints = {}
	for _, d in METHODS.GetDescendants(workspace) do
		local c = rawget(d, "_class")
		if (c == "Weld" or c == "Motor6D" or c == "WeldConstraint" or c == "Motor") then
			local p = rawget(d, "_props")
			if p.Enabled ~= false and p.Part0 and p.Part1 then table.insert(joints, d) end
		end
	end
	-- capture WeldConstraint offsets the first time they are seen
	for _, j in joints do
		if rawget(j, "_class") == "WeldConstraint" and not rawget(j, "_rel") then
			local p = rawget(j, "_props")
			rawset(j, "_rel", rawget(p.Part0, "_props").CFrame:ToObjectSpace(rawget(p.Part1, "_props").CFrame))
		end
	end
	-- propagate from anchored parts outward
	local solved = {}
	for _, d in METHODS.GetDescendants(workspace) do
		if isPart(d) and rawget(d, "_props").Anchored then solved[d] = true end
	end
	local progress = true
	while progress do
		progress = false
		for _, j in joints do
			local p = rawget(j, "_props")
			local a, b = p.Part0, p.Part1
			local rel
			if rawget(j, "_class") == "WeldConstraint" then
				rel = rawget(j, "_rel")
			else
				rel = p.C0 * (p.Transform or cfIdentity()) * p.C1:Inverse()
			end
			if solved[a] and not solved[b] then
				rawget(b, "_props").CFrame = rawget(a, "_props").CFrame * rel
				solved[b] = true
				progress = true
			elseif solved[b] and not solved[a] then
				rawget(a, "_props").CFrame = rawget(b, "_props").CFrame * rel:Inverse()
				solved[a] = true
				progress = true
			end
		end
	end
	-- unanchored assemblies not attached to anything anchored: solve from
	-- their first part so welds still hold together (e.g. a loose display)
	for _, j in joints do
		local p = rawget(j, "_props")
		if not solved[p.Part0] and not solved[p.Part1] then
			solved[p.Part0] = true
		end
	end
	progress = true
	while progress do
		progress = false
		for _, j in joints do
			local p = rawget(j, "_props")
			local a, b = p.Part0, p.Part1
			local rel = rawget(j, "_class") == "WeldConstraint" and rawget(j, "_rel")
				or (p.C0 * (p.Transform or cfIdentity()) * p.C1:Inverse())
			if solved[a] and not solved[b] then
				rawget(b, "_props").CFrame = rawget(a, "_props").CFrame * rel
				solved[b] = true
				progress = true
			end
		end
	end
end

------------------------------------------------------------------ serialize
local function n6(x) if x ~= x then return "0" end return string.format("%.5g", x) end
local function encCF(c)
	return "[" .. table.concat({ n6(c.x), n6(c.y), n6(c.z), n6(c.r00), n6(c.r01), n6(c.r02),
		n6(c.r10), n6(c.r11), n6(c.r12), n6(c.r20), n6(c.r21), n6(c.r22) }, ",") .. "]"
end
local function encV3(v) return "[" .. n6(v.X) .. "," .. n6(v.Y) .. "," .. n6(v.Z) .. "]" end
local function encC3(c) return "[" .. n6(c.R) .. "," .. n6(c.G) .. "," .. n6(c.B) .. "]" end
local function encStr(s: string)
	return '"' .. s:gsub('[%c"\\]', function(c)
		if c == '"' then return '\\"' elseif c == "\\" then return "\\\\" elseif c == "\n" then return "\\n" end
		return string.format("\\u%04x", string.byte(c))
	end) .. '"'
end
local function encNSeq(s)
	local out = {}
	for _, k in s.Keypoints do table.insert(out, "[" .. n6(k.Time) .. "," .. n6(k.Value) .. "," .. n6(k.Envelope or 0) .. "]") end
	return "[" .. table.concat(out, ",") .. "]"
end
local function encCSeq(s)
	local out = {}
	for _, k in s.Keypoints do table.insert(out, "[" .. n6(k.Time) .. "," .. encC3(k.Value) .. "]") end
	return "[" .. table.concat(out, ",") .. "]"
end
local function encRange(r) return "[" .. n6(r.Min) .. "," .. n6(r.Max) .. "]" end
local function worldCF(inst)
	local c = rawget(inst, "_class")
	if isA(c, "BasePart") then return rawget(inst, "_props").CFrame end
	if c == "Attachment" then return inst.WorldCFrame end
	return nil
end

local function snapshot()
	local parts, lights, emitters, trails = {}, {}, {}, {}
	for _, d in METHODS.GetDescendants(workspace) do
		local c = rawget(d, "_class")
		local p = rawget(d, "_props")
		if isA(c, "BasePart") then
			local par = rawget(d, "_parent")
			local mesh = d:FindFirstChildOfClass("SpecialMesh")
			table.insert(parts, "{" .. table.concat({
				'"id":' .. rawget(d, "_id"),
				'"name":' .. encStr(rawget(d, "_name")),
				'"class":' .. encStr(c),
				'"shape":' .. encStr(p.Shape and p.Shape.Name or "Block"),
				'"size":' .. encV3(p.Size),
				'"cf":' .. encCF(p.CFrame),
				'"color":' .. encC3(p.Color),
				'"mat":' .. encStr(p.Material and p.Material.Name or "Plastic"),
				'"tr":' .. n6(math.clamp(p.Transparency + (p.LocalTransparencyModifier or 0), 0, 1)),
				'"refl":' .. n6(p.Reflectance or 0),
				'"face":' .. tostring(rawget(d, "_attrs").__face == true),
				'"model":' .. encStr(par and rawget(par, "_name") or ""),
				'"mesh":' .. (mesh and encStr(mesh.MeshType and mesh.MeshType.Name or "") or "null"),
				'"meshName":' .. (rawget(d, "_attrs").__mesh and encStr(rawget(d, "_attrs").__mesh) or "null"),
			}, ",") .. "}")
		elseif isA(c, "Light") then
			local host = rawget(d, "_parent")
			local w = host and worldCF(host)
			if w and p.Enabled then
				table.insert(lights, "{" .. '"pos":' .. encV3(w.Position) .. ',"color":' .. encC3(p.Color)
					.. ',"b":' .. n6(p.Brightness) .. ',"range":' .. n6(p.Range) .. "}")
			end
		elseif c == "ParticleEmitter" then
			local host = rawget(d, "_parent")
			local w = host and worldCF(host)
			if w then
				local hostSize = isA(rawget(host, "_class"), "BasePart") and rawget(host, "_props").Size or v3(0, 0, 0)
				table.insert(emitters, "{" .. table.concat({
					'"id":' .. rawget(d, "_id"),
					'"cf":' .. encCF(w),
					'"hostSize":' .. encV3(hostSize),
					'"enabled":' .. tostring(p.Enabled),
					'"rate":' .. n6(p.Rate),
					'"life":' .. encRange(p.Lifetime),
					'"speed":' .. encRange(p.Speed),
					'"spread":[' .. n6(p.SpreadAngle.X) .. "," .. n6(p.SpreadAngle.Y) .. "]",
					'"color":' .. encCSeq(p.Color),
					'"size":' .. encNSeq(p.Size),
					'"transp":' .. encNSeq(p.Transparency),
					'"light":' .. n6(p.LightEmission),
					'"bright":' .. n6(p.Brightness or 1),
					'"tex":' .. encStr(tostring(p.Texture)),
					'"accel":' .. encV3(p.Acceleration),
					'"drag":' .. n6(p.Drag),
					'"dir":' .. encStr(p.EmissionDirection.Name),
					'"locked":' .. tostring(p.LockedToPart),
					'"rot":' .. encRange(p.Rotation),
					'"rotSpeed":' .. encRange(p.RotSpeed),
					'"shape":' .. encStr(p.Shape.Name),
					'"style":' .. encStr(p.ShapeStyle.Name),
					'"timeScale":' .. n6(p.TimeScale or 1),
				}, ",") .. "}")
			end
		elseif c == "Trail" then
			local a0, a1 = p.Attachment0, p.Attachment1
			if a0 and a1 then
				table.insert(trails, "{" .. table.concat({
					'"id":' .. rawget(d, "_id"),
					'"a0":' .. encV3(a0.WorldPosition),
					'"a1":' .. encV3(a1.WorldPosition),
					'"enabled":' .. tostring(p.Enabled),
					'"life":' .. n6(p.Lifetime),
					'"color":' .. encCSeq(p.Color),
					'"transp":' .. encNSeq(p.Transparency),
					'"light":' .. n6(p.LightEmission),
					'"width":' .. encNSeq(p.WidthScale),
				}, ",") .. "}")
			end
		end
	end
	local emits = {}
	for _, e in emitLog do
		table.insert(emits, "{" .. '"id":' .. e.id .. (e.clear and ',"clear":true' or (',"n":' .. n6(e.n))) .. "}")
	end
	emitLog = {}
	return "{" .. '"t":' .. n6(NOW) .. ',"parts":[' .. table.concat(parts, ",") .. '],"lights":[' .. table.concat(lights, ",")
		.. '],"emitters":[' .. table.concat(emitters, ",") .. '],"trails":[' .. table.concat(trails, ",")
		.. '],"emits":[' .. table.concat(emits, ",") .. "]}"
end

------------------------------------------------------------------ step
local function step(dt)
	NOW += dt
	-- resume due tasks (in time order)
	local guard = 0
	while true do
		guard += 1
		if guard > 10000 then break end
		local best, bi = nil, nil
		for i, q in queue do
			if q.t <= NOW + 1e-9 and (not best or q.t < best.t) then best, bi = q, i end
		end
		if not best then break end
		table.remove(queue, bi)
		if best.args then resumeCo(best.co, table.unpack(best.args, 1, best.args.n)) else resumeCo(best.co, NOW - (best.t - 0)) end
	end
	getSignal(RunService, "RenderStepped"):Fire(dt)
	getSignal(RunService, "PreRender"):Fire(dt)
	getSignal(RunService, "Stepped"):Fire(NOW, dt)
	getSignal(RunService, "PreSimulation"):Fire(dt)
	for tw, f in table.clone(activeTweens) do f() end
	getSignal(RunService, "Heartbeat"):Fire(dt)
	getSignal(RunService, "PostSimulation"):Fire(dt)
	solve(dt)
end

------------------------------------------------------------------ public
local env = {
	game = game, workspace = workspace, Workspace = workspace,
	Instance = Instance, Vector3 = Vector3Lib, CFrame = CFrameLib, Color3 = Color3Lib, Vector2 = Vector2Lib,
	NumberRange = NumberRangeLib, NumberSequence = NumberSequenceLib, NumberSequenceKeypoint = NumberSequenceKeypointLib,
	ColorSequence = ColorSequenceLib, ColorSequenceKeypoint = ColorSequenceKeypointLib,
	TweenInfo = TweenInfoLib, Enum = EnumLib, task = taskLib,
	BrickColor = { new = function(name) return { Name = name, Color = Color3Lib.new(0.6, 0.6, 0.6) } end },
	PhysicalProperties = { new = function(...) return { ... } end },
	RaycastParams = { new = function() return {} end }, OverlapParams = { new = function() return {} end },
	wait = function(t) return taskLib.wait(t) end, spawn = taskLib.spawn, delay = taskLib.delay,
	tick = function() return NOW end, time = function() return NOW end,
	os = setmetatable({ clock = function() return NOW end }, { __index = os }),
	warn = function(...) print("[warn]", ...) end,
	typeof = function(v)
		local t = typeOfValue(v)
		if t then return t end
		return type(v)
	end,
}

local MOCK = {}
MOCK.env = env
MOCK.game = game
local BASE = getfenv(0)
function MOCK.run(chunk, scriptInst)
	local e = setmetatable({ script = scriptInst or newInstance("Script") }, {
		__index = function(_, k)
			local v = env[k]
			if v ~= nil then return v end
			return BASE[k]
		end,
	})
	setfenv(chunk, e)
	spawnThread(chunk)
end
function MOCK.step(dt) step(dt) end
function MOCK.snapshot() return snapshot() end
function MOCK.errors() return table.concat(errors, "\n") end
function MOCK.makeR6(x, y, z, yaw) return makeR6(CFrameLib.new(x or 0, y or 3, z or 0) * CFrameLib.Angles(0, yaw or 0, 0)) end
function MOCK.findTool()
	for _, where in { services.StarterPack, workspace, services.ServerStorage, services.ReplicatedStorage } do
		for _, d in METHODS.GetDescendants(where) do
			if rawget(d, "_class") == "Tool" then return d end
		end
	end
	return nil
end
-- LocalScripts inside the tool start running once it reaches the backpack
function MOCK.toolScripts(tool)
	local out = {}
	for _, d in METHODS.GetDescendants(tool) do
		local c = rawget(d, "_class")
		if c == "LocalScript" or c == "Script" then
			local p = rawget(d, "_props")
			if not p.Disabled and p.Enabled ~= false then table.insert(out, d) end
		end
	end
	return out
end
function MOCK.sourceOf(inst) return rawget(inst, "_props").Source end
function MOCK.classOf(inst) return rawget(inst, "_class") end
function MOCK.toBackpack(tool) tool.Parent = backpack end
function MOCK.equip(tool) tool.Parent = rawget(player, "_props").Character end
function MOCK.unequip(tool) tool.Parent = backpack end
function MOCK.activate(tool) getSignal(tool, "Activated"):Fire() end
function MOCK.deactivate(tool) getSignal(tool, "Deactivated"):Fire() end
function MOCK.solve() solve() end
-- Stand-in for Studio's Import 3D: a Model of MeshParts named after the file,
-- one per mesh object, placed at the file's layout (offset like an import).
function MOCK.importMeshes(modelName, list, offset)
	local m = Instance.new("Model")
	m.Name = modelName
	for _, e in list do
		local mp = Instance.new("MeshPart")
		mp.Name = e.name
		mp.Size = Vector3Lib.new(e.size[1], e.size[2], e.size[3])
		mp.CFrame = CFrameLib.new(e.pos[1] + offset[1], e.pos[2] + offset[2], e.pos[3] + offset[3])
		mp.Anchored = true
		rawget(mp, "_attrs").__mesh = e.name
		mp.Parent = m
	end
	m.Parent = workspace
	return m
end
function MOCK.now() return NOW end
-- Rest pose of a tool for the hero render: every part in Handle space.
function MOCK.toolRestPose(tool)
	local handle = tool:FindFirstChild("Handle")
	local hc = rawget(handle, "_props").CFrame
	local out = {}
	for _, d in METHODS.GetDescendants(tool) do
		if isPart(d) then
			local p = rawget(d, "_props")
			table.insert(out, encStr(rawget(d, "_name")) .. ":" .. encCF(hc:ToObjectSpace(p.CFrame)))
		end
	end
	return "{" .. table.concat(out, ",") .. "}"
end
return MOCK
