-- Dựng sinh vật voxel. Gốc toạ độ ở mặt đất giữa bốn chân, mặt quay về -Z.
local CollectionService = game:GetService("CollectionService")
local Util = require(script.Parent.Util)

local Models = {}
local rgb = Color3.fromRGB

local function loose(p)
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
end

local function builder(scale)
	local model = Instance.new("Model")
	local root = Util.part(model, Vector3.new(1, 1, 1), CFrame.new(), rgb(0, 0, 0))
	root.Name = "Root"
	root.Transparency = 1
	loose(root)
	model.PrimaryPart = root
	local b = { model = model, root = root }

	function b.box(x, y, z, sx, sy, sz, color, neon, joint, rx, ry, rz)
		local cf = CFrame.new(x * scale, y * scale, z * scale) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
		local p = Util.part(model, Vector3.new(sx, sy, sz) * scale, cf, color, neon)
		loose(p)
		local base = joint or root
		local w = Instance.new("Weld")
		w.Part0 = base
		w.Part1 = p
		w.C0 = base.CFrame:ToObjectSpace(cf)
		w.Parent = p
		return p
	end

	function b.joint(kind, phase, x, y, z)
		local p = Util.part(model, Vector3.new(0.2, 0.2, 0.2), CFrame.new(x * scale, y * scale, z * scale), rgb(0, 0, 0))
		p.Transparency = 1
		loose(p)
		local m = Instance.new("Motor6D")
		m.Part0 = root
		m.Part1 = p
		m.C0 = root.CFrame:ToObjectSpace(p.CFrame)
		m:SetAttribute("Kind", kind)
		m:SetAttribute("Phase", phase)
		m:SetAttribute("Base", m.C0)
		m.Parent = root
		return p
	end

	return b
end

-- Bốn chân, thân và đầu dùng chung
local function quadruped(b, body, dark, eye)
	for i, leg in ipairs({ { -1, -1.4, 0 }, { 1, -1.4, math.pi }, { -1, 1.4, math.pi }, { 1, 1.4, 0 } }) do
		local j = b.joint("Leg", leg[3], leg[1], 2, leg[2])
		b.box(leg[1], 1.1, leg[2], 0.8, 1.8, 0.9, body, false, j)
		b.box(leg[1], 0.25, leg[2] - 0.1, 0.9, 0.5, 1.1, dark, false, j)
		j.Name = "Leg" .. i
	end
	b.box(0, 2.6, 0, 2.8, 1.8, 4, body)
	local head = b.joint("Head", 0, 0, 3.2, -2)
	b.box(0, 3.8, -2.6, 2, 1.8, 1.8, body, false, head)
	b.box(0, 3.4, -3.8, 1.1, 0.8, 0.8, dark, false, head)
	b.box(-0.55, 4.1, -3.55, 0.35, 0.35, 0.15, eye, true, head)
	b.box(0.55, 4.1, -3.55, 0.35, 0.35, 0.15, eye, true, head)
	return head
end

local function ears(b, head, color, height)
	b.box(-0.7, 4.7 + height / 2, -2.3, 0.5, height, 0.4, color, false, head)
	b.box(0.7, 4.7 + height / 2, -2.3, 0.5, height, 0.4, color, false, head)
end

local builders = {}

function builders.FlameLion(b)
	local body, dark = rgb(235, 165, 60), rgb(140, 80, 35)
	local head = quadruped(b, body, dark, rgb(255, 240, 90))
	ears(b, head, dark, 0.6)
	b.box(0, 3.8, -1.9, 3.2, 3, 0.6, rgb(220, 60, 20), false, head)
	b.box(0, 3.8, -1.4, 2.8, 2.6, 0.6, rgb(255, 130, 20), true, head)
	b.box(0, 5.4, -2.2, 1, 0.8, 1, rgb(255, 200, 40), true, head)
	local tail = b.joint("Tail", 0, 0, 3, 2)
	b.box(0, 3.2, 2.9, 0.5, 0.5, 1.8, body, false, tail, -20)
	b.box(0, 3.7, 4, 0.9, 0.9, 0.9, rgb(255, 120, 20), true, tail)
end

function builders.FrostUnicorn(b)
	local body, ice = rgb(225, 240, 255), rgb(110, 210, 255)
	local head = quadruped(b, body, rgb(130, 170, 215), rgb(60, 140, 255))
	ears(b, head, body, 0.7)
	b.box(0, 5.2, -3, 0.45, 1.2, 0.45, ice, true, head, -20)
	b.box(0, 6.1, -3.35, 0.25, 0.9, 0.25, rgb(220, 250, 255), true, head, -20)
	for i = 0, 3 do
		b.box(0, 4.8 - i * 0.45, -1.7 + i * 0.55, 0.6, 0.9, 0.6, ice, true)
	end
	local tail = b.joint("Tail", 0, 0, 3, 2)
	b.box(0, 2.5, 2.6, 0.9, 1.8, 0.8, ice, true, tail, -30)
end

