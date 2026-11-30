-- Join menu: blurred orbiting camera, title, welcome + headshot, left nav, clan cards, DEPLOY.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local deployRemote = ReplicatedStorage:WaitForChild("ShinobiDeploy")

local CLANS = {
	{ name = "Ember Clan", color = Color3.fromRGB(205, 52, 40), glyph = "火", text = "Fire-born fighters. Hit hard, chase harder, and never back down from a duel." },
	{ name = "Tide Clan", color = Color3.fromRGB(40, 110, 215), glyph = "水", text = "Calm and patient. Masters of tempo who wear enemies down." },
	{ name = "Storm Clan", color = Color3.fromRGB(230, 190, 40), glyph = "雷", text = "Lightning-quick assassins. In and out before you see them." },
	{ name = "Stone Clan", color = Color3.fromRGB(140, 100, 64), glyph = "土", text = "Unbreakable guardians. They hold the line so others can strike." },
}
local FONT = Enum.Font.SourceSansBold
local FONT_BODY = Enum.Font.SourceSans

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function label(parent, props)
	local l = new("TextLabel", { BackgroundTransparency = 1, Font = FONT, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left }, parent)
	for k, v in props do l[k] = v end
	return l
end

-- ------------------------------------------------------------ scene: blur + orbiting camera, controls off
local blur = new("BlurEffect", { Size = 18, Name = "MenuBlur" }, Lighting)
local camera = workspace.CurrentCamera
local controls
pcall(function()
	controls = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	controls:Disable()
end)
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end)
local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
local center = spawn and spawn.Position or Vector3.zero
local orbit = RunService.RenderStepped:Connect(function()
	camera.CameraType = Enum.CameraType.Scriptable
	local a = os.clock() * 0.06
	camera.CFrame = CFrame.lookAt(center + Vector3.new(math.cos(a) * 60, 26, math.sin(a) * 60), center + Vector3.new(0, 4, 0))
end)

-- ------------------------------------------------------------ layout (designed at 1280x720, scaled to the screen)
local gui = new("ScreenGui", { Name = "ShinobiMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10 }, player:WaitForChild("PlayerGui"))
local dim = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 12, 16), BackgroundTransparency = 0.45, BorderSizePixel = 0 }, gui)
new("UIGradient", { Rotation = 0, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.5),
	NumberSequenceKeypoint.new(1, 0.7) }) }, dim)
local root = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1280, 720),
	BackgroundTransparency = 1 }, gui)
local scale = new("UIScale", {}, root)
local function rescale()
	local v = camera.ViewportSize
	scale.Scale = math.min(v.X / 1280, v.Y / 720)
end
rescale()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

-- title
label(root, { Position = UDim2.fromOffset(40, 26), Size = UDim2.fromOffset(600, 54), TextSize = 54, Text = "SHINOBI LEGENDS" })
label(root, { Position = UDim2.fromOffset(42, 76), Size = UDim2.fromOffset(600, 20), TextSize = 17, Text = "THE HIDDEN VILLAGES",
	TextColor3 = Color3.fromRGB(205, 210, 220), TextTransparency = 0.2 })

-- welcome + headshot
local head = new("ImageLabel", { Position = UDim2.fromOffset(1060, 26), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Color3.fromRGB(40, 44, 52),
	BorderSizePixel = 0 }, root)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, head)
