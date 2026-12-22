local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local PlatformVisualRules = require(ReplicatedStorage.Shared.DisappearingPlatformVisualRules)
local PlatformFinishKit = require(script.Parent.PlatformFinishKit)
local AudioMixRules = require(ReplicatedStorage.Shared.AudioMixRules)

local player = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "DisappearingPlatformReadabilityLocal"
folder.Parent = workspace

local tracked = {}
local lastCollapseWarningCueAt = -math.huge
local lastOfferedWave = {[false] = -math.huge, [true] = -math.huge}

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
    local skybridge = part:GetAttribute("ChaosSkybridge") == true
    if bridge or skybridge then
        -- Crosswise stripes at both entries of a real skybridge, rather
        -- than a warning hidden halfway across the span.
        local stripe = alongX and Vector3.new(line, 0.055, 2 * z * 0.82)
            or Vector3.new(2 * x * 0.82, 0.055, line)
        local offset = PlatformVisualRules.bridgeStripeOffset(alongX and x or z, skybridge)
        local direction = alongX and Vector3.new(offset, 0, 0)
            or Vector3.new(0, 0, offset)
        place(state.crossA, stripe, top * CFrame.new(direction), 0.08)
        place(state.crossB, stripe, top * CFrame.new(-direction), 0.08)
    else
        local stripe = Vector3.new(diagonal, 0.055, line)
        place(state.crossA, stripe, top * CFrame.Angles(0, angle, 0), 0.08)
        place(state.crossB, stripe, top * CFrame.Angles(0, -angle, 0), 0.08)
    end
end

-- Only currently tagged warnings own listeners. No map-sized array of
-- attribute connections and no worker at all between collapse waves.
local TAG = "ChaosDisappearingWarning"
local bound = {}
local running = false
local queued = false
local ordinal = 0

local function platformsFolder()
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    return arena and arena:FindFirstChild("Platforms")
end

local function deckDistance(part, position)
    local relative = part.CFrame:PointToObjectSpace(position)
    local size = part.Size
    return PlatformVisualRules.surfaceDistanceSquared(
        relative.X, relative.Y, relative.Z, size.X, size.Y, size.Z)
end

local function activeRoot()
    if player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true then return nil end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    return humanoid and humanoid.Health > 0 and root and root:IsA("BasePart")
        and root:IsDescendantOf(workspace) and root or nil
end

local function pickCue(part, record, now, rootDistance, current)
    local start = part:GetAttribute("CollapseWarningStartedAt")
    local finish = part:GetAttribute("CollapseWarningEndsAt")
    if record.heard and record.heard == start then return current end
    local bridge = part:GetAttribute("ChaosSkybridge") == true
    if not PlatformVisualRules.audibleWindow(now, start, finish, rootDistance, bridge) then
        return current
    end
    -- Once a wave was offered (including muted or rate-limited),
    -- walking toward its second deck must not replay it.
    if start <= lastOfferedWave[bridge] then return current end
    record.heard = start
    if PlatformVisualRules.prefersAudible(rootDistance, finish, record.ordinal, current) then
        return {distance = rootDistance, start = start, finish = finish,
            ordinal = record.ordinal, bridge = bridge}
    end
    return current
end

local function playCue(candidate, now)
    if not candidate then return end
    local bridge = candidate.bridge
    lastOfferedWave[bridge] = candidate.start
    local mix = SoundService:FindFirstChild("ChaosSFX")
    if not mix or not mix:IsA("SoundGroup") or player:GetAttribute("AudioMuted") == true
        or AudioMixRules.percent(player:GetAttribute("EffectsVolume")) == 0
        or now - lastCollapseWarningCueAt < 1 then return end

    lastCollapseWarningCueAt = now
    local cue = Instance.new("Sound")
    cue.Name = bridge and "SkybridgeOutageWarning" or "PlatformCollapseWarning"
    cue.SoundId = "rbxasset://sounds/electronicpingshort.wav"
    cue.Volume = bridge and 0.23 or 0.18
    cue.PlaybackSpeed = bridge and 0.78 or 0.70
    cue.SoundGroup = mix
    -- The range check uses the whole deck footprint; a local, non-spatial
    -- notice also reaches the end of the actual long bridge.
    cue.Parent = SoundService
    cue:Play()
    Debris:AddItem(cue, 2)
end

local function reconcile(part, record, platforms, now, tier, reduced, camera, root, candidate)
    if not PlatformVisualRules.shouldDisplay(part, platforms) then
        clearState(part)
        return candidate
    end
    local rootDistance = root and deckDistance(part, root.Position) or math.huge
    local cameraDistance = camera and deckDistance(part, camera.CFrame.Position) or math.huge
    local reach = PlatformVisualRules.drawDistance(tier.Name, tracked[part] ~= nil)
    if math.min(rootDistance, cameraDistance) <= reach * reach then
        layout(part, ensureState(part), now, tier.Name == "Low", reduced)
    else
        clearState(part) -- server-authored orange deck stays visible far away
    end
    return pickCue(part, record, now, rootDistance, candidate)
end

local function reconcileAll()
    local now = workspace:GetServerTimeNow()
    local tier = profile()
    local reduced = player:GetAttribute("ReduceMotion") == true
    local platforms, camera, root = platformsFolder(), workspace.CurrentCamera, activeRoot()
    local cue
    for part, record in pairs(bound) do
        cue = reconcile(part, record, platforms, now, tier, reduced, camera, root, cue)
    end
    playCue(cue, now)
end

local function queueRefresh()
    if queued then return end
    queued = true
    task.defer(function()
        queued = false
        reconcileAll()
    end)
end

local function ensureLoop()
    if running or next(bound) == nil then return end
    running = true
    task.spawn(function()
        while next(bound) do
            task.wait(profile().Name == "Low" and 0.12 or 0.075)
            if next(bound) then reconcileAll() end
        end
        running = false
    end)
end

local function unbind(part)
    local record = bound[part]
    if not record then return end
    bound[part] = nil
    for _, connection in ipairs(record.connections) do connection:Disconnect() end
    clearState(part)
end

local function bind(part)
    if bound[part] or not part:IsA("BasePart") then return end
    ordinal += 1
    local record = {connections = {}, ordinal = ordinal}
    bound[part] = record
    local function onChange()
        if bound[part] ~= record then return end
        -- Invalidate an unsafe surface immediately, but rank new cues
        -- together after the replication batch rather than per tag.
        if not PlatformVisualRules.shouldDisplay(part, platformsFolder()) then clearState(part) end
        queueRefresh()
    end
    -- Tag and physical fields can arrive in separate replication steps.
    for _, key in ipairs({"CollapsePhase", "CollapseWarningStartedAt", "CollapseWarningEndsAt"}) do
        table.insert(record.connections, part:GetAttributeChangedSignal(key):Connect(onChange))
    end
    table.insert(record.connections, part:GetPropertyChangedSignal("CanCollide"):Connect(onChange))
    table.insert(record.connections, part:GetPropertyChangedSignal("Transparency"):Connect(onChange))
    table.insert(record.connections, part.AncestryChanged:Connect(onChange))
    onChange()
    ensureLoop()
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(bind)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(part)
    unbind(part)
    if part:IsDescendantOf(workspace) and CollectionService:HasTag(part, TAG) then bind(part) end
end)
for _, part in ipairs(CollectionService:GetTagged(TAG)) do bind(part) end
