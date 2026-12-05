local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local wave = script.Parent

-- Find reference size parts
local startSizePart = wave:FindFirstChild("StartSize")
local finalSizePart = wave:FindFirstChild("FinalSize")

if not startSizePart or not finalSizePart then
    warn("DeathWave Tween: StartSize or FinalSize part not found")
    return
end

local startSize = startSizePart.Size
local finalSize = finalSizePart.Size

-- Destroy reference parts (not needed at runtime)
startSizePart:Destroy()
finalSizePart:Destroy()

-- Break existing WeldConstraints on the wave
-- (the DeathWaveWeld added by the spawn code is a regular Weld, not a WeldConstraint, so it survives)
for _, child in ipairs(wave:GetChildren()) do
    if child:IsA("WeldConstraint") then
        child:Destroy()
    end
end

-- Start invisible at small size
wave.Transparency = 1
wave.Size = startSize

-- Timing
local growTime = 0.5
local fadeInTime = 0.1
local fadeOutTime = 0.5
local particleDuration = 0.3
local craterFadeDelay = 1.0
local craterFadeTime = 0.5
local maxLifetime = 3

-- Failsafe cleanup
Debris:AddItem(wave, maxLifetime)

-- Enable Stomp particle emitters
for _, child in ipairs(wave:GetChildren()) do
    if child:IsA("ParticleEmitter") then
        child.Enabled = true
    end
end

-- Disable particles after a short burst
task.delay(particleDuration, function()
    for _, child in ipairs(wave:GetChildren()) do
        if child:IsA("ParticleEmitter") then
            child.Enabled = false
        end
    end
end)

local crater = wave:FindFirstChild("Crater")
if crater then
    local parts = {}
    if crater:IsA("BasePart") then
        table.insert(parts, crater)
    end
    for _, desc in ipairs(crater:GetDescendants()) do
        if desc:IsA("BasePart") then
            table.insert(parts, desc)
        end
    end
    for _, desc in ipairs(wave:GetDescendants()) do
        if desc.Name ~= "DeathWaveWeld" and (desc:IsA("JointInstance") or desc:IsA("WeldConstraint")) then
            desc:Destroy()
        end
    end

    local character = wave.Parent
    crater.Parent = workspace

    local center = Vector3.zero
    local lowest, highest = math.huge, -math.huge
    for _, part in ipairs(parts) do
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.AssemblyLinearVelocity = Vector3.zero
        part.AssemblyAngularVelocity = Vector3.zero
        center += part.Position
        local half = part.Size.Y / 2
        lowest = math.min(lowest, part.Position.Y - half)
        highest = math.max(highest, part.Position.Y + half)
    end

    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    if #parts > 0 and rootPart then
        center /= #parts
        local ignored = { wave, crater, character }
        for _, model in ipairs(workspace:GetChildren()) do
            if model:FindFirstChildOfClass("Humanoid") then
                table.insert(ignored, model)
            end
        end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local origin = Vector3.new(wave.Position.X, rootPart.Position.Y, wave.Position.Z)
        local hit
        for _ = 1, 10 do
            params.FilterDescendantsInstances = ignored
            hit = workspace:Raycast(origin, Vector3.new(0, -1000, 0), params)
            if not hit or hit.Instance:IsA("Terrain") or hit.Instance.Transparency < 1 then
                break
            end
            table.insert(ignored, hit.Instance)
        end
        if hit then
            local height = highest - lowest
            local offset = Vector3.new(
                origin.X - center.X,
                hit.Position.Y - (lowest + height * 0.25),
                origin.Z - center.Z
            )
            for _, part in ipairs(parts) do
                part.CFrame += offset
            end
        end
    end

    for _, part in ipairs(parts) do
        part.Transparency = 0
    end

    task.delay(9, function()
        for _, part in ipairs(parts) do
            if part.Parent then
                TweenService:Create(part, TweenInfo.new(1), { Transparency = 1 }):Play()
            end
        end
    end)
    Debris:AddItem(crater, 10)
end

-- Grow the wave mesh and fade in
local growTween = TweenService:Create(wave,
    TweenInfo.new(growTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
    { Size = finalSize }
)
local fadeInTween = TweenService:Create(wave,
    TweenInfo.new(fadeInTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
    { Transparency = 0.3 }
)

growTween.Completed:Connect(function()
    if not wave or not wave.Parent then return end
    local fadeOutTween = TweenService:Create(wave,
        TweenInfo.new(fadeOutTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
        { Transparency = 1 }
    )
    fadeOutTween:Play()
end)

growTween:Play()
fadeInTween:Play()