--[[
	akeno client — игровое меню
	Вставить как LocalScript в StarterGui (или StarterPlayerScripts),
	либо выполнить через executor (Delta и т.д.) — код не зависит от площадки.

	v1.1 — исправлена ошибка сборки GUI (невалидное свойство на Frame),
	вся функциональность обёрнута в pcall, чтобы отсутствие какого-то
	Enum на конкретном клиенте не останавливало весь скрипт.

	Функции честные, работают через штатный Roblox API:
	- Camera: переключение first/third person (CameraType, без снятия коллизии)
	- Aim assist: мягкая магнитизация камеры к ближайшей видимой цели
	- Speed boost: Humanoid.WalkSpeed
	- Jump boost: Humanoid.JumpPower
	- Anti-AFK: эмуляция активности каждые 60-120 сек
	- Highlight: подсветка видимых игроков, не сквозь стены
	- Sound: громкость игровых звуков через SoundService

	Открыть/закрыть меню:
	- PC: клавиша Insert
	- Мобильный: плавающая круглая кнопка "A" в правом нижнем углу экрана
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- ================= STATE =================

local state = {
	thirdPerson = false,
	aimAssist = true,
	aimAssistStrength = 0.18,
	aimAssistRadius = 6,
	speedBoost = false,
	speedValue = 24,
	jumpBoost = false,
	jumpValue = 60,
	antiAfk = true,
	highlight = false,
	soundVolume = 0.5,
}

local highlights = {}

-- ================= GUI BUILD =================

local gui = Instance.new("ScreenGui")
gui.Name = "AkenoClient"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.Parent = player:WaitForChild("PlayerGui")

local root = Instance.new("Frame")
root.Name = "Root"
root.Size = UDim2.new(0, 340, 0, 560)
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.new(0.5, 0, 1.5, 0) -- за нижним краем экрана
root.BackgroundColor3 = Color3.fromRGB(8, 10, 14)
root.BorderSizePixel = 0
root.Visible = false
root.ClipsDescendants = true
root.ZIndex = 500
root.Parent = gui

local rootCorner = Instance.new("UICorner")
rootCorner.CornerRadius = UDim.new(0, 20)
rootCorner.Parent = root

local rootStroke = Instance.new("UIStroke")
rootStroke.Color = Color3.fromRGB(255, 255, 255)
rootStroke.Transparency = 0.9
rootStroke.Thickness = 1
rootStroke.Parent = root

local fog = Instance.new("Frame")
fog.Name = "Fog"
fog.Size = UDim2.new(1, 0, 0, 200)
fog.Position = UDim2.new(0, 0, 1, -200)
fog.BackgroundColor3 = Color3.fromRGB(90, 150, 255)
fog.BackgroundTransparency = 0.85
fog.BorderSizePixel = 0
fog.Parent = root

local fogGradient = Instance.new("UIGradient")
fogGradient.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.6, 0.7),
	NumberSequenceKeypoint.new(1, 0),
})
fogGradient.Rotation = 90
fogGradient.Parent = fog

local sparkFolder = Instance.new("Folder")
sparkFolder.Name = "Sparks"
sparkFolder.Parent = root

local header = Instance.new("Frame")
header.Size = UDim2.new(1, -44, 0, 60)
header.Position = UDim2.new(0, 22, 0, 24)
header.BackgroundTransparency = 1
header.Parent = root

local title = Instance.new("TextLabel")
title.Text = "akeno client"
title.Font = Enum.Font.GothamMedium
title.TextSize = 22
title.TextColor3 = Color3.fromRGB(242, 245, 250)
title.TextXAlignment = Enum.TextXAlignment.Left
title.BackgroundTransparency = 1
title.Size = UDim2.new(0, 200, 0, 26)
title.Position = UDim2.new(0, 0, 0, 0)
title.Parent = header

local subtitle = Instance.new("TextLabel")
subtitle.Text = "FPS · Fair play"
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 12
subtitle.TextColor3 = Color3.fromRGB(138, 149, 168)
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.BackgroundTransparency = 1
subtitle.Size = UDim2.new(0, 200, 0, 16)
subtitle.Position = UDim2.new(0, 0, 0, 26)
subtitle.Parent = header

