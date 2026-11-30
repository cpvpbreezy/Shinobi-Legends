-- Clans = Teams. Players pick one in the join menu, then deploy.
local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CLANS = {
	{ name = "Uchiha", color = BrickColor.new("Really red") },
	{ name = "Hyuga", color = BrickColor.new("Lavender") },
	{ name = "Uzumaki", color = BrickColor.new("Neon orange") },
	{ name = "Senju", color = BrickColor.new("Lime green") },
}
local byName = {}
for _, c in CLANS do
	local t = Instance.new("Team")
	t.Name, t.TeamColor, t.AutoAssignable = c.name, c.color, false
	t.Parent = Teams
	byName[c.name] = t
end

local remote = Instance.new("RemoteEvent")
remote.Name = "ShinobiDeploy"
remote.Parent = ReplicatedStorage

remote.OnServerEvent:Connect(function(player, clan)
	local team = typeof(clan) == "string" and byName[clan]
	if not team then return end
	player.Team = team
	player:SetAttribute("Clan", clan)
	player:SetAttribute("Deployed", true)
end)
