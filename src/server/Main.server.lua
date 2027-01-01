local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Models = require(Shared.Models)
local Util = require(Shared.Util)

local remoteFolder = Instance.new("Folder")
remoteFolder.Name = "Remotes"
local R = {}
for _, name in ipairs(Config.Remotes) do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remoteFolder
	R[name] = remote
end
remoteFolder.Parent = ReplicatedStorage

local World = require(script.Parent.World)
local Wildlife = require(script.Parent.Wildlife)
World.build()

local profiles = {}

local function publish(player)
	local p = profiles[player]
	if not p then
		return
	end
	for _, key in ipairs({ "Species", "Level", "Meat", "Essence", "Hunger", "Thirst", "Stamina" }) do
		player:SetAttribute(key, p[key])
	end
end

local function notify(player, text)
	R.Notify:FireClient(player, text)
end

-- Chỉ trả về nhân vật khi người chơi còn sống
local function living(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if profiles[player] and hum and hrp and hum.Health > 0 then
		return char, hum, hrp
	end
	return nil
end

local function ready(player, key, cooldown)
	local p = profiles[player]
	local now = os.clock()
	if not p or now < (p.cooldowns[key] or 0) then
		return false
	end
	p.cooldowns[key] = now + cooldown
	return true
end

local function hide(inst, creature)
	if creature and inst:IsDescendantOf(creature) then
		return
	end
	if inst:IsA("BasePart") or inst:IsA("Decal") then
		inst.Transparency = 1
	end
end

local function morph(player, keepRatio)
	local char, hum, hrp = living(player)
	if not char then
		return
	end
	local p = profiles[player]
	local ratio = keepRatio and (hum.Health / hum.MaxHealth) or 1
	local old = char:FindFirstChild("CreatureBody")
	if old then
		old:Destroy()
	end
	local model = Models.build(p.Species, Config.levelScale(p.Level))
	model.Name = "CreatureBody"
	local ground = hrp.Size.Y / 2 + (hum.RigType == Enum.HumanoidRigType.R15 and hum.HipHeight or 2)
	model:PivotTo(hrp.CFrame * CFrame.new(0, -ground, 0))
	local weld = Instance.new("Weld")
	weld.Part0 = hrp
	weld.Part1 = model.PrimaryPart
	weld.C0 = CFrame.new(0, -ground, 0)
	weld.Parent = model.PrimaryPart
	model.Parent = char
	for _, inst in ipairs(char:GetDescendants()) do
		hide(inst, model)
	end
	hum.MaxHealth = Config.maxHp(p.Species, p.Level)
	hum.Health = math.max(1, hum.MaxHealth * ratio)
	hum.WalkSpeed = Config.Species[p.Species].speed
	publish(player)
end

local function onCharacter(player, char)
	local hum = char:WaitForChild("Humanoid", 10)
	local hrp = char:WaitForChild("HumanoidRootPart", 10)
	local p = profiles[player]
	if not hum or not hrp or not p then
		return
	end
	p.Hunger, p.Thirst, p.Stamina, p.sprint = 80, 80, 100, false
	hum.Died:Connect(function()
		p.Meat = math.floor(p.Meat / 2)
		publish(player)
	end)
	char.DescendantAdded:Connect(function(inst)
		task.defer(function()
			if not inst:FindFirstAncestor("CreatureBody") then
				hide(inst, nil)
			end
		end)
	end)
	task.defer(morph, player, false)
end

local function addPlayer(player)
	if profiles[player] then
		return
	end
	profiles[player] = { Species = "FlameLion", Level = 1, Meat = 2, Essence = 0, Hunger = 80, Thirst = 80, Stamina = 100, sprint = false, lastCombat = 0, cooldowns = {} }
	publish(player)
	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player)
	profiles[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	addPlayer(player)
end

local function reward(player, info)
	local p = profiles[player]
	if not p then
		return
	end
	p.Meat = p.Meat + info.meat
	p.Essence = p.Essence + info.essence
	notify(player, "Hạ " .. info.name .. ": +" .. info.meat .. " Thịt, +" .. info.essence .. " Tinh hoa")
	local evolved = false
	while p.Level < Config.MaxLevel and p.Essence >= Config.EvolveCost[p.Level] do
		p.Essence = p.Essence - Config.EvolveCost[p.Level]
		p.Level = p.Level + 1
		evolved = true
	end
	if evolved then
		morph(player, false)
		notify(player, "TIẾN HOÁ! Cấp " .. p.Level)
	end
	publish(player)
end

Wildlife.start(World.obstacles, reward)

local function strike(player, model, amount, stun)
	profiles[player].lastCombat = os.clock()
	Wildlife.damage(model, amount, player, stun)
end

local function animateAttack(char)
	local body = char:FindFirstChild("CreatureBody")
	if body then
		body:SetAttribute("AttackAt", workspace:GetServerTimeNow())
	end
end

R.Attack.OnServerEvent:Connect(function(player)
	local char, _, hrp = living(player)
	if not char or not ready(player, "Attack", Config.AttackCooldown) then
		return
	end
	local p = profiles[player]
	local scale = Config.levelScale(p.Level)
	animateAttack(char)
	for _, hit in ipairs(Wildlife.inRange(hrp.Position, 7 * scale, scale)) do
		-- chỉ đánh mục tiêu ở phía trước hoặc sát người
		if hit.dist < 2 or hit.dir.Unit:Dot(Util.flat(hrp.CFrame.LookVector)) > 0.2 then
			strike(player, hit.model, Config.damage(p.Species, p.Level))
			break
		end
	end
end)

local skills = {}

function skills.FlameLion(player, hrp, damage, scale)
	R.Fx:FireAllClients("Ring", hrp.Position, 18 * scale, Color3.fromRGB(255, 110, 20))
	for _, hit in ipairs(Wildlife.inRange(hrp.Position, 18 * scale, scale)) do
		strike(player, hit.model, damage * 1.8)
	end
end

function skills.TerraDrake(player, hrp, damage, scale)
	R.Fx:FireAllClients("Ring", hrp.Position, 20 * scale, Color3.fromRGB(150, 110, 60))
	for _, hit in ipairs(Wildlife.inRange(hrp.Position, 20 * scale, scale)) do
		strike(player, hit.model, damage * 1.5, 2)
	end
end

function skills.FrostUnicorn(player, hrp, damage, scale)
	local look = Util.flat(hrp.CFrame.LookVector)
	if look.Magnitude < 0.1 then
		return
	end
	local dir = look.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { World.obstacles }
	local block = workspace:Blockcast(hrp.CFrame, Vector3.new(4, 2, 4), dir * 28, params)
	local length = block and math.max(0, block.Distance - 1) or 28
	local start = hrp.Position
	local hitOnce = {}
	for i = 0, 4 do
		for _, hit in ipairs(Wildlife.inRange(start + dir * (length * i / 4), 6 * scale, scale)) do
			if not hitOnce[hit.model] then
				hitOnce[hit.model] = true
				strike(player, hit.model, damage * 1.4, 1)
			end
		end
	end
	R.Fx:FireAllClients("Trail", start, start + dir * length, Color3.fromRGB(150, 230, 255))
	hrp.CFrame = hrp.CFrame + dir * length
end

function skills.MoonKitsune(player, hrp, damage, scale)
	local target = Wildlife.inRange(hrp.Position, 55, scale)[1]
	local goal = target and target.position or (hrp.Position + Util.flat(hrp.CFrame.LookVector) * 30)
	R.Fx:FireAllClients("Orb", hrp.Position + Vector3.new(0, 3, 0), goal, Color3.fromRGB(200, 160, 255))
	if target then
		task.delay(0.35, function()
			if living(player) then
				strike(player, target.model, damage * 2.2)
			end
		end)
	end
end

R.Skill.OnServerEvent:Connect(function(player)
	local char, _, hrp = living(player)
	local p = profiles[player]
	if not char or not p or not ready(player, "Skill", Config.Species[p.Species].cooldown) then
		return
	end
	animateAttack(char)
	skills[p.Species](player, hrp, Config.damage(p.Species, p.Level), Config.levelScale(p.Level))
	R.Skill:FireClient(player, Config.Species[p.Species].cooldown)
end)

R.Sprint.OnServerEvent:Connect(function(player, on)
	if type(on) ~= "boolean" or not living(player) then
		return
	end
	profiles[player].sprint = on
end)

R.Eat.OnServerEvent:Connect(function(player)
	local char, hum = living(player)
	local p = profiles[player]
	if not char or not ready(player, "Eat", 1) then
		return
	end
	if p.Meat < 1 then
		notify(player, "Chưa có Thịt. Hãy đi săn!")
		return
	end
	p.Meat = p.Meat - 1
	p.Hunger = math.min(100, p.Hunger + 30)
	hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * 0.15)
	publish(player)
end)

