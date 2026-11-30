-- Shinobi Legends HUD (gothic style, all built from UI shapes - no image assets)
--  bottom left  : medallion portrait, name banner, ornate health + energy bars, level
--  bottom centre: 5 ornate skill slots (keys 1-5, clickable) with cooldown sweep
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)

local C = {
	ink = Color3.fromRGB(10, 9, 11), slate = Color3.fromRGB(24, 22, 26), slate2 = Color3.fromRGB(42, 40, 46),
	silverHi = Color3.fromRGB(236, 236, 240), silver = Color3.fromRGB(168, 168, 176), silverLo = Color3.fromRGB(78, 78, 86),
	hp1 = Color3.fromRGB(150, 14, 18), hp2 = Color3.fromRGB(70, 4, 8),
	en1 = Color3.fromRGB(46, 82, 210), en2 = Color3.fromRGB(16, 30, 110),
	xp = Color3.fromRGB(150, 110, 220),
}

local gui = Instance.new("ScreenGui")
gui.Name = "ShinobiStats"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) new("UICorner", { CornerRadius = r or UDim.new(0, 3) }, o) end
local function silverGrad(o, rot)
	new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.silverHi), ColorSequenceKeypoint.new(0.45, C.silver),
		ColorSequenceKeypoint.new(0.55, C.silverLo), ColorSequenceKeypoint.new(1, C.silverHi) }) }, o)
end
local function silverStroke(o, t)
	local s = new("UIStroke", { Thickness = t, Color = Color3.new(1, 1, 1), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	silverGrad(s, 45)
	return s
end

-- gothic blackletter font, with a safe fallback
local GOTHIC = Font.new("rbxasset://fonts/families/GrenzeGotisch.json", Enum.FontWeight.Bold)
local function text(parent, props)
	local l = new("TextLabel", { BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(245, 242, 236), ZIndex = 8 }, parent)
	if not pcall(function() l.FontFace = GOTHIC end) then l.Font = Enum.Font.Fondamento end
	for k, v in props do l[k] = v end
	new("UIStroke", { Thickness = 1.5, Color = C.ink, Transparency = 0.1 }, l)
	return l
end

-- small silver diamond ornament
local function diamond(parent, size, pos, z)
	local d = new("Frame", { Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Rotation = 45,
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z or 6 }, parent)
	silverGrad(d, 0)
	new("UIStroke", { Thickness = 1, Color = C.ink }, d)
	local core = new("Frame", { Size = UDim2.fromScale(0.42, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = C.ink, BorderSizePixel = 0, ZIndex = (z or 6) + 1 }, d)
	return d, core
end

-- thin silver spike (a sliver line) used for flourishes
local function spike(parent, len, pos, rot, z)
	local f = new("Frame", { Size = UDim2.fromOffset(len, 2), AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Rotation = rot,
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z or 6 }, parent)
	silverGrad(f, 0)
	return f
end

-- a row of chain links along an edge
local function chain(parent, y, z)
	local holder = new("Frame", { Size = UDim2.new(1, -20, 0, 6), Position = UDim2.new(0, 10, 0, y), BackgroundTransparency = 1,
		ClipsDescendants = true, ZIndex = z or 6 }, parent)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, -2),
		VerticalAlignment = Enum.VerticalAlignment.Center }, holder)
	for i = 1, 60 do
		local big = i % 2 == 1
		local link = new("Frame", { Size = UDim2.fromOffset(big and 10 or 7, big and 6 or 3), BackgroundTransparency = 1, ZIndex = z or 6, LayoutOrder = i }, holder)
		corner(link, UDim.new(1, 0))
		new("UIStroke", { Thickness = 1.2, Color = big and C.silver or C.silverHi }, link)
	end
end

-- end-cap flourish: diamond with two spikes, like a gothic finial
local function finial(parent, xScale, xOff, z)
	local pos = UDim2.new(xScale, xOff, 0.5, 0)
	diamond(parent, 12, pos, z)
	spike(parent, 14, pos + UDim2.fromOffset(0, -8), 60, z)
	spike(parent, 14, pos + UDim2.fromOffset(0, 8), -60, z)
end