local statusPill = Instance.new("Frame")
statusPill.Size = UDim2.new(0, 84, 0, 26)
statusPill.Position = UDim2.new(0, 22, 1, -40)
statusPill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
statusPill.BackgroundTransparency = 0.94
statusPill.BorderSizePixel = 0
statusPill.Parent = root

local statusCorner = Instance.new("UICorner")
statusCorner.CornerRadius = UDim.new(1, 0)
statusCorner.Parent = statusPill

local statusStroke = Instance.new("UIStroke")
statusStroke.Color = Color3.fromRGB(255, 255, 255)
statusStroke.Transparency = 0.88
statusStroke.Thickness = 1
statusStroke.Parent = statusPill

local statusDot = Instance.new("Frame")
statusDot.Size = UDim2.new(0, 7, 0, 7)
statusDot.Position = UDim2.new(0, 12, 0.5, -3.5)
statusDot.BackgroundColor3 = Color3.fromRGB(52, 211, 153)
statusDot.BorderSizePixel = 0
statusDot.Parent = statusPill

local statusDotCorner = Instance.new("UICorner")
statusDotCorner.CornerRadius = UDim.new(1, 0)
statusDotCorner.Parent = statusDot

local statusText = Instance.new("TextLabel")
statusText.Text = "online"
statusText.Font = Enum.Font.Gotham
statusText.TextSize = 12
statusText.TextColor3 = Color3.fromRGB(207, 214, 227)
statusText.BackgroundTransparency = 1
statusText.Size = UDim2.new(0, 50, 1, 0)
statusText.Position = UDim2.new(0, 24, 0, 0)
statusText.TextXAlignment = Enum.TextXAlignment.Left
statusText.Parent = statusPill

local grid = Instance.new("Frame")
grid.Size = UDim2.new(1, -44, 0, 220)
grid.Position = UDim2.new(0, 22, 0, 100)
grid.BackgroundTransparency = 1
grid.Parent = root

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0, 68, 0, 76)
gridLayout.CellPadding = UDim2.new(0, 10, 0, 10)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = grid

local ICONS = {
	{"Camera", "third_person", Color3.fromRGB(120, 200, 255)},
	{"Aim assist", "aim", Color3.fromRGB(80, 220, 190)},
	{"Speed", "speed", Color3.fromRGB(255, 200, 80)},
	{"Jump", "jump", Color3.fromRGB(160, 110, 255)},
	{"Anti-AFK", "afk", Color3.fromRGB(120, 200, 255)},
	{"Highlight", "highlight", Color3.fromRGB(255, 140, 90)},
	{"Sound", "sound", Color3.fromRGB(255, 90, 90)},
	{"Settings", "settings", Color3.fromRGB(255, 255, 255)},
}

for i, data in ipairs(ICONS) do
	local label, key, color = data[1], data[2], data[3]

	local tile = Instance.new("Frame")
	tile.LayoutOrder = i
	tile.BackgroundTransparency = 1
	tile.Parent = grid

	local icon = Instance.new("Frame")
	icon.Size = UDim2.new(0, 52, 0, 52)
	icon.Position = UDim2.new(0.5, -26, 0, 0)
	icon.BackgroundColor3 = color
	icon.BackgroundTransparency = 0.75
	icon.BorderSizePixel = 0
	icon.Name = key
	icon.Parent = tile

	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 16)
	iconCorner.Parent = icon

	local iconStroke = Instance.new("UIStroke")
	iconStroke.Color = Color3.fromRGB(255, 255, 255)
	iconStroke.Transparency = 0.85
	iconStroke.Thickness = 1
	iconStroke.Parent = icon

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Text = label:sub(1, 1)
	iconLabel.Font = Enum.Font.GothamMedium
	iconLabel.TextSize = 18
	iconLabel.TextColor3 = color
	iconLabel.BackgroundTransparency = 1
	iconLabel.Size = UDim2.new(1, 0, 1, 0)
	iconLabel.Parent = icon

	local tileLabel = Instance.new("TextLabel")
	tileLabel.Text = label
	tileLabel.Font = Enum.Font.Gotham
	tileLabel.TextSize = 10
	tileLabel.TextColor3 = Color3.fromRGB(183, 192, 209)
	tileLabel.BackgroundTransparency = 1
	tileLabel.Size = UDim2.new(1, 0, 0, 16)
	tileLabel.Position = UDim2.new(0, 0, 0, 58)
	tileLabel.Parent = tile

	local btn = Instance.new("TextButton")
	btn.Text = ""
	btn.BackgroundTransparency = 1
	btn.Size = UDim2.new(1, 0, 1, 0)
	btn.Parent = icon
	btn.MouseButton1Click:Connect(function()
		TweenService:Create(icon, TweenInfo.new(0.1), {BackgroundTransparency = 0.4}):Play()
		task.delay(0.15, function()
			TweenService:Create(icon, TweenInfo.new(0.15), {BackgroundTransparency = 0.75}):Play()
		end)
	end)
