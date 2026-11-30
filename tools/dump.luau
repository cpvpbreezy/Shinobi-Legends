local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile("tools/inspect/pack.rbxl"))
local function walk(inst, depth)
	if depth > 7 then return end
	for _, c in inst:GetChildren() do
		local extra = ""
		if c:IsA("Animation") then extra = " id=" .. tostring(c.AnimationId) end
		if c:IsA("LuaSourceContainer") then extra = " (" .. #c.Source .. " chars)" end
		if c.ClassName == "KeyframeSequence" then extra = " kf=" .. #c:GetChildren() end
		if c.ClassName ~= "Keyframe" and c.ClassName ~= "Pose" then
			print(string.rep("  ", depth) .. c.ClassName .. " " .. c.Name .. extra)
			walk(c, depth + 1)
		end
	end
end
for _, s in game:GetChildren() do
	if #s:GetChildren() > 0 and s.Name ~= "Terrain" then print("== " .. s.ClassName); walk(s, 1) end
end
