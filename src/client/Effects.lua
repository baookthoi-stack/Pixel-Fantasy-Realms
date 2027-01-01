local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Util = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Util)

local Effects = {}

local function ghost(size, cf, color)
	local p = Util.part(workspace.CurrentCamera, size, cf, color, true)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	Debris:AddItem(p, 0.8)
	return p
end

local function tween(p, time, goal)
	TweenService:Create(p, TweenInfo.new(time), goal):Play()
end

function Effects.Ring(position, radius, color)
	local p = ghost(Vector3.new(0.6, 4, 4), CFrame.new(position - Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), color)
	p.Shape = Enum.PartType.Cylinder
	p.Transparency = 0.3
	tween(p, 0.5, { Size = Vector3.new(0.6, radius * 2, radius * 2), Transparency = 1 })
end

function Effects.Trail(from, to, color)
	local length = (to - from).Magnitude
	if length < 1 then
		return
	end
	local p = ghost(Vector3.new(3, 1, length), CFrame.lookAt((from + to) / 2, to), color)
	p.Transparency = 0.3
	tween(p, 0.6, { Transparency = 1 })
end

function Effects.Orb(from, to, color)
	local p = ghost(Vector3.new(2.5, 2.5, 2.5), CFrame.new(from), color)
	p.Shape = Enum.PartType.Ball
	tween(p, 0.35, { CFrame = CFrame.new(to) })
	Debris:AddItem(p, 0.4)
end

function Effects.Lightning(position)
	local last = position + Vector3.new(0, 140, 0)
	for i = 1, 7 do
		local nextPoint = position + Vector3.new(math.random(-8, 8), 140 - i * 20, math.random(-8, 8))
		local p = ghost(Vector3.new(1.2, 1.2, (nextPoint - last).Magnitude), CFrame.lookAt((last + nextPoint) / 2, nextPoint), Color3.fromRGB(210, 220, 255))
		tween(p, 0.4, { Transparency = 1 })
		last = nextPoint
	end
	local flash = Instance.new("ColorCorrectionEffect")
	flash.Brightness = 0.2
	flash.Parent = Lighting
	tween(flash, 0.4, { Brightness = 0 })
	Debris:AddItem(flash, 0.5)
end

return Effects
