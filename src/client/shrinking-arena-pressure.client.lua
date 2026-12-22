local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")
local UserInputService = game:GetService("UserInputService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local UIResponsive = require(ReplicatedStorage.Shared.UIResponsive)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)
local ShrinkPressureRules = require(ReplicatedStorage.Shared.ShrinkPressureRules)

local player = Players.LocalPlayer
local touchDevice = UserInputService.TouchEnabled
local playerGui = player:WaitForChild("PlayerGui")
local localeId = LocalizationService.RobloxLocaleId
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local gui = Instance.new("ScreenGui")
gui.Name = "ShrinkPressure"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 17
gui.Parent = playerGui

local EDGE_COLOR = Color3.fromRGB(235, 95, 235)
local NOTICE = "shrinking-edge"
local PRIORITY = MobileHudNotices.ImminentHazardPriority - 3

local function rail(name, anchor, size, rotation)
    local frame = Instance.new("Frame")
    frame.Name = name .. "Pressure"
    frame.AnchorPoint = anchor
    frame.Position = UDim2.fromScale(anchor.X, anchor.Y)
    frame.Size = size
    frame.BackgroundColor3 = EDGE_COLOR
    frame.BackgroundTransparency = 1
    frame.BorderSizePixel = 0
    frame.Visible = false
    frame.Parent = gui

    local gradient = Instance.new("UIGradient")
    gradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.45, 0.65),
        NumberSequenceKeypoint.new(1, 1),
    })
    gradient.Rotation = rotation
    gradient.Parent = frame
    return frame
end

local horizontalWidth = touchDevice and 0.095 or 0.11
local verticalWidth = touchDevice and 0.12 or 0.14
local rails = {
    rail("Left", Vector2.new(0, 0), UDim2.fromScale(horizontalWidth, 1), 0),
    rail("Right", Vector2.new(1, 0), UDim2.fromScale(horizontalWidth, 1), 180),
    rail("Top", Vector2.new(0, 0), UDim2.fromScale(1, verticalWidth), 90),
    rail("Bottom", Vector2.new(0, 1), UDim2.fromScale(1, verticalWidth), 270),
}
local strengths = {0, 0, 0, 0}
local targets = {0, 0, 0, 0}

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
UITheme.addStroke(centerCue, EDGE_COLOR, 2, 0.12)
UITheme.addTextConstraint(centerCue, 14, 22)

local viewportConnection = nil

local function applyCueLayout()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local profile = UIResponsive.mobileProfile(viewport)

    if profile.compactHeight then
        centerCue.AnchorPoint = Vector2.new(0, 0)
        centerCue.Position = UDim2.new(
            0,
            10,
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
local activeRound = nil
local wantsCue = false
local generation = 0
local smoothedPressure = 0
local loopStarted = false
local ensureRenderLoop
local removingCharacter
local cueKey = "MOVE_CENTER"

local function qualityScale()
    local tier = VfxQuality.deviceTier(
        player:GetAttribute("VfxQualityTier"), touchDevice)
    local scale = tier.Name == "Low" and 0.55 or (tier.Name == "Medium" and 0.78 or 1)
    local pressure = tonumber(player:GetAttribute("OptionalVfxPressure")) or 0
    local static = pressure >= 1 or player:GetAttribute("ReduceMotion") == true
    if static then scale *= 0.48 end
    return pressure >= 2 and 0 or scale, tier, static
end

local function arenaBase()
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    local base = arena and arena:FindFirstChild("Base")
    if not base or not base:IsA("BasePart")
        or base:GetAttribute("ShrinkBoundaryActive") ~= true or not base.CanCollide
        or type(activeRound) ~= "number" or base:GetAttribute("ShrinkBoundaryRound") ~= activeRound
        or type(activeArena) ~= "string" or arena:GetAttribute("VariantId") ~= activeArena
    then return nil end
    return base
end

local function liveRoot()
    local character = player.Character
    if character == removingCharacter then return nil, nil end
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
        return root, humanoid
    end
    return nil, nil
end

local function screenSides(base, px, pz, camera)
    if not camera then return 0, 0, 0, 0 end
    local viewRight = camera.CFrame.RightVector
    local horizontal = Vector3.new(viewRight.X, 0, viewRight.Z)
    if horizontal.Magnitude < 0.01 then return 0, 0, 0, 0 end
    local right = horizontal.Unit
    local forward = Vector3.new(right.Z, 0, -right.X)
    local edgeX = base.CFrame:VectorToWorldSpace(Vector3.new(px, 0, 0))
    local edgeZ = base.CFrame:VectorToWorldSpace(Vector3.new(0, 0, pz))
    return ShrinkPressureRules.screenSides(
        edgeX:Dot(right), edgeX:Dot(forward), edgeZ:Dot(right), edgeZ:Dot(forward))
end

local supportQuery = RaycastParams.new()
supportQuery.RespectCanCollide = true

local function elevatedSupport(base, root, humanoid)
    if humanoid.FloorMaterial == Enum.Material.Air then return nil end
    -- Only query near the edge; never raycast in the middle or while
    -- airborne. Check the first collidable surface, not a deck hidden
    -- below a prop or other support.
    local top = base.Position.Y + base.Size.Y * 0.5
    if root.Position.Y <= top + 2.8 then return nil end
    local platforms = base.Parent and base.Parent:FindFirstChild("Platforms")
    if not platforms then return nil end
    supportQuery.FilterDescendantsInstances = {root.Parent}
    local depth = math.max(4.5, humanoid.HipHeight + root.Size.Y * 0.5 + 0.8)
    local hit = workspace:Raycast(root.Position, Vector3.new(0, -depth, 0), supportQuery)
    local support = hit and hit.Instance
    if not support or not support:IsA("BasePart") or not support:IsDescendantOf(platforms)
        or not support.CanCollide
        or not support.Anchored or support.Transparency >= 0.75
        or hit.Normal.Y < 0.62 or hit.Position.Y <= top + 0.4 then return nil end
    -- A closing gate is not a collapsing floor. Only the server's
    -- physical deck phase can turn an elevated foothold into a warning.
    local phase = support:GetAttribute("CollapsePhase")
    if phase == "Warning" then return "collapsing" end
    if phase == nil then return "stable" end
    return nil
end

local function applyCueVisibility()
    if not wantsCue then
        centerCue.Visible = false
        if touchDevice then MobileHudNotices.release(NOTICE) end
        return
    end

    local hazardGui = playerGui:FindFirstChild("HazardReadabilityCue")
    local hazard = hazardGui and hazardGui:FindFirstChild("NearestHazardCue")
    if hazard and hazard.Visible then
        centerCue.Visible = false
        if touchDevice then MobileHudNotices.release(NOTICE) end
        return
    end
    centerCue.Visible = not touchDevice or MobileHudNotices.claim(NOTICE, PRIORITY)
end

if touchDevice then
    MobileHudNotices.Changed:Connect(function()
        if MobileHudNotices.current() ~= NOTICE then centerCue.Visible = false end
    end)
end

local function clear()
    wantsCue = false
    smoothedPressure = 0
    applyCueVisibility()
    for i, frame in ipairs(rails) do
        strengths[i] = 0
        frame.Visible = false
        frame.BackgroundTransparency = 1
    end
end

local function participating()
    return player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
end

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local nextActive = state.phase == "round" and type(state.disasterIds) == "table"
        and table.find(state.disasterIds, "ShrinkingArena") ~= nil
    local nextArena = nextActive and state.arenaId or nil
    local nextRound = nextActive and state.roundNumber or nil
    if nextActive ~= active or nextArena ~= activeArena or nextRound ~= activeRound then
        generation += 1
        clear()
    end
    active, activeArena, activeRound = nextActive, nextArena, nextRound
    if active and ensureRenderLoop then ensureRenderLoop() end
end))