task.spawn(function()
	local ok, img = pcall(Players.GetUserThumbnailAsync, Players, math.max(player.UserId, 1), Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
	if ok then head.Image = img end
end)
label(root, { Position = UDim2.fromOffset(1122, 30), Size = UDim2.fromOffset(150, 22), TextSize = 17, Text = "WELCOME,",
	TextColor3 = Color3.fromRGB(205, 210, 220) })
label(root, { Position = UDim2.fromOffset(1122, 50), Size = UDim2.fromOffset(150, 24), TextSize = 19, Text = string.upper(player.DisplayName),
	TextTruncate = Enum.TextTruncate.AtEnd })

-- ------------------------------------------------------------ pages
local pages = {}
local function page(name)
	local p = new("Frame", { Name = name, Position = UDim2.fromOffset(440, 120), Size = UDim2.fromOffset(800, 560), BackgroundTransparency = 1,
		Visible = false }, root)
	pages[name] = p
	return p
end
local function heading(p, title, body)
	label(p, { Size = UDim2.fromOffset(780, 44), TextSize = 40, Text = title })
	label(p, { Position = UDim2.fromOffset(0, 44), Size = UDim2.fromOffset(560, 44), TextSize = 17, Font = FONT_BODY, TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top, Text = body, TextColor3 = Color3.fromRGB(215, 220, 228) })
end

-- PLAY: clan cards + deploy
local play = page("PLAY")
heading(play, "CLANS", "Choose the clan you fight for. Clanmates can't hurt each other, so pick the same clan as your friends.")
local chosen = 1
local cards = {}
for i, clan in CLANS do
	local card = new("TextButton", { Position = UDim2.fromOffset((i - 1) * 196, 100), Size = UDim2.fromOffset(186, 330), AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(20, 22, 28), BackgroundTransparency = 0.25, BorderSizePixel = 0, Text = "", ClipsDescendants = true }, play)
	local stroke = new("UIStroke", { Thickness = 2, Color = Color3.new(1, 1, 1), Transparency = 1 }, card)
	label(card, { Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(170, 30), TextSize = 23, Text = string.upper(clan.name), ZIndex = 3 })
	-- clan-coloured backdrop + big glyph, with the player's avatar in front
	local art = new("Frame", { Position = UDim2.fromOffset(0, 40), Size = UDim2.fromOffset(186, 210), BackgroundColor3 = clan.color, BorderSizePixel = 0 }, card)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(clan.color, Color3.fromRGB(16, 16, 20)),
		Transparency = NumberSequence.new(0.15, 0.1) }, art)
	new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 130, Text = clan.glyph,
		TextColor3 = Color3.new(1, 1, 1), TextTransparency = 0.82 }, art)
	local vp = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(160, 160, 170),
		LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-0.3, -0.5, -1), ZIndex = 2 }, art)
	label(card, { Position = UDim2.fromOffset(10, 256), Size = UDim2.fromOffset(166, 70), TextSize = 14, Font = FONT_BODY, TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top, Text = clan.text, TextColor3 = Color3.fromRGB(225, 228, 235), ZIndex = 3 })
	card.MouseEnter:Connect(function() if chosen ~= i then stroke.Transparency = 0.6 end end)
	card.MouseLeave:Connect(function() if chosen ~= i then stroke.Transparency = 1 end end)
	cards[i] = { card = card, stroke = stroke, vp = vp, clan = clan }
end
local function select(i)
	chosen = i
	for j, c in cards do
		c.stroke.Transparency = j == i and 0 or 1
		c.stroke.Color = j == i and c.clan.color:Lerp(Color3.new(1, 1, 1), 0.4) or Color3.new(1, 1, 1)
		TweenService:Create(c.card, TweenInfo.new(0.15), { BackgroundTransparency = j == i and 0.05 or 0.35 }):Play()
	end
end
for i, c in cards do c.card.Activated:Connect(function() select(i) end) end
select(1)

local deploy = new("TextButton", { Position = UDim2.fromOffset(0, 446), Size = UDim2.fromOffset(382, 74), AutoButtonColor = false,
	BackgroundColor3 = Color3.fromRGB(40, 168, 70), BorderSizePixel = 0, Font = FONT, TextSize = 44, Text = "▶  DEPLOY",
	TextColor3 = Color3.new(1, 1, 1) }, play)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 200, 200)) }, deploy)
deploy.MouseEnter:Connect(function() TweenService:Create(deploy, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(52, 192, 86) }):Play() end)
deploy.MouseLeave:Connect(function() TweenService:Create(deploy, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(40, 168, 70) }):Play() end)
label(play, { Position = UDim2.fromOffset(396, 446), Size = UDim2.fromOffset(384, 80), TextSize = 15, Font = FONT_BODY, TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(215, 220, 228),
	Text = "Left click to fight (4-hit combo). Shift to sprint, C to crouch or slide, F to dash, 1-5 for jutsu. Train on the dummies before you take on other players." })

-- HOME
local home = page("HOME")
heading(home, "WELCOME, SHINOBI", "Train your body, master your jutsu and rise through the ranks. Pick a clan under PLAY to enter the village.")
label(home, { Position = UDim2.fromOffset(0, 120), Size = UDim2.fromOffset(700, 200), TextSize = 19, Font = FONT_BODY, TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(225, 228, 235),
	Text = "WHAT'S NEW\n•  Four clans to fight for\n•  4-hit M1 combo with a launching finisher\n•  Rasengan, Substitution, Dash, Slide and Chakra Charge\n•  Levels: every level adds health and energy" })

-- STORE
local store = page("STORE")
heading(store, "STORE", "Cosmetics and boosts are coming soon.")

-- CREDITS
local credits = page("CREDITS")
heading(credits, "CREDITS", "")
label(credits, { Position = UDim2.fromOffset(0, 60), Size = UDim2.fromOffset(700, 200), TextSize = 19, Font = FONT_BODY, TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(225, 228, 235),
	Text = "Game by cpvpbreezy\nMovement animations: Advanced Movement Animation Pack by BZ1 Studios\nBuilt with Rojo" })