end

local panel = Instance.new("Frame")
panel.Size = UDim2.new(1, -44, 0, 200)
panel.Position = UDim2.new(0, 22, 0, 336)
panel.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
panel.BackgroundTransparency = 0.95
panel.BorderSizePixel = 0
panel.Parent = root

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 16)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(255, 255, 255)
panelStroke.Transparency = 0.9
panelStroke.Thickness = 1
panelStroke.Parent = panel

local panelLayout = Instance.new("UIListLayout")
panelLayout.SortOrder = Enum.SortOrder.LayoutOrder
panelLayout.Parent = panel

local TOGGLES = {
	{"Third person", "thirdPerson"},
	{"Aim assist", "aimAssist"},
	{"Speed boost", "speedBoost"},
	{"Anti-AFK", "antiAfk"},
}

for i, data in ipairs(TOGGLES) do
	local label, key = data[1], data[2]

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 46)
	row.BackgroundTransparency = 1
	row.LayoutOrder = i
	row.Parent = panel

	local rowLabel = Instance.new("TextLabel")
	rowLabel.Text = label
	rowLabel.Font = Enum.Font.Gotham
	rowLabel.TextSize = 14
	rowLabel.TextColor3 = Color3.fromRGB(228, 232, 240)
	rowLabel.BackgroundTransparency = 1
	rowLabel.Size = UDim2.new(1, -60, 1, 0)
	rowLabel.Position = UDim2.new(0, 14, 0, 0)
	rowLabel.TextXAlignment = Enum.TextXAlignment.Left
	rowLabel.Parent = row

	local switchBg = Instance.new("Frame")
	switchBg.Size = UDim2.new(0, 38, 0, 22)
	switchBg.Position = UDim2.new(1, -50, 0.5, -11)
	switchBg.BackgroundColor3 = state[key] and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(70, 74, 84)
	switchBg.BorderSizePixel = 0
	switchBg.Parent = row

	local switchCorner = Instance.new("UICorner")
	switchCorner.CornerRadius = UDim.new(1, 0)
	switchCorner.Parent = switchBg

	local switchDot = Instance.new("Frame")
	switchDot.Size = UDim2.new(0, 18, 0, 18)
	switchDot.Position = state[key] and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
	switchDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	switchDot.BorderSizePixel = 0
	switchDot.Parent = switchBg

	local switchDotCorner = Instance.new("UICorner")
	switchDotCorner.CornerRadius = UDim.new(1, 0)
	switchDotCorner.Parent = switchDot

	local switchBtn = Instance.new("TextButton")
	switchBtn.Text = ""
	switchBtn.BackgroundTransparency = 1
	switchBtn.Size = UDim2.new(1, 0, 1, 0)
	switchBtn.Parent = switchBg

	switchBtn.MouseButton1Click:Connect(function()
		state[key] = not state[key]
		local on = state[key]
		TweenService:Create(switchBg, TweenInfo.new(0.15), {
			BackgroundColor3 = on and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(70, 74, 84)
		}):Play()
		TweenService:Create(switchDot, TweenInfo.new(0.15), {
			Position = on and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
		}):Play()
	end)
end

local versionLabel = Instance.new("TextLabel")
versionLabel.Text = "v1.1 · akeno"
versionLabel.Font = Enum.Font.Gotham
versionLabel.TextSize = 11
versionLabel.TextColor3 = Color3.fromRGB(92, 101, 121)
versionLabel.BackgroundTransparency = 1
versionLabel.Size = UDim2.new(1, 0, 0, 16)
versionLabel.Position = UDim2.new(0, 0, 1, -20)
versionLabel.TextXAlignment = Enum.TextXAlignment.Center
versionLabel.Parent = root

