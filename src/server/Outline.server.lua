-- Gives every player's character a thin black outline.
local Players = game:GetService("Players")

local function outline(char)
	local h = Instance.new("Highlight")
	h.Name = "ShinobiOutline"
	h.FillTransparency = 1
	h.OutlineColor = Color3.new(0, 0, 0)
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = char
	h.Parent = char
end

local function onPlayer(p)
	p.CharacterAdded:Connect(outline)
	if p.Character then outline(p.Character) end
end

Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do onPlayer(p) end
