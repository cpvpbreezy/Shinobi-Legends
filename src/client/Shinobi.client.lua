-- Shinobi Legends: R6 animation system. All clips are authored in Blender (blender/ninja_anims.py)
-- and exported to ReplicatedStorage.Shared.Anims; this script blends them every frame.
-- Shift = ninja run, E = hand signs + Rasengan, Q = smoke substitution.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local rad = math.rad
local A = CFrame.Angles

local WALK, RUN = 16, 30

local MOTORS = {
	root = {"HumanoidRootPart", "RootJoint"}, neck = {"Torso", "Neck"},
	rs = {"Torso", "Right Shoulder"}, ls = {"Torso", "Left Shoulder"},
	rh = {"Torso", "Right Hip"}, lh = {"Torso", "Left Hip"},
}

-- rotation in the parent part's space (x>0 swings a limb forward), optional vertical offset
local function R(x, y, z, py) return CFrame.new(0, py or 0, 0) * A(rad(x), rad(y or 0), rad(z or 0)) end

-- ability poses layered over the locomotion
local POSES = {
	sign = { root = R(-5), neck = R(-10), rs = R(85, -30, -35), ls = R(85, 30, 35) },
	rasengan = { root = R(-12, -20, 0), neck = R(0, 15, 0), rs = R(90, 0, 5), ls = R(-40, 0, -10) },
}

-- ---------------------------------------------------------------- clips
local Anims = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Anims"))
local FPS = Anims.fps
local CLIPS = {}
for name, clip in Anims.clips do
	local frames = {}
	for i, fr in clip.frames do
		local t = {}
		for role, v in fr do t[role] = R(v[1], v[2], v[3], v[4]) end
		frames[i] = t
	end
	CLIPS[name] = { loop = clip.loop, frames = frames, n = #frames }
end

-- sample a clip at normalised phase p (looping) or frame time (one-shot)
local function sample(name, p, role)
	local c = CLIPS[name]
	local f
	if c.loop then
		f = (p % 1) * c.n
	else
		f = math.clamp(p * FPS, 0, c.n - 1)
	end
	local i = math.floor(f)
	local a = c.frames[(c.loop and i % c.n or i) + 1][role]
	local b = c.frames[(c.loop and (i + 1) % c.n or math.min(i + 1, c.n - 1)) + 1][role]
	return a:Lerp(b, f - i)
end

-- ---------------------------------------------------------------- state
local state = { pose = nil, busy = false, running = false }
local joints = {}
local weights = { idle = 1, walk = 0, run = 0, jump = 0, fall = 0 }
local idleT, locoP, airT, fallT, land, overlayW = 0, 0, 0, 0, 0, 0
local lastPose = nil

local function setup(char)
	joints = {}
	local hum = char:WaitForChild("Humanoid")
	if hum.RigType ~= Enum.HumanoidRigType.R6 then return end -- server swaps everyone to R6
	-- our clips replace Roblox's default animations entirely
	local animate = char:FindFirstChild("Animate") or char:WaitForChild("Animate", 2)
	if animate then animate:Destroy() end
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then for _, tr in animator:GetPlayingAnimationTracks() do tr:Stop(0) end end
	for role, path in MOTORS do
		local p = char:WaitForChild(path[1], 5)
		local m = p and p:WaitForChild(path[2], 5)
		if m then joints[role] = { motor = m, c0 = m.C0 } end
	end
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Jumping then
			airT = 0
		elseif new == Enum.HumanoidStateType.Landed then
			land = math.clamp(land + 1, 0, 1)
		end
	end)
	state.busy, state.running, state.pose = false, false, nil
	weights = { idle = 1, walk = 0, run = 0, jump = 0, fall = 0 }
end

RunService.PreSimulation:Connect(function(dt)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root) or not next(joints) then return end

	if not state.busy then hum.WalkSpeed = state.running and RUN or WALK end
	local vel = root.AssemblyLinearVelocity
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local grounded = hum.FloorMaterial ~= Enum.Material.Air

	-- choose the clip we want
	local want
	if not grounded then
		airT += dt
		want = (vel.Y > 1 and airT < 0.6) and "jump" or "fall"
	elseif speed < 0.6 then
		want = "idle"
	elseif state.running and speed > WALK + 2 then
		want = "run"
	else
		want = "walk"
	end

	-- cross-fade weights (critically damped feel)
	local k = (want == "jump" or want == "fall") and 14 or 9
	local a = 1 - math.exp(-k * dt)
	local total = 0
	for name, w in weights do
		weights[name] = w + ((name == want and 1 or 0) - w) * a
		total += weights[name]
	end

	-- advance clocks; walk and run share one stride phase so the legs never pop between them
	idleT += dt / (CLIPS.idle.n / FPS)
	local walkRate = (speed / WALK) / (CLIPS.walk.n / FPS)
	local runRate = (speed / RUN) / (CLIPS.run.n / FPS)
	local lw = weights.walk + weights.run
	if lw > 0.001 then locoP += dt * (walkRate * weights.walk + runRate * weights.run) / lw end
	fallT += dt / (CLIPS.fall.n / FPS)
	land *= math.exp(-7 * dt)
	overlayW += (((state.busy and state.pose) and 1 or 0) - overlayW) * (1 - math.exp(-16 * dt))
	if state.pose then lastPose = state.pose end

	local phases = { idle = idleT, walk = locoP, run = locoP, jump = airT, fall = fallT }
	for role, j in joints do
		local cf, acc = nil, 0
		for name, w in weights do
			if w > 0.002 then
				local c = sample(name, phases[name], role)
				acc += w
				cf = cf and cf:Lerp(c, w / acc) or c
			end
		end
		cf = cf or CFrame.identity
		-- landing: brief dip + lean that springs back
		if role == "root" then
			cf = CFrame.new(0, -0.3 * land, 0) * A(rad(-9 * land), 0, 0) * cf
		elseif role == "rs" or role == "ls" then
			cf = A(rad(-12 * land), 0, 0) * cf
		end
		local pose = lastPose and POSES[lastPose]
		if pose and pose[role] and overlayW > 0.002 then cf = cf:Lerp(pose[role], overlayW) end
		local c0 = j.c0
		j.motor.Transform = c0:Inverse() * CFrame.new(c0.Position) * cf * c0.Rotation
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
		state.pose = (i % 2 == 1) and "sign" or nil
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
	state.pose, state.busy = nil, false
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
	state.pose, state.busy = nil, false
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
