local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local VisualTheme = require(ReplicatedStorage.Shared.VisualTheme)
local TornadoBoundaryRules = require(ReplicatedStorage.Shared.TornadoBoundaryRules)
local TornadoVisualBindRules = require(ReplicatedStorage.Shared.TornadoVisualBindRules)
local DisasterVisuals = require(ReplicatedStorage.Shared.DisasterVisuals)
local DisasterCosmeticRules = require(ReplicatedStorage.Shared.DisasterCosmeticRules)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)

local player = Players.LocalPlayer
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local activeDisasterCount = 1
local phase = "waiting"
local touch = UserInputService.TouchEnabled
local lastRoundNumber = nil
local activeModel = nil
local dangerZone = nil
local lower = nil
local middle = nil
local upper = nil
local light = nil
local debrisFolder = nil
local debris = {}
local boundaryFolder = nil
local boundarySegments = {}
local boundaryFrames = {}
local boundaryOrigin = nil
local boundaryCenter = nil
local lastDebrisCenter = nil
local lastDebrisClock = nil
local pulseClock = 0
local loopStarted = false
local ensureRenderLoop

local bindToken = 0
local modelConnections = {}
local zoneSizeConnection = nil

local function clearModelWatchers()
    for _, connection in ipairs(modelConnections) do
        connection:Disconnect()
    end
    table.clear(modelConnections)
    if zoneSizeConnection then
        zoneSizeConnection:Disconnect()
        zoneSizeConnection = nil
    end
end

local function clearDebris()
    for _, state in ipairs(debris) do
        local piece = state.part
        if piece and piece.Parent then
            piece:Destroy()
        end
    end
    table.clear(debris)
    lastDebrisCenter = nil
    lastDebrisClock = nil
    if debrisFolder and debrisFolder.Parent then
        debrisFolder:Destroy()
    end
    debrisFolder = nil
end

-- The tornado's server wind field is a 42-stud radius; its faint cyan
-- disc is not distinguishable from the cyan arena on Android. Only its
-- visual perimeter is drawn here; velocity and hit detection stay server-side.
local function clearBoundary()
    if boundaryFolder and boundaryFolder.Parent then
        boundaryFolder:Destroy()
    end
    boundaryFolder = nil
    table.clear(boundarySegments)
    table.clear(boundaryFrames)
    boundaryOrigin = nil
    boundaryCenter = nil
end

local function buildBoundary()
    clearBoundary()
    if not dangerZone or not dangerZone.Parent then return end

    local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled)
    local profile = TornadoBoundaryRules.profile(dangerZone.Size, tier.Name)
    if not profile then return end
    -- The stable broken ring does the teaching, not the wide cyan fill.
    dangerZone.LocalTransparencyModifier = 0.88
    local center = dangerZone.Position + Vector3.new(0, 0.07, 0)

    boundaryFolder = Instance.new("Folder")
    boundaryFolder.Name = "TornadoWindBoundaryLocal"
    boundaryFolder.Parent = workspace
    boundaryOrigin, boundaryCenter = center, center

    for i = 1, profile.Count do
        local frame = TornadoBoundaryRules.frame(center, i, profile)
        if frame then
            local segment = Instance.new("Part")
            segment.Name = "WindBoundary" .. i
            segment.Size = Vector3.new(profile.Length, 0.07, profile.Width)
            segment.CFrame = frame
            segment.Anchored = true
            segment.CanCollide = false
            segment.CanTouch = false
            segment.CanQuery = false
            segment.CastShadow = false
            segment.Material = Enum.Material.Neon
            segment.Color = i % 4 == 0
                and Color3.fromRGB(255, 205, 115)
                or Color3.fromRGB(255, 151, 67)
            segment.Transparency = profile.Transparency
            segment.Parent = boundaryFolder
            boundarySegments[i] = segment
            boundaryFrames[i] = frame
        end
    end
end

-- The core can drift by >10 studs during veteran rounds. Keep the
-- displayed warning perimeter attached to the *replicated* danger zone,
-- never to the location where the storm first spawned. Translate cached
-- frames only when the server center actually changes (typically 4Hz).
local function followBoundary()
    if not dangerZone or not dangerZone.Parent or not boundaryOrigin
        or #boundarySegments == 0 then
        return
    end
    local center = dangerZone.Position + Vector3.new(0, 0.07, 0)
    if center == boundaryCenter then return end

    local delta = center - boundaryOrigin
    for index, segment in ipairs(boundarySegments) do
        if segment.Parent and boundaryFrames[index] then
            segment.CFrame = boundaryFrames[index] + delta
        end
    end
    boundaryCenter = center
