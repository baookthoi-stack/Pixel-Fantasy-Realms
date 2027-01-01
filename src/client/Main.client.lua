local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Animator = require(script.Parent.Animator)
local Effects = require(script.Parent.Effects)

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("Remotes")
local R = {}
for _, name in ipairs(Config.Remotes) do
	R[name] = folder:WaitForChild(name)
end

player.CameraMode = Enum.CameraMode.Classic
player.CameraMaxZoomDistance = 28
player.CameraMinZoomDistance = 8

local gui = Instance.new("ScreenGui")
gui.Name = "FantasyHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function panel(className, parent, pos, size, anchor)
	local f = Instance.new(className)
	f.Position = pos
	f.Size = size
	f.AnchorPoint = anchor or Vector2.zero
	f.BackgroundColor3 = Color3.fromRGB(30, 25, 55)
	f.BackgroundTransparency = 0.4
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(190, 170, 255)
	stroke.Transparency = 0.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = f
	if f:IsA("TextLabel") or f:IsA("TextButton") then
		f.TextColor3 = Color3.new(1, 1, 1)
		f.Font = Enum.Font.GothamBold
		f.TextSize = 13
		f.TextWrapped = true
	end
	f.Parent = parent
	return f
end

local function bar(index, title, color)
	local back = panel("Frame", gui, UDim2.new(0.5, (index - 3) * 112 + 3, 0, 6), UDim2.fromOffset(106, 22), Vector2.new(0, 0))
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = color
	fill.BackgroundTransparency = 0.25
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	Instance.new("UICorner").Parent = fill
	fill.Parent = back
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Font = Enum.Font.GothamBold
	label.TextSize = 12
	label.ZIndex = 2
	label.Parent = back
	return function(value, max)
		fill.Size = UDim2.fromScale(math.clamp(value / math.max(max, 1), 0, 1), 1)
		label.Text = title .. " " .. math.ceil(value)
	end
end

local setHp = bar(1, "Máu", Color3.fromRGB(230, 70, 90))
local setStamina = bar(2, "Lực", Color3.fromRGB(240, 200, 60))
local setHunger = bar(3, "Đói", Color3.fromRGB(220, 130, 50))
local setThirst = bar(4, "Khát", Color3.fromRGB(60, 170, 240))

local info = panel("TextLabel", gui, UDim2.new(0.5, 0, 0, 34), UDim2.fromOffset(360, 24), Vector2.new(0.5, 0))
local toast = panel("TextLabel", gui, UDim2.new(0.5, 0, 0, 64), UDim2.fromOffset(340, 30), Vector2.new(0.5, 0))
toast.Visible = false
local toastId = 0

local function say(text)
	toastId = toastId + 1
	local id = toastId
	toast.Text = text
	toast.Visible = true
	task.delay(3, function()
		if id == toastId then
			toast.Visible = false
		end
	end)
end

local menu = panel("Frame", gui, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(300, 216), Vector2.new(0.5, 0.5))
menu.Visible = false
for i, key in ipairs(Config.SpeciesOrder) do
	local s = Config.Species[key]
	local b = panel("TextButton", menu, UDim2.fromOffset(10, 10 + (i - 1) * 50), UDim2.fromOffset(280, 44))
	b.Text = s.name .. "  •  Máu " .. s.hp .. "  Đánh " .. s.damage .. "\nKỹ năng: " .. s.skill
	b.TextColor3 = s.color
	b.Activated:Connect(function()
		R.ChooseSpecies:FireServer(key)
		menu.Visible = false
	end)
end

local sprinting = false
local sprintButton

local function setSprint(on)
	sprinting = on
	sprintButton.Text = on and "Đang chạy" or "Chạy"
	R.Sprint:FireServer(on)
end

local function button(column, row, text, action)
	-- chừa góc phải dưới cho nút nhảy mặc định
	local b = panel("TextButton", gui, UDim2.new(1, -140 - column * 68, 1, -14 - row * 68), UDim2.fromOffset(62, 62), Vector2.new(1, 1))
	b.Text = text
	b.Activated:Connect(action)
	return b
end

button(0, 0, "Đánh", function()
	R.Attack:FireServer()
end)
local skillButton = button(1, 0, "Kỹ năng", function()
	R.Skill:FireServer()
end)
sprintButton = button(2, 0, "Chạy", function()
	setSprint(not sprinting)
end)
button(0, 1, "Ăn", function()
	R.Eat:FireServer()
end)
button(1, 1, "Uống", function()
	R.Drink:FireServer()
end)
button(2, 1, "Loài", function()
	menu.Visible = not menu.Visible
end)

local keys = {
	[Enum.KeyCode.E] = function()
		R.Attack:FireServer()
	end,
	[Enum.KeyCode.R] = function()
		R.Skill:FireServer()
	end,
	[Enum.KeyCode.Q] = function()
		R.Eat:FireServer()
	end,
	[Enum.KeyCode.F] = function()
		R.Drink:FireServer()
	end,
	[Enum.KeyCode.C] = function()
		menu.Visible = not menu.Visible
	end,
	[Enum.KeyCode.LeftShift] = function()
		setSprint(true)
	end,
}

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		R.Attack:FireServer()
	elseif keys[input.KeyCode] then
		keys[input.KeyCode]()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		setSprint(false)
	end
end)
player.CharacterAdded:Connect(function()
	setSprint(false)
end)

R.Notify.OnClientEvent:Connect(say)
R.Fx.OnClientEvent:Connect(function(kind, ...)
	if Effects[kind] then
		Effects[kind](...)
	end
end)

local skillReadyAt = 0
R.Skill.OnClientEvent:Connect(function(cooldown)
	skillReadyAt = os.clock() + cooldown
end)

Animator.start()

while true do
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		setHp(hum.Health, hum.MaxHealth)
	end
	setStamina(player:GetAttribute("Stamina") or 100, 100)
	setHunger(player:GetAttribute("Hunger") or 100, 100)
	setThirst(player:GetAttribute("Thirst") or 100, 100)
	local species = Config.Species[player:GetAttribute("Species") or "FlameLion"]
	local level = player:GetAttribute("Level") or 1
	local cost = Config.EvolveCost[level]
	info.Text = species.name .. " Cấp " .. level .. "  |  Thịt " .. (player:GetAttribute("Meat") or 0) .. "  |  Tinh hoa " .. (player:GetAttribute("Essence") or 0) .. (cost and ("/" .. cost) or " (tối đa)")
	local left = skillReadyAt - os.clock()
	skillButton.Text = left > 0 and (math.ceil(left) .. "s") or species.skill
	task.wait(0.1)
end
