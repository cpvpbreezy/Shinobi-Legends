-- Shinobi Legends: R6 movement animation system.
-- Plays the BZ1 Studios movement pack (exported to ReplicatedStorage.Shared.PackAnims) straight onto the
-- Motor6D joints with smooth cross-fades, so no animation uploads are needed.
-- Shift = sprint, C = crouch (slide while sprinting), F = dash, E = Rasengan, Q = substitution.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local rad = math.rad
local A = CFrame.Angles

local WALK, RUN, CROUCH = 16, 28, 8

local MOTORS = {
	Torso = {"HumanoidRootPart", "RootJoint"}, Head = {"Torso", "Neck"},
	["Right Arm"] = {"Torso", "Right Shoulder"}, ["Left Arm"] = {"Torso", "Left Shoulder"},
	["Right Leg"] = {"Torso", "Right Hip"}, ["Left Leg"] = {"Torso", "Left Hip"},
}

-- rotation in the parent part's space (x>0 swings a limb forward), optional vertical offset
local function R(x, y, z, py) return CFrame.new(0, py or 0, 0) * A(rad(x), rad(y or 0), rad(z or 0)) end

-- ability poses layered over the movement (parent space)
local POSES = {
	sign = { Torso = R(-5), Head = R(-10), ["Right Arm"] = R(85, -30, -35), ["Left Arm"] = R(85, 30, 35) },
	rasengan = { Torso = R(-12, -20, 0), Head = R(0, 15, 0), ["Right Arm"] = R(90, 0, 5), ["Left Arm"] = R(-40, 0, -10) },
}

-- M1 combo: right jab, left jab, high kick, uppercut finisher. Keys = { time, pose } in parent space.
local GUARD = { ["Right Arm"] = R(70, 0, 25), ["Left Arm"] = R(75, 0, -25), Head = R(-4) }
local function withGuard(t) local o = table.clone(GUARD) for k, v in t do o[k] = v end return o end
local M1 = {
	{ len = 0.32, keys = { -- right jab
		{ 0.00, withGuard({ Torso = R(-4, -18, 0), ["Right Arm"] = R(45, 0, 30) }) },
		{ 0.08, withGuard({ Torso = R(-10, 28, 0), Head = R(0, -18, 0), ["Right Arm"] = R(96, -22, 0) }) },
		{ 0.32, withGuard({}) } } },
	{ len = 0.32, keys = { -- left jab
		{ 0.00, withGuard({ Torso = R(-4, 18, 0), ["Left Arm"] = R(45, 0, -30) }) },
		{ 0.08, withGuard({ Torso = R(-10, -28, 0), Head = R(0, 18, 0), ["Left Arm"] = R(96, 22, 0) }) },
		{ 0.32, withGuard({}) } } },
	{ len = 0.42, keys = { -- high kick
		{ 0.00, withGuard({ Torso = R(8, 10, 0), ["Right Leg"] = R(65, 0, 0), ["Left Leg"] = R(-6) }) },
		{ 0.11, withGuard({ Torso = R(20, -22, 10), Head = R(-12, 15, 0), ["Right Leg"] = R(100, 0, 22), ["Left Leg"] = R(-10, 0, -4),
			["Right Arm"] = R(30, 0, 50), ["Left Arm"] = R(60, 0, -40) }) },
		{ 0.22, withGuard({ Torso = R(14, -16, 6), ["Right Leg"] = R(80, 0, 15) }) },
		{ 0.42, withGuard({}) } } },
	{ len = 0.5, keys = { -- uppercut finisher
		{ 0.00, withGuard({ Torso = R(-18, -35, 0), ["Right Arm"] = R(-35, 0, 25), ["Right Leg"] = R(-10), ["Left Leg"] = R(20) }) },
		{ 0.13, withGuard({ Torso = R(-2, 45, 0), Head = R(10, -25, 0), ["Right Arm"] = R(160, -30, 0), ["Right Leg"] = R(5), ["Left Leg"] = R(-15) }) },
		{ 0.26, withGuard({ Torso = R(-4, 38, 0), ["Right Arm"] = R(150, -25, 0) }) },
		{ 0.5, withGuard({}) } } },
}
local function sampleAttack(keys, t)
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if t < b[1] or i == #keys - 1 then
			local u = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
			u = i == 1 and (1 - (1 - u) ^ 3) or u * u * (3 - 2 * u) -- snappy strike, smooth recovery
			local out = {}
			for joint in MOTORS do
				local ca, cb = a[2][joint], b[2][joint]
				if ca or cb then out[joint] = (ca or CFrame.identity):Lerp(cb or CFrame.identity, u) end
			end
			return out
		end
	end
end