end

-- Storm debris must look like it came from the actual arena: a dock
-- sheds timber and marine steel, a reactor sheds ceramic composite, and
-- a transit station sheds stone. Original Roblox materials only; no
-- custom image residency, external assets, extra geometry or emitters.
-- A muted glint appears on one in four fragments but is never Glass/Neon.
local DEBRIS_MATERIALS = {
    Classic = {Enum.Material.DiamondPlate, Enum.Material.Metal},
    Towers = {Enum.Material.CorrodedMetal, Enum.Material.DiamondPlate},
    Crossroads = {Enum.Material.Concrete, Enum.Material.Slate},
    Orbital = {Enum.Material.CeramicTiles, Enum.Material.Metal},
    Harbor = {Enum.Material.WoodPlanks, Enum.Material.CorrodedMetal},
}

local function debrisFinish(variant, theme, index)
    local materials = DEBRIS_MATERIALS[variant] or DEBRIS_MATERIALS.Classic
    local highlighted = index % 4 == 0
    local material = highlighted and materials[2] or materials[1]
    local color
    if variant == "Harbor" and not highlighted then
        color = Color3.fromRGB(120, 101, 82):Lerp(theme.Surface, 0.15)
    elseif variant == "Crossroads" then
        color = Color3.fromRGB(129, 122, 131):Lerp(theme.Structure, 0.20)
    elseif variant == "Orbital" and not highlighted then
        color = Color3.fromRGB(165, 178, 168):Lerp(theme.Detail, 0.15)
    else
        color = theme.Structure:Lerp(theme.Detail, highlighted and 0.68 or 0.36)
    end
    return material, color
end

-- One authored helical pose per debris shard. Reuse the same 5/8/12
-- Parts for all tiers; no extra emitters, lights or collision instances.
local function poseShard(state, center, time)
    local angle = state.angle + time * state.speed
    local orbit = state.radius + math.sin(time * 1.15 + state.index * 0.83) * 0.38
    local lift = math.sin(time * 2.2 + state.index * 1.7) * 0.46
    local position = center + Vector3.new(
        math.cos(angle) * orbit,
        -5 + state.height + lift,
        math.sin(angle) * orbit
    )
    state.part.CFrame = CFrame.new(position)
        * CFrame.Angles(
            math.rad(state.pitch) + math.sin(time * 1.4 + state.index) * 0.11,
            -angle + math.pi * 0.5,
            math.rad(state.bank) + math.sin(time * 2.0 + state.index) * 0.16
        )
end