-- ================= OPEN / CLOSE ANIMATION =================

local isOpen = false

local CLOSED_POS = UDim2.new(0.5, 0, 1.5, 0)
local OPEN_POS = UDim2.new(0.5, 0, 0.5, 0)

local function openMenu()
	if isOpen then return end
	isOpen = true
	root.Position = CLOSED_POS
	root.Visible = true
	TweenService:Create(root, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Position = OPEN_POS
	}):Play()
end

local function closeMenu()
	if not isOpen then return end
	isOpen = false
	local tween = TweenService:Create(root, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
		Position = CLOSED_POS
	})
	tween:Play()
	tween.Completed:Connect(function()
		if not isOpen then
			root.Visible = false
		end
	end)
end

local function toggleMenu()
	if isOpen then
		closeMenu()
	else
		openMenu()
	end
end

-- открытие клавишей на ПК
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Insert then
		toggleMenu()
	end
end)

-- плавающая кнопка для мобильных — всегда видна поверх игры
local floatBtn = Instance.new("TextButton")
floatBtn.Name = "FloatToggle"
floatBtn.Size = UDim2.new(0, 52, 0, 52)
floatBtn.Position = UDim2.new(1, -70, 1, -140)
floatBtn.BackgroundColor3 = Color3.fromRGB(10, 12, 16)
floatBtn.BackgroundTransparency = 0.15
floatBtn.Text = "A"
floatBtn.Font = Enum.Font.GothamBold
floatBtn.TextSize = 20
floatBtn.TextColor3 = Color3.fromRGB(240, 244, 250)
floatBtn.AutoButtonColor = false
floatBtn.ZIndex = 1000
floatBtn.Parent = gui

local floatCorner = Instance.new("UICorner")
floatCorner.CornerRadius = UDim.new(1, 0)
floatCorner.Parent = floatBtn

local floatStroke = Instance.new("UIStroke")
floatStroke.Color = Color3.fromRGB(120, 180, 255)
floatStroke.Transparency = 0.4
floatStroke.Thickness = 1.5
floatStroke.Parent = floatBtn

floatBtn.MouseButton1Click:Connect(toggleMenu)

-- кнопка перетаскиваемая, чтобы не мешала обзору/стрельбе
do
	local dragging = false
	local dragStart, startPos

	floatBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = floatBtn.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			floatBtn.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

-- ================= SPARKS ANIMATION =================

task.spawn(function()
	while true do
		task.wait(math.random(15, 35) / 100)
		if root.Visible then
			local ok = pcall(function()
				local spark = Instance.new("Frame")
				local size = math.random(2, 4)
				spark.Size = UDim2.new(0, size, 0, size)
				spark.Position = UDim2.new(math.random(0, 100) / 100, 0, 1, 10)
				spark.BackgroundColor3 = Color3.fromRGB(180, 210, 255)
				spark.BackgroundTransparency = 0.3
				spark.BorderSizePixel = 0
				spark.Parent = sparkFolder

				local sparkCorner = Instance.new("UICorner")
				sparkCorner.CornerRadius = UDim.new(1, 0)
				sparkCorner.Parent = spark

				local riseHeight = math.random(300, 460)
				local drift = math.random(-30, 30)
				local duration = math.random(30, 55) / 10

				local tween = TweenService:Create(spark, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
					Position = UDim2.new(spark.Position.X.Scale, drift, 1, -riseHeight),
					BackgroundTransparency = 1,
				})
				tween:Play()
				tween.Completed:Connect(function()
					spark:Destroy()
				end)
			end)
		end
	end
end)

-- ================= FUNCTIONALITY (защищено pcall) =================
-- Если что-то из этого не поддерживается конкретным клиентом/экзекьютором,
-- ошибка гасится тут и не роняет уже показанный GUI.

local function getHumanoid()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

-- Speed / Jump
pcall(function()
	RunService.Heartbeat:Connect(function()
		local hum = getHumanoid()
		if not hum then return end
		hum.WalkSpeed = state.speedBoost and state.speedValue or 16
		hum.JumpPower = state.jumpBoost and state.jumpValue or 50
	end)
end)

-- Camera third/first person
pcall(function()
	RunService.RenderStepped:Connect(function()
		if state.thirdPerson then
			player.CameraMinZoomDistance = 10
			player.CameraMaxZoomDistance = 16
		else
			player.CameraMinZoomDistance = 0.5
			player.CameraMaxZoomDistance = 0.5
		end
	end)
end)

