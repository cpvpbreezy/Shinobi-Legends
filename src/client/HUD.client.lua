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

-- ------------------------------------------------------------ bottom-left status panel (clean medallion + banner + stacked bars)
local panel = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -24), Size = UDim2.fromOffset(440, 112),
	BackgroundTransparency = 1 }, gui)

-- banner behind name + bars, fading out to the right
local banner = new("Frame", { Size = UDim2.fromOffset(360, 78), Position = UDim2.fromOffset(70, 18), BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0, ZIndex = 1 }, panel)
new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(30, 28, 32), Color3.fromRGB(8, 8, 10)),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.75, 0.2), NumberSequenceKeypoint.new(1, 1) }) }, banner)
local topLine = spike(banner, 300, UDim2.new(0, 190, 0, 0), 0, 2)
local botLine = spike(banner, 300, UDim2.new(0, 190, 1, 0), 0, 2)
topLine.BackgroundTransparency, botLine.BackgroundTransparency = 0.3, 0.3

text(banner, { Size = UDim2.fromOffset(220, 26), Position = UDim2.fromOffset(52, 4), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left,
	Text = player.DisplayName })
local lvlLabel = text(banner, { Size = UDim2.fromOffset(90, 26), Position = UDim2.fromOffset(218, 4), TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Right, Text = "Lv. 1", TextColor3 = Color3.fromRGB(205, 195, 240) })

-- stacked bars in one silver-trimmed frame (health over energy)
local function plainBar(parent, size, pos, c1, c2, textSize)
	local trough = new("Frame", { Size = size, Position = pos, BackgroundColor3 = Color3.fromRGB(14, 6, 8), BorderSizePixel = 0,
		ClipsDescendants = true, ZIndex = 3 }, parent)
	local trail = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(235, 225, 225), BackgroundTransparency = 0.4,
		BorderSizePixel = 0, ZIndex = 4 }, trough)
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5 }, trough)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, c2), ColorSequenceKeypoint.new(0.4, c1), ColorSequenceKeypoint.new(1, c2) }) }, fill)
	new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.75, BorderSizePixel = 0, ZIndex = 6 }, fill)
	local label = text(trough, { Size = UDim2.fromScale(1, 1), TextSize = textSize, Text = "", ZIndex = 9 })
	local shown, trailK = 1, 1
	return function(k, value, dt)
		k = math.clamp(k, 0, 1)
		shown += (k - shown) * (1 - math.exp(-18 * dt))
		if trailK < shown then trailK = shown else trailK += (shown - trailK) * (1 - math.exp(-3 * dt)) end
		fill.Size = UDim2.fromScale(shown, 1)
		trail.Size = UDim2.fromScale(trailK, 1)
		trail.Visible = trailK > shown + 0.003
		label.Text = value
	end
end
local bars = new("Frame", { Size = UDim2.fromOffset(276, 40), Position = UDim2.fromOffset(52, 34), BackgroundColor3 = C.ink,
	BorderSizePixel = 0, ZIndex = 2 }, banner)
silverStroke(bars, 1.5)
local setHP = plainBar(bars, UDim2.new(1, -4, 0, 22), UDim2.fromOffset(2, 2), C.hp1, C.hp2, 16)
local setEN = plainBar(bars, UDim2.new(1, -4, 0, 12), UDim2.fromOffset(2, 26), C.en1, C.en2, 11)
-- finial on the bar's tip
diamond(bars, 12, UDim2.new(1, 0, 0.5, 0), 8)
spike(bars, 22, UDim2.new(1, 14, 0.5, 0), 0, 7)

-- XP line under the bars
local xpBack = new("Frame", { Size = UDim2.fromOffset(276, 3), Position = UDim2.fromOffset(52, 79), BackgroundColor3 = C.ink, BorderSizePixel = 0, ZIndex = 3 }, banner)
local xpFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.xp, BorderSizePixel = 0, ZIndex = 4 }, xpBack)

-- medallion portrait
local ring = new("Frame", { Size = UDim2.fromOffset(112, 112), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4 }, panel)
corner(ring, UDim.new(1, 0)); silverGrad(ring, 30)
new("UIStroke", { Thickness = 2, Color = C.ink }, ring)
local disc = new("CanvasGroup", { Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0, ZIndex = 5 }, ring)
corner(disc, UDim.new(1, 0))
new("UIGradient", { Rotation = 120, Color = ColorSequence.new(Color3.fromRGB(64, 64, 74), Color3.fromRGB(12, 12, 16)) }, disc)
local view = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 150, 160),
	LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(-0.4, -0.6, -1), ZIndex = 5 }, disc)
new("UIStroke", { Thickness = 1, Color = C.ink, Transparency = 0.3 }, disc)

-- level coin on the ring's lower right
local coin = new("Frame", { Size = UDim2.fromOffset(32, 32), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(96, 94),
	BackgroundColor3 = C.ink, BorderSizePixel = 0, ZIndex = 9 }, panel)
corner(coin, UDim.new(1, 0)); silverStroke(coin, 2)
local lvlNum = text(coin, { Size = UDim2.fromScale(1, 1), TextSize = 18, Text = "1", ZIndex = 12 })

-- level-up popup
local popup = text(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.28), Size = UDim2.fromOffset(600, 70),
	TextSize = 56, Text = "", TextTransparency = 1, TextColor3 = Color3.fromRGB(235, 225, 255) })
local lastLevel = player:GetAttribute("Level") or 1
player:GetAttributeChangedSignal("Level"):Connect(function()
	local lvl = player:GetAttribute("Level") or 1
	if lvl > lastLevel then
		popup.Text = "Level " .. lvl
		popup.TextTransparency = 0
		popup.Size = UDim2.fromOffset(420, 50)
		TweenService:Create(popup, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(600, 70) }):Play()
		task.delay(1.8, function() TweenService:Create(popup, TweenInfo.new(0.7), { TextTransparency = 1 }):Play() end)
	end
	lastLevel = lvl
end)

-- portrait copy of the avatar, framed on the top half
local function buildPortrait(char)
	view:ClearAllChildren()
	local vcam = new("Camera", { FieldOfView = 30 }, view)
	view.CurrentCamera = vcam
	char:WaitForChild("Head", 5)
	task.wait(0.6)
	local was = char.Archivable
	char.Archivable = true
	local copy = char:Clone()
	char.Archivable = was
	if not copy then return end
	for _, d in copy:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Highlight") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("BindableEvent") then d:Destroy() end
	end
	local hum = copy:FindFirstChildOfClass("Humanoid")
	if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
	if not copy:FindFirstChild("HumanoidRootPart") then copy:Destroy() return end
	copy:PivotTo(CFrame.new())
	copy.Parent = view
	local head = copy:FindFirstChild("Head")
	local focus = head and (head.Position + Vector3.new(0, -0.55, 0)) or Vector3.new(0, 1, 0)
	vcam.CFrame = CFrame.lookAt(focus + Vector3.new(-1.7, 0.6, -5.4), focus)
end
player.CharacterAdded:Connect(function(c) task.spawn(buildPortrait, c) end)
if player.Character then task.spawn(buildPortrait, player.Character) end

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
	xpFill.Size = UDim2.fromScale(math.clamp(xp / (100 * lvl), 0, 1), 1)
	lvlNum.Text = tostring(lvl)
	lvlLabel.Text = string.format("Lv. %d  %d%%", lvl, math.floor(xp / (100 * lvl) * 100))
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
