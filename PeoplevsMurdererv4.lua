-- Author: Trung (Vo Nguyen Duc Trung)
-- Delta Mobile Full: 1 Point TP + Merged Auto TP & Respawn (center) + Free Orbit/Zoom P Mode

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer

local guiParent = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
pcall(function()
	local g = gethui and gethui()
	if g then
		guiParent = g
		return
	end
	if CoreGui then
		local test = Instance.new("Frame")
		test.Name = "GuiProbe"
		test.Parent = CoreGui
		test:Destroy()
		guiParent = CoreGui
	end
end)

-- Cau hinh
local RADIUS_SIZE = 50
local HALF_RADIUS = RADIUS_SIZE * 0.5
local NUDGE_STEP = 5
local AUTO_TP_DELAY = 0.08
local RESPAWN_DELAY = 2.0

local MIN_DIST = 6
local MAX_DIST = 140
local DEFAULT_DIST = 44

-- Trang thai
local savedCFrame = nil
local autoRespawnTpEnabled = false
local pModeEnabled = false
local respawning = false
local respawnToken = 0

-- Camera orbit/zoom cho P Mode
local camYaw = 0
local camPitch = -0.45
local camDist = DEFAULT_DIST
local lastTouchPos = nil
local lastPinchDist = nil
local isDraggingCam = false

local visualFolder = nil
local radiusBox = nil
local centerMarker = nil

-- Xoa GUI cu
local oldGui = guiParent and guiParent:FindFirstChild("TrungDeltaMobileGui")
if oldGui then
	oldGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TrungDeltaMobileGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function()
	if syn and syn.protect_gui then
		syn.protect_gui(screenGui)
	end
end)
screenGui.Parent = guiParent

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 224, 0, 198)
mainFrame.Position = UDim2.new(0, 12, 0.5, -99)
mainFrame.BackgroundColor3 = Color3.fromRGB(20, 26, 38)
mainFrame.BorderSizePixel = 0
mainFrame.Active = false
mainFrame.Draggable = false
mainFrame.ZIndex = 1
mainFrame.Parent = screenGui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", mainFrame)
stroke.Color = Color3.fromRGB(56, 189, 248)
stroke.Thickness = 1.5

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 24)
title.Position = UDim2.new(0, 8, 0, 6)
title.BackgroundTransparency = 1
title.Text = "Delta Mobile • Trung"
title.TextColor3 = Color3.fromRGB(235, 245, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 2
title.Parent = mainFrame

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -16, 0, 18)
statusLabel.Position = UDim2.new(0, 8, 0, 29)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Chua tao 1 diem TP"
statusLabel.TextColor3 = Color3.fromRGB(148, 163, 184)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 11
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.ZIndex = 2
statusLabel.Parent = mainFrame

local function makeButton(text, yPos, color)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -16, 0, 34)
	btn.Position = UDim2.new(0, 8, 0, yPos)
	btn.BackgroundColor3 = color
	btn.BorderSizePixel = 0
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.Active = true
	btn.AutoButtonColor = true
	btn.ZIndex = 5
	btn.Parent = mainFrame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	return btn
end

local setPointBtn = makeButton("Tao 1 Diem TP", 52, Color3.fromRGB(37, 99, 235))
local comboBtn = makeButton("Auto TP + Respawn: OFF", 92, Color3.fromRGB(51, 65, 85))
local pModeBtn = makeButton("P Mode (Xoay/Zoom): OFF", 132, Color3.fromRGB(71, 85, 105))

local coordLabel = Instance.new("TextLabel")
coordLabel.Size = UDim2.new(1, -16, 0, 20)
coordLabel.Position = UDim2.new(0, 8, 0, 172)
coordLabel.BackgroundTransparency = 1
coordLabel.Text = "X: - | Y: - | Z: -"
coordLabel.TextColor3 = Color3.fromRGB(148, 163, 184)
coordLabel.Font = Enum.Font.Code
coordLabel.TextSize = 11
coordLabel.ZIndex = 2
coordLabel.Parent = mainFrame

