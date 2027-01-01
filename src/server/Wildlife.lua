local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Models = require(Shared.Models)
local Util = require(Shared.Util)

local Wildlife = {}
local alive = {} -- [model] = state
local rng = Random.new()
local creatures, obstacleParams, overlapParams, onReward

local function freeSpot(kind)
	if kind == "Golem" then
		return Vector3.new(0, 0, -30)
	end
	for _ = 1, 40 do
		local pos = Vector3.new(rng:NextNumber(-260, 260), 0, rng:NextNumber(-260, 260))
		local blocked = #workspace:GetPartBoundsInBox(CFrame.new(pos + Vector3.new(0, 4, 0)), Vector3.new(8, 8, 8), overlapParams) > 0
		if not blocked and (pos - Config.SpawnPoint).Magnitude > 80 and Util.flat(pos).Magnitude > 60 then
			return pos
		end
	end
	return Vector3.new(-220, 0, -220)
end

local function spawnOne(kind)
	local info = Config.Wild[kind]
	local model = Models.build(kind, 1)
	local root = model.PrimaryPart
	local home = freeSpot(kind)
	model:PivotTo(CFrame.new(home))
	model:SetAttribute("Hp", info.hp)

	local att = Instance.new("Attachment")
	att.Parent = root
	local move = Instance.new("AlignPosition")
	move.Mode = Enum.PositionAlignmentMode.OneAttachment
	move.Attachment0 = att
	move.MaxForce = 1e9
	move.MaxVelocity = info.speed * 1.2
	move.Responsiveness = 40
	move.Position = home
	move.Parent = root
	local face = Instance.new("AlignOrientation")
	face.Mode = Enum.OrientationAlignmentMode.OneAttachment
	face.Attachment0 = att
	face.MaxTorque = 1e9
	face.Responsiveness = 25
	face.Parent = root
	root.Massless = false

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(150, 20)
	gui.StudsOffset = Vector3.new(0, kind == "Golem" and 21 or 6, 0)
	gui.MaxDistance = 90
	gui.Adornee = root
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.TextScaled = true
	label.Text = info.name .. "  " .. info.hp
	label.Parent = gui
	gui.Parent = model

	model.Parent = creatures
	root:SetNetworkOwner(nil)
	alive[model] = { kind = kind, info = info, home = home, goal = home, move = move, face = face, label = label, hp = info.hp, nextAttack = 0, nextWander = 0, stunned = 0, hitters = {} }
end

local function clearPath(from, dir, length)
	local origin = from + Vector3.new(0, 2, 0)
	return workspace:Raycast(origin, dir * length, obstacleParams) == nil
end

local function stepToward(state, pos, dir, distance)
	for _, angle in ipairs({ 0, 45, -45, 90, -90, 135, -135 }) do
		local d = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(dir)
		local goal = pos + d * distance
		local limit = Config.HalfSize - state.info.radius
		if math.abs(goal.X) < limit and math.abs(goal.Z) < limit and clearPath(pos, d, distance + state.info.radius) then
			state.goal = goal
			state.move.Position = goal
			state.face.CFrame = CFrame.lookAt(Vector3.zero, d)
			return
		end
	end
	state.move.Position = pos
end

local function nearestPlayer(pos, range)
	local best, bestDist = nil, range
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hum and hrp and hum.Health > 0 and (hrp.Position - Config.SpawnPoint).Magnitude > 30 then
			local d = Util.flat(hrp.Position - pos).Magnitude
			if d < bestDist then
				best, bestDist = { hum = hum, root = hrp }, d
			end
		end
	end
	return best, bestDist
end

