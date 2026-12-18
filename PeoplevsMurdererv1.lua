-- Author: Trung (Vo Nguyen Duc Trung)
-- Delta Mobile: 1 Point TP + Merged Auto TP & Fast Respawn (50x50 stud) + P Mode Camera Lock

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = (cloneref and cloneref(game:GetService("CoreGui"))) or game:GetService("CoreGui")

local player = Players.LocalPlayer

local function getGuiParent()
	local ok, ui = pcall(function()
		return gethui and gethui()
	end)
	if ok and ui then
		return ui
	end
	if CoreGui then
		return CoreGui
	end
	return player:WaitForChild("PlayerGui")
end

local guiParent = getGuiParent()

-- Cau hinh
local RADIUS_SIZE = 50
local HALF_RADIUS = RADIUS_SIZE * 0.5
local NUDGE_STEP = 5
local AUTO_TP_DELAY = 0.05

-- Trang thai
local savedCFrame = nil
local autoRespawnTpEnabled = false
local pModeEnabled = false
local respawning = false
local pCamConn = nil

local visualFolder = nil
local radiusBox = nil
local centerMarker = nil

-- Xoa GUI cu
local oldGui = guiParent:FindFirstChild("TrungDeltaMobileGui")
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
mainFrame.Active = true
mainFrame.Draggable = true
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
	btn.Parent = mainFrame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	return btn
end

local setPointBtn = makeButton("Tao 1 Diem TP", 52, Color3.fromRGB(37, 99, 235))
local comboBtn = makeButton("Auto TP + Respawn: OFF", 92, Color3.fromRGB(51, 65, 85))
local pModeBtn = makeButton("P Mode (Cam Tam): OFF", 132, Color3.fromRGB(71, 85, 105))

local coordLabel = Instance.new("TextLabel")
coordLabel.Size = UDim2.new(1, -16, 0, 20)
coordLabel.Position = UDim2.new(0, 8, 0, 172)
coordLabel.BackgroundTransparency = 1
coordLabel.Text = "X: - | Y: - | Z: -"
coordLabel.TextColor3 = Color3.fromRGB(148, 163, 184)
coordLabel.Font = Enum.Font.Code
coordLabel.TextSize = 11
coordLabel.Parent = mainFrame

-- Bang P Mode (nut to de bam tren mobile)
local pPanel = Instance.new("Frame")
pPanel.Size = UDim2.new(0, 210, 0, 138)
pPanel.Position = UDim2.new(0, 244, 0.5, -69)
pPanel.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
pPanel.BorderSizePixel = 0
pPanel.Visible = false
pPanel.Active = true
pPanel.Draggable = true
pPanel.Parent = screenGui

Instance.new("UICorner", pPanel).CornerRadius = UDim.new(0, 10)
local pStroke = Instance.new("UIStroke", pPanel)
pStroke.Color = Color3.fromRGB(34, 197, 94)
pStroke.Thickness = 1.5

local function makeNudge(text, x, y, delta)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 62, 0, 38)
	b.Position = UDim2.new(0, x, 0, y)
	b.BackgroundColor3 = Color3.fromRGB(30, 58, 95)
	b.BorderSizePixel = 0
	b.Text = text
	b.TextColor3 = Color3.fromRGB(224, 242, 254)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.Parent = pPanel
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)

	b.MouseButton1Click:Connect(function()
		if not savedCFrame then return end
		savedCFrame = CFrame.new(savedCFrame.Position + delta) * savedCFrame.Rotation
		updateVisuals()
		updateCoord()
	end)
end

makeNudge("Truoc", 74, 8, Vector3.new(0, 0, -NUDGE_STEP))
makeNudge("Sau", 74, 92, Vector3.new(0, 0, NUDGE_STEP))
makeNudge("Trai", 8, 50, Vector3.new(-NUDGE_STEP, 0, 0))
makeNudge("Phai", 140, 50, Vector3.new(NUDGE_STEP, 0, 0))
makeNudge("Len", 8, 92, Vector3.new(0, NUDGE_STEP, 0))
makeNudge("Xuong", 140, 92, Vector3.new(0, -NUDGE_STEP, 0))

local pCenterLbl = Instance.new("TextLabel")
pCenterLbl.Size = UDim2.new(0, 56, 0, 38)
pCenterLbl.Position = UDim2.new(0, 77, 0, 50)
pCenterLbl.BackgroundTransparency = 1
pCenterLbl.Text = "50x50"
pCenterLbl.TextColor3 = Color3.fromRGB(134, 239, 172)
pCenterLbl.Font = Enum.Font.GothamBold
pCenterLbl.TextSize = 12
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

local function focusCameraCenter()
	if not savedCFrame then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	cam.CameraType = Enum.CameraType.Scriptable
	local center = savedCFrame.Position
	cam.CFrame = CFrame.lookAt(center + Vector3.new(0, 26, 36), center)
end

local function setPMode(on)
	if on and not savedCFrame then
		statusLabel.Text = "Tao 1 diem TP truoc!"
		return
	end
	pModeEnabled = on
	pPanel.Visible = on

	if pCamConn then
		pCamConn:Disconnect()
		pCamConn = nil
	end

	if on then
		pModeBtn.Text = "P Mode (Cam Tam): ON"
		pModeBtn.BackgroundColor3 = Color3.fromRGB(2, 132, 199)
		focusCameraCenter()
		pCamConn = RunService.RenderStepped:Connect(function()
			if pModeEnabled and savedCFrame then
				focusCameraCenter()
			end
		end)
	else
		pModeBtn.Text = "P Mode (Cam Tam): OFF"
		pModeBtn.BackgroundColor3 = Color3.fromRGB(71, 85, 105)
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then cam.CameraSubject = hum end
		end
	end
end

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

local function triggerFastRespawnAndTp()
	if not savedCFrame or respawning then return end
	respawning = true
	statusLabel.Text = "Dang respawn -> 50x50..."

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Health = 0
		hum:ChangeState(Enum.HumanoidStateType.Dead)
	end
	if char then
		char:BreakJoints()
	end

	task.spawn(function()
		local newChar = player.CharacterAdded:Wait()
		local root = newChar:WaitForChild("HumanoidRootPart", 5)
		if root and savedCFrame then
			local target = getRadiusTargetCFrame()
			for _ = 1, 8 do
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = target
				RunService.Heartbeat:Wait()
			end
		end
		respawning = false
		if autoRespawnTpEnabled then
			statusLabel.Text = "Auto TP + Respawn dang chay"
		end
	end)
end

setPointBtn.MouseButton1Click:Connect(function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	savedCFrame = root.CFrame
	updateVisuals()
	updateCoord()
	statusLabel.Text = "Da luu 1 diem TP (50x50)"
end)

comboBtn.MouseButton1Click:Connect(function()
	if not savedCFrame then
		statusLabel.Text = "Can tao diem TP truoc!"
		return
	end
	autoRespawnTpEnabled = not autoRespawnTpEnabled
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

pModeBtn.MouseButton1Click:Connect(function()
	setPMode(not pModeEnabled)
end)

UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == Enum.KeyCode.P then
		setPMode(not pModeEnabled)
	end
end)

player.CharacterAdded:Connect(function(char)
	if not autoRespawnTpEnabled or not savedCFrame then return end
	local root = char:WaitForChild("HumanoidRootPart", 5)
	if root then
		local target = getRadiusTargetCFrame()
		for _ = 1, 8 do
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = target
			RunService.Heartbeat:Wait()
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(AUTO_TP_DELAY)
		if autoRespawnTpEnabled and savedCFrame and not respawning then
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				tpRootNow(savedCFrame)
			end
		end
	end
end)