-- Bang P Mode
local pPanel = Instance.new("Frame")
pPanel.Size = UDim2.new(0, 210, 0, 176)
pPanel.Position = UDim2.new(0, 244, 0.5, -88)
pPanel.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
pPanel.BorderSizePixel = 0
pPanel.Visible = false
pPanel.Active = false
pPanel.Draggable = false
pPanel.ZIndex = 1
pPanel.Parent = screenGui

Instance.new("UICorner", pPanel).CornerRadius = UDim.new(0, 10)
local pStroke = Instance.new("UIStroke", pPanel)
pStroke.Color = Color3.fromRGB(34, 197, 94)
pStroke.Thickness = 1.5

local function makeNudge(text, x, y, delta)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 62, 0, 36)
	b.Position = UDim2.new(0, x, 0, y)
	b.BackgroundColor3 = Color3.fromRGB(30, 58, 95)
	b.BorderSizePixel = 0
	b.Text = text
	b.TextColor3 = Color3.fromRGB(224, 242, 254)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.Active = true
	b.AutoButtonColor = true
	b.ZIndex = 5
	b.Parent = pPanel
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)

	b.Activated:Connect(function()
		if not savedCFrame then return end
		savedCFrame = CFrame.new(savedCFrame.Position + delta) * savedCFrame.Rotation
		updateVisuals()
		updateCoord()
		applyOrbitCamera()
	end)
end

makeNudge("Truoc", 74, 8, Vector3.new(0, 0, -NUDGE_STEP))
makeNudge("Sau", 74, 88, Vector3.new(0, 0, NUDGE_STEP))
makeNudge("Trai", 8, 48, Vector3.new(-NUDGE_STEP, 0, 0))
makeNudge("Phai", 140, 48, Vector3.new(NUDGE_STEP, 0, 0))
makeNudge("Len", 8, 88, Vector3.new(0, NUDGE_STEP, 0))
makeNudge("Xuong", 140, 88, Vector3.new(0, -NUDGE_STEP, 0))

local zoomInBtn = makeNudge("Zoom +", 8, 132, Vector3.zero)
zoomInBtn.Size = UDim2.new(0, 94, 0, 34)
zoomInBtn.Activated:Connect(function()
	camDist = math.clamp(camDist - 8, MIN_DIST, MAX_DIST)
	applyOrbitCamera()
end)

local zoomOutBtn = makeNudge("Zoom -", 108, 132, Vector3.zero)
zoomOutBtn.Size = UDim2.new(0, 94, 0, 34)
zoomOutBtn.Activated:Connect(function()
	camDist = math.clamp(camDist + 8, MIN_DIST, MAX_DIST)
	applyOrbitCamera()
end)

local pCenterLbl = Instance.new("TextLabel")
pCenterLbl.Size = UDim2.new(0, 56, 0, 36)
pCenterLbl.Position = UDim2.new(0, 77, 0, 48)
pCenterLbl.BackgroundTransparency = 1
pCenterLbl.Text = "50x50"
pCenterLbl.TextColor3 = Color3.fromRGB(134, 239, 172)
pCenterLbl.Font = Enum.Font.GothamBold
pCenterLbl.TextSize = 12
pCenterLbl.ZIndex = 2
pCenterLbl.Parent = pPanel

-- Khung 50x50 stud
local function ensureVisuals()
	if visualFolder and visualFolder.Parent then return end
	visualFolder = Instance.new("Folder")
	visualFolder.Name = "TrungDeltaRadius50"
	visualFolder.Parent = workspace

	radiusBox = Instance.new("Part")
	radiusBox.Size = Vector3.new(RADIUS_SIZE, RADIUS_SIZE, RADIUS_SIZE)
	radiusBox.Anchored = true
	radiusBox.CanCollide = false
	radiusBox.CanQuery = false
	radiusBox.CanTouch = false
	radiusBox.Material = Enum.Material.ForceField
	radiusBox.Color = Color3.fromRGB(56, 189, 248)
	radiusBox.Transparency = 0.78
	radiusBox.Parent = visualFolder

	local sel = Instance.new("SelectionBox")
	sel.Adornee = radiusBox
	sel.Color3 = Color3.fromRGB(56, 189, 248)
	sel.LineThickness = 0.08
	sel.Parent = radiusBox

	centerMarker = Instance.new("Part")
	centerMarker.Shape = Enum.PartType.Ball
	centerMarker.Size = Vector3.new(1.5, 1.5, 1.5)
	centerMarker.Anchored = true
	centerMarker.CanCollide = false
	centerMarker.Material = Enum.Material.Neon
	centerMarker.Color = Color3.fromRGB(34, 197, 94)
	centerMarker.Parent = visualFolder
