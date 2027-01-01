local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Animator = {}

function Animator.start()
	local cache = setmetatable({}, { __mode = "k" })
	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		local now = workspace:GetServerTimeNow()
		local t = os.clock()
		for _, model in ipairs(CollectionService:GetTagged("Creature")) do
			local root = model.PrimaryPart
			if root and (root.Position - camera.CFrame.Position).Magnitude < 200 then
				local joints = cache[model]
				if not joints then
					joints = {}
					for _, child in ipairs(root:GetChildren()) do
						if child:IsA("Motor6D") then
							table.insert(joints, child)
						end
					end
					if #joints > 0 then
						cache[model] = joints
					end
				end
				local velocity = root.AssemblyLinearVelocity
				local walking = Vector3.new(velocity.X, 0, velocity.Z).Magnitude > 2
				local since = now - (model:GetAttribute("AttackAt") or 0)
				local attack = (since >= 0 and since < 0.35) and math.sin(since / 0.35 * math.pi) or 0
				for _, joint in ipairs(joints) do
					local base = joint:GetAttribute("Base")
					local kind = joint:GetAttribute("Kind")
					local phase = joint:GetAttribute("Phase") or 0
					if base and kind then
						local angle = CFrame.identity
						if kind == "Leg" then
							angle = CFrame.Angles(walking and math.sin(t * 11 + phase) * 0.6 or 0, 0, 0)
						elseif kind == "Arm" then
							angle = CFrame.Angles((walking and math.sin(t * 6 + phase) * 0.4 or 0) + attack * 2, 0, 0)
						elseif kind == "Tail" then
							angle = CFrame.Angles(0, math.sin(t * (walking and 8 or 3) + phase) * 0.3, 0)
						elseif kind == "Head" then
							angle = CFrame.new(0, 0, -attack * 1.2) * CFrame.Angles(-attack * 0.5 + math.sin(t * 2) * 0.04, 0, 0)
						elseif kind == "Wing" then
							angle = CFrame.Angles(0, 0, phase * math.sin(t * (walking and 9 or 2.5)) * 0.35)
						end
						joint.C0 = base * angle
					end
				end
			end
		end
	end)
end

return Animator
