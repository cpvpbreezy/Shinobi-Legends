-- Everyone plays as R6: spawn each player as an R6 model built from their own avatar.
local Players = game:GetService("Players")

Players.CharacterAutoLoads = false

local function spawnR6(player)
	if not player.Parent then return end
	local ok, desc = pcall(Players.GetHumanoidDescriptionFromUserId, Players, math.max(player.UserId, 1))
	if not ok or not desc then desc = Instance.new("HumanoidDescription") end
	local char = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
	char.Name = player.Name
	local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
	char:PivotTo((spawn and spawn.CFrame or CFrame.new(0, 5, 0)) * CFrame.new(0, 3.5, 0))
	player.Character = char
	char.Parent = workspace
	local hum = char:WaitForChild("Humanoid")
	hum.BreakJointsOnDeath = false -- let the death animation play
	hum.Died:Connect(function()
		task.wait(Players.RespawnTime)
		spawnR6(player)
	end)
end

Players.PlayerAdded:Connect(spawnR6)
for _, p in Players:GetPlayers() do task.spawn(spawnR6, p) end