end

function updateVisuals()
	if not savedCFrame then return end
	ensureVisuals()
	radiusBox.CFrame = savedCFrame
	centerMarker.CFrame = savedCFrame
end

function updateCoord()
	if not savedCFrame then
		coordLabel.Text = "X: - | Y: - | Z: -"
		return
	end
	local p = savedCFrame.Position
	coordLabel.Text = string.format("X: %.0f | Y: %.0f | Z: %.0f", p.X, p.Y, p.Z)
end

function applyOrbitCamera()
	if not pModeEnabled or not savedCFrame then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	cam.CameraType = Enum.CameraType.Scriptable

	local center = savedCFrame.Position
	local rot = CFrame.fromEulerAnglesYXZ(camPitch, camYaw, 0)
	local camPos = center + (rot.LookVector * -camDist)
	cam.CFrame = CFrame.lookAt(camPos, center)
end

local function setPMode(on)
	if on and not savedCFrame then
		statusLabel.Text = "Tao 1 diem TP truoc!"
		return
	end
	pModeEnabled = on
	pPanel.Visible = on
	lastTouchPos = nil
	lastPinchDist = nil

	if on then
		pModeBtn.Text = "P Mode (Xoay/Zoom): ON"
		pModeBtn.BackgroundColor3 = Color3.fromRGB(2, 132, 199)
		camDist = DEFAULT_DIST
		applyOrbitCamera()
	else
		pModeBtn.Text = "P Mode (Xoay/Zoom): OFF"
		pModeBtn.BackgroundColor3 = Color3.fromRGB(71, 85, 105)
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then cam.CameraSubject = hum end
		end
	end
end

-- Xoay & zoom cam bang cam ung tren mobile
UserInputService.TouchStarted:Connect(function(input, gpe)
	if gpe or not pModeEnabled then return end
	lastTouchPos = input.Position
end)

UserInputService.TouchMoved:Connect(function(input, gpe)
	if gpe or not pModeEnabled or not savedCFrame then return end
	local touches = UserInputService:GetTouches()
	if #touches >= 2 then
		local d = (touches[1].Position - touches[2].Position).Magnitude
		if lastPinchDist then
			local delta = lastPinchDist - d
			camDist = math.clamp(camDist + delta * 0.12, MIN_DIST, MAX_DIST)
		end
		lastPinchDist = d
		applyOrbitCamera()
		return
	end
	lastPinchDist = nil

	if lastTouchPos then
		local delta = input.Position - lastTouchPos
		camYaw = camYaw - delta.X * 0.008
		camPitch = math.clamp(camPitch - delta.Y * 0.008, -1.45, 1.45)
		applyOrbitCamera()
	end
	lastTouchPos = input.Position
end)

UserInputService.TouchEnded:Connect(function()
	lastTouchPos = nil
	lastPinchDist = nil
end)

-- Ho tro chuot/con lan neu test tren PC
UserInputService.InputChanged:Connect(function(input, gpe)
	if gpe or not pModeEnabled or not savedCFrame then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement and isDraggingCam then
		camYaw = camYaw - input.Delta.X * 0.007
		camPitch = math.clamp(camPitch - input.Delta.Y * 0.007, -1.45, 1.45)
		applyOrbitCamera()
	elseif input.UserInputType == Enum.UserInputType.MouseWheel then
		camDist = math.clamp(camDist - input.Position.Z * 6, MIN_DIST, MAX_DIST)
		applyOrbitCamera()
	end
end)

UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		isDraggingCam = true
	elseif input.KeyCode == Enum.KeyCode.P then
		setPMode(not pModeEnabled)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		isDraggingCam = false
	end
end)

local function getRadiusTargetCFrame()
	local ox = math.random(-HALF_RADIUS, HALF_RADIUS)
	local oz = math.random(-HALF_RADIUS, HALF_RADIUS)
	return CFrame.new(savedCFrame.Position + Vector3.new(ox, 2, oz)) * savedCFrame.Rotation
end

local function tpRootNow(cf)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = cf
	end
end

local function pullCharacterToRadius(char, token)
	if not savedCFrame or not char then return end
	local root = char:WaitForChild("HumanoidRootPart", 6)
	if not root or not savedCFrame then return end
	local target = getRadiusTargetCFrame()
	for _ = 1, 6 do
		if not autoRespawnTpEnabled or token ~= respawnToken or not root.Parent then
			break
		end
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = target
		RunService.Heartbeat:Wait()
	end
end

local function triggerFastRespawnAndTp()
	if not savedCFrame or not autoRespawnTpEnabled or respawning then return end
	respawning = true
	respawnToken += 1
	local myToken = respawnToken
	statusLabel.Text = "Dang respawn -> 50x50..."

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		hum.Health = 0
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Dead) end)
	end
	if char then
		pcall(function() char:BreakJoints() end)
	end

	task.spawn(function()
		local newChar = nil
		local waited = 0
		while waited < 6 and autoRespawnTpEnabled and myToken == respawnToken do
			local current = player.Character
			if current and current ~= char and current:FindFirstChild("HumanoidRootPart") then
				newChar = current
				break
			end
			waited += RunService.Heartbeat:Wait()
		end

		if newChar and autoRespawnTpEnabled and myToken == respawnToken then
			pullCharacterToRadius(newChar, myToken)
		end

		if myToken == respawnToken then
			respawning = false
			if autoRespawnTpEnabled then
				statusLabel.Text = "Auto TP + Respawn dang chay"
			end
		end
	end)
end

-- Vong lap gop Auto TP & Auto Respawn
task.spawn(function()
	local lastRespawnTick = os.clock()
	while true do
		task.wait(AUTO_TP_DELAY)
		if autoRespawnTpEnabled and savedCFrame then
			if not respawning then
				local char = player.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					tpRootNow(savedCFrame)
				end
				if (os.clock() - lastRespawnTick) >= RESPAWN_DELAY then
					lastRespawnTick = os.clock()
					triggerFastRespawnAndTp()
				end
			else
				lastRespawnTick = os.clock()
			end
		else
			lastRespawnTick = os.clock()
		end
	end
end)

setPointBtn.Activated:Connect(function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	savedCFrame = root.CFrame
	updateVisuals()
	updateCoord()
	statusLabel.Text = "Da luu 1 diem TP (50x50)"
end)

comboBtn.Activated:Connect(function()
	if not savedCFrame then
		statusLabel.Text = "Can tao diem TP truoc!"
		return
	end
	autoRespawnTpEnabled = not autoRespawnTpEnabled
	respawnToken += 1
	respawning = false
	if autoRespawnTpEnabled then
		comboBtn.Text = "Auto TP + Respawn: ON"
		comboBtn.BackgroundColor3 = Color3.fromRGB(22, 163, 74)
		statusLabel.Text = "Auto TP + Respawn dang chay"
		triggerFastRespawnAndTp()
	else
		comboBtn.Text = "Auto TP + Respawn: OFF"
		comboBtn.BackgroundColor3 = Color3.fromRGB(51, 65, 85)
		statusLabel.Text = "Da tat Auto TP + Respawn"
	end
end)

pModeBtn.Activated:Connect(function()
	setPMode(not pModeEnabled)
end)

player.CharacterAdded:Connect(function(char)
	if not autoRespawnTpEnabled or not savedCFrame then return end
	local myToken = respawnToken
	task.spawn(function()
		pullCharacterToRadius(char, myToken)
	end)
end)