-- SETTINGS
local settings = page("SETTINGS")
heading(settings, "SETTINGS", "")
local function toggle(y, title, get, set)
	label(settings, { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(300, 40), TextSize = 22, Text = title })
	local b = new("TextButton", { Position = UDim2.fromOffset(320, y + 4), Size = UDim2.fromOffset(90, 32), BorderSizePixel = 0, Font = FONT, TextSize = 18,
		TextColor3 = Color3.new(1, 1, 1) }, settings)
	local function refresh() b.Text = get() and "ON" or "OFF"; b.BackgroundColor3 = get() and Color3.fromRGB(40, 168, 70) or Color3.fromRGB(80, 80, 90) end
	b.Activated:Connect(function() set(not get()); refresh() end)
	refresh()
end
toggle(70, "Wide field of view", function() return player:GetAttribute("WideFOV") == true end, function(v) player:SetAttribute("WideFOV", v) end)
toggle(120, "Show skill bar", function() return player:GetAttribute("HideSkills") ~= true end, function(v) player:SetAttribute("HideSkills", not v) end)

-- ------------------------------------------------------------ left nav
local navButtons = {}
local function show(name)
	for n, p in pages do p.Visible = n == name end
	for n, b in navButtons do
		b.TextTransparency = n == name and 0 or 0.25
		b:FindFirstChild("Bar").Visible = n == name
	end
end
for i, name in { "HOME", "PLAY", "STORE", "CREDITS", "SETTINGS" } do
	local b = new("TextButton", { Position = UDim2.fromOffset(40, 220 + (i - 1) * 48), Size = UDim2.fromOffset(240, 40), BackgroundTransparency = 1,
		Font = FONT, TextSize = 30, Text = name, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left }, root)
	new("Frame", { Name = "Bar", Position = UDim2.fromOffset(-16, 8), Size = UDim2.fromOffset(3, 24), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, Visible = false }, b)
	b.MouseEnter:Connect(function() TweenService:Create(b, TweenInfo.new(0.1), { Position = UDim2.fromOffset(46, 220 + (i - 1) * 48) }):Play() end)
	b.MouseLeave:Connect(function() TweenService:Create(b, TweenInfo.new(0.1), { Position = UDim2.fromOffset(40, 220 + (i - 1) * 48) }):Play() end)
	b.Activated:Connect(function() show(name) end)
	navButtons[name] = b
end
show("PLAY")

-- ------------------------------------------------------------ avatar in each clan card
local function fillCards(char)
	char:WaitForChild("Head", 5)
	task.wait(0.6)
	local was = char.Archivable
	char.Archivable = true
	for _, c in cards do
		c.vp:ClearAllChildren()
		local copy = char:Clone()
		if copy then
			for _, d in copy:GetDescendants() do
				if d:IsA("BaseScript") or d:IsA("Highlight") or d:IsA("BindableEvent") then d:Destroy() end
			end
			local h = copy:FindFirstChildOfClass("Humanoid")
			if h then h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
			copy:PivotTo(CFrame.Angles(0, math.rad(-18), 0))
			copy.Parent = c.vp
			local cam = new("Camera", { FieldOfView = 34 }, c.vp)
			cam.CFrame = CFrame.lookAt(Vector3.new(0, 1.3, -7.6), Vector3.new(0, 0.9, 0))
			c.vp.CurrentCamera = cam
		end
	end
	char.Archivable = was
end
if player.Character then task.spawn(fillCards, player.Character) end
local cardConn = player.CharacterAdded:Connect(function(c) task.spawn(fillCards, c) end)

-- ------------------------------------------------------------ deploy
deploy.Activated:Connect(function()
	deployRemote:FireServer(CLANS[chosen].name)
	player:SetAttribute("Deployed", true)
	cardConn:Disconnect()
	orbit:Disconnect()
	TweenService:Create(blur, TweenInfo.new(0.5), { Size = 0 }):Play()
	for _, d in gui:GetDescendants() do
		if d:IsA("GuiObject") then
			TweenService:Create(d, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
			if d:IsA("TextLabel") or d:IsA("TextButton") then TweenService:Create(d, TweenInfo.new(0.35), { TextTransparency = 1 }):Play() end
			if d:IsA("ImageLabel") then TweenService:Create(d, TweenInfo.new(0.35), { ImageTransparency = 1 }):Play() end
		end
	end
	TweenService:Create(dim, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	camera.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then camera.CameraSubject = hum end
	if controls then controls:Enable() end
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true) end)
	task.delay(0.6, function() gui:Destroy(); blur:Destroy() end)
end)

-- FOV setting
RunService.RenderStepped:Connect(function()
	if player:GetAttribute("Deployed") then
		local target = player:GetAttribute("WideFOV") and 85 or 70
		camera.FieldOfView += (target - camera.FieldOfView) * 0.15
	end
end)