-- ---------------------------------------------------------------- clips
local Pack = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PackAnims"))
local EASE = { Linear = Enum.EasingStyle.Linear, Cubic = Enum.EasingStyle.Cubic, CubicV2 = Enum.EasingStyle.Cubic,
	Elastic = Enum.EasingStyle.Elastic, Bounce = Enum.EasingStyle.Bounce }
local CLIPS = {}
for name, clip in Pack do
	local tracks = {}
	for joint, keys in clip.tracks do
		local list = {}
		for i, k in keys do
			list[i] = { t = k[1], cf = CFrame.new(table.unpack(k[2])), style = k[3], dir = Enum.EasingDirection[k[4]] or Enum.EasingDirection.In }
		end
		tracks[joint] = list
	end
	CLIPS[name] = { length = math.max(clip.length, 1 / 30), loop = clip.loop, tracks = tracks }
end

local function sampleTrack(keys, t)
	if t <= keys[1].t then return keys[1].cf end
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if t < b.t then
			if a.style == "Constant" then return a.cf end
			local u = (t - a.t) / (b.t - a.t)
			u = TweenService:GetValue(u, EASE[a.style] or Enum.EasingStyle.Linear, a.dir)
			return a.cf:Lerp(b.cf, u)
		end
	end
	return keys[#keys].cf
end

-- ---------------------------------------------------------------- state
local state = { pose = nil, busy = false, running = false, crouched = false, dead = false, charging = false }
local joints = {}
local mix = {}       -- clip name -> { w = weight, t = time }
local action = nil   -- one-shot that overrides movement: { name, t, until }
local land, overlayW, lastPose = 0, 0, nil
local attack, attackW, lastAtk = nil, 0, nil

local function play(name, duration)
	action = { name = name, stop = os.clock() + (duration or CLIPS[name].length) }
	mix[name] = { w = mix[name] and mix[name].w or 0, t = 0 }
end

local function setup(char)
	joints, mix, action = {}, {}, nil
	local hum = char:WaitForChild("Humanoid")
	if hum.RigType ~= Enum.HumanoidRigType.R6 then return end -- server spawns everyone as R6
	local animate = char:FindFirstChild("Animate") or char:WaitForChild("Animate", 2)
	if animate then animate:Destroy() end
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then for _, tr in animator:GetPlayingAnimationTracks() do tr:Stop(0) end end
	for joint, path in MOTORS do
		local p = char:WaitForChild(path[1], 5)
		local m = p and p:WaitForChild(path[2], 5)
		if m then joints[joint] = { motor = m, c0 = m.C0 } end
	end
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Jumping then
			mix["Stylized Jump"] = { w = mix["Stylized Jump"] and mix["Stylized Jump"].w or 0, t = 0 }
		elseif new == Enum.HumanoidStateType.Landed then
			land = 1
		end
	end)
	hum.Died:Connect(function()
		state.dead = true
		play("Death", 99)
	end)
	state.busy, state.running, state.crouched, state.dead, state.pose, state.charging = false, false, false, false, nil, false
	mix["Stylized Idle 1"] = { w = 1, t = 0 }
end

-- ---------------------------------------------------------------- energy (shown by HUD.client via player attributes)
local energy, lastSpend = 100, 0
local function maxEnergy() return 100 + ((player:GetAttribute("Level") or 1) - 1) * 10 end
local function spend(cost)
	if energy < cost then return false end
	energy -= cost
	lastSpend = os.clock()
	return true
end
-- cooldowns, read by HUD.client through player attributes ("CD_<skill>" = os.clock() when ready, "CDLen_<skill>")
local function ready(skill) return os.clock() >= (player:GetAttribute("CD_" .. skill) or 0) end
local function cooldown(skill, secs)
	player:SetAttribute("CD_" .. skill, os.clock() + secs)
	player:SetAttribute("CDLen_" .. skill, secs)
end
local xpRemote = ReplicatedStorage:WaitForChild("ShinobiXP", 10)
local function jutsuXP() if xpRemote then xpRemote:FireServer() end end

-- parent-space offset -> joint Transform space
local function toLocal(c0, cf)
	return c0:Inverse() * CFrame.new(c0.Position) * cf * c0.Rotation
end

