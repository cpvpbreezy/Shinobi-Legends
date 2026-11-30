-- M1 combat (server-checked hits) + training dummies to practise on.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local remote = Instance.new("RemoteEvent")
remote.Name = "ShinobiM1"
remote.Parent = ReplicatedStorage

local DAMAGE = { 7, 7, 10, 15 }       -- jab, jab, kick, uppercut
local STRIKE_DELAY = { 0.08, 0.08, 0.11, 0.13 } -- matches each animation's impact frame

local function spark(pos, big)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = big and Color3.fromRGB(255, 200, 120) or Color3.new(1, 1, 1)
	p.Size = Vector3.one * 0.6
	p.Position = pos
	p.Parent = workspace
	TweenService:Create(p, TweenInfo.new(big and 0.3 or 0.18, Enum.EasingStyle.Quad), { Size = Vector3.one * (big and 5 or 2.6), Transparency = 1 }):Play()
	Debris:AddItem(p, 0.35)
end

local last = {}
remote.OnServerEvent:Connect(function(player, combo)
	if typeof(combo) ~= "number" or combo < 1 or combo > #DAMAGE or combo % 1 ~= 0 then return end
	if os.clock() - (last[player] or 0) < 0.2 then return end
	last[player] = os.clock()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) or hum.Health <= 0 then return end
	task.delay(STRIKE_DELAY[combo], function()
		if not root.Parent then return end
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char }
		local box = root.CFrame * CFrame.new(0, 0, -3.2)
		local hit = {}
		for _, part in workspace:GetPartBoundsInBox(box, Vector3.new(5, 5.5, 5.5), params) do
			local model = part:FindFirstAncestorOfClass("Model")
			local h = model and model:FindFirstChildOfClass("Humanoid")
			local victim = model and Players:GetPlayerFromCharacter(model)
			local ally = victim and victim.Team ~= nil and victim.Team == player.Team
			if h and h.Health > 0 and not hit[h] and not ally then
				hit[h] = true
				h:TakeDamage(DAMAGE[combo])
				local troot = model:FindFirstChild("HumanoidRootPart")
				if troot then
					spark(troot.Position + (root.Position - troot.Position).Unit * 1.2, combo == #DAMAGE)
					local look = root.CFrame.LookVector
					if combo == #DAMAGE then
						troot.AssemblyLinearVelocity = look * 48 + Vector3.new(0, 26, 0)  -- finisher launches
					else
						troot.AssemblyLinearVelocity = look * 9
					end
				end
			end
		end
	end)
end)
Players.PlayerRemoving:Connect(function(p) last[p] = nil end)

-- ------------------------------------------------------------ training dummies
local function makeDummy(cf)
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor, desc.TorsoColor = Color3.fromRGB(200, 170, 120), Color3.fromRGB(160, 120, 80)
	desc.LeftArmColor, desc.RightArmColor = desc.HeadColor, desc.HeadColor
	desc.LeftLegColor, desc.RightLegColor = Color3.fromRGB(120, 90, 60), Color3.fromRGB(120, 90, 60)
	local d = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
	d.Name = "Training Dummy"
	local hum = d:FindFirstChildOfClass("Humanoid")
	hum.MaxHealth, hum.Health = 200, 200
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	local anim = d:FindFirstChild("Animate")
	if anim then anim:Destroy() end
	d:PivotTo(cf)
	d.Parent = workspace
	d.HumanoidRootPart:SetNetworkOwner(nil)
	hum.Died:Connect(function()
		task.wait(3)
		d:Destroy()
		makeDummy(cf)
	end)
	-- regenerate when left alone
	task.spawn(function()
		while d.Parent and hum.Health > 0 do
			task.wait(1)
			hum.Health = math.min(hum.MaxHealth, hum.Health + 6)
		end
	end)
end

local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
local origin = spawn and spawn.CFrame or CFrame.new(0, 0.5, 0)
for i, x in { -10, 0, 10 } do
	makeDummy(origin * CFrame.new(x, 3.5, -22) * CFrame.Angles(0, math.pi, 0))
end