local function reconcileDebris()
    local count = 0
    local camera = workspace.CurrentCamera
    if phase == "round" and activeModel and activeModel.Parent and middle and middle.Parent
        and (not lastRoundNumber or activeModel:GetAttribute("Round") == lastRoundNumber)
        and dangerZone and dangerZone.Parent and camera then
        local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touch)
        local base = DisasterCosmeticRules.tornadoDebrisCount(
            tier.Name, player:GetAttribute("ReduceMotion") == true, activeDisasterCount)
        local offset = middle.Position - camera.CFrame.Position
        count = DisasterCosmeticRules.tornadoNearfieldCount(base, offset.Magnitude,
            offset:Dot(camera.CFrame.LookVector), touch, player:GetAttribute("OptionalVfxPressure"),
            debrisFolder ~= nil)
    end
    if count == #debris and (count == 0 or (debrisFolder and debrisFolder.Parent)) then return end
    clearDebris()
    if count == 0 then return end

    debrisFolder = Instance.new("Folder")
    debrisFolder.Name = "TornadoDebrisLocal"
    debrisFolder.Parent = workspace

    -- Resolve the map material vocabulary once on build/quality changes,
    -- not for each shard and never in the existing animation loop.
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    local variant = tostring(arena and arena:GetAttribute("VariantId") or "Classic")
    local theme = VisualTheme.arena(variant)

    for i = 1, count do
        local piece = Instance.new("WedgePart")
        piece.Name = "WindDebris" .. i
        piece.Anchored = true
        piece.CanCollide = false
        piece.CanTouch = false
        piece.CanQuery = false
        piece.CastShadow = false
        -- Real environment-specific debris instead of identical cyan
        -- glass/metal shards on all five arenas. The amber danger ring
        -- remains the dominant gameplay signal, independent of this art.
        local material, color = debrisFinish(variant, theme, i)
        piece.Material = material
        piece.Color = color
        piece.Size = Vector3.new(
            0.30 + ((i * 7) % 5) * 0.11,
            0.24 + ((i * 3) % 4) * 0.09,
            1.20 + ((i * 5) % 7) * 0.19
        )
        piece.Transparency = i % 4 == 0 and 0.16 or 0.07
        piece.Parent = debrisFolder
        local height = 2 + ((i * 7) % 13)
        local state = {
            part = piece,
            index = i,
            angle = ((i - 1) / count) * math.pi * 2
                + (height / 16) * math.pi * 0.85,
            -- Height-coupled radius makes the existing wedge shards
            -- follow an unmistakable inverted-cone tornado silhouette.
            radius = 2.8 + height * 0.59 + (i % 3) * 1.05,
            height = height,
            speed = 1.55 + ((i * 5) % 7) * 0.13,
            pitch = (i % 2 == 0 and -1 or 1) * (8 + i % 4 * 5),
            bank = (i % 2 == 0 and 1 or -1) * (13 + i % 5 * 7),
        }
        -- Never let a newly streamed shard flash at world origin before
        -- the visual update loop's next quality-dependent tick.
        poseShard(state, middle.Position, pulseClock)
        table.insert(debris, state)
    end
end

local function bind(model)
    if not model or not model:IsA("Model")
        or model.Name ~= "RoundTornado" or model.Parent ~= workspace then
        return
    end
    if model == activeModel then return end

    bindToken += 1
    local token = bindToken
    clearModelWatchers()
    activeModel = model
    dangerZone, lower, middle, upper, light = nil, nil, nil, nil, nil
    pulseClock = 0
    clearDebris()
    clearBoundary()

    -- Event-driven rather than WaitForChild(..., 2): network streaming can
    -- deliver the final funnel part after the old timeout. Never permanently
    -- lose its hazard warning or leave stale geometry during a partial load.
    local function reconcile()
        if token ~= bindToken or activeModel ~= model or not model.Parent then
            return
        end
        local nextZone = TornadoVisualBindRules.zone(model)
        if nextZone ~= dangerZone then
            if zoneSizeConnection then
                zoneSizeConnection:Disconnect()
                zoneSizeConnection = nil
            end
            dangerZone = nextZone
            buildBoundary()
            if dangerZone then
                zoneSizeConnection = dangerZone:GetPropertyChangedSignal("Size"):Connect(buildBoundary)
            end
        end

        local parts = TornadoVisualBindRules.read(model)
        if not parts then
            lower, middle, upper, light = nil, nil, nil, nil
            reconcileDebris()
            if dangerZone and ensureRenderLoop then ensureRenderLoop() end
            return
        end

        if lower == parts.LowerFunnel and middle == parts.MiddleFunnel
            and upper == parts.UpperFunnel then
            if not light or not light.Parent then
                light = parts.MiddleFunnel:FindFirstChild("TornadoGlow")
            end
            if dangerZone and ensureRenderLoop then ensureRenderLoop() end
            return
        end

        clearDebris() -- a replacement funnel cannot retain its old shards
        lower = parts.LowerFunnel
        middle = parts.MiddleFunnel
        upper = parts.UpperFunnel
        light = middle:FindFirstChild("TornadoGlow")
        reconcileDebris()
        if ensureRenderLoop then ensureRenderLoop() end
    end

    table.insert(modelConnections, model.DescendantAdded:Connect(reconcile))
    table.insert(modelConnections, model.DescendantRemoving:Connect(function()
        -- DescendantRemoving fires before Parent is cleared. Reconcile on the
        -- next scheduler turn, checking the still-current bind generation.
        task.defer(reconcile)
    end))
    reconcile()
end

local function findExisting()
    local model = workspace:FindFirstChild("RoundTornado")
    if model then
        bind(model)
    end
end

workspace.ChildAdded:Connect(function(child)
    if child.Name == "RoundTornado" then
        task.defer(bind, child)
    end
end)

