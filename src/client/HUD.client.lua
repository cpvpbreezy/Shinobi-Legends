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
-- hidden while the join menu is open
gui.Enabled = player:GetAttribute("Deployed") == true
player:GetAttributeChangedSignal("Deployed"):Connect(function() gui.Enabled = player:GetAttribute("Deployed") == true end)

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

-- ------------------------------------------------------------ bottom-centre status bars (matches the reference: smoky red health, blue energy)
-- laid out in reference pixels (1200 px wide screen) and scaled to the real screen with UIScale
local status = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(360, 84),
	BackgroundTransparency = 1 }, gui)
local uiScale = new("UIScale", {}, status)
local function rescale()
	local cam = workspace.CurrentCamera
	uiScale.Scale = math.clamp((cam and cam.ViewportSize.X or 1200) / 1200, 0.8, 1.9)
end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

local rng = Random.new(42)
local HP_X, HP_Y, HP_W, HP_H = 12, 40, 322, 18
local EN_X, EN_Y, EN_W, EN_H = 49, 66, 257, 18

-- smoke: a cloud of soft dark specks hugging the top of the health bar and spilling past its ends
for _ = 1, 420 do
	local u = rng:NextNumber()
	local x = HP_X - 10 + u * (HP_W + 22)
	local edge = math.min(u, 1 - u) -- thinner toward the ends
	local up = rng:NextNumber() ^ 1.6 * (14 + 8 * math.min(edge * 6, 1))
	local y = HP_Y + 3 - up + rng:NextNumber(-2, 2)
	local s = rng:NextInteger(2, 5)
	local dot = new("Frame", { Size = UDim2.fromOffset(s, s), Position = UDim2.fromOffset(x, y), BorderSizePixel = 0, ZIndex = 1,
		BackgroundColor3 = Color3.fromRGB(rng:NextInteger(20, 70), rng:NextInteger(20, 70), rng:NextInteger(20, 70)),
		BackgroundTransparency = math.clamp(0.25 + up / 22 + rng:NextNumber(0, 0.35), 0.2, 0.95) }, status)
	if s > 3 then corner(dot, UDim.new(1, 0)) end
end
-- wisps past the bar ends
for _, side in { -1, 1 } do
	for _ = 1, 40 do
		local x = (side < 0 and HP_X - 4 or HP_X + HP_W + 4) + side * rng:NextNumber(0, 14)
		local y = HP_Y + rng:NextNumber(-6, HP_H - 2)
		new("Frame", { Size = UDim2.fromOffset(2, 2), Position = UDim2.fromOffset(x, y), BorderSizePixel = 0, ZIndex = 1,
			BackgroundColor3 = Color3.fromRGB(40, 40, 44), BackgroundTransparency = rng:NextNumber(0.3, 0.85) }, status)
	end
end

-- a bevelled bar: dark outer edge, light inner edge, grainy fill, damage trail
local function grainBar(x, y, w, h, base, dark, bright)
	local outer = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.fromRGB(58, 58, 60),
		BorderSizePixel = 0, ZIndex = 3 }, status)
	corner(outer, UDim.new(0, 3))
	local bevel = new("Frame", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundColor3 = Color3.fromRGB(176, 176, 180),
		BorderSizePixel = 0, ZIndex = 3 }, outer)
	corner(bevel, UDim.new(0, 2))
	local trough = new("Frame", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundColor3 = Color3.fromRGB(30, 22, 24),
		BorderSizePixel = 0, ZIndex = 3 }, bevel)
	corner(trough, UDim.new(0, 2))
	local trail = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(240, 236, 236), BackgroundTransparency = 0.3,
		BorderSizePixel = 0, ZIndex = 4 }, trough)
	corner(trail, UDim.new(0, 2))
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = base, BorderSizePixel = 0, ZIndex = 5, ClipsDescendants = true }, trough)
	corner(fill, UDim.new(0, 2))
	-- top shine and bottom shade
	new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = bright, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 6 }, fill)
	new("Frame", { Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, -3), BackgroundColor3 = dark, BackgroundTransparency = 0.35,
		BorderSizePixel = 0, ZIndex = 6 }, fill)
	-- grain: scattered darker and lighter specks
	local innerW, innerH = w - 4, h - 4
	for _ = 1, math.floor(innerW * innerH / 9) do
		local light = rng:NextNumber() < 0.25
		new("Frame", { Size = UDim2.fromOffset(rng:NextInteger(1, 3), rng:NextInteger(1, 2)),
			Position = UDim2.fromOffset(rng:NextInteger(0, innerW - 1), rng:NextInteger(1, innerH - 2)), BorderSizePixel = 0, ZIndex = 7,
			BackgroundColor3 = light and bright or dark, BackgroundTransparency = rng:NextNumber(0.25, 0.75) }, fill)
	end
	local label = text(outer, { Size = UDim2.fromScale(1, 1), TextSize = 12, Text = "", ZIndex = 9, TextTransparency = 1 })
	label:FindFirstChildOfClass("UIStroke").Transparency = 1
	outer.MouseEnter:Connect(function() label.TextTransparency = 0; label:FindFirstChildOfClass("UIStroke").Transparency = 0.1 end)
	outer.MouseLeave:Connect(function() label.TextTransparency = 1; label:FindFirstChildOfClass("UIStroke").Transparency = 1 end)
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

local setHP = grainBar(HP_X, HP_Y, HP_W, HP_H, Color3.fromRGB(214, 32, 36), Color3.fromRGB(140, 14, 20), Color3.fromRGB(250, 90, 90))
local setEN = grainBar(EN_X, EN_Y, EN_W, EN_H, Color3.fromRGB(56, 90, 210), Color3.fromRGB(28, 46, 140), Color3.fromRGB(120, 150, 245))
-- double tick struts between the bars
for _, x in { 80, 128, 218, 265 } do
	for dx = 0, 3, 3 do
		new("Frame", { Position = UDim2.fromOffset(x + dx, HP_Y + HP_H), Size = UDim2.fromOffset(1, EN_Y - HP_Y - HP_H),
			BackgroundColor3 = Color3.fromRGB(70, 70, 74), BorderSizePixel = 0, ZIndex = 2 }, status)
	end
end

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
local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -140),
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
	bar.Visible = player:GetAttribute("HideSkills") ~= true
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
