local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local World = {}
local rgb = Color3.fromRGB
local rng = Random.new(2027)

local function folder(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = workspace
	return f
end

local function decor(p)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function clearOfLandmarks(pos)
	if Util.flat(pos).Magnitude < 60 or (pos - Config.SpawnPoint).Magnitude < 30 then
		return false
	end
	for _, lake in ipairs(Config.Lakes) do
		if (pos - lake.pos).Magnitude < lake.radius + 14 then
			return false
		end
	end
	return true
end

local function randomSpot()
	for _ = 1, 50 do
		local pos = Vector3.new(rng:NextNumber(-270, 270), 0, rng:NextNumber(-270, 270))
		if clearOfLandmarks(pos) then
			return pos
		end
	end
	return Vector3.new(200, 0, 200)
end

function World.build()
	local map = folder("Map")
	local obstacles = folder("Obstacles")
	World.obstacles = obstacles

	Util.part(map, Vector3.new(680, 4, 680), CFrame.new(0, -2, 0), rgb(150, 185, 85))
	for _ = 1, 70 do
		local pos = randomSpot()
		decor(Util.part(map, Vector3.new(rng:NextInteger(8, 22), 0.2, rng:NextInteger(8, 22)), CFrame.new(pos + Vector3.new(0, 0.1, 0)), rgb(195, 175, 90)))
	end

	-- Vách mesa bậc thang kín 360 độ, thêm tường vô hình để không thể trèo ra
	for side = 0, 3 do
		local turn = CFrame.Angles(0, side * math.pi / 2, 0)
		for x = -320, 320, 40 do
			local h = rng:NextInteger(24, 34)
			for tier = 0, 2 do
				local height = h + tier * 14
				local z = -(299 + tier * 14)
				Util.part(obstacles, Vector3.new(40, height, 14), turn * CFrame.new(x, height / 2, z), rgb(175 - tier * 18, 105 - tier * 10, 65))
				decor(Util.part(map, Vector3.new(40, 2, 14), turn * CFrame.new(x, height + 1, z), rgb(125, 165, 70)))
			end
		end
		local wall = Util.part(obstacles, Vector3.new(600, 200, 4), turn * CFrame.new(0, 100, -294), rgb(255, 255, 255))
		wall.Transparency = 1
	end

	for _, lake in ipairs(Config.Lakes) do
		local disc = CFrame.new(lake.pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		local water = decor(Util.part(map, Vector3.new(0.4, lake.radius * 2, lake.radius * 2), disc, rgb(70, 190, 255), true))
		water.Shape = Enum.PartType.Cylinder
		water.Transparency = 0.35
		for i = 1, 24 do
			local a = i / 24 * math.pi * 2
			local at = lake.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * (lake.radius + 1)
			decor(Util.part(map, Vector3.new(6, 1.2, 6), CFrame.new(at + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, -a, 0), rgb(200, 200, 215)))
		end
	end

	-- Cây keo tán phẳng
	for _ = 1, 55 do
		local pos = randomSpot()
		local h = rng:NextInteger(12, 20)
		Util.part(obstacles, Vector3.new(2.5, h, 2.5), CFrame.new(pos + Vector3.new(0, h / 2, 0)), rgb(110, 75, 45))
		local leaf = rng:NextNumber() < 0.2 and rgb(190, 120, 210) or rgb(80, 140, 60)
		decor(Util.part(map, Vector3.new(16, 2, 16), CFrame.new(pos + Vector3.new(0, h + 1, 0)), leaf))
		decor(Util.part(map, Vector3.new(10, 2, 10), CFrame.new(pos + Vector3.new(2, h + 3, -1)), leaf))
	end

	-- Cụm tinh thể
	local colors = { rgb(120, 255, 230), rgb(200, 130, 255), rgb(255, 150, 200) }
	for i = 1, 22 do
		local pos = randomSpot()
		local color = colors[i % 3 + 1]
		for j = 1, 3 do
			local h = rng:NextNumber(3, 8)
			local cf = CFrame.new(pos + Vector3.new((j - 2) * 1.8, h / 2 - 0.4, rng:NextNumber(-1, 1))) * CFrame.Angles(0, 0, math.rad((j - 2) * -15))
			Util.part(obstacles, Vector3.new(1.4, h, 1.4), cf, color, true)
		end
	end

	-- Cổng Pha Lê trung tâm
	for _, x in ipairs({ -14, 14 }) do
		Util.part(obstacles, Vector3.new(6, 30, 6), CFrame.new(x, 15, 0), rgb(90, 90, 130))
		decor(Util.part(map, Vector3.new(3, 8, 3), CFrame.new(x, 36, 0) * CFrame.Angles(0, math.pi / 4, 0), rgb(140, 240, 255), true))
	end
	Util.part(obstacles, Vector3.new(34, 5, 7), CFrame.new(0, 32, 0), rgb(110, 105, 150))
	local veil = decor(Util.part(map, Vector3.new(22, 29, 0.6), CFrame.new(0, 14.5, 0), rgb(160, 110, 255), true))
	veil.Transparency = 0.55
	local light = Instance.new("PointLight")
	light.Range = 45
	light.Color = rgb(170, 130, 255)
	light.Parent = veil

	local clouds = folder("Clouds")
	for _ = 1, 24 do
		local cf = CFrame.new(rng:NextNumber(-300, 300), rng:NextNumber(110, 140), rng:NextNumber(-300, 300))
		for j = 0, 2 do
			local c = decor(Util.part(clouds, Vector3.new(24 - j * 5, 6, 16 - j * 3), cf * CFrame.new(j * 9, j % 2 * 3, j * 3), rgb(250, 250, 255)))
			c.Transparency = 0.15
			c.CastShadow = false
		end
	end

	local spawn = Util.part(map, Vector3.new(14, 1, 14), CFrame.new(Config.SpawnPoint + Vector3.new(0, 0.5, 0)), rgb(220, 210, 255), false, "SpawnLocation")
	spawn.Neutral = true

	Lighting.ClockTime = 9
	Lighting.Brightness = 2
	Lighting.OutdoorAmbient = rgb(120, 120, 140)
end

return World