local function think(model, state)
	local root = model.PrimaryPart
	if not root or not model.Parent then
		alive[model] = nil
		return
	end
	local now = os.clock()
	local pos = Util.flat(root.Position)
	local info = state.info
	if now < state.stunned then
		state.move.Position = pos
		return
	end
	local target, dist = nearestPlayer(pos, info.aggro)
	if (pos - state.home).Magnitude > info.leash then
		target = nil
		state.goal = state.home
	end
	if target then
		local away = Util.flat(target.root.Position - pos)
		if away.Magnitude < 0.1 then
			return
		end
		local dir = away.Unit
		if state.kind == "Rabbit" then
			stepToward(state, pos, -dir, 10)
		elseif dist > info.reach then
			stepToward(state, pos, dir, math.min(8, dist - info.reach + 1))
		else
			state.move.Position = pos
			state.face.CFrame = CFrame.lookAt(Vector3.zero, dir)
			local dy = math.abs(target.root.Position.Y - root.Position.Y)
			if now >= state.nextAttack and dy < info.radius + 8 and clearPath(pos, dir, dist) then
				state.nextAttack = now + (state.kind == "Golem" and 2.5 or 1.4)
				model:SetAttribute("AttackAt", workspace:GetServerTimeNow())
				target.hum:TakeDamage(info.damage)
			end
		end
		return
	end
	if now >= state.nextWander then
		state.nextWander = now + rng:NextNumber(2, 5)
		state.goal = state.home + Vector3.new(rng:NextNumber(-20, 20), 0, rng:NextNumber(-20, 20))
	end
	local to = state.goal - pos
	if to.Magnitude > 2 then
		local goal = state.goal
		stepToward(state, pos, to.Unit, math.min(info.speed * 0.4, to.Magnitude))
		state.goal = goal
	end
end

function Wildlife.damage(model, amount, player, stun)
	local state = alive[model]
	if not state or state.hp <= 0 then
		return
	end
	state.hp = state.hp - amount
	state.hitters[player] = true
	if stun then
		state.stunned = os.clock() + (state.kind == "Golem" and stun / 2 or stun)
	end
	model:SetAttribute("Hp", state.hp)
	state.label.Text = state.info.name .. "  " .. math.max(0, math.ceil(state.hp))
	if state.hp <= 0 then
		alive[model] = nil
		model:Destroy()
		for hitter in pairs(state.hitters) do
			if hitter.Parent == Players then
				onReward(hitter, state.info)
			end
		end
		task.delay(state.info.respawn, spawnOne, state.kind)
	end
end

-- Quái còn sống trong tầm ngang `range`, chênh cao hợp lệ và không bị vách che
function Wildlife.inRange(origin, range, scale)
	local found = {}
	for model, state in pairs(alive) do
		local root = model.PrimaryPart
		if root then
			local offset = root.Position - origin
			local flat = Util.flat(offset)
			local dy = offset.Y
			local tall = state.kind == "Golem" and 18 or 6
			local dist = flat.Magnitude - state.info.radius
			if dist <= range and dy > -(tall + 4 * scale) and dy < 4 + 4 * scale then
				local blocked = flat.Magnitude > 0.1 and not clearPath(Vector3.new(origin.X, 0, origin.Z), flat.Unit, flat.Magnitude)
				if not blocked then
					table.insert(found, { model = model, dist = dist, dir = flat, position = root.Position })
				end
			end
		end
	end
	table.sort(found, function(a, b)
		return a.dist < b.dist
	end)
	return found
end

function Wildlife.start(obstacles, reward)
	onReward = reward
	obstacleParams = RaycastParams.new()
	obstacleParams.FilterType = Enum.RaycastFilterType.Include
	obstacleParams.FilterDescendantsInstances = { obstacles }
	overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Include
	overlapParams.FilterDescendantsInstances = { obstacles }
	creatures = Instance.new("Folder")
	creatures.Name = "Wildlife"
	creatures.Parent = workspace
	for kind, info in pairs(Config.Wild) do
		for _ = 1, info.count do
			spawnOne(kind)
		end
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc = acc + dt
		if acc < 0.15 or #Players:GetPlayers() == 0 then
			return
		end
		acc = 0
		local list = {}
		for model in pairs(alive) do
			table.insert(list, model)
		end
		for _, model in ipairs(list) do
			local state = alive[model]
			if state then
				local ok, err = pcall(think, model, state)
				if not ok then
					warn("AI:", err)
				end
			end
		end
	end)
end

return Wildlife
