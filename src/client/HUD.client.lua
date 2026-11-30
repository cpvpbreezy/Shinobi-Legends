-- Shinobi Legends HUD
--  bottom right: large health + energy bars
--  bottom left : round avatar portrait with level badge, name, mini health / energy / XP bars
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)

local FONT = Enum.Font.Merriweather
local C = {
	hp1 = Color3.fromRGB(214, 60, 52), hp2 = Color3.fromRGB(150, 28, 30),
	en1 = Color3.fromRGB(240, 196, 70), en2 = Color3.fromRGB(184, 128, 28),
	xp1 = Color3.fromRGB(176, 110, 255), xp2 = Color3.fromRGB(112, 60, 210),
	back = Color3.fromRGB(26, 24, 28), edge = Color3.fromRGB(12, 10, 12), gold = Color3.fromRGB(214, 180, 100),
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
local function corner(o, r) new("UICorner", { CornerRadius = r or UDim.new(0, 4) }, o) end
local function stroke(o, t, c) return new("UIStroke", { Thickness = t, Color = c or C.edge, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
local function grad(o, a, b) new("UIGradient", { Color = ColorSequence.new(a, b), Rotation = 90 }, o) end

-- a bar with a dark trough, a white "damage trail" that catches up slowly, a gradient fill and a gloss line
local function makeBar(parent, size, pos, c1, c2, textSize)
	local frame = new("Frame", { Size = size, Position = pos, BackgroundColor3 = C.back, BorderSizePixel = 0 }, parent)
	corner(frame); stroke(frame, 2)
	local trail = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 240, 220), BackgroundTransparency = 0.25, BorderSizePixel = 0 }, frame)
	corner(trail)
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, frame)
	corner(fill); grad(fill, c1, c2)
	new("Frame", { Size = UDim2.new(1, -8, 0, 2), Position = UDim2.new(0, 4, 0, 3), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.7, BorderSizePixel = 0 }, fill)
	local label = textSize and new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, TextSize = textSize,
		TextColor3 = Color3.fromRGB(255, 250, 240), Text = "", ZIndex = 3 }, frame)
	if label then new("UIStroke", { Thickness = 1.5, Color = Color3.fromRGB(40, 20, 10), Transparency = 0.2 }, label) end
	local shown, trailK = 1, 1
	return {
		frame = frame,
		set = function(k, text, dt)
			k = math.clamp(k, 0, 1)
			shown += (k - shown) * (1 - math.exp(-18 * dt))
			if trailK < shown then trailK = shown else trailK += (shown - trailK) * (1 - math.exp(-3 * dt)) end
			fill.Size = UDim2.fromScale(math.max(shown, 0.001), 1)
			fill.Visible = shown > 0.004
			trail.Size = UDim2.fromScale(math.max(trailK, 0.001), 1)
			trail.Visible = trailK > shown + 0.003
			if label then label.Text = text end
		end,
	}
end

-- ------------------------------------------------------------ bottom right: big bars
local right = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24), Size = UDim2.fromOffset(440, 96),
	BackgroundTransparency = 1 }, gui)
local plate = new("Frame", { Size = UDim2.new(1, 12, 1, 12), Position = UDim2.fromOffset(-6, -6), BackgroundColor3 = Color3.fromRGB(18, 16, 20),
	BackgroundTransparency = 0.35, BorderSizePixel = 0 }, right)
corner(plate, UDim.new(0, 8)); stroke(plate, 1.5, C.gold).Transparency = 0.45
local nameR = new("TextLabel", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Font = FONT, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = Color3.fromRGB(245, 235, 215), Text = player.DisplayName }, right)
new("UIStroke", { Thickness = 1.5, Color = Color3.new(0, 0, 0) }, nameR)
local bigHP = makeBar(right, UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 26), C.hp1, C.hp2, 20)
local bigEN = makeBar(right, UDim2.new(1, -40, 0, 24), UDim2.fromOffset(40, 68), C.en1, C.en2, 16)

-- ------------------------------------------------------------ bottom left: portrait card
local left = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -24), Size = UDim2.fromOffset(380, 132),
	BackgroundTransparency = 1 }, gui)
local card = new("Frame", { Size = UDim2.new(1, -60, 0, 92), Position = UDim2.fromOffset(60, 22), BackgroundColor3 = Color3.fromRGB(18, 16, 20),
	BackgroundTransparency = 0.3, BorderSizePixel = 0 }, left)
corner(card, UDim.new(0, 10)); stroke(card, 1.5, C.gold).Transparency = 0.45

local ring = new("Frame", { Size = UDim2.fromOffset(132, 132), BackgroundColor3 = C.gold, BorderSizePixel = 0, ZIndex = 2 }, left)
corner(ring, UDim.new(1, 0)); grad(ring, Color3.fromRGB(250, 220, 140), Color3.fromRGB(150, 110, 40))
stroke(ring, 2.5)
local disc = new("CanvasGroup", { Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0, ZIndex = 3 }, ring)
corner(disc, UDim.new(1, 0)); grad(disc, Color3.fromRGB(70, 96, 140), Color3.fromRGB(22, 26, 44))
local view = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 170, 180),
	LightColor = Color3.fromRGB(255, 245, 230), LightDirection = Vector3.new(-0.4, -0.6, -1), ZIndex = 3 }, disc)