workspace.ChildRemoved:Connect(function(child)
    if child == activeModel then
        bindToken += 1
        clearModelWatchers()
        activeModel = nil
        dangerZone = nil
        lower = nil
        middle = nil
        upper = nil
        light = nil
        clearDebris()
        clearBoundary()
    end
end)

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local candidate = tonumber(state.roundNumber)
    local number = candidate and candidate == candidate
        and candidate >= 1 and candidate < math.huge
        and candidate == math.floor(candidate) and candidate or nil
    if number and lastRoundNumber and number < lastRoundNumber then
        return
    end
    if number then lastRoundNumber = number end
    phase = state.phase

    local nextCount = 1
    if state.phase == "round" and type(state.disasterIds) == "table" then
        local seen = {}
        local count = 0
        for _, id in ipairs(state.disasterIds) do
            if type(id) == "string" and DisasterVisuals.get(id)
                and not seen[id] then
                seen[id] = true
                count += 1
                if count >= 3 then break end
            end
        end
        nextCount = math.max(1, count)
    end
    activeDisasterCount = nextCount
    reconcileDebris()
end))

player:GetAttributeChangedSignal("ReduceMotion"):Connect(reconcileDebris)
player:GetAttributeChangedSignal("OptionalVfxPressure"):Connect(reconcileDebris)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(reconcileDebris)

player:GetAttributeChangedSignal("VfxQualityTier"):Connect(function()
    if activeModel and activeModel.Parent then
        if middle then reconcileDebris() end
        if dangerZone then buildBoundary() end
    end
end)

ensureRenderLoop = function()
    if loopStarted then
        return
    end
    loopStarted = true

    task.spawn(function()
        while dangerZone and dangerZone.Parent do
            local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled)
            local reduceMotion = player:GetAttribute("ReduceMotion") == true
            local dt = task.wait(VfxQuality.tornadoInterval(tier.Name, reduceMotion, true))
            if not dangerZone or not dangerZone.Parent then break end

            reduceMotion = player:GetAttribute("ReduceMotion") == true
            if not reduceMotion then
                pulseClock += math.clamp(tonumber(dt) or 0, 0, 0.22)
            end
            reconcileDebris()
            local animateGlow = not reduceMotion and #debris > 0
            local pulse = animateGlow and (math.sin(pulseClock * 3) + 1) * 0.5 or 0.5
            followBoundary()

            if lower and middle and upper then
                local camera = workspace.CurrentCamera
                local fade = 0
                if camera then
                    local delta = camera.CFrame.Position - dangerZone.Position
                    local horizontal = math.sqrt(delta.X * delta.X + delta.Z * delta.Z)
                    local vertical = math.abs(camera.CFrame.Position.Y - middle.Position.Y)
                    fade = 0.68 * math.clamp((17 - horizontal) / 9, 0, 1)
                        * math.clamp((19 - vertical) / 9, 0, 1)
                end
                -- Quantize continuous camera changes to avoid needless
                -- property writes; no periodic pulsing of solid silhouettes.
                fade = math.floor(fade * 32 + 0.5) / 32
                if lower.LocalTransparencyModifier ~= fade then lower.LocalTransparencyModifier = fade end
                if middle.LocalTransparencyModifier ~= fade then middle.LocalTransparencyModifier = fade end
                if upper.LocalTransparencyModifier ~= fade then upper.LocalTransparencyModifier = fade end
            end
            if light and light.Parent then
                local brightness = (animateGlow and (0.48 + pulse * 0.14) or 0.52) * tier.Scale
                local range = 20 + (6 * tier.Scale)
                if math.abs(light.Brightness - brightness) > 0.014 then light.Brightness = brightness end
                if math.abs(light.Range - range) > 0.01 then light.Range = range end
            end

            if middle and middle.Parent then
                local center = middle.Position
                if not reduceMotion or center ~= lastDebrisCenter
                    or pulseClock ~= lastDebrisClock then
                    lastDebrisCenter = center
                    lastDebrisClock = pulseClock
                    for _, state in ipairs(debris) do
                        if state.part.Parent then
                            poseShard(state, center, pulseClock)
                        end
                    end
                end
            end
        end
        loopStarted = false
    end)
end
if dangerZone then ensureRenderLoop() end

-- A model already in Workspace on join must start its drift follower
-- even when all descendants streamed before this controller initialized.
findExisting()
