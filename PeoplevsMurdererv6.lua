local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local lp = Players.LocalPlayer
local cam = Workspace.CurrentCamera

local function getGuiParent()
	local ok, customUi = pcall(function()
		return gethui and gethui()
	end)
	if ok and typeof(customUi) == "Instance" then
		return customUi
	end

	local okCore, coreUi = pcall(function()
		return game:GetService("CoreGui")
	end)
	if okCore and coreUi then
		local testOk = pcall(function()
			local f = Instance.new("Folder")
			f.Name = "__UiTest"
			f.Parent = coreUi
			f:Destroy()
		end)
		if testOk then
			return coreUi
		end
	end

	return lp:WaitForChild("PlayerGui")
end

local rootGui = getGuiParent()

if rootGui:FindFirstChild("SecretCoreGui") then
	rootGui.SecretCoreGui:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "SecretCoreGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = rootGui

local center: Vector3? = nil
local autoTp = false
local pMode = false
local step = 5
local steps = {1, 5, 15, 25}
local stepIdx = 2

-- Trạng thái camera P Mode: xoay (yaw/pitch) + khoảng cách zoom
local camYaw = 0
local camPitch = -0.35
local camDistance = 22
local minDistance, maxDistance = 6, 120
local rotatingCam = false
local lastPointerPos: Vector2? = nil

-- Khung viền 15x15 stud duy nhất (khớp trực tiếp với Auto TP & P Mode)
local anchor = Instance.new("Part")
anchor.Name = "SecretZone15Anchor"
anchor.Size = Vector3.new(15, 15, 15)
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.Transparency = 1
anchor.Parent = Workspace

local box = Instance.new("SelectionBox")
box.Name = "SecretZone15Box"
box.Adornee = anchor
box.Color3 = Color3.fromRGB(0, 229, 255)
box.LineThickness = 0.08
box.SurfaceColor3 = Color3.fromRGB(0, 229, 255)
box.SurfaceTransparency = 0.85
box.Visible = false
box.Parent = anchor

local function getHRP()
	local char = lp.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function getHum()
	local char = lp.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function refreshZone()
	if not center then
		box.Visible = false
		return
	end
	anchor.CFrame = CFrame.new(center)
	box.Visible = true
end

local function randomPosIn15x15(): Vector3
	local half = 7.5
	local rx = (math.random() * 2 - 1) * half
	local rz = (math.random() * 2 - 1) * half
	return Vector3.new(center.X + rx, center.Y + 2, center.Z + rz)
end

-- Khung GUI chính
local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(210, 206)
main.Position = UDim2.new(0.5, -105, 0.5, -103)
main.BackgroundColor3 = Color3.fromRGB(26, 26, 30)
main.BorderSizePixel = 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 7)

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 28)
top.BackgroundColor3 = Color3.fromRGB(38, 38, 44)
top.BorderSizePixel = 0
top.Parent = main
Instance.new("UICorner", top).CornerRadius = UDim.new(0, 7)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -34, 1, 0)
title.Position = UDim2.fromOffset(8, 0)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 10
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "Secret 15x15"
title.Parent = top

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.fromOffset(22, 22)
minBtn.Position = UDim2.new(1, -25, 0, 3)
minBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 12
minBtn.Text = "-"
minBtn.Parent = top
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 4)

do
	local dragging, startInput, startPos
	top.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, startInput, startPos = true, i.Position, main.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - startInput
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -28)
body.Position = UDim2.fromOffset(0, 28)
body.BackgroundTransparency = 1
body.Parent = main

local minimized = false
minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	main.Size = minimized and UDim2.fromOffset(210, 28) or UDim2.fromOffset(210, 206)
	minBtn.Text = minimized and "+" or "-"
end)

local function makeBtn(text, y, color)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -16, 0, 34)
	b.Position = UDim2.fromOffset(8, y)
	b.BackgroundColor3 = color
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 10
	b.Text = text
	b.Parent = body
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	return b
end

