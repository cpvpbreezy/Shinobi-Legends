-- Levels + XP. Level N needs 100*N XP. You earn XP by playing and by using jutsu.
-- Max health grows with level (energy max is handled on the client from the same Level).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = Instance.new("RemoteEvent")
remote.Name = "ShinobiXP"
remote.Parent = ReplicatedStorage

local function maxHealth(level) return 100 + (level - 1) * 10 end

local function applyHealth(player)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		local lvl = player:GetAttribute("Level") or 1
		local full = hum.Health >= hum.MaxHealth - 0.01
		hum.MaxHealth = maxHealth(lvl)
		if full then hum.Health = hum.MaxHealth end
	end
end

local function addXP(player, amount)
	local lvl, xp = player:GetAttribute("Level") or 1, (player:GetAttribute("XP") or 0) + amount
	while xp >= 100 * lvl do
		xp -= 100 * lvl
		lvl += 1
	end
	if lvl ~= player:GetAttribute("Level") then
		player:SetAttribute("Level", lvl)
		applyHealth(player)
	end
	player:SetAttribute("XP", xp)
end

Players.PlayerAdded:Connect(function(player)
	player:SetAttribute("Level", 1)
	player:SetAttribute("XP", 0)
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("Humanoid")
		applyHealth(player)
	end)
end)

-- jutsu XP, rate limited
local last = {}
remote.OnServerEvent:Connect(function(player)
	if os.clock() - (last[player] or 0) < 1 then return end
	last[player] = os.clock()
	addXP(player, 15)
end)
Players.PlayerRemoving:Connect(function(p) last[p] = nil end)

-- passive XP
task.spawn(function()
	while true do
		task.wait(10)
		for _, p in Players:GetPlayers() do addXP(p, 5) end
	end
end)