RunService.PreSimulation:Connect(function(dt)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root) or not next(joints) then return end

	-- energy: sprinting drains it, resting refills it (after a short pause)
	local moving = hum.MoveDirection.Magnitude > 0.1
	local sprinting = state.running and moving and not state.crouched and energy > 0
	local maxE = maxEnergy()
	if state.charging then
		energy = math.min(maxE, energy + 45 * dt)
		if energy >= maxE then state.charging = false end
	elseif sprinting then
		energy = math.max(0, energy - 9 * dt)
		lastSpend = os.clock()
	elseif os.clock() - lastSpend > 0.8 then
		energy = math.min(maxE, energy + (moving and 12 or 22) * dt)
	end
	player:SetAttribute("Energy", energy)
	player:SetAttribute("MaxEnergy", maxE)

	if not state.busy and not state.dead then
		hum.WalkSpeed = attack and 9 or (state.crouched and CROUCH or (sprinting and RUN or WALK))
	end
	local vel = root.AssemblyLinearVelocity
	local flat = Vector3.new(vel.X, 0, vel.Z)
	local speed = flat.Magnitude
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	if action and os.clock() > action.stop and not state.dead then action = nil end

	-- what should be playing (clip -> target weight), and how fast
	local want, rate = {}, {}
	if action then
		want[action.name] = 1
	elseif not grounded then
		want["Stylized Jump"] = 1
	elseif state.crouched then
		if speed < 0.6 then want["Crouch Idle"] = 1 else want["Crouch Walk"] = 1; rate["Crouch Walk"] = speed / CROUCH end
	elseif speed < 0.6 then
		want["Stylized Idle 1"] = 1
	elseif sprinting and speed > WALK + 2 then
		want["Stylized Run 2"] = 1; rate["Stylized Run 2"] = speed / RUN
	else
		-- direction-aware walking: blend forward / back / strafe by where you're moving relative to facing
		local d = root.CFrame:VectorToObjectSpace(flat.Unit)
		local f, b, l, r = math.max(0, -d.Z), math.max(0, d.Z), math.max(0, -d.X), math.max(0, d.X)
		local sum = f + b + l + r
		local s = speed / WALK
		want["Stylized Walk"], want["Walk Backwards"], want["Walk Left"], want["Walk Right"] = f / sum, b / sum, l / sum, r / sum
		rate["Stylized Walk"], rate["Walk Backwards"], rate["Walk Left"], rate["Walk Right"] = s, s, s, s
	end

	-- cross-fade + advance clip clocks
	local a = 1 - math.exp(-(action and 18 or 10) * dt)
	for name, target in want do
		if not mix[name] then mix[name] = { w = 0, t = 0 } end
	end
	for name, m in mix do
		m.w += ((want[name] or 0) - m.w) * a
		if m.w < 0.001 and not want[name] then
			mix[name] = nil
		else
			local clip = CLIPS[name]
			m.t += dt * math.clamp(rate[name] or 1, 0.4, 1.8)
			if not clip.loop or name == "Death" then m.t = math.min(m.t, clip.length) end
		end
	end

	land *= math.exp(-8 * dt)
	overlayW += (((state.busy and state.pose) and 1 or 0) - overlayW) * (1 - math.exp(-16 * dt))
	if state.pose then lastPose = state.pose end
	local atkPose
	if attack then
		local t = os.clock() - attack.t0
		if t >= attack.len then attack = nil else atkPose = sampleAttack(attack.keys, t) end
	end
	attackW += ((atkPose and 1 or 0) - attackW) * (1 - math.exp(-30 * dt))
	if atkPose then lastAtk = atkPose end
	local lunge = CLIPS["Dash Forward"] and CLIPS["Dash Forward"].tracks.Torso

	for joint, j in joints do
		local cf, acc = nil, 0
		for name, m in mix do
			local clip = CLIPS[name]
			local keys = clip.tracks[joint]
			local c = keys and sampleTrack(keys, clip.loop and name ~= "Death" and (m.t % clip.length) or m.t) or CFrame.identity
			acc += m.w
			cf = cf and cf:Lerp(c, m.w / acc) or c
		end
		cf = cf or CFrame.identity
		-- landing: a short dip that springs back
		if land > 0.01 and joint == "Torso" then
			cf = toLocal(j.c0, R(-7 * land, 0, 0, -0.25 * land)) * cf
		end
		-- M1: the pack's dash-forward lean as a base, strike pose on top
		if attackW > 0.002 and lastAtk then
			if joint == "Torso" and lunge then cf = cf:Lerp(sampleTrack(lunge, 0.15), 0.35 * attackW) end
			if lastAtk[joint] then cf = cf:Lerp(toLocal(j.c0, lastAtk[joint]), attackW) end
		end
		local pose = lastPose and POSES[lastPose]
		if pose and pose[joint] and overlayW > 0.002 then cf = cf:Lerp(toLocal(j.c0, pose[joint]), overlayW) end
		j.motor.Transform = cf
	end
end)

-- ---------------------------------------------------------------- dash (F) and slide (C while sprinting)
local lastDash = 0
local function push(root, dir, speed, time)
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxAxesForce = Vector3.new(1e5, 0, 1e5)
	lv.VectorVelocity = dir * speed
	lv.Parent = root
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local k = (os.clock() - t0) / time
		if k >= 1 or not lv.Parent then conn:Disconnect(); lv:Destroy(); att:Destroy(); return end
		lv.VectorVelocity = dir * speed * (1 - k * 0.7)
	end)
