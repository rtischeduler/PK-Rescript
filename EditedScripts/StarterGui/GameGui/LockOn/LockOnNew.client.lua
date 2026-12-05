local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local lockOnFolder = script.Parent
local gameGui = lockOnFolder.Parent
local target = lockOnFolder:WaitForChild("Target")
local mode = target:WaitForChild("Mode")
local labelOne = lockOnFolder:WaitForChild("LabelOne")
local labelTwo = lockOnFolder:WaitForChild("LabelTwo")

local KeybindConfig = require(game.ReplicatedStorage.KeybindConfig)

local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local rootPart = character:WaitForChild("HumanoidRootPart")

local currentHover = nil

camera.CameraType = Enum.CameraType.Custom
camera.CameraSubject = humanoid
humanoid.CameraOffset = Vector3.new(0, 0, 0)

local function stunValue(name)
	return character.Aspects.Stun[name].Value
end

local function tweenFieldOfView(fieldOfView)
	TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3), {FieldOfView = fieldOfView}):Play()
end

local function tweenLabels(transparency)
	TweenService:Create(labelOne, TweenInfo.new(0.15), {BackgroundTransparency = transparency}):Play()
	TweenService:Create(labelTwo, TweenInfo.new(0.15), {BackgroundTransparency = transparency}):Play()
end

local function stepFadeLabels()
	repeat
		task.wait(0.01)
		labelOne.BackgroundTransparency = labelOne.BackgroundTransparency + 0.15
		labelTwo.BackgroundTransparency = labelTwo.BackgroundTransparency + 0.15
	until labelTwo.BackgroundTransparency >= 1
end

local function applyCameraType()
	if mode.Value == "Third" then
		camera.CameraType = Enum.CameraType.Custom
	else
		camera.CameraType = Enum.CameraType.Scriptable
	end
end

local function canLockOn()
	if target.Value ~= nil or not currentHover or not currentHover.Parent then
		return false
	end
	if currentHover == character or currentHover.Parent == character or currentHover.Parent.Parent == character then
		return false
	end
	return UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter
end

local function lockOn()
	target.Value = currentHover
	applyCameraType()
	tweenFieldOfView(50)
	tweenLabels(0)
end

local function quickUnlock()
	target.Value = nil
	tweenFieldOfView(60)
	tweenLabels(1)
end

local function unlock()
	target.Value = nil
	tweenFieldOfView(60)
	stepFadeLabels()
end

local function toggleFromButton()
	if canLockOn() then
		lockOn()
	else
		unlock()
	end
end

local function connectHover(detector, delayOnTouch)
	detector.MouseHoverEnter:Connect(function()
		local model = detector.Parent
		local part = model:FindFirstChild("HumanoidRootPart")
		if part and currentHover ~= part and model ~= character then
			currentHover = part
		end
	end)

	detector.MouseHoverLeave:Connect(function()
		local model = detector.Parent
		local function isStillHovered()
			return currentHover ~= nil and currentHover == model:FindFirstChild("HumanoidRootPart") and model ~= character
		end
		if isStillHovered() then
			if delayOnTouch and UserInputService.TouchEnabled then
				task.wait(3)
				if isStillHovered() then
					currentHover = nil
				end
			else
				currentHover = nil
			end
		end
	end)
end

for _, descendant in ipairs(workspace:GetDescendants()) do
	if descendant.Name == "LockOnClick" then
		connectHover(descendant, true)
	end
end

workspace.ChildAdded:Connect(function(child)
	if child:IsA("Model") then
		local detector = child:WaitForChild("LockOnClick", 30)
		if detector then
			connectHover(detector, false)
		end
	end
end)

player:GetMouse().Button2Down:Connect(function()
	if target.Value then
		quickUnlock()
	end
end)

task.spawn(function()
	local button = gameGui:WaitForChild("Character")
		:WaitForChild("Cooldowns")
		:WaitForChild("Mobile")
		:WaitForChild("Aspects")
		:WaitForChild("LockOn")
		:WaitForChild("Button")
	button.MouseButton1Down:Connect(toggleFromButton)
end)

UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.DPadRight then
		mode.Value = "Third"
		toggleFromButton()
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end

	if input.KeyCode == KeybindConfig.LockOnSwap then
		if mode.Value == "Third" then
			mode.Value = "Side"
		else
			mode.Value = "Third"
		end
	end

	if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
		if target.Value then
			quickUnlock()
		end
	end

	if input.KeyCode == KeybindConfig.LockOn then
		if target.Value then
			unlock()
		elseif canLockOn() then
			lockOn()
		end
	end
end)

mode.Changed:Connect(function()
	if target.Value then
		applyCameraType()
	end
end)

target.Changed:Connect(function()
	if target.Value == nil then
		humanoid.CameraOffset = Vector3.new(0, rootPart.Size.Y * 0.75, 0)
		humanoid.AutoRotate = false
	end

	task.wait(0.15)

	if target.Value == nil then
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid
		humanoid.CameraOffset = Vector3.new(0, 0, 0)
		if not stunValue("Stunned") and not stunValue("Grabbed") and not stunValue("Knockdown") then
			if not gameGui.Control.Values.Actions.DoingSomething.Value and humanoid.WalkSpeed > 0 then
				humanoid.AutoRotate = true
			end
		end
	end
end)

humanoid.Died:Connect(function()
	target.Value = nil
	stepFadeLabels()
end)

local function canTurnCharacter()
	return not rootPart.Anchored
		and not stunValue("Knockdown")
		and not stunValue("Stunned")
		and not stunValue("Grabbed")
		and not rootPart:FindFirstChildOfClass("BodyVelocity")
end

local function faceTarget(cameraOffset)
	humanoid.AutoRotate = false
	humanoid.CameraOffset = cameraOffset
	local targetPosition = target.Value.Position
	local lookAt = Vector3.new(targetPosition.X, rootPart.Position.Y, targetPosition.Z)
	rootPart.CFrame = rootPart.CFrame:Lerp(CFrame.new(rootPart.Position, lookAt), 1)
end

local function updateThird()
	if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		if not gameGui.UIFunctions.FireFunctions.CooldownsTime.ScreenShaking.Value then
			if stunValue("Grabbed") then
				camera.CFrame = rootPart.CFrame
			else
				camera.CFrame = CFrame.new(camera.CFrame.Position, target.Value.Position)
			end
		end
	end

	if target.Value and canTurnCharacter() then
		faceTarget(Vector3.new(rootPart.Size.Y, rootPart.Size.Y / 2, 0))
	end
end

local function updateSide()
	if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		local position = rootPart.Position
		local targetPosition = target.Value.Position
		local anchor = CFrame.new(position, Vector3.new(targetPosition.X, position.Y, targetPosition.Z))
		local distance = (position - targetPosition).Magnitude
		local middle = anchor * CFrame.new(0, 0, distance * -0.5)
		local side = middle * CFrame.new(80 + distance * 0.75, 5 + distance * 0.085, 0)
		workspace.CurrentCamera.CFrame = CFrame.new(side.Position, Vector3.new(middle.Position.X, side.Position.Y, middle.Position.Z))
	end

	if target.Value and canTurnCharacter() then
		faceTarget(Vector3.new(0, 0, 0))
	end
end

RunService.Stepped:Connect(function()
	if not target.Value then
		return
	end
	if mode.Value == "Third" then
		updateThird()
	elseif mode.Value == "Side" then
		updateSide()
	end
end)
