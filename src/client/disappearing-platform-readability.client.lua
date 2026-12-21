local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local PlatformVisualRules = require(ReplicatedStorage.Shared.DisappearingPlatformVisualRules)
local PlatformFinishKit = require(script.Parent.PlatformFinishKit)

local player = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "DisappearingPlatformReadabilityLocal"
folder.Parent = workspace

local tracked = {}
local lastCollapseWarningCueAt = -math.huge

local function profile()
    -- A fresh Android client should use Medium until adaptive quality
    -- publishes its first tier, never silently allocate desktop High.
    return VfxQuality.deviceTier(
        player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled
    )
end

local function clearState(part)
    local state = tracked[part]
    if not state then
        return
    end
    tracked[part] = nil
    for _, instance in ipairs(state.instances) do
        if instance and instance.Parent then
            instance:Destroy()
        end
    end
end

local function makeEdge(name, color)
    local edge = Instance.new("Part")
    edge.Name = name
    edge.Anchored = true
    edge.CanCollide = false
    edge.CanTouch = false
    edge.CanQuery = false
    edge.CastShadow = false
    edge.Material = Enum.Material.Neon
    edge.Color = color
    edge.Transparency = 1
    edge.Parent = folder
    return edge
end

local function ensureState(part)
    if tracked[part] or not part:IsA("BasePart") then
        return tracked[part]
    end

    local colorA = Color3.fromRGB(255, 225, 90)
    local colorB = Color3.fromRGB(255, 115, 35)
    local north = makeEdge("CollapseEdgeNorth", colorA)
    local south = makeEdge("CollapseEdgeSouth", colorB)
    local west = makeEdge("CollapseEdgeWest", colorB)
    local east = makeEdge("CollapseEdgeEast", colorA)
    local crossA = makeEdge("CollapseWarningCrossA", Color3.fromRGB(255, 245, 185))
    local crossB = makeEdge("CollapseWarningCrossB", Color3.fromRGB(255, 175, 70))

    local state = {
        instances = {north, south, west, east, crossA, crossB},
        north = north,
        south = south,
        west = west,
        east = east,
        crossA = crossA,
        crossB = crossB,
    }
    tracked[part] = state
    return state
end

local function place(piece, size, cf, alpha)
    if piece.Size ~= size then piece.Size = size end
    if piece.CFrame ~= cf then piece.CFrame = cf end
    if piece.Transparency ~= alpha then piece.Transparency = alpha end
end

local function layout(part, state, now, low, reduced)
    local thickness = low and 0.19 or 0.23
    local remaining = PlatformVisualRules.remaining(now,
        part:GetAttribute("CollapseWarningStartedAt"),
        part:GetAttribute("CollapseWarningEndsAt"))
    local x, z, progress, bridge, alongX, diagonal, angle =
        PlatformVisualRules.layout(part.Size.X, part.Size.Z, remaining, reduced, thickness)
    local top = part.CFrame * CFrame.new(
        0, PlatformFinishKit.surfacePaintOffset(part, 0.06), 0
    )
    local xSize = Vector3.new(2 * x * progress, 0.055, thickness)
    local zSize = Vector3.new(thickness, 0.055, 2 * z * progress)
    -- Bars contract toward the midpoint on each edge. The X remains
    -- visible after zero to avoid a false OK if replication is late.
    place(state.north, xSize, top * CFrame.new(0, 0, -z), 0.12)
    place(state.south, xSize, top * CFrame.new(0, 0,  z), 0.12)
    place(state.west,  zSize, top * CFrame.new(-x, 0, 0), 0.12)
    place(state.east,  zSize, top * CFrame.new( x, 0, 0), 0.12)
    local line = math.min(thickness * 1.18, math.min(x,z) * 0.4)
    if bridge then
        -- Two crosswise gates instead of giant diagonals on skinny spans.
        local stripe = alongX and Vector3.new(line, 0.055, 2 * z * 0.82)
            or Vector3.new(2 * x * 0.82, 0.055, line)
        local direction = alongX and Vector3.new(x * 0.31, 0, 0)
            or Vector3.new(0, 0, z * 0.31)
        place(state.crossA, stripe, top * CFrame.new(direction), 0.08)
        place(state.crossB, stripe, top * CFrame.new(-direction), 0.08)
    else
        local stripe = Vector3.new(diagonal, 0.055, line)
        place(state.crossA, stripe, top * CFrame.Angles(0, angle, 0), 0.08)
        place(state.crossB, stripe, top * CFrame.Angles(0, -angle, 0), 0.08)
    end
end

local loopStarted = false
local ensureRenderLoop

-- Idle decks keep one cheap phase listener. Watch collision/opacity
-- only during Warning, including when those properties replicate late.
local bound = {}
local physicalConnections = {}
local activePlatforms = nil
local platformsAddedConnection = nil
local platformsRemovedConnection = nil