end

local function dash()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root) or state.busy or state.dead or os.clock() - lastDash < 0.8 then return end
	if not ready("Dash") or not spend(15) then return end
	cooldown("Dash", 0.8)
	lastDash = os.clock()
	local move = hum.MoveDirection
	local dir = move.Magnitude > 0.1 and move.Unit or root.CFrame.LookVector
	local d = root.CFrame:VectorToObjectSpace(dir)
	local name = math.abs(d.X) > math.abs(d.Z) and (d.X > 0 and "Dash Right" or "Dash Left") or (d.Z > 0 and "Dash Back" or "Dash Forward")
	play(name)
	push(root, Vector3.new(dir.X, 0, dir.Z).Unit, 62, 0.28)
end

local function crouchOrSlide()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or state.busy or state.dead then return end
	local v = root.AssemblyLinearVelocity
	local flat = Vector3.new(v.X, 0, v.Z)
	if state.running and flat.Magnitude > RUN - 6 and not state.crouched and ready("Slide") and spend(10) then
		cooldown("Slide", 1.5)
		play("Slide", 0.75)
		push(root, flat.Unit, 48, 0.75)
	else
		state.crouched = not state.crouched
		if state.crouched then play("Crouch Start") end
	end
end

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
	if not ready("Rasengan") or not spend(35) then return end
	cooldown("Rasengan", 4)
	jutsuXP()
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
	if not ready("Substitution") or not spend(25) then return end
	cooldown("Substitution", 3)
	jutsuXP()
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

-- Chakra Charge: stand still and channel to refill energy fast (press again to stop)
local function charge()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) or state.dead then return end
	if state.charging then state.charging = false return end
	if state.busy or not ready("Charge") then return end
	state.charging, state.busy, state.pose = true, true, "sign"
	hum.WalkSpeed = 0
	while state.charging and hum.Health > 0 do
		chakraFlash(root)
		task.wait(0.35)
	end
	state.charging = false
	cooldown("Charge", 2)
	state.pose, state.busy = nil, false
end

-- ---------------------------------------------------------------- M1 combo (left click)
local m1Remote = ReplicatedStorage:WaitForChild("ShinobiM1", 10)
local combo, lastM1, nextM1 = 0, 0, 0
local function m1()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local now = os.clock()
	if not root or state.busy or state.dead or now < nextM1 then return end
	if now - lastM1 > 0.9 then combo = 0 end
	combo = combo % #M1 + 1
	lastM1 = now
	local clip = M1[combo]
	attack = { keys = clip.keys, t0 = now, len = clip.len }
	nextM1 = now + (combo == #M1 and 0.8 or clip.len * 0.85)
	local look = root.CFrame.LookVector
	push(root, Vector3.new(look.X, 0, look.Z).Unit, combo == #M1 and 22 or 14, 0.12)
	if m1Remote then m1Remote:FireServer(combo) end
end

local SKILLS = {
	Rasengan = function() task.spawn(rasengan) end,
	Substitution = function() task.spawn(substitution) end,
	Dash = dash,
	Slide = function() if state.running then crouchOrSlide() end end,
	Charge = function() task.spawn(charge) end,
	Combo = function() m1() end,
}
-- HUD skill slots fire this when clicked
local cast = Instance.new("BindableEvent")
cast.Name = "ShinobiCast"
cast.Parent = player
cast.Event:Connect(function(skill) if SKILLS[skill] then SKILLS[skill]() end end)
local NUMBER_KEYS = { [Enum.KeyCode.One] = "Rasengan", [Enum.KeyCode.Two] = "Substitution", [Enum.KeyCode.Three] = "Dash",
	[Enum.KeyCode.Four] = "Slide", [Enum.KeyCode.Five] = "Charge", [Enum.KeyCode.R] = "Charge", [Enum.KeyCode.Six] = "Combo" }

UIS.InputBegan:Connect(function(input, gp)
	if gp or not player:GetAttribute("Deployed") then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		m1()
		return
	end
	if input.KeyCode == Enum.KeyCode.LeftShift then
		state.running = true
	elseif input.KeyCode == Enum.KeyCode.C then
		crouchOrSlide()
	elseif input.KeyCode == Enum.KeyCode.F then
		dash()
	elseif input.KeyCode == Enum.KeyCode.E then
		task.spawn(rasengan)
	elseif input.KeyCode == Enum.KeyCode.Q then
		task.spawn(substitution)
	elseif NUMBER_KEYS[input.KeyCode] then
		SKILLS[NUMBER_KEYS[input.KeyCode]]()
	end
end)
UIS.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then state.running = false end
end)

player.CharacterAdded:Connect(setup)
if player.Character then setup(player.Character) end
