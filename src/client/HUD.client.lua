-- Shinobi Legends HUD, "pact" style (all built from UI shapes, no image assets)
-- One bottom-centre cluster: clan title, red health capsule between a gold XP rail and a blue energy rail,
-- pronged silver pipe trim, a low-health "IN DANGER" warning, and six glossy clawed skill slots.
-- Laid out for a 1200 px wide screen and scaled with UIScale.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)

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
local function round(o) new("UICorner", { CornerRadius = UDim.new(1, 0) }, o) end

local SERIF = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
local SERIF_ITALIC = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic)
local function serif(parent, props)
	local l = new("TextLabel", { BackgroundTransparency = 1, FontFace = SERIF, TextColor3 = Color3.fromRGB(240, 232, 228), ZIndex = 20 }, parent)
	for k, v in props do l[k] = v end
	return l
end

local PIPE = Color3.fromRGB(150, 150, 158)
local PIPE_HI = Color3.fromRGB(210, 210, 218)
local function line(parent, x, y, w, h, color, z)
	return new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or PIPE, BorderSizePixel = 0,
		ZIndex = z or 4 }, parent)
end

local W = 560
local cluster = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(W, 170),
	BackgroundTransparency = 1 }, gui)
local uiScale = new("UIScale", {}, cluster)
local function rescale()
	local cam = workspace.CurrentCamera
	uiScale.Scale = math.clamp((cam and cam.ViewportSize.X or 1200) / 1200, 0.8, 1.9)
end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

-- clan title, letter-spaced red serif
local title = serif(cluster, { Size = UDim2.new(1, 0, 0, 16), TextSize = 15, Text = "", TextColor3 = Color3.fromRGB(226, 58, 58) })
local function setTitle()
	local clan = player:GetAttribute("Clan")
	title.Text = clan and (string.upper(clan):gsub(".", "%0 "):sub(1, -2)) or ""
end
setTitle()
player:GetAttributeChangedSignal("Clan"):Connect(setTitle)

-- ------------------------------------------------------------ bar assembly
local BX, BY, BW, BH = 40, 30, W - 80, 30
local bar = new("Frame", { Position = UDim2.fromOffset(BX, BY), Size = UDim2.fromOffset(BW, BH), BackgroundColor3 = Color3.fromRGB(16, 16, 19),
	BorderSizePixel = 0, ZIndex = 3 }, cluster)
round(bar)
new("UIStroke", { Thickness = 1.5, Color = PIPE_HI }, bar)
local inner = new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = Color3.fromRGB(8, 8, 10),
	BorderSizePixel = 0, ZIndex = 3, ClipsDescendants = true }, bar)
round(inner)
new("UIStroke", { Thickness = 1, Color = Color3.fromRGB(70, 70, 76) }, inner)
local trail = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(240, 200, 200), BackgroundTransparency = 0.45,
	BorderSizePixel = 0, ZIndex = 4 }, inner)
round(trail)
local hpFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5 }, inner)
round(hpFill)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(240, 120, 130)), ColorSequenceKeypoint.new(0.35, Color3.fromRGB(214, 70, 84)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(150, 30, 44)), ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 18, 30)) }) }, hpFill)
local gloss = new("Frame", { Position = UDim2.new(0, 10, 0, 3), Size = UDim2.new(1, -20, 0, 4), BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 6 }, hpFill)
round(gloss)
new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.2),
	NumberSequenceKeypoint.new(0.8, 0.4), NumberSequenceKeypoint.new(1, 1) }) }, gloss)
local hpText = serif(bar, { Size = UDim2.fromScale(1, 1), TextSize = 12, Text = "", TextTransparency = 1 })
bar.MouseEnter:Connect(function() hpText.TextTransparency = 0 end)
bar.MouseLeave:Connect(function() hpText.TextTransparency = 1 end)

-- rails: gold XP above, blue energy below; thin capsules in silver sleeves with tick marks
local function rail(y, w, x, c1, c2)
	local sleeve = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 7), BackgroundColor3 = Color3.fromRGB(14, 14, 16),
		BorderSizePixel = 0, ZIndex = 2 }, cluster)
	new("UIStroke", { Thickness = 1, Color = PIPE }, sleeve)
	local fill = new("Frame", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, ZIndex = 2 }, sleeve)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(c1, c2) }, fill)
	for k = 1, 5 do line(sleeve, math.floor(w * k / 6), -3, 1, 13, PIPE_HI, 3) end
	return fill
end
local xpFill = rail(BY - 9, BW - 120, BX + 70, Color3.fromRGB(226, 186, 110), Color3.fromRGB(150, 110, 50))
local enFill = rail(BY + BH + 2, BW - 120, BX + 50, Color3.fromRGB(96, 120, 230), Color3.fromRGB(44, 60, 160))