local function canMonitor()
    return active and participating() and player.Character ~= nil
        and player.Character ~= removingCharacter
end

for _, key in ipairs({"RoundParticipant", "RoundEliminated"}) do
    player:GetAttributeChangedSignal(key):Connect(function()
        if not canMonitor() then
            generation += 1
            clear()
        elseif ensureRenderLoop then
            ensureRenderLoop()
        end
    end)
end
player.CharacterRemoving:Connect(function(character)
    removingCharacter = character
    generation += 1
    clear()
end)
player.CharacterAdded:Connect(function(character)
    if character == player.Character then
        removingCharacter = nil
        if ensureRenderLoop then ensureRenderLoop() end
    end
end)

ensureRenderLoop = function()
    if loopStarted or not canMonitor() then return end
    loopStarted = true
    task.spawn(function()
        while canMonitor() do
            local token = generation
            local _, waitTier, waitStatic = qualityScale()
            local elapsed = task.wait((waitTier.Name == "Low" or waitStatic) and 0.12 or 0.075)
            if not canMonitor() then break end
            if token ~= generation then continue end
            local base = arenaBase()
            local root, humanoid = liveRoot()
            if not base or not root then clear() continue end

            local position = base.CFrame:PointToObjectSpace(root.Position)
            if position.Y < -base.Size.Y * 0.5 then clear() continue end
            local halfX, halfZ = base.Size.X * 0.5, base.Size.Z * 0.5
            local px, pz, pressure = ShrinkPressureRules.boundary(halfX, halfZ, position.X, position.Z)
            local scale, tier, static = qualityScale()
            local airborne = humanoid.FloorMaterial == Enum.Material.Air
            if scale > 0 and not static and not airborne then
                local velocity = base.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
                px, pz = ShrinkPressureRules.anticipation(halfX, halfZ,
                    position.X, position.Z, velocity.X, velocity.Z, px, pz)
            end
            local support = (pressure > 0.05 or math.max(math.abs(px), math.abs(pz)) > 0.05)
                and elevatedSupport(base, root, humanoid)
            if support == "stable" then clear() continue end

            local smooth = math.clamp(elapsed * 12, 0, 1)
            smoothedPressure += (pressure - smoothedPressure) * smooth
            -- A corner shows both relevant sides; neither is a suggested route.
            if scale > 0 then
                targets[1], targets[2], targets[3], targets[4] =
                    screenSides(base, px, pz, workspace.CurrentCamera)
            else
                targets[1], targets[2], targets[3], targets[4] = 0, 0, 0, 0
            end
            local pulse = (static or tier.Name == "Low") and 0
                or ((math.sin(os.clock() * 5.2) + 1) * 0.5)
            for i, frame in ipairs(rails) do
                local strength = strengths[i] + (targets[i] - strengths[i]) * smooth
                strengths[i] = strength
                frame.Visible = scale > 0 and strength >= 0.08
                frame.BackgroundTransparency = 1 - strength * scale * (0.32 + pulse * 0.07)
            end
            local nextCue = support == "collapsing" and "SHRINK_UNSTABLE_DECK"
                or (airborne and "SHRINK_AIRBORNE_EDGE" or "MOVE_CENTER")
            if nextCue ~= cueKey then
                cueKey = nextCue
                centerCue.Text = CoreLocalization.text(localeId, cueKey)
            end
            wantsCue = support == "collapsing" or smoothedPressure >= (wantsCue and 0.43 or 0.55)
            applyCueVisibility()
        end
        loopStarted = false
    end)
end
ensureRenderLoop()