-- ornate bar: chain-trimmed silver frame, gradient fill, damage trail, centred value
local function ornateBar(parent, size, pos, c1, c2, textSize)
	local frame = new("Frame", { Size = size, Position = pos, BackgroundColor3 = C.ink, BorderSizePixel = 0, ZIndex = 3 }, parent)
	silverStroke(frame, 2)
	local trough = new("Frame", { Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.fromRGB(18, 8, 10),
		BorderSizePixel = 0, ZIndex = 3, ClipsDescendants = true }, frame)
	local trail = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(235, 225, 225), BackgroundTransparency = 0.35,
		BorderSizePixel = 0, ZIndex = 4 }, trough)
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5 }, trough)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, c2), ColorSequenceKeypoint.new(0.45, c1), ColorSequenceKeypoint.new(1, c2) }) }, fill)
	-- inner vignette for depth
	new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 6 }, fill)
	chain(frame, -3, 7)
	chain(frame, size.Y.Offset - 3, 7)
	finial(frame, 0, -2, 8)
	finial(frame, 1, 2, 8)
	diamond(frame, 9, UDim2.new(0.5, 0, 0, -1), 8)
	diamond(frame, 9, UDim2.new(0.5, 0, 1, 1), 8)
	local label = textSize and text(frame, { Size = UDim2.fromScale(1, 1), TextSize = textSize, Text = "", ZIndex = 9 })
	local shown, trailK = 1, 1
	return function(k, value, dt)
		k = math.clamp(k, 0, 1)
		shown += (k - shown) * (1 - math.exp(-18 * dt))
		if trailK < shown then trailK = shown else trailK += (shown - trailK) * (1 - math.exp(-3 * dt)) end
		fill.Size = UDim2.fromScale(shown, 1)
		trail.Size = UDim2.fromScale(trailK, 1)
		trail.Visible = trailK > shown + 0.003
		if label then label.Text = value end
	end
end

-- ------------------------------------------------------------ centre status bars (health over energy, smoky backdrop)
local status = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.fromOffset(360, 40),
	BackgroundTransparency = 1 }, gui)

-- drifting smoke wisps behind the health bar
local wisps = {}
local rng = Random.new(7)
for i = 1, 18 do
	local w = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(8, 8, 10), BorderSizePixel = 0,
		Size = UDim2.fromOffset(rng:NextInteger(34, 70), rng:NextInteger(16, 28)), ZIndex = 1 }, status)
	corner(w, UDim.new(1, 0))
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, w)
	local x = (i - 0.5) / 18 * 1.08 - 0.04
	wisps[i] = { f = w, x = x, y = rng:NextNumber(-6, 4), ph = rng:NextNumber(0, 6.28), sp = rng:NextNumber(0.4, 1.1),
		base = rng:NextNumber(0.55, 0.8) }
end

-- grainy bar: grey frame, textured gradient fill, damage trail, centred value
local function grainBar(size, pos, c1, c2, seed, textSize)
	local frame = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Size = size, Position = pos, BackgroundColor3 = Color3.fromRGB(20, 20, 24),
		BorderSizePixel = 0, ZIndex = 3 }, status)
	corner(frame, UDim.new(0, 3))
	local st = new("UIStroke", { Thickness = 1.5, Color = Color3.new(1, 1, 1) }, frame)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(190, 190, 198), Color3.fromRGB(90, 90, 98)) }, st)
	local trough = new("Frame", { Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2), BackgroundTransparency = 1,
		ClipsDescendants = true, ZIndex = 3 }, frame)
	local trail = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(240, 230, 230), BackgroundTransparency = 0.35,
		BorderSizePixel = 0, ZIndex = 4 }, trough)
	corner(trail, UDim.new(0, 2))
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5 }, trough)
	corner(fill, UDim.new(0, 2))
	-- grain: a horizontal gradient with uneven light/dark keys
	local r = Random.new(seed)
	local keys = {}
	for k = 0, 18 do
		local t = k / 18
		local c = c1:Lerp(c2, r:NextNumber(0, 0.45))
		keys[#keys + 1] = ColorSequenceKeypoint.new(t, c)
	end
	new("UIGradient", { Color = ColorSequence.new(keys) }, fill)
	-- vertical shading + top highlight
	local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 6 }, fill)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.45, 1),
		NumberSequenceKeypoint.new(1, 0.55) }) }, shade)
	new("Frame", { Size = UDim2.new(1, -4, 0, 1), Position = UDim2.fromOffset(2, 1), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 7 }, fill)
	local label = text(frame, { Size = UDim2.fromScale(1, 1), TextSize = textSize, Text = "", ZIndex = 9, TextTransparency = 1 })
	frame.MouseEnter:Connect(function() label.TextTransparency = 0 end)
	frame.MouseLeave:Connect(function() label.TextTransparency = 1 end)
	local shown, trailK = 1, 1
	return function(k, value, dt)
		k = math.clamp(k, 0, 1)
		shown += (k - shown) * (1 - math.exp(-18 * dt))
		if trailK < shown then trailK = shown else trailK += (shown - trailK) * (1 - math.exp(-3 * dt)) end
		fill.Size = UDim2.fromScale(shown, 1)
		fill.Visible = shown > 0.004
		trail.Size = UDim2.fromScale(trailK, 1)
		trail.Visible = trailK > shown + 0.003
		label.Text = value
	end