-- pronged pipe trim at both ends
local mid = BY + BH / 2
for _, side in { -1, 1 } do
	local x0 = side < 0 and BX - 30 or BX + BW + 2
	line(cluster, x0, mid - 1, 28, 2, PIPE_HI)
	line(cluster, x0 + (side < 0 and 8 or 0), mid - 7, 20, 1)
	line(cluster, x0 + (side < 0 and 8 or 0), mid + 6, 20, 1)
	line(cluster, side < 0 and x0 + 6 or x0 + 20, mid - 7, 1, 14, PIPE_HI)
	line(cluster, side < 0 and x0 - 8 or x0 + 28, mid - 1, 8, 2, PIPE)
end
-- pipe strips hugging the pill, with joints
line(cluster, BX + 26, BY - 2, BW - 52, 1, PIPE, 2)
line(cluster, BX + 26, BY + BH + 1, BW - 52, 1, PIPE, 2)
for k = 1, 7 do
	line(cluster, BX + 26 + math.floor((BW - 52) * k / 8), BY - 4, 1, 5, PIPE_HI, 3)
	line(cluster, BX + 26 + math.floor((BW - 52) * (k - 0.5) / 8), BY + BH - 1, 1, 5, PIPE_HI, 3)
end

-- ------------------------------------------------------------ danger indicator (low health)
local danger = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -6), Size = UDim2.fromOffset(300, 74),
	BackgroundTransparency = 1, Visible = false }, cluster)
local flame = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(40, 36),
	BackgroundTransparency = 1, Text = utf8.char(0x1F525), TextScaled = true, ZIndex = 20 }, danger)
serif(danger, { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 20), TextSize = 18, Text = "IN DANGER", TextColor3 = Color3.fromRGB(235, 70, 60) })
serif(danger, { Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 16), TextSize = 12, Text = "Your chakra flickers. Do not falter.",
	FontFace = SERIF_ITALIC, TextColor3 = Color3.fromRGB(200, 190, 190) })

-- ------------------------------------------------------------ skill slots
local SKILLS = {
	{ id = "Rasengan", name = "Rasengan" }, { id = "Substitution", name = "Substitution" }, { id = "Dash", name = "Dash" },
	{ id = "Slide", name = "Slide" }, { id = "Charge", name = "Chakra Charge" }, { id = "Combo", name = "Strike Combo" },
}
local COSTS = { Rasengan = 35, Substitution = 25, Dash = 15, Slide = 10, Charge = 0, Combo = 0 }
local S, GAP = 66, 9
local rowW = #SKILLS * S + (#SKILLS - 1) * GAP
local row = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 82), Size = UDim2.fromOffset(rowW, S + 16),
	BackgroundTransparency = 1 }, cluster)
local tip = serif(cluster, { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(160, 16), TextSize = 13, Text = "", Visible = false,
	TextColor3 = Color3.fromRGB(240, 220, 220) })

-- two curved red horns on a top corner
local function claw(parent, x, flip)
	for _, spec in { { 0, 13, 30 }, { 6, 9, 55 } } do
		local c = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x + flip * spec[1], 4), Size = UDim2.fromOffset(4, spec[2]),
			Rotation = flip * spec[3], BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 9 }, parent)
		round(c)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 80, 60), Color3.fromRGB(140, 14, 14)) }, c)
	end
end

local slots = {}
for i, s in SKILLS do
	local x = (i - 1) * (S + GAP)
	local slot = new("TextButton", { Position = UDim2.fromOffset(x, 10), Size = UDim2.fromOffset(S, S), BackgroundColor3 = PIPE,
		AutoButtonColor = false, Text = "", BorderSizePixel = 0, ZIndex = 5 }, row)
	new("UIGradient", { Rotation = 45, Color = ColorSequence.new(PIPE_HI, Color3.fromRGB(90, 90, 96)) }, slot)
	local glow = new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(235, 50, 50), Transparency = 1 }, slot)
	for _, bx in { 0.2, 0.5, 0.8 } do
		for _, by in { 0, 1 } do
			local bolt = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(bx, by), Size = UDim2.fromOffset(5, 5),
				BackgroundColor3 = PIPE_HI, BorderSizePixel = 0, ZIndex = 7 }, slot)
			round(bolt)
			new("UIStroke", { Thickness = 1, Color = Color3.fromRGB(40, 40, 44) }, bolt)
		end
	end
	local glass = new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, ZIndex = 6, ClipsDescendants = true }, slot)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(14, 12, 14)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(20, 12, 14)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 18, 26)) }) }, glass)
	new("UIStroke", { Thickness = 1, Color = Color3.fromRGB(40, 40, 44) }, glass)
	local shine = new("Frame", { Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(math.floor(S * 0.9), 12), Rotation = -28,
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 7 }, glass)
	round(shine)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2),
		NumberSequenceKeypoint.new(1, 1) }) }, shine)
	claw(slot, 6, 1)
	claw(slot, S - 6, -1)
	serif(glass, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -2), Size = UDim2.fromOffset(16, 14), TextSize = 11,
		Text = tostring(i), TextXAlignment = Enum.TextXAlignment.Right })
	local cdShade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.25,
		BorderSizePixel = 0, ZIndex = 8, Visible = false }, glass)
	local cdText = serif(glass, { Size = UDim2.fromScale(1, 1), TextSize = 24, Text = "", ZIndex = 21 })
	local hovered = false
	slot.MouseEnter:Connect(function()
		hovered = true
		tip.Text = s.name
		tip.Position = UDim2.fromOffset((W - rowW) / 2 + x + S / 2, 90)
		tip.Visible = true
	end)
	slot.MouseLeave:Connect(function() hovered = false; tip.Visible = false end)
	slot.Activated:Connect(function()
		local cast = player:FindFirstChild("ShinobiCast")
		if cast then cast:Fire(s.id) end
	end)
	slots[i] = { def = s, glow = glow, cdShade = cdShade, cdText = cdText, glass = glass, last = 0, hovered = function() return hovered end }
	player:GetAttributeChangedSignal("CD_" .. s.id):Connect(function() slots[i].last = os.clock() end)
