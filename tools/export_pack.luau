-- Converts the BZ1 Movement Pack KeyframeSequences into src/shared/PackAnims.lua (gitignored: licensed asset).
-- usage: lune run tools/export_pack.luau <pack.rbxl>
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local path = process.args[1] or "tools/inspect/pack.rbxl"
local game = roblox.deserializePlace(fs.readFile(path))
local saves = game.Workspace:FindFirstChild("Movement Animations"):FindFirstChild("All Movement Animations"):FindFirstChild("AnimSaves")

local JOINTS = { Torso = true, Head = true, ["Right Arm"] = true, ["Left Arm"] = true, ["Right Leg"] = true, ["Left Leg"] = true }
local out = { "-- GENERATED from BZ1 Studios Advanced Movement Animation Pack (licensed; do not redistribute).", "return {" }

local function num(n) return string.format("%.4f", n):gsub("%.?0+$", "") end

for _, kfs in saves:GetChildren() do
	if kfs.ClassName ~= "KeyframeSequence" then continue end
	local keyframes = kfs:GetChildren()
	table.sort(keyframes, function(a, b) return a.Time < b.Time end)
	local tracks, length = {}, 0
	local function visit(pose, t)
		for _, child in pose:GetChildren() do
			if child.ClassName == "Pose" then
				if JOINTS[child.Name] and child.Weight > 0 then
					tracks[child.Name] = tracks[child.Name] or {}
					local c = { child.CFrame:GetComponents() }
					for i, v in c do c[i] = num(v) end
					table.insert(tracks[child.Name], string.format("{%s, {%s}, %q, %q}", num(t), table.concat(c, ","),
						child.EasingStyle.Name, child.EasingDirection.Name))
				end
				visit(child, t)
			end
		end
	end
	for _, kf in keyframes do
		if kf.ClassName == "Keyframe" then
			length = math.max(length, kf.Time)
			visit(kf, kf.Time)
		end
	end
	table.insert(out, string.format("\t[%q] = { length = %s, loop = %s, tracks = {", kfs.Name, num(length), tostring(kfs.Loop)))
	for joint, keys in tracks do
		table.insert(out, string.format("\t\t[%q] = {%s},", joint, table.concat(keys, ",")))
	end
	table.insert(out, "\t} },")
	print(string.format("%-34s len=%.2fs loop=%s joints=%d", kfs.Name, length, tostring(kfs.Loop), (function() local n = 0 for _ in tracks do n += 1 end return n end)()))
end
table.insert(out, "}")
fs.writeFile("src/shared/PackAnims.lua", table.concat(out, "\n"))
