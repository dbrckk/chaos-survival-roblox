-- Result grading belongs to the camera actually viewing the completed
-- arena, not Lighting (which would also affect the lobby).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local VfxQuality = require(Shared.VfxQuality)
local DisasterAftermathTone = require(Shared.DisasterAftermathTone)
local VisualTheme = require(Shared.VisualTheme)
local RoundSnapshotOrder = require(Shared.RoundSnapshotOrder)

local player = Players.LocalPlayer
local touchDevice = UserInputService.TouchEnabled
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local lastState
local active

local neutral = {
    TintColor = Color3.new(1, 1, 1),
    Contrast = 0,
    Saturation = 0,
}

local function stop()
    local previous = active
    if not previous then return end
    active = nil
    if previous.tween then previous.tween:Cancel() end
    for _, connection in ipairs(previous.connections) do connection:Disconnect() end
    previous.effect:Destroy()
end

local function arenaFor(arenaId)
    local map = workspace:FindFirstChild("GeneratedMap")
    local arena = map and map:FindFirstChild("Arena")
    local base = arena and arena:FindFirstChild("Base")
    if type(arenaId) == "string" and arena and arena:GetAttribute("VariantId") == arenaId
        and base and base:IsA("BasePart") then
        return base
    end
    return nil
end

local function cameraInside(camera, base)
    local p, size = base.CFrame:PointToObjectSpace(camera.CFrame.Position), base.Size
    return DisasterAftermathTone.cameraInside(p.X, p.Y, p.Z, size.X, size.Z)
end

local function play(result)
    local camera, base = workspace.CurrentCamera, arenaFor(result.arenaId)
    if not camera or not base or not cameraInside(camera, base) then return end
    local quality = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touchDevice)
    local arena = VisualTheme.arena(result.arenaId)
    local profile = DisasterAftermathTone.viewportGrade(
        result.disasterIds, quality.Name, touchDevice, player:GetAttribute("ReduceMotion") == true,
        player:GetAttribute("OptionalVfxPressure"), arena and arena.Accent)
    if not profile then return end

    local tint = Instance.new("ColorCorrectionEffect")
    tint.Name = "ChaosAftermathTint"
    tint.Enabled = true
    tint.Brightness = 0
    tint.TintColor = neutral.TintColor
    tint.Contrast = 0
    tint.Saturation = 0
    tint.Parent = camera

    local record = {effect = tint, connections = {}}
    active = record
    local function confirmView()
        if active ~= record then return end
        if camera ~= workspace.CurrentCamera or not base.Parent
            or not cameraInside(camera, base) then stop() end
    end
    -- These subscriptions exist for the short grade only. Stable frames
    -- never trigger a new tween or re-apply the post effect.
    table.insert(record.connections, camera:GetPropertyChangedSignal("CFrame"):Connect(confirmView))
    table.insert(record.connections, base.AncestryChanged:Connect(function()
        if active == record and base ~= arenaFor(result.arenaId) then stop() end
    end))

    local function tween(seconds, target)
        if record.tween then record.tween:Cancel() end
        record.tween = TweenService:Create(tint,
            TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), target)
        record.tween:Play()
    end
    tween(0.20, {TintColor = profile.Tint, Contrast = profile.Contrast, Saturation = profile.Saturation})
    task.delay(profile.Hold, function()
        if active ~= record then return end
        tween(profile.Release, neutral)
        task.delay(profile.Release, function()
            if active == record then stop() end
        end)
    end)
end

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local previous = lastState
    lastState = state
    if state.phase ~= "result" then
        stop()
        return
    end
    if previous and previous.phase == "result"
        and previous.roundNumber ~= state.roundNumber then stop() end
    if DisasterAftermathTone.resultTransition(previous, state) then
        stop()
        play(state)
    end
end))

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(stop)
for _, key in ipairs({"ReduceMotion", "VfxQualityTier", "OptionalVfxPressure"}) do
    player:GetAttributeChangedSignal(key):Connect(stop)
end