local btnSet = makeBtn("Tạo 1 Điểm TP (15x15)", 8, Color3.fromRGB(52, 152, 219))
local btnAuto = makeBtn("Auto TP (15x15): Tắt", 48, Color3.fromRGB(65, 70, 80))
local btnRespawn = makeBtn("Respawn", 88, Color3.fromRGB(46, 204, 113))
local btnP = makeBtn("P Mode: Tắt", 128, Color3.fromRGB(142, 68, 173))

-- Bảng chỉnh tâm 15x15 + xoay/zoom camera khi bật P Mode
local pPanel = Instance.new("Frame")
pPanel.Size = UDim2.fromOffset(210, 232)
pPanel.Position = UDim2.new(0.5, 115, 0.5, -116)
pPanel.BackgroundColor3 = Color3.fromRGB(26, 26, 30)
pPanel.Visible = false
pPanel.Parent = gui
Instance.new("UICorner", pPanel).CornerRadius = UDim.new(0, 7)

local pLabel = Instance.new("TextLabel")
pLabel.Size = UDim2.new(1, -16, 0, 18)
pLabel.Position = UDim2.fromOffset(8, 4)
pLabel.BackgroundTransparency = 1
pLabel.TextColor3 = Color3.fromRGB(0, 229, 255)
pLabel.Font = Enum.Font.GothamBold
pLabel.TextSize = 9
pLabel.TextXAlignment = Enum.TextXAlignment.Left
pLabel.Text = "P Mode • Tâm 15x15"
pLabel.Parent = pPanel

local function shift(v: Vector3)
	local hrp = getHRP()
	center = (center or (hrp and hrp.Position) or Vector3.zero) + v
	refreshZone()
end

local dirs = {
	{"Lên",    8,  24, Vector3.new(0, 1, 0)},
	{"Xuống", 75,  24, Vector3.new(0, -1, 0)},
	{"Trái",  142, 24, Vector3.new(-1, 0, 0)},
	{"Phải",   8,  64, Vector3.new(1, 0, 0)},
	{"Trước", 75,  64, Vector3.new(0, 0, -1)},
	{"Sau",   142, 64, Vector3.new(0, 0, 1)},
}

for _, d in ipairs(dirs) do
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(60, 32)
	b.Position = UDim2.fromOffset(d[2], d[3])
	b.BackgroundColor3 = Color3.fromRGB(52, 73, 94)
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 10
	b.Text = d[1]
	b.Parent = pPanel
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	b.MouseButton1Click:Connect(function()
		shift(d[4] * step)
	end)
end

local function makeCamCtrl(text, x, y, w, fn)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(w, 28)
	b.Position = UDim2.fromOffset(x, y)
	b.BackgroundColor3 = Color3.fromRGB(48, 44, 68)
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 10
	b.Text = text
	b.Parent = pPanel
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	b.MouseButton1Click:Connect(fn)
	return b
end

makeCamCtrl("⟲", 8, 106, 44, function()
	camYaw = camYaw - math.rad(15)
end)
makeCamCtrl("⟳", 58, 106, 44, function()
	camYaw = camYaw + math.rad(15)
end)
makeCamCtrl("Zoom +", 108, 106, 45, function()
	camDistance = math.clamp(camDistance - 6, minDistance, maxDistance)
end)
makeCamCtrl("Zoom -", 159, 106, 43, function()
	camDistance = math.clamp(camDistance + 6, minDistance, maxDistance)
end)

makeCamCtrl("Cam Lên", 8, 142, 94, function()
	camPitch = math.clamp(camPitch + math.rad(10), -1.35, 1.35)
end)
makeCamCtrl("Cam Xuống", 108, 142, 94, function()
	camPitch = math.clamp(camPitch - math.rad(10), -1.35, 1.35)
end)