end

local setHP = grainBar(UDim2.fromOffset(330, 18), UDim2.new(0.5, 0, 0, 0), Color3.fromRGB(226, 34, 34), Color3.fromRGB(120, 10, 14), 3, 13)
local setEN = grainBar(UDim2.fromOffset(268, 16), UDim2.new(0.5, 0, 0, 26), Color3.fromRGB(70, 104, 230), Color3.fromRGB(26, 44, 150), 9, 12)
-- little silver struts linking the two bars
for _, x in { -0.3, -0.18, 0.18, 0.3 } do
	local strut = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(2, 8), Position = UDim2.new(0.5 + x * 0.55, 0, 0, 19),
		BackgroundColor3 = Color3.fromRGB(150, 150, 158), BorderSizePixel = 0, ZIndex = 2 }, status)
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, w in wisps do
		local drift = math.sin(t * w.sp + w.ph)
		w.f.Position = UDim2.new(w.x + drift * 0.012, 0, 0, 9 + w.y + math.cos(t * w.sp * 0.7 + w.ph) * 3)
		w.f.BackgroundTransparency = w.base + drift * 0.08
	end
end)

-- level-up popup
local popup = text(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.28), Size = UDim2.fromOffset(600, 70),
	TextSize = 56, Text = "", TextTransparency = 1, TextColor3 = Color3.fromRGB(235, 225, 255) })
popup:FindFirstChildOfClass("UIStroke").Transparency = 1
local lastLevel = player:GetAttribute("Level") or 1
player:GetAttributeChangedSignal("Level"):Connect(function()
	local lvl = player:GetAttribute("Level") or 1
	if lvl > lastLevel then
		popup.Text = "Level " .. lvl
		popup.TextTransparency = 0
		popup.Size = UDim2.fromOffset(420, 50)
		TweenService:Create(popup, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(600, 70) }):Play()
		local st = popup:FindFirstChildOfClass("UIStroke")
		if st then st.Transparency = 0.1 end
		task.delay(1.8, function()
			TweenService:Create(popup, TweenInfo.new(0.7), { TextTransparency = 1 }):Play()
			if st then TweenService:Create(st, TweenInfo.new(0.7), { Transparency = 1 }):Play() end
		end)
	end
	lastLevel = lvl
end)

-- ------------------------------------------------------------ skill bar
local SKILLS = {
	{ key = "1", id = "Rasengan", name = "Rasengan", alt = "E" },
	{ key = "2", id = "Substitution", name = "Substi-\ntution", alt = "Q" },
	{ key = "3", id = "Dash", name = "Dash", alt = "F" },
	{ key = "4", id = "Slide", name = "Slide", alt = "C" },
	{ key = "5", id = "Charge", name = "Chakra\nCharge", alt = "R" },
}
local COSTS = { Rasengan = 35, Substitution = 25, Dash = 15, Slide = 10, Charge = 0 }
local SLOT, GAP = 82, 22
local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26),
	Size = UDim2.fromOffset(#SKILLS * SLOT + (#SKILLS - 1) * GAP, SLOT + 26), BackgroundTransparency = 1 }, gui)
local hint = text(bar, { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, -2), TextSize = 15,
	Text = "Shift  Sprint     ·     C  Crouch     ·     Space  Jump", TextColor3 = Color3.fromRGB(200, 200, 210) })
hint.TextTransparency = 0.15

