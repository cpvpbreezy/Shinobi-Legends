-- Shinobi Legends: procedural ninja animations (no uploaded assets needed).
-- Shift = ninja run, E = hand signs + Rasengan, Q = smoke substitution.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local rad = math.rad
local A = CFrame.Angles

local WALK, RUN = 16, 34

-- joint per role for R15 / R6 ({part, motor})
local JOINTS = {
	R15 = {
		root = {"LowerTorso","Root"}, waist = {"UpperTorso","Waist"}, neck = {"Head","Neck"},
		rs = {"RightUpperArm","RightShoulder"}, ls = {"LeftUpperArm","LeftShoulder"},
		re = {"RightLowerArm","RightElbow"}, le = {"LeftLowerArm","LeftElbow"},
		rh = {"RightUpperLeg","RightHip"}, lh = {"LeftUpperLeg","LeftHip"},
		rk = {"RightLowerLeg","RightKnee"}, lk = {"LeftLowerLeg","LeftKnee"},
	},
	R6 = {
		root = {"HumanoidRootPart","RootJoint"}, neck = {"Torso","Neck"},
		rs = {"Torso","Right Shoulder"}, ls = {"Torso","Left Shoulder"},
		rh = {"Torso","Right Hip"}, lh = {"Torso","Left Hip"},
	},
}

-- Rotations are in the parent part's space (x>0 swings a limb forward), so R15 and R6 behave alike.
local function R(x, y, z, py) return CFrame.new(0, py or 0, 0) * A(rad(x), rad(y or 0), rad(z or 0)) end

-- static poses
local POSES = {
	none = {},
	sign = { root = R(-5,0,0), neck = R(-10), rs = R(80,-35,-30), ls = R(80,35,30), re = R(40), le = R(40) },
	rasengan = { root = R(-12,-20,0), neck = R(0,15,0), rs = R(90,0,5), ls = R(-30), re = R(10) },
}

-- ninja run: keyframed cycle (time 0..1), sampled with smooth interpolation and looped
local RUN_KEYS = {
	{ t = 0.00, rh = R(55), rk = R(-20), lh = R(-45), lk = R(-80), root = R(-28,0,0,-0.15) },
	{ t = 0.25, rh = R(15), rk = R(-10), lh = R(10),  lk = R(-110), root = R(-30,0,0,0.25) },
	{ t = 0.50, rh = R(-45), rk = R(-80), lh = R(55), lk = R(-20), root = R(-28,0,0,-0.15) },
	{ t = 0.75, rh = R(10),  rk = R(-110), lh = R(15), lk = R(-10), root = R(-30,0,0,0.25) },
	{ t = 1.00, rh = R(55), rk = R(-20), lh = R(-45), lk = R(-80), root = R(-28,0,0,-0.15) },
}
local RUN_STATIC = { waist = R(-6), neck = R(30), rs = R(-80,0,8), ls = R(-80,0,-8), re = R(-10), le = R(-10) }
local RUN_RATE = 1.9 -- cycles per second

local function sampleRun(phase, role)
	for i = 1, #RUN_KEYS - 1 do
		local a, b = RUN_KEYS[i], RUN_KEYS[i + 1]
		if phase <= b.t then
			local u = (phase - a.t) / (b.t - a.t)
			u = u * u * (3 - 2 * u)
			return a[role]:Lerp(b[role], u)
		end
	end
	return RUN_KEYS[1][role]
end

local state = { pose = "none", busy = false, running = false }
local joints, current = {}, {}
local animate, phase = nil, 0

local function setup(char)
	joints, current = {}, {}
	local hum = char:WaitForChild("Humanoid")
	animate = char:WaitForChild("Animate", 5)
	local map = hum.RigType == Enum.HumanoidRigType.R15 and JOINTS.R15 or JOINTS.R6
	for role, path in map do
		local p = char:WaitForChild(path[1], 5)
		local m = p and p:WaitForChild(path[2], 5)
		if m then
			print("[Shinobi] joint", role, m:GetFullName(), m.ClassName)
			joints[role] = { motor = m, c0 = m.C0 }
			current[role] = CFrame.identity
		end
	end
	state.busy, state.running, state.pose = false, false, "none"
end

-- while ninja-running, mute Roblox's default animations so the custom cycle owns the body
local muted = false
local function setMuted(hum, on)
	if on == muted then return end
	muted = on
	if animate then animate.Disabled = on end
	if on then
		local animator = hum:FindFirstChildOfClass("Animator")
		if animator then for _, tr in animator:GetPlayingAnimationTracks() do tr:Stop(0.15) end end
		for _, j in joints do j.motor.Transform = CFrame.identity end
	end
end

RunService.PreSimulation:Connect(function(dt)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local moving = hum.MoveDirection.Magnitude > 0.1
	local ninjaRun = not state.busy and state.running and moving and hum.FloorMaterial ~= Enum.Material.Air
	if not state.busy then hum.WalkSpeed = state.running and RUN or WALK end
	setMuted(hum, ninjaRun or state.busy)
	if ninjaRun then phase = (phase + dt * RUN_RATE) % 1 end
	local target = POSES[state.busy and state.pose or "none"]
	local a = 1 - math.exp(-(ninjaRun and 22 or 14) * dt)
	for role, j in joints do
		local goal
		if ninjaRun then
			goal = RUN_STATIC[role] or (RUN_KEYS[1][role] and sampleRun(phase, role)) or CFrame.identity
		else
			goal = target[role] or CFrame.identity
		end
		current[role] = current[role]:Lerp(goal, a)
		-- offset is in parent space; convert into the joint's C0 frame and layer on the animator's pose
		local c0 = j.c0
		local local_ = c0:Inverse() * CFrame.new(c0.Position) * current[role] * c0.Rotation
		if muted then j.motor.Transform = local_ else current[role] = CFrame.identity end
	end
end)