local btnStep = Instance.new("TextButton")
btnStep.Size = UDim2.fromOffset(124, 28)
btnStep.Position = UDim2.fromOffset(8, 178)
btnStep.BackgroundColor3 = Color3.fromRGB(0, 150, 190)
btnStep.TextColor3 = Color3.fromRGB(255, 255, 255)
btnStep.Font = Enum.Font.GothamBold
btnStep.TextSize = 10
btnStep.Text = "Step: 5 stud"
btnStep.Parent = pPanel
Instance.new("UICorner", btnStep).CornerRadius = UDim.new(0, 5)
btnStep.MouseButton1Click:Connect(function()
	stepIdx = (stepIdx % #steps) + 1
	step = steps[stepIdx]
	btnStep.Text = "Step: " .. step .. " stud"
end)

local btnResetCenter = makeCamCtrl("Reset Tâm", 138, 178, 64, function()
	local hrp = getHRP()
	if hrp then
		center = hrp.Position
		refreshZone()
	end
end)
btnResetCenter.BackgroundColor3 = Color3.fromRGB(75, 85, 105)

-- Xoay & zoom camera bằng chuột/cảm ứng khi bật P Mode
UserInputService.InputBegan:Connect(function(input, processed)
	if not pMode or processed then return end
	if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.Touch then
		rotatingCam = true
		lastPointerPos = Vector2.new(input.Position.X, input.Position.Y)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not pMode then return end
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		camDistance = math.clamp(camDistance - input.Position.Z * 4, minDistance, maxDistance)
	elseif rotatingCam and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local curPos = Vector2.new(input.Position.X, input.Position.Y)
		if lastPointerPos then
			local delta = curPos - lastPointerPos
			camYaw = camYaw - delta.X * 0.008
			camPitch = math.clamp(camPitch - delta.Y * 0.008, -1.35, 1.35)
		end
		lastPointerPos = curPos
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.Touch then
		rotatingCam = false
		lastPointerPos = nil
	end
end)

btnSet.MouseButton1Click:Connect(function()
	local hrp = getHRP()
	if not hrp then return end
	center = hrp.Position
	refreshZone()
	btnSet.Text = "Đã Tạo 1 Điểm TP (15x15)"
end)

btnAuto.MouseButton1Click:Connect(function()
	if not center then return end
	autoTp = not autoTp
	btnAuto.Text = autoTp and "Auto TP (15x15): Bật" or "Auto TP (15x15): Tắt"
	btnAuto.BackgroundColor3 = autoTp and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(65, 70, 80)

	if autoTp then
		task.spawn(function()
			while autoTp and center do
				local hrp = getHRP()
				if hrp then
					hrp.CFrame = CFrame.new(randomPosIn15x15())
				end
				task.wait(0.25)
			end
		end)
	end
end)

local respawnBusy = false
btnRespawn.MouseButton1Click:Connect(function()
	if respawnBusy then return end
	respawnBusy = true

	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if hum then
		hum.Health = 0
		hum:ChangeState(Enum.HumanoidStateType.Dead)
	end
	if char then
		char:BreakJoints()
	end

	lp.CharacterAdded:Wait()
	respawnBusy = false
end)

btnP.MouseButton1Click:Connect(function()
	pMode = not pMode
	pPanel.Visible = pMode
	rotatingCam = false
	lastPointerPos = nil
	btnP.Text = pMode and "P Mode: Bật" or "P Mode: Tắt"
	btnP.BackgroundColor3 = pMode and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(142, 68, 173)

	if pMode then
		if not center then
			local hrp = getHRP()
			center = hrp and hrp.Position or Vector3.zero
			refreshZone()
		end
		cam.CameraType = Enum.CameraType.Scriptable
	else
		cam.CameraType = Enum.CameraType.Custom
		local hum = getHum()
		if hum then cam.CameraSubject = hum end
	end
end)

RunService.RenderStepped:Connect(function()
	if pMode and center then
		local rotCF = CFrame.fromOrientation(camPitch, camYaw, 0)
		local offset = rotCF.LookVector * -camDistance
		cam.CFrame = CFrame.lookAt(center + offset, center)
	end
end)