local function refreshPart(part)
    if not PlatformVisualRules.shouldDisplay(part, activePlatforms) then
        clearState(part)
        return
    end
    local firstVisibleWarning = tracked[part] == nil
    local state = ensureState(part)
    local now = workspace:GetServerTimeNow()
    layout(part, state, now, profile().Name == "Low",
        player:GetAttribute("ReduceMotion") == true)
    if firstVisibleWarning and player:GetAttribute("AudioMuted") ~= true
        and PlatformVisualRules.remaining(now,
            part:GetAttribute("CollapseWarningStartedAt"),
            part:GetAttribute("CollapseWarningEndsAt")) > 0.1 then
        local camera = workspace.CurrentCamera
        local rig = player.Character
        local root = rig and rig:FindFirstChild("HumanoidRootPart")
        local skybridge = part:GetAttribute("ChaosSkybridge") == true
        -- Ordinary collapse warnings are deliberately personal and nearby;
        -- distant empty platforms must not spam audio across the arena.
        -- Bridge warnings can travel farther because elevated routes are
        -- long and the loss of a 49-stud span is more dangerous.
        local audibleDistance = skybridge and 90 or 26
        local nearby = root and root:IsA("BasePart")
            and (root.Position - part.Position).Magnitude <= audibleDistance
        if camera and nearby
            and (camera.CFrame.Position - part.Position).Magnitude <= 90
            and os.clock() - lastCollapseWarningCueAt >= 1.0
        then
            lastCollapseWarningCueAt = os.clock()
            local cue = Instance.new("Sound")
            cue.Name = skybridge and "SkybridgeOutageWarning"
                or "PlatformCollapseWarning"
            cue.SoundId = "rbxasset://sounds/electronicpingshort.wav"
            cue.Volume = skybridge and 0.23 or 0.18
            cue.PlaybackSpeed = skybridge and 0.78 or 0.70
            cue.RollOffMaxDistance = skybridge and 90 or 34
            cue.RollOffMinDistance = 8
            cue.SoundGroup = SoundService:FindFirstChild("ChaosSFX")
            cue.Parent = part
            cue:Play()
            Debris:AddItem(cue, 2)
        end
    end
    if ensureRenderLoop then
        ensureRenderLoop()
    end
end

local function disconnectPhysical(part)
    local connections = physicalConnections[part]
    if connections then
        for _, connection in ipairs(connections) do connection:Disconnect() end
        physicalConnections[part] = nil
    end
end

local function releasePart(part)
    local connection = bound[part]
    if connection then
        connection:Disconnect()
        bound[part] = nil
    end
    disconnectPhysical(part)
    clearState(part)
end

local function bindPart(part)
    if not PlatformVisualRules.ownsPart(part, activePlatforms)
        or bound[part] then return end

    local function phaseChanged()
        if part:GetAttribute("CollapsePhase") == "Warning" then
            if not physicalConnections[part] then
                local function refresh() refreshPart(part) end
                physicalConnections[part] = {
                    part:GetPropertyChangedSignal("CanCollide"):Connect(refresh),
                    part:GetPropertyChangedSignal("Transparency"):Connect(refresh),
                }
            end
        else
            disconnectPhysical(part)
        end
        refreshPart(part)
    end
    bound[part] = part:GetAttributeChangedSignal("CollapsePhase"):Connect(phaseChanged)
    phaseChanged()
end

local function bindPlatformsFolder(platforms)
    if platforms == activePlatforms then return end
    if platformsAddedConnection then
        platformsAddedConnection:Disconnect()
        platformsAddedConnection = nil
    end
    if platformsRemovedConnection then
        platformsRemovedConnection:Disconnect()
        platformsRemovedConnection = nil
    end
    for part in pairs(bound) do
        releasePart(part)
    end
    -- Also handle already detached tracked parts from previous rounds.
    for part in pairs(tracked) do
        clearState(part)
    end

    activePlatforms = platforms
    if not platforms then return end

    for _, child in ipairs(platforms:GetChildren()) do
        bindPart(child)
    end
    platformsAddedConnection = platforms.ChildAdded:Connect(bindPart)
    platformsRemovedConnection = platforms.ChildRemoved:Connect(releasePart)
end

-- React to streaming without WaitForChild timeouts or stale task.defer
-- callbacks. A former map may never rebind after a newer map takes over.
local observedMap = nil
local mapAddedConnection = nil
local mapRemovedConnection = nil

local function findPlatforms(generated)
    local arena = generated and generated:FindFirstChild("Arena")
    return arena and arena:FindFirstChild("Platforms") or nil
end

local function bindGeneratedMap(generated)
    if observedMap == generated then return end
    if mapAddedConnection then
        mapAddedConnection:Disconnect()
        mapAddedConnection = nil
    end
    if mapRemovedConnection then
        mapRemovedConnection:Disconnect()
        mapRemovedConnection = nil
    end
    bindPlatformsFolder(nil)
    observedMap = generated
    if not generated then return end

    mapAddedConnection = generated.DescendantAdded:Connect(function(descendant)
        if descendant.Name == "Arena" or descendant.Name == "Platforms" then
            if workspace:FindFirstChild("GeneratedMap") == generated
                and generated.Parent == workspace then
                bindPlatformsFolder(findPlatforms(generated))
            end
        end
    end)
    mapRemovedConnection = generated.DescendantRemoving:Connect(function(descendant)
        if descendant == activePlatforms or descendant.Name == "Arena" then
            bindPlatformsFolder(nil)
        end
    end)
    bindPlatformsFolder(findPlatforms(generated))
end

local function refreshActiveMap()
    bindGeneratedMap(workspace:FindFirstChild("GeneratedMap"))
end

workspace.ChildAdded:Connect(function(child)
    if child.Name == "GeneratedMap" then
        refreshActiveMap()
    end
end)
workspace.ChildRemoved:Connect(function(child)
    if child.Name == "GeneratedMap" then
        refreshActiveMap()
    end
end)

refreshActiveMap()

ensureRenderLoop = function()
    if loopStarted then
        return
    end
    loopStarted = true

    task.spawn(function()
        while next(tracked) ~= nil do
            local tier = profile()
            task.wait(tier.Name == "Low" and 0.12 or 0.075)
            local now = workspace:GetServerTimeNow()
            local reduced = player:GetAttribute("ReduceMotion") == true
            for part, state in pairs(tracked) do
                if PlatformVisualRules.shouldDisplay(part, activePlatforms) then
                    layout(part, state, now, tier.Name == "Low", reduced)
                else
                    clearState(part)
                end
            end
        end
        loopStarted = false
    end)
end

ensureRenderLoop()