-- ===== effects =====
local function part(props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
	p.Material = Enum.Material.Neon
	for k, v in props do p[k] = v end
	p.Parent = workspace
	return p
end

local function smoke(pos, n)
	for _ = 1, n do
		local s = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Material = Enum.Material.SmoothPlastic,
			Color = Color3.fromRGB(235, 235, 235), Transparency = 0.2,
			Position = pos + Vector3.new(math.random(-20, 20) / 10, math.random(-10, 20) / 10, math.random(-20, 20) / 10) })
		TweenService:Create(s, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { Size = Vector3.one * (5 + math.random() * 3),
			Transparency = 1, Position = s.Position + Vector3.new(0, 2, 0) }):Play()
		Debris:AddItem(s, 0.9)
	end
end

local function chakraFlash(root)
	local ring = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2, 2), Color = Color3.fromRGB(80, 170, 255),
		Transparency = 0.2, CFrame = root.CFrame * CFrame.new(0, -2.8, 0) * A(0, 0, rad(90)) })
	TweenService:Create(ring, TweenInfo.new(0.5), { Size = Vector3.new(0.3, 16, 16), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.6)
end

local function rasengan()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
	if state.busy or not (hum and root and hand) or hum.Health <= 0 then return end
	state.busy = true
	hum.WalkSpeed = 4
	-- three quick hand seals with chakra pulses
	for i = 1, 3 do
		state.pose = (i % 2 == 1) and "sign" or "none"
		chakraFlash(root)
		task.wait(0.22)
	end
	state.pose = "rasengan"
	task.wait(0.15)
	local core = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.3, Color = Color3.fromRGB(120, 200, 255), Transparency = 0.1 })
	local shell = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.3, Color = Color3.fromRGB(200, 240, 255),
		Transparency = 0.6, Material = Enum.Material.ForceField })
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = core.Color, 14, 3
	light.Parent = core
	TweenService:Create(core, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Size = Vector3.one * 1.6 }):Play()
	TweenService:Create(shell, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Size = Vector3.one * 2.4 }):Play()
	local spin = 0
	local conn = RunService.RenderStepped:Connect(function(dt)
		spin += dt * 25
		local cf = hand.CFrame * CFrame.new(0, -1.1, 0)
		core.CFrame = cf * A(spin, spin * 0.7, 0)
		shell.CFrame = cf * A(-spin * 1.3, 0, spin)
	end)
	task.wait(0.6)
	-- dash forward with it
	hum.WalkSpeed = 0
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0, lv.MaxForce, lv.VectorVelocity = att, 1e6, root.CFrame.LookVector * 70
	lv.Parent = root
	task.wait(0.35)
	lv:Destroy()
	att:Destroy()
	conn:Disconnect()
	local boom = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Color = core.Color, Transparency = 0.1, Position = core.Position })
	TweenService:Create(boom, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Size = Vector3.one * 18, Transparency = 1 }):Play()
	Debris:AddItem(boom, 0.5)
	smoke(core.Position, 6)
	core:Destroy()
	shell:Destroy()
	task.wait(0.25)
	state.pose, state.busy = "none", false
end

local function substitution()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if state.busy or not root then return end
	state.busy, state.pose = true, "sign"
	task.wait(0.2)
	smoke(root.Position, 10)
	local log = part({ Material = Enum.Material.Wood, Color = Color3.fromRGB(120, 80, 45), Size = Vector3.new(1.4, 4, 1.4),
		Anchored = false, CanCollide = true, CFrame = root.CFrame })
	Debris:AddItem(log, 4)
	root.CFrame = root.CFrame * CFrame.new(0, 0, -22)
	smoke(root.Position, 8)
	state.pose, state.busy = "none", false
end

UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.LeftShift then
		state.running = true
	elseif input.KeyCode == Enum.KeyCode.E then
		task.spawn(rasengan)
	elseif input.KeyCode == Enum.KeyCode.Q then
		task.spawn(substitution)
	end
end)
UIS.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then state.running = false end
end)

-- controls hint
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "ShinobiHUD", false
local lbl = Instance.new("TextLabel")
lbl.Size, lbl.Position = UDim2.new(0, 360, 0, 64), UDim2.new(0, 16, 1, -80)
lbl.BackgroundColor3, lbl.BackgroundTransparency = Color3.new(0, 0, 0), 0.4
lbl.TextColor3, lbl.Font, lbl.TextSize = Color3.fromRGB(255, 170, 60), Enum.Font.GothamBold, 16
lbl.Text = "SHINOBI LEGENDS\nShift: Ninja Run   E: Rasengan   Q: Substitution"
Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 8)
lbl.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

player.CharacterAdded:Connect(setup)
if player.Character then setup(player.Character) end
