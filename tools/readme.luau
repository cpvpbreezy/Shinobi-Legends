local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile("tools/inspect/pack.rbxl"))
for _, n in {"Read Me!", "License"} do print("=====", n); print(game.Workspace:FindFirstChild(n).Source) end
