local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")
local UserInputService = game:GetService("UserInputService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local UIResponsive = require(ReplicatedStorage.Shared.UIResponsive)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local gui = Instance.new("ScreenGui")
gui.Name = "ShrinkPressure"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 17
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Name = "EdgePressure"
frame.Size = UDim2.fromScale(1, 1)
frame.BackgroundColor3 = Color3.fromRGB(235, 95, 235)
frame.BackgroundTransparency = 1
frame.BorderSizePixel = 0
frame.Visible = false
frame.Parent = gui

local gradient = Instance.new("UIGradient")
gradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.22),
    NumberSequenceKeypoint.new(0.12, 0.92),
    NumberSequenceKeypoint.new(0.88, 0.92),
    NumberSequenceKeypoint.new(1, 0.22),
})
gradient.Rotation = 90
gradient.Parent = frame

local centerCue = Instance.new("TextLabel")
centerCue.Name = "CenterEscapeCue"
centerCue.AnchorPoint = Vector2.new(0.5, 0)
centerCue.Position = UDim2.fromScale(0.5, 0.27)
centerCue.Size = UDim2.fromOffset(170, 38)
centerCue.BackgroundColor3 = UITheme.Colors.Panel
centerCue.BackgroundTransparency = 0.04
centerCue.BorderSizePixel = 0
centerCue.Font = Enum.Font.GothamBlack
centerCue.Text = CoreLocalization.text(localeId, "MOVE_CENTER")
centerCue.TextColor3 = UITheme.Colors.Text
centerCue.TextScaled = true
centerCue.Visible = false
centerCue.Parent = gui
UITheme.addCorner(centerCue, UITheme.Corners.Pill)
UITheme.addStroke(centerCue, Color3.fromRGB(235, 95, 235), 2, 0.12)
UITheme.addTextConstraint(centerCue, 14, 22)

local viewportConnection = nil

local function applyCueLayout()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local profile = UIResponsive.mobileProfile(viewport)

    if profile.compactHeight then
        centerCue.AnchorPoint = Vector2.new(0.5, 0)
        centerCue.Position = UDim2.new(
            profile.veryNarrow and 0.17 or 0.16,
            0,
            0,
            profile.topHeight + (profile.tinyHeight and 8 or 10)
        )
        centerCue.Size = UDim2.fromOffset(
            profile.veryNarrow and 148 or 158,
            profile.tinyHeight and 34 or 36
        )
    else
        centerCue.AnchorPoint = Vector2.new(0.5, 0)
        centerCue.Position = UDim2.fromScale(0.5, 0.27)
        centerCue.Size = UDim2.fromOffset(170, 38)
    end
end

local function bindCamera()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end

    local camera = workspace.CurrentCamera
    if camera then
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyCueLayout)
    end
    applyCueLayout()
end

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()

local active = false
local activeArena = nil
local generation = 0
local smoothedPressure = 0
local loopStarted = false
local ensureRenderLoop

local function qualityScale()
    local tier = VfxQuality.deviceTier(
        player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled)
    local scale = tier.Name == "Low" and 0.55 or (tier.Name == "Medium" and 0.78 or 1)
    if player:GetAttribute("ReduceMotion") == true then
        scale *= 0.35
    end
    return scale, tier
end

local function arenaBase()
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    local base = arena and arena:FindFirstChild("Base")
    if not base or not base:IsA("BasePart")
        or base:GetAttribute("ShrinkBoundaryActive") ~= true
        or (activeArena ~= nil and arena:GetAttribute("VariantId") ~= activeArena)
    then return nil end
    return base
end

local function rootPart()
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    return root and root:IsA("BasePart") and root or nil
end

local function edgePressure(base, root)
    local localPosition = base.CFrame:PointToObjectSpace(root.Position)
    local halfX = math.max(0.1, base.Size.X * 0.5)
    local halfZ = math.max(0.1, base.Size.Z * 0.5)
    local remainingX = halfX - math.abs(localPosition.X)
    local remainingZ = halfZ - math.abs(localPosition.Z)
    local nearest = math.min(remainingX, remainingZ)

    if nearest <= 0 then
        return 1
    end

    local warningDistance = math.clamp(math.min(halfX, halfZ) * 0.24, 6, 11)
    return 1 - math.clamp(nearest / warningDistance, 0, 1)
end

local supportQuery = RaycastParams.new()
supportQuery.RespectCanCollide = true

local function elevatedSupport(base, root)
    local rig = root.Parent
    local humanoid = rig and rig:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.FloorMaterial == Enum.Material.Air then return false end
    -- Only query near the edge; never raycast in the middle or while
    -- airborne. A real collidable deck changes whether the base's edge
    -- is relevant; decorative strips and void receive no exemption.
    if root.Position.Y <= base.Position.Y + base.Size.Y * 0.5 + 2.8 then
        return false
    end
    supportQuery.FilterDescendantsInstances = {rig}
    local depth = math.max(4.5, humanoid.HipHeight + root.Size.Y * 0.5 + 0.8)
    local hit = workspace:Raycast(root.Position, Vector3.new(0, -depth, 0), supportQuery)
    return hit ~= nil and hit.Instance ~= base
        and hit.Position.Y > base.Position.Y + base.Size.Y * 0.5 + 0.4
end

local function clear()
    smoothedPressure = 0
    frame.Visible = false
    centerCue.Visible = false
    frame.BackgroundTransparency = 1
end

stateEvent.OnClientEvent:Connect(function(state)
    local nextActive = type(state) == "table" and state.phase == "round"
        and type(state.disasterIds) == "table"
        and table.find(state.disasterIds, "ShrinkingArena") ~= nil
    local nextArena = nextActive and state.arenaId or nil
    if nextActive ~= active or nextArena ~= activeArena then
        generation += 1
        clear()
    end
    active = nextActive
    activeArena = nextArena
    if active and ensureRenderLoop then ensureRenderLoop() end
end)

ensureRenderLoop = function()
    if loopStarted or not active then return end
    loopStarted = true
    task.spawn(function()
        while active do
            local token = generation
            local scale, tier = qualityScale()
            local elapsed = task.wait(tier.Name == "Low" and 0.12 or 0.075)
            if not active or token ~= generation then continue end

            if player:GetAttribute("RoundParticipant") ~= true
                or player:GetAttribute("RoundEliminated") == true
            then clear() continue end

            local base, root = arenaBase(), rootPart()
            if not base or not root then clear() continue end
            local pressure = edgePressure(base, root)
            if pressure > 0.05 and elevatedSupport(base, root) then
                clear()
                continue
            end
            smoothedPressure += (pressure - smoothedPressure)
                * math.clamp(elapsed * 12, 0, 1)

            frame.Visible = smoothedPressure >= 0.05
            -- Hysteresis prevents prompt chatter as a player straddles
            -- the threshold; accessibility still gets the same static text.
            centerCue.Visible = smoothedPressure >= (centerCue.Visible and 0.43 or 0.55)
            local reduced = player:GetAttribute("ReduceMotion") == true
            local pulse = reduced and 0.5 or ((math.sin(os.clock() * 6.2) + 1) * 0.5)
            frame.BackgroundTransparency = math.clamp(
                0.985 - smoothedPressure * scale * (0.13 + pulse * 0.05), 0.78, 0.985
            )
        end
        loopStarted = false
    end)
end
ensureRenderLoop()