local slots = {}
for i, s in SKILLS do
	local slot = new("TextButton", { Size = UDim2.fromOffset(SLOT, SLOT), Position = UDim2.fromOffset((i - 1) * (SLOT + GAP), 22),
		BackgroundColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Text = "", BorderSizePixel = 0, ZIndex = 3 }, bar)
	new("UIGradient", { Rotation = 135, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(44, 42, 46)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(22, 21, 24)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(34, 32, 36)) }) }, slot)
	silverStroke(slot, 2.5)
	local inner = new("Frame", { Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6), BackgroundTransparency = 1, ZIndex = 4 }, slot)
	new("UIStroke", { Thickness = 1, Color = C.silverLo }, inner)
	-- corner flourishes
	for _, c in { {0, 0, 1}, {1, 0, -1}, {0, 1, -1}, {1, 1, 1} } do
		local p = UDim2.fromScale(c[1], c[2])
		diamond(slot, 11, p, 6)
		spike(slot, 16, p + UDim2.fromOffset(c[1] == 0 and 8 or -8, 0), 0, 6)
		spike(slot, 16, p + UDim2.fromOffset(0, c[2] == 0 and 8 or -8), 90, 6)
	end
	-- side ornaments + key number on top
	diamond(slot, 8, UDim2.fromScale(0, 0.5), 6)
	diamond(slot, 8, UDim2.fromScale(1, 0.5), 6)
	diamond(slot, 8, UDim2.fromScale(0.5, 1), 6)
	local cap = new("Frame", { Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0),
		BackgroundColor3 = C.ink, BorderSizePixel = 0, ZIndex = 7 }, slot)
	corner(cap, UDim.new(1, 0)); silverStroke(cap, 1.5)
	text(cap, { Size = UDim2.fromScale(1, 1), TextSize = 14, Text = s.key, ZIndex = 9 })
	local label = text(slot, { Size = UDim2.new(1, -14, 1, -14), Position = UDim2.fromOffset(7, 7), TextSize = 19, TextWrapped = true,
		Text = s.name, ZIndex = 8 })
	text(slot, { Size = UDim2.fromOffset(18, 14), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -6), TextSize = 12,
		Text = s.alt, TextColor3 = C.silver, ZIndex = 8 })
	-- cooldown sweep (dark curtain shrinking upward) + seconds
	local cdFill = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 5 }, slot)
	local cdText = text(slot, { Size = UDim2.fromScale(1, 1), TextSize = 26, Text = "", ZIndex = 10, TextColor3 = Color3.fromRGB(255, 255, 255) })
	slot.MouseEnter:Connect(function() TweenService:Create(slot, TweenInfo.new(0.12), { Size = UDim2.fromOffset(SLOT + 4, SLOT + 4),
		Position = UDim2.fromOffset((i - 1) * (SLOT + GAP) - 2, 20) }):Play() end)
	slot.MouseLeave:Connect(function() TweenService:Create(slot, TweenInfo.new(0.12), { Size = UDim2.fromOffset(SLOT, SLOT),
		Position = UDim2.fromOffset((i - 1) * (SLOT + GAP), 22) }):Play() end)
	slot.Activated:Connect(function()
		local cast = player:FindFirstChild("ShinobiCast")
		if cast then cast:Fire(s.id) end
	end)
	slots[i] = { def = s, cdFill = cdFill, cdText = cdText, label = label }
end

-- ------------------------------------------------------------ live values
RunService.RenderStepped:Connect(function(dt)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hp, maxHp = hum and hum.Health or 0, hum and hum.MaxHealth or 100
	local en, maxEn = player:GetAttribute("Energy") or 100, player:GetAttribute("MaxEnergy") or 100
	local lvl, xp = player:GetAttribute("Level") or 1, player:GetAttribute("XP") or 0
	setHP(hp / maxHp, string.format("%d/%d", math.ceil(hp), maxHp), dt)
	setEN(en / maxEn, string.format("%d/%d", math.floor(en), maxEn), dt)
	local now = os.clock()
	for _, s in slots do
		local id = s.def.id
		local left = (player:GetAttribute("CD_" .. id) or 0) - now
		local len = player:GetAttribute("CDLen_" .. id) or 1
		if left > 0 then
			s.cdFill.Size = UDim2.fromScale(1, math.clamp(left / len, 0, 1))
			s.cdText.Text = left >= 1 and tostring(math.ceil(left)) or string.format("%.1f", left)
		else
			s.cdFill.Size = UDim2.fromScale(1, 0)
			s.cdText.Text = ""
		end
		-- not enough energy: label turns dull red
		s.label.TextColor3 = en < COSTS[id] and Color3.fromRGB(170, 70, 70) or Color3.fromRGB(245, 242, 236)
	end
end)