R.Drink.OnServerEvent:Connect(function(player)
	local char, _, hrp = living(player)
	if not char or not ready(player, "Drink", 1) then
		return
	end
	for _, lake in ipairs(Config.Lakes) do
		local offset = hrp.Position - lake.pos
		if Util.flat(offset).Magnitude <= lake.radius + 6 and math.abs(offset.Y) <= 14 then
			local p = profiles[player]
			p.Thirst = math.min(100, p.Thirst + 30)
			publish(player)
			return
		end
	end
	notify(player, "Hãy lại gần Hồ Ma Thuật để uống")
end)

R.ChooseSpecies.OnServerEvent:Connect(function(player, species)
	if type(species) ~= "string" or not table.find(Config.SpeciesOrder, species) or not living(player) then
		return
	end
	local p = profiles[player]
	if p.Species == species then
		return
	end
	if os.clock() - p.lastCombat < 5 then
		notify(player, "Đang giao chiến, chờ vài giây rồi đổi loài")
		return
	end
	if not ready(player, "Species", 5) then
		return
	end
	p.Species = species
	morph(player, true)
end)

-- Nhịp sinh tồn; dừng khi server trống
local acc, strikeIn = 0, 10
RunService.Heartbeat:Connect(function(dt)
	acc = acc + dt
	if acc < 0.25 then
		return
	end
	local step = acc
	acc = 0
	if #Players:GetPlayers() == 0 then
		return
	end
	Lighting.ClockTime = (Lighting.ClockTime + step * 24 / Config.DayLengthSeconds) % 24
	if Lighting.ClockTime > 19 or Lighting.ClockTime < 5 then
		strikeIn = strikeIn - step
		if strikeIn <= 0 then
			strikeIn = math.random(8, 20)
			R.Fx:FireAllClients("Lightning", Vector3.new(math.random(-280, 280), 0, math.random(-280, 280)))
		end
	end
	for player, p in pairs(profiles) do
		local char, hum, hrp = living(player)
		if char then
			p.Hunger = math.max(0, p.Hunger - step * 0.45)
			p.Thirst = math.max(0, p.Thirst - step * 0.6)
			local moving = Util.flat(hrp.AssemblyLinearVelocity).Magnitude > 3
			local running = p.sprint and moving and p.Stamina > 0
			if running then
				p.Stamina = math.max(0, p.Stamina - step * 15)
				if p.Stamina == 0 then
					p.sprint = false
				end
			else
				p.Stamina = math.min(100, p.Stamina + step * 10)
			end
			local info = Config.Species[p.Species]
			hum.WalkSpeed = (p.sprint and p.Stamina > 0) and info.sprint or info.speed
			if p.Hunger == 0 or p.Thirst == 0 then
				hum:TakeDamage(step * 3)
			elseif p.Hunger > 40 and p.Thirst > 40 and os.clock() - p.lastCombat > 5 then
				hum.Health = math.min(hum.MaxHealth, hum.Health + step * hum.MaxHealth * 0.01)
			end
			publish(player)
		end
	end
end)
