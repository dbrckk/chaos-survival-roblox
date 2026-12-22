local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local VfxQuality = require(Shared.VfxQuality)
local SpeedFeelRules = require(Shared.SpeedFeelRules)
local RoundSnapshotOrder = require(Shared.RoundSnapshotOrder)
local MobileHudNotices = require(Shared.MobileHudNotices)

local player = Players.LocalPlayer
local touch = UserInputService.TouchEnabled
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local roundState
local samplerRunning = false
local removingCharacter
local strength, bias = 0, 0
local active = false

local gui = Instance.new("ScreenGui")
gui.Name = "SpeedFeel"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 16
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local streaks = {}
local function makeStreak(side, layer, y, width, rotation)
    local frame = Instance.new("Frame")
    frame.Name = (side == -1 and "Left" or "Right") .. layer
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.Position = UDim2.fromScale(side == -1 and 0.042 or 0.958, y)
    frame.Size = UDim2.new(touch and width * 0.62 or width, 0, 0, layer == 1 and 3 or 2)
    frame.Rotation = rotation * side
    frame.BackgroundColor3 = layer == 1 and Color3.fromRGB(165, 235, 248)
        or Color3.fromRGB(113, 197, 234)
    frame.BackgroundTransparency = 1
    frame.BorderSizePixel = 0
    frame.Visible = false
    frame.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = frame

    local gradient = Instance.new("UIGradient")
    gradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.36, 0.18),
        NumberSequenceKeypoint.new(0.64, 0.18),
        NumberSequenceKeypoint.new(1, 1),
    })
    gradient.Parent = frame

    streaks[#streaks + 1] = {frame = frame, side = side, layer = layer}
end

for _, side in ipairs({-1, 1}) do
    makeStreak(side, 1, 0.43, 0.12, 8)
    if not touch then
        makeStreak(side, 2, 0.57, 0.10, -12)
        makeStreak(side, 3, 0.32, 0.095, 21)
    end
end

local function hide()
    strength, bias = 0, 0
    if not active then return end
    active = false
    gui.Enabled = false
    for _, streak in ipairs(streaks) do streak.frame.Visible = false end
end

local function budget()
    if not roundState or roundState.phase ~= "round" or roundState.botShowdown == true
        or player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true then return 0 end
    local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touch)
    local owner = touch and MobileHudNotices.current() or nil
    return SpeedFeelRules.budget(tier.Name, touch, player:GetAttribute("OptionalVfxPressure"),
        player:GetAttribute("ReduceMotion") == true, roundState.blackoutStage == "Dark",
        owner == "imminent-hazard" or owner == "shrinking-edge")
end

local function ownView()
    local character = player.Character
    if not character or character == removingCharacter then return nil end
    local root = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local camera = workspace.CurrentCamera
    local subject = camera and camera.CameraSubject
    if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0
        or not camera or camera.CameraType == Enum.CameraType.Scriptable or not subject
        or (subject ~= humanoid and not subject:IsDescendantOf(character)) then return nil end
    return root, camera
end

local function draw(root, camera, count, elapsed)
    local velocity, right = root.AssemblyLinearVelocity, camera.CFrame.RightVector
    local target, direction = SpeedFeelRules.signal(velocity.X, velocity.Z, right.X, right.Z)
    local step = math.clamp(elapsed * (target > strength and 8 or 10), 0, 1)
    strength += (target - strength) * step
    bias += (direction - bias) * step
    if strength < 0.035 then hide() return end

    active = true
    gui.Enabled = true
    for _, streak in ipairs(streaks) do
        local opacity = streak.layer <= count / 2
            and SpeedFeelRules.edgeOpacity(strength, bias, streak.side, streak.layer, touch) or 0
        streak.frame.Visible = opacity > 0.025
        streak.frame.BackgroundTransparency = 1 - opacity
    end
end

local function refresh()
    local count = budget()
    if count <= 0 then hide() return end
    if samplerRunning then return end
    samplerRunning = true
    task.spawn(function()
        local elapsed = 0.08
        while gui.Parent do
            local limit = budget()
            if limit <= 0 then break end
            local root, camera = ownView()
            if root then draw(root, camera, limit, elapsed) else hide() end
            elapsed = task.wait(root and (active and 0.065 or 0.10) or 0.18)
        end
        samplerRunning = false
        hide()
    end)
end

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    if not roundState or state.roundNumber ~= roundState.roundNumber then hide() end
    roundState = state
    refresh()
end))
for _, key in ipairs({
    "RoundParticipant", "RoundEliminated", "VfxQualityTier", "OptionalVfxPressure", "ReduceMotion",
}) do
    player:GetAttributeChangedSignal(key):Connect(refresh)
end
if touch then MobileHudNotices.Changed:Connect(refresh) end
player.CharacterRemoving:Connect(function(character)
    removingCharacter = character
    hide()
end)
player.CharacterAdded:Connect(function()
    removingCharacter = nil
    refresh()
end)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hide)