local vcam = new("Camera", { FieldOfView = 30 }, view)
view.CurrentCamera = vcam

-- level badge: a rotated diamond on the ring
local badge = new("Frame", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(96, 82), Rotation = 45, BackgroundColor3 = Color3.fromRGB(40, 34, 30),
	BorderSizePixel = 0, ZIndex = 5 }, left)
corner(badge, UDim.new(0, 6)); stroke(badge, 2.5, C.gold)
local lvlText = new("TextLabel", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(96, 80), BackgroundTransparency = 1, Font = FONT,
	TextSize = 22, TextColor3 = Color3.fromRGB(255, 240, 210), Text = "1", ZIndex = 6 }, left)
new("UIStroke", { Thickness = 1.5, Color = Color3.new(0, 0, 0) }, lvlText)

local info = new("Frame", { Size = UDim2.new(1, -150, 1, -16), Position = UDim2.fromOffset(150, 30), BackgroundTransparency = 1 }, left)
local nameL = new("TextLabel", { Size = UDim2.new(1, -8, 0, 20), BackgroundTransparency = 1, Font = FONT, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(245, 235, 215), Text = player.DisplayName }, info)
local lvlL = new("TextLabel", { Size = UDim2.new(1, -8, 0, 20), BackgroundTransparency = 1, Font = FONT, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = Color3.fromRGB(220, 200, 255), Text = "" }, info)
local miniHP = makeBar(info, UDim2.new(1, -10, 0, 16), UDim2.fromOffset(0, 24), C.hp1, C.hp2, 12)
local miniEN = makeBar(info, UDim2.new(1, -10, 0, 16), UDim2.fromOffset(0, 44), C.en1, C.en2, 12)
local miniXP = makeBar(info, UDim2.new(1, -10, 0, 7), UDim2.fromOffset(0, 66), C.xp1, C.xp2, nil)

-- level-up popup
local popup = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(500, 60),
	BackgroundTransparency = 1, Font = FONT, TextSize = 42, TextColor3 = Color3.fromRGB(255, 215, 110), TextTransparency = 1, Text = "" }, gui)
local popStroke = new("UIStroke", { Thickness = 2.5, Color = Color3.fromRGB(60, 30, 10), Transparency = 1 }, popup)
local lastLevel = player:GetAttribute("Level") or 1
player:GetAttributeChangedSignal("Level"):Connect(function()
	local lvl = player:GetAttribute("Level") or 1
	if lvl > lastLevel then
		popup.Text = "LEVEL UP!  " .. lvl
		popup.TextTransparency, popStroke.Transparency, popup.Size = 0, 0, UDim2.fromOffset(380, 46)
		TweenService:Create(popup, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(500, 60) }):Play()
		task.delay(1.6, function()
			TweenService:Create(popup, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
			TweenService:Create(popStroke, TweenInfo.new(0.6), { Transparency = 1 }):Play()
		end)
	end
	lastLevel = lvl
end)

-- ------------------------------------------------------------ portrait: a posed copy of your avatar, framed on the top half
local function buildPortrait(char)
	view:ClearAllChildren()
	vcam = new("Camera", { FieldOfView = 30 }, view)
	view.CurrentCamera = vcam
	char:WaitForChild("Head", 5)
	task.wait(0.5) -- let accessories load
	local was = char.Archivable
	char.Archivable = true
	local copy = char:Clone()
	char.Archivable = was
	if not copy then return end
	for _, d in copy:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Highlight") or d:IsA("Sound") or d:IsA("ParticleEmitter") then d:Destroy() end
	end
	local hum = copy:FindFirstChildOfClass("Humanoid")
	if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
	local root = copy:FindFirstChild("HumanoidRootPart")
	if not root then copy:Destroy() return end
	copy:PivotTo(CFrame.new())
	copy.Parent = view
	local head = copy:FindFirstChild("Head")
	local focus = head and (head.Position + Vector3.new(0, -0.55, 0)) or Vector3.new(0, 1, 0)
	-- slightly from the side and above, looking at the chest/face: shows the top half
	vcam.CFrame = CFrame.lookAt(focus + Vector3.new(-1.7, 0.6, -5.4), focus)
end
player.CharacterAdded:Connect(function(c) task.spawn(buildPortrait, c) end)
if player.Character then task.spawn(buildPortrait, player.Character) end

-- ------------------------------------------------------------ live values
RunService.RenderStepped:Connect(function(dt)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hp, maxHp = hum and hum.Health or 0, hum and hum.MaxHealth or 100
	local en, maxEn = player:GetAttribute("Energy") or 100, player:GetAttribute("MaxEnergy") or 100
	local lvl, xp = player:GetAttribute("Level") or 1, player:GetAttribute("XP") or 0
	local need = 100 * lvl
	local hpText = string.format("%d/%d", math.ceil(hp), maxHp)
	local enText = string.format("%d/%d", math.floor(en), maxEn)
	bigHP.set(hp / maxHp, hpText, dt)
	bigEN.set(en / maxEn, enText, dt)
	miniHP.set(hp / maxHp, hpText, dt)
	miniEN.set(en / maxEn, enText, dt)
	miniXP.set(xp / need, nil, dt)
	lvlText.Text = tostring(lvl)
	lvlL.Text = string.format("Lv. %d  ·  %.1f%%", lvl, xp / need * 100)
end)