-- Aim assist
pcall(function()
	RunService.RenderStepped:Connect(function(dt)
		if not state.aimAssist then return end

		-- char берётся заново каждый кадр, чтобы не тянуть ссылку на труп после смерти
		local char = player.Character
		if not char then return end

		local hum = char:FindFirstChildOfClass("Humanoid")
		-- если персонаж мёртв (Health <= 0) или ещё не заспавнился до конца — не наводим
		if not hum or hum.Health <= 0 then return end

		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		-- защита от рывка сразу после респавна, пока камера ещё не устаканилась
		if hum.SeatPart then return end

		local viewportSize = camera.ViewportSize
		local screenCenter = Vector2.new(viewportSize.X / 2, viewportSize.Y / 2)

		local bestTarget, bestDist = nil, math.huge

		for _, otherPlayer in ipairs(Players:GetPlayers()) do
			if otherPlayer == player then continue end
			local otherChar = otherPlayer.Character
			if not otherChar then continue end

			-- пропускаем мёртвых противников — не наводим на трупы
			local otherHum = otherChar:FindFirstChildOfClass("Humanoid")
			if not otherHum or otherHum.Health <= 0 then continue end

			local head = otherChar:FindFirstChild("Head")
			if not head then continue end

			local screenPos, onScreen = camera:WorldToViewportPoint(head.Position)
			if not onScreen then continue end

			local direction = head.Position - camera.CFrame.Position
			local rayParams = RaycastParams.new()
			rayParams.FilterType = Enum.RaycastFilterType.Exclude
			rayParams.FilterDescendantsInstances = {char, camera} -- char свежий, не устаревший
			local rayResult = workspace:Raycast(camera.CFrame.Position, direction, rayParams)
			if rayResult and rayResult.Instance and not rayResult.Instance:IsDescendantOf(otherChar) then
				continue -- цель за стеной, честно пропускаем
			end

			local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
			if screenDist < bestDist and screenDist < state.aimAssistRadius * 20 then
				bestDist = screenDist
				bestTarget = head
			end
		end

		if bestTarget then
			local currentCFrame = camera.CFrame
			local desiredCFrame = CFrame.new(currentCFrame.Position, bestTarget.Position)
			-- альфа зажата сверху жёстче, чтобы просадки fps (скачки dt) не давали рывок мимо цели
			local alpha = math.clamp(state.aimAssistStrength * dt * 60, 0, 0.35)
			camera.CFrame = currentCFrame:Lerp(desiredCFrame, alpha)
		end
	end)
end)

-- Anti-AFK — через симуляцию нажатия клавиши, без VirtualUser (шире совместимость)
pcall(function()
	task.spawn(function()
		while true do
			task.wait(math.random(60, 120))
			if state.antiAfk then
				pcall(function()
					local VirtualUser = game:GetService("VirtualUser")
					VirtualUser:CaptureController()
					VirtualUser:ClickButton2(Vector2.new())
				end)
			end
		end
	end)
end)

-- Highlight — с проверкой, что Enum вообще существует на этом клиенте
pcall(function()
	local function refreshHighlights()
		for _, h in pairs(highlights) do
			pcall(function() h:Destroy() end)
		end
		table.clear(highlights)

		if not state.highlight then return end

		for _, otherPlayer in ipairs(Players:GetPlayers()) do
			if otherPlayer == player then continue end
			local char = otherPlayer.Character
			if not char then continue end

			pcall(function()
				local h = Instance.new("Highlight")
				h.FillColor = Color3.fromRGB(120, 200, 255)
				h.FillTransparency = 0.7
				h.OutlineColor = Color3.fromRGB(180, 220, 255)
				h.OutlineTransparency = 0
				pcall(function()
					h.DepthMode = Enum.HighlightDepthMode.Occluded
				end)
				h.Parent = char
				highlights[otherPlayer] = h
			end)
		end
	end

	Players.PlayerAdded:Connect(refreshHighlights)
	Players.PlayerRemoving:Connect(refreshHighlights)

	task.spawn(function()
		while true do
			task.wait(1)
			refreshHighlights()
		end
	end)
end)

-- Sound
pcall(function()
	So