end

-- ------------------------------------------------------------ level-up popup
local popup = serif(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.28), Size = UDim2.fromOffset(600, 70),
	TextSize = 50, Text = "", TextTransparency = 1, TextColor3 = Color3.fromRGB(235, 80, 70) })
local popStroke = new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(20, 6, 6), Transparency = 1 }, popup)
local lastLevel = player:GetAttribute("Level") or 1
player:GetAttributeChangedSignal("Level"):Connect(function()
	local lvl = player:GetAttribute("Level") or 1
	if lvl > lastLevel then
		popup.Text = "LEVEL " .. lvl
		popup.TextTransparency, popStroke.Transparency = 0, 0.1
		popup.Size = UDim2.fromOffset(420, 50)
		TweenService:Create(popup, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(600, 70) }):Play()
		task.delay(1.8, function()
			TweenService:Create(popup, TweenInfo.new(0.7), { TextTransparency = 1 }):Play()
			TweenService:Create(popStroke, TweenInfo.new(0.7), { Transparency = 1 }):Play()
		end)
	end
	lastLevel = lvl
end)

-- ------------------------------------------------------------ live values
local shownHP, trailK, pulse = 1, 1, 0
RunService.RenderStepped:Connect(function(dt)
	row.Visible = player:GetAttribute("HideSkills") ~= true
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hp, maxHp = hum and hum.Health or 0, hum and hum.MaxHealth or 100
	local en, maxEn = player:GetAttribute("Energy") or 100, player:GetAttribute("MaxEnergy") or 100
	local lvl, xp = player:GetAttribute("Level") or 1, player:GetAttribute("XP") or 0
	local k = math.clamp(hp / maxHp, 0, 1)
	shownHP += (k - shownHP) * (1 - math.exp(-18 * dt))
	if trailK < shownHP then trailK = shownHP else trailK += (shownHP - trailK) * (1 - math.exp(-3 * dt)) end
	hpFill.Size = UDim2.fromScale(shownHP, 1)
	hpFill.Visible = shownHP > 0.01
	trail.Size = UDim2.fromScale(trailK, 1)
	trail.Visible = trailK > shownHP + 0.003
	hpText.Text = string.format("%d / %d", math.ceil(hp), maxHp)
	enFill.Size = UDim2.new(math.clamp(en / maxEn, 0, 1), -2, 1, -2)
	xpFill.Size = UDim2.new(math.clamp(xp / (100 * lvl), 0, 1), -2, 1, -2)

	local low = hum ~= nil and hp > 0 and k < 0.3
	danger.Visible = low
	if low then
		pulse += dt
		local p = math.sin(pulse * 8) * 4
		flame.Size = UDim2.fromOffset(40 + p, 36 + p)
	end

	local now = os.clock()
	for _, s in slots do
		local id = s.def.id
		local left = (player:GetAttribute("CD_" .. id) or 0) - now
		s.cdShade.Visible = left > 0
		s.cdText.Text = left <= 0 and "" or (left >= 1 and tostring(math.ceil(left)) or string.format("%.1f", left))
		-- selected flash just after use, softer glow on hover
		s.glow.Transparency = (now - s.last < 0.25) and 0 or (s.hovered() and 0.35 or 1)
		-- not enough energy: glass dims
		s.glass.BackgroundColor3 = en < COSTS[id] and Color3.fromRGB(130, 130, 130) or Color3.new(1, 1, 1)
	end
end)