function builders.TerraDrake(b)
	local body, dark, horn = rgb(90, 140, 65), rgb(80, 60, 40), rgb(225, 205, 150)
	local head = quadruped(b, body, dark, rgb(255, 170, 30))
	b.box(-0.7, 5.1, -2.1, 0.45, 1.4, 0.45, horn, false, head, 30)
	b.box(0.7, 5.1, -2.1, 0.45, 1.4, 0.45, horn, false, head, 30)
	b.box(0, 1.9, 0, 2.2, 0.5, 3.6, horn)
	for i = -1, 1 do
		b.box(0, 3.8, i * 1.2, 0.5, 0.8, 0.6, dark)
	end
	for _, side in ipairs({ -1, 1 }) do
		local wing = b.joint("Wing", side, side * 1.4, 3.4, 0)
		b.box(side * 2.6, 3.9, 0, 2.4, 0.3, 1.8, dark, false, wing, 0, 0, side * 20)
		b.box(side * 4.3, 4.4, 0.3, 1.4, 0.25, 1.4, body, false, wing, 0, 0, side * 10)
	end
	local tail = b.joint("Tail", 0, 0, 2.6, 2)
	b.box(0, 2.5, 2.8, 1.4, 1, 1.8, body, false, tail)
	b.box(0, 2.3, 4.4, 0.9, 0.7, 1.6, body, false, tail)
	b.box(0, 3, 4.6, 0.4, 0.9, 0.4, horn, false, tail)
	b.box(0, 3.4, 3, 0.4, 0.9, 0.4, horn, false, tail)
end

function builders.MoonKitsune(b)
	local body, white, glow = rgb(120, 100, 190), rgb(240, 235, 255), rgb(190, 150, 255)
	local head = quadruped(b, body, white, rgb(120, 255, 240))
	ears(b, head, body, 1.3)
	b.box(0, 4.6, -3.55, 0.4, 0.4, 0.15, rgb(255, 240, 170), true, head)
	b.box(0, 2.4, -1.9, 2, 1.4, 0.5, white)
	for i = -1, 1 do
		local tail = b.joint("Tail", i * 1.3, i * 0.8, 3, 2)
		b.box(i * 1.3, 3.5, 3, 0.8, 0.8, 2.2, body, false, tail, -30, i * 25)
		b.box(i * 2, 4.3, 4.2, 1, 1, 1.2, glow, true, tail, -40, i * 25)
	end
end

function builders.Rabbit(b)
	local jade, pale = rgb(150, 235, 190), rgb(235, 255, 245)
	for i, leg in ipairs({ { -0.5, -0.6, 0 }, { 0.5, -0.6, 0 }, { -0.6, 0.7, math.pi }, { 0.6, 0.7, math.pi } }) do
		local j = b.joint("Leg", leg[3], leg[1], 0.9, leg[2])
		b.box(leg[1], 0.4, leg[2], 0.45, 0.8, 0.6, pale, false, j)
		j.Name = "Leg" .. i
	end
	b.box(0, 1.3, 0.2, 1.6, 1.3, 2, jade)
	local head = b.joint("Head", 0, 0, 1.8, -0.7)
	b.box(0, 2.2, -1, 1.2, 1.1, 1.1, jade, false, head)
	b.box(-0.3, 3.3, -0.8, 0.35, 1.3, 0.25, pale, false, head)
	b.box(0.3, 3.3, -0.8, 0.35, 1.3, 0.25, pale, false, head)
	b.box(-0.3, 2.35, -1.58, 0.22, 0.22, 0.1, rgb(255, 80, 130), true, head)
	b.box(0.3, 2.35, -1.58, 0.22, 0.22, 0.1, rgb(255, 80, 130), true, head)
	local tail = b.joint("Tail", 0, 0, 1.5, 1.2)
	b.box(0, 1.6, 1.45, 0.7, 0.7, 0.6, pale, false, tail)
end

function builders.Wolf(b)
	local body, dark = rgb(55, 50, 70), rgb(25, 20, 35)
	local head = quadruped(b, body, dark, rgb(255, 40, 60))
	ears(b, head, dark, 1)
	b.box(0, 3.7, -0.8, 1.2, 0.5, 1.8, dark)
	local tail = b.joint("Tail", 0, 0, 3, 2)
	b.box(0, 3, 3, 0.9, 0.9, 2.2, dark, false, tail, -15)
	b.box(0, 3.4, 4.2, 0.5, 0.5, 0.6, rgb(150, 60, 255), true, tail)
end

function builders.Golem(b)
	local stone, dark, core = rgb(130, 130, 140), rgb(85, 85, 95), rgb(80, 255, 220)
	for i, side in ipairs({ -1, 1 }) do
		local leg = b.joint("Leg", (i - 1) * math.pi, side * 2.4, 6, 0)
		b.box(side * 2.4, 3, 0, 3, 6, 3.4, dark, false, leg)
		local arm = b.joint("Arm", (2 - i) * math.pi, side * 6, 12, 0)
		b.box(side * 6.4, 9, 0, 3, 7, 3, stone, false, arm)
		b.box(side * 6.4, 4.5, 0, 3.8, 3, 3.8, dark, false, arm)
	end
	b.box(0, 10, 0, 9, 8, 5, stone)
	b.box(0, 10.5, -2.6, 2.4, 2.4, 0.4, core, true)
	local head = b.joint("Head", 0, 0, 14, 0)
	b.box(0, 15.8, 0, 4, 3.4, 3.6, dark, false, head)
	b.box(-0.9, 16.2, -1.9, 0.8, 0.5, 0.2, core, true, head)
	b.box(0.9, 16.2, -1.9, 0.8, 0.5, 0.2, core, true, head)
end

function Models.build(kind, scale)
	local b = builder(scale or 1)
	builders[kind](b)
	b.model.Name = kind
	CollectionService:AddTag(b.model, "Creature")
	return b.model
end

return Models
