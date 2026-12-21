local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local SceneRules = require(ReplicatedStorage.Shared.DisasterMotionSceneRules)
local JumpRouteCueRules = require(ReplicatedStorage.Shared.JumpRouteCueRules)
local TornadoSpiralRules = require(ReplicatedStorage.Shared.TornadoSpiralRules)
local DisasterVisuals = require(ReplicatedStorage.Shared.DisasterVisuals)
local TornadoSpiralKit = require(script.Parent.TornadoSpiralKit)

local player = Players.LocalPlayer
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local worldEffects = Instance.new("Folder")
worldEffects.Name = "ChaosMotionDisasterVfxLocal"
worldEffects.Parent = workspace

local activeIds = {}
local activeDisasterCount = 1
local characterEffects = {}
local shrinkParts = {}
local shrinkBase = nil
local shrinkPoseFrame = nil
local shrinkPoseSize = nil
local shrinkLastAlpha = nil
local blackoutParts = {}
local blackoutArena = nil
local blackoutSupport = nil
local blackoutContact = nil
local blackoutNextProbe = 0
local blackoutStage = nil
local expectedArena = nil
local probeCharacter = nil
local blackoutRay = RaycastParams.new()
blackoutRay.FilterType = Enum.RaycastFilterType.Exclude
blackoutRay.RespectCanCollide = true
blackoutRay.IgnoreWater = true
local tornadoSpiral = {parts = {}}
local clock = 0
local currentPhase = "waiting"
local lastRoundNumber = nil
local activeSignature = ""
local loopStarted = false
local ensureRenderLoop

local function has(id)
    return activeIds[id] == true
end

local function clearCharacterEffects()
    for _, instance in ipairs(characterEffects) do
        if instance and instance.Parent then
            instance:Destroy()
        end
    end
    table.clear(characterEffects)
end

local function clearShrink()
    shrinkBase = nil
    shrinkPoseFrame = nil
    shrinkPoseSize = nil
    shrinkLastAlpha = nil
    for _, instance in ipairs(shrinkParts) do
        if instance and instance.Parent then
            instance:Destroy()
        end
    end
    table.clear(shrinkParts)
end

local function clearBlackout()
    blackoutArena, blackoutSupport, blackoutContact = nil, nil, nil
    blackoutNextProbe = 0
    if probeCharacter then
        probeCharacter = nil
        blackoutRay.FilterDescendantsInstances = {}
    end
    for _, instance in ipairs(blackoutParts) do
        if instance and instance.Parent then
            instance:Destroy()
        end
    end
    table.clear(blackoutParts)
end

local function makeAttachment(parent, name, position)
    local attachment = Instance.new("Attachment")
    attachment.Name = name
    attachment.Position = position
    attachment.Parent = parent
    table.insert(characterEffects, attachment)
    return attachment
end

local function rebuildCharacterEffects()
    clearCharacterEffects()

    if currentPhase ~= "round"
        or player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true
    then
        return
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then
        return
    end

    local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled)
    local reduced = player:GetAttribute("ReduceMotion") == true

    if has("LowGravity") and tier.Name ~= "Low" and not reduced then
        local top = makeAttachment(root, "MoonTrailTop", Vector3.new(0, 1.15, 0))
        local bottom = makeAttachment(root, "MoonTrailBottom", Vector3.new(0, -1.15, 0))

        local trail = Instance.new("Trail")
        trail.Name = "MoonGravityTrail"
        trail.Attachment0 = top
        trail.Attachment1 = bottom
        trail.Lifetime = 0.24 * tier.Scale
        trail.MinLength = 0.1
        trail.FaceCamera = true
        trail.LightEmission = 0.8
        trail.Color = ColorSequence.new(
            Color3.fromRGB(125, 155, 255),
            Color3.fromRGB(205, 220, 255)
        )
        trail.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.42),
            NumberSequenceKeypoint.new(1, 1),
        })
        trail.WidthScale = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.65),
            NumberSequenceKeypoint.new(1, 0),
        })
        trail.Parent = root
        table.insert(characterEffects, trail)

        if tier.Name == "High" then
            local motes = Instance.new("ParticleEmitter")
            motes.Name = "MoonMotes"
            motes.Rate = 5 * tier.ParticleScale
            motes.Lifetime = NumberRange.new(0.7, 1.2)
            motes.Speed = NumberRange.new(0.3, 1.1)
            motes.Acceleration = Vector3.new(0, 1.8, 0)
            motes.SpreadAngle = Vector2.new(180, 180)
            motes.LightEmission = 0.75
            motes.Color = ColorSequence.new(Color3.fromRGB(150, 180, 255), Color3.fromRGB(220, 230, 255))
            motes.Size = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.16),
                NumberSequenceKeypoint.new(1, 0),
            })
            motes.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.25),
                NumberSequenceKeypoint.new(1, 1),
            })
            motes.Parent = top
        end
    end

end

local function arenaBase()
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    local base = arena and arena:FindFirstChild("Base")
    return base and base:IsA("BasePart") and base or nil
end

local function ensureShrinkVisuals()
    if currentPhase ~= "round" or not has("ShrinkingArena") then
        if #shrinkParts > 0 then clearShrink() end
        return
    end
    local base = arenaBase()
    if not base then
        if #shrinkParts > 0 then clearShrink() end
        return
    end
    if not SceneRules.needsRebuild(shrinkBase, base, shrinkParts) then
        return
    end
    clearShrink()
    shrinkBase = base
    for i = 1, 4 do
        local p = Instance.new("Part")
        p.Name = "ShrinkPerimeterLocal" .. i
        p.Anchored = true
        p.CanCollide = false
        p.CanTouch = false
        p.CanQuery = false
        p.CastShadow = false
        p.Material = Enum.Material.Neon
        p.Color = i % 2 == 0 and Color3.fromRGB(220, 85, 255)
            or Color3.fromRGB(255, 110, 195)
        p.Transparency = 0.28
        p.Parent = worldEffects
        table.insert(shrinkParts, p)
    end
end

local function updateShrink()
    local base = shrinkBase
    if not base or not base.Parent or #shrinkParts ~= 4 then
        if #shrinkParts > 0 then clearShrink() end
        return
    end
    -- Size/CFrame are only written when the source deck actually changes.
    -- Ordinary frames touch transparency only, avoiding eight property
    -- writes and four geometry allocations per frame on Android.
    if SceneRules.geometryChanged(shrinkPoseFrame, shrinkPoseSize, base) then
        for i, part in ipairs(shrinkParts) do
            local frame, size = SceneRules.pose(base, "shrink", i)
            if frame then
                part.CFrame = frame
                part.Size = size
            end
        end
        shrinkPoseFrame, shrinkPoseSize = base.CFrame, base.Size
    end

    local reduced = player:GetAttribute("ReduceMotion") == true
    local pulse = reduced and 0.5 or ((math.sin(clock * 5.4) + 1) * 0.5)
    local alpha = 0.18 + pulse * 0.26
    if alpha ~= shrinkLastAlpha then
        for _, p in ipairs(shrinkParts) do
            p.Transparency = alpha
        end
        shrinkLastAlpha = alpha
    end
end

local function blackoutParticipant()
    return currentPhase == "round" and has("Darkness")
        and player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
end

local function hideBlackoutMarkers()
    for _, mark in ipairs(blackoutParts) do
        if mark.Transparency ~= 1 then mark.Transparency = 1 end
    end
end

local function isBlackoutSupport(arena, part)
    if not JumpRouteCueRules.safeLandingSurface(part) or not part:IsA("Part")
        or part.Shape ~= Enum.PartType.Block or part.CFrame.UpVector.Y < 0.97 then
        return false
    end
    if part.Name == "Base" and part.Parent == arena then
        -- The server owns the magenta contraction border, including
        -- on a tile that disappears underneath the player.
        return not has("ShrinkingArena") and part:GetAttribute("ShrinkBoundaryActive") ~= true
    end
    local platforms = arena:FindFirstChild("Platforms")
    return platforms ~= nil and part.Parent == platforms
        and (part.Name:match("^Platform%d+$") ~= nil or part.Name:match("^Skybridge%d+$") ~= nil)
end

local function ensureBlackoutVisuals()
    local base = blackoutParticipant() and arenaBase()
    local arena = base and base.Parent
    if not arena or expectedArena == nil or arena:GetAttribute("VariantId") ~= expectedArena then
        if blackoutArena or #blackoutParts > 0 then clearBlackout() end
        return
    end
    if not SceneRules.needsRebuild(blackoutArena, arena, blackoutParts) then return end
    clearBlackout()
    blackoutArena = arena

    for i = 1, 4 do
        local strip = Instance.new("Part")
        strip.Name = "BlackoutSupportEdge" .. i
        strip.Anchored = true
        strip.CanCollide = false
        strip.CanTouch = false
        strip.CanQuery = false
        strip.CastShadow = false
        strip.Material = Enum.Material.Neon
        strip.Color = Color3.fromRGB(178, 199, 236)
        strip.Transparency = 1
        strip.Parent = worldEffects
        blackoutParts[i] = strip
    end
end

local function updateBlackout(tier, now)
    local arena = blackoutArena
    if not arena then return end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart") or not humanoid
        or humanoid.Health <= 0 or humanoid.FloorMaterial == Enum.Material.Air then
        blackoutSupport, blackoutContact, blackoutNextProbe = nil, nil, 0
        hideBlackoutMarkers()
        return
    end

    if now >= blackoutNextProbe then
        blackoutNextProbe = now + (tier.Name == "Low" and 0.24 or 0.18)
        if probeCharacter ~= character then
            probeCharacter = character
            blackoutRay.FilterDescendantsInstances = {character}
        end
        local distance = math.clamp(humanoid.HipHeight + root.Size.Y * 0.5 + 2.2, 4, 6)
        local hit = workspace:Raycast(root.Position, Vector3.new(0, -distance, 0), blackoutRay)
        if hit and hit.Normal.Y >= 0.97 and isBlackoutSupport(arena, hit.Instance) then
            blackoutSupport = hit.Instance
            blackoutContact = blackoutSupport.CFrame:PointToObjectSpace(hit.Position)
        else
            blackoutSupport, blackoutContact = nil, nil
        end
    end

    local support = blackoutSupport
    if not support or not isBlackoutSupport(arena, support) then
        hideBlackoutMarkers()
        return
    end
    local rootLocal = support.CFrame:PointToObjectSpace(root.Position)
    local size = support.Size
    if math.abs(rootLocal.X) > size.X * 0.5 or math.abs(rootLocal.Z) > size.Z * 0.5
        or rootLocal.Y < size.Y * 0.5 or rootLocal.Y > size.Y * 0.5 + 6 then
        hideBlackoutMarkers()
        return
    end

    -- The frame follows the real collider every existing VFX tick. The
    -- contact is sampled less often, and unchanged geometry is never rewritten.
    local onFloor = support.Parent == arena
    local contact = blackoutContact
    local alpha = SceneRules.blackoutTransparency(blackoutStage, tier.Name)
    for i, strip in ipairs(blackoutParts) do
        local point, extent = SceneRules.blackoutPose(size, i, onFloor, contact.X, contact.Z)
        if point then
            local frame = support.CFrame * CFrame.new(point)
            if strip.CFrame ~= frame then strip.CFrame = frame end
            if strip.Size ~= extent then strip.Size = extent end
            if strip.Transparency ~= alpha then strip.Transparency = alpha end
        elseif strip.Transparency ~= 1 then
            strip.Transparency = 1
        end
    end
end

-- Reuse the existing adaptive decorative clock for the tornado's outer
-- flow ribbons. The authoritative wind force and danger zone are untouched.
local function refreshTornado(tier)
    local active = currentPhase == "round" and has("Tornado")
    local model = active and workspace:FindFirstChild("RoundTornado")
    local lower = model and model:FindFirstChild("LowerFunnel")
    TornadoSpiralKit.sync(
        tornadoSpiral, lower, worldEffects, tier.Name,
        player:GetAttribute("ReduceMotion") == true,
        clock, TornadoSpiralRules, activeDisasterCount
    )
end

local function applyState(state)
    if type(state) ~= "table" or type(state.phase) ~= "string" then
        return
    end
    local candidate = tonumber(state.roundNumber)
    local number = candidate and candidate == candidate
        and candidate >= 1 and candidate < math.huge
        and candidate == math.floor(candidate) and candidate or nil
    if number and lastRoundNumber and number < lastRoundNumber then
        -- Never reintroduce movement decoration for an obsolete disaster.
        return
    end
    local newRound = number ~= nil and lastRoundNumber ~= nil
        and number ~= lastRoundNumber
    if number then lastRoundNumber = number end

    local nextPhase = state.phase
    local nextIds = {}
    local seen = {}
    for _, id in ipairs(type(state.disasterIds) == "table"
        and state.disasterIds or {}) do
        if type(id) == "string" and not seen[id] then
            seen[id] = true
            nextIds[#nextIds + 1] = id
        end
    end
    table.sort(nextIds)
    local nextSignature = nextPhase .. "|" .. table.concat(nextIds, ",")

    if newRound then clearBlackout() end
    currentPhase = nextPhase
    expectedArena = type(state.arenaId) == "string" and state.arenaId or nil
    blackoutStage = state.blackoutStage == "PowerReturn" and "PowerReturn" or nil
    table.clear(activeIds)
    local recognized = 0
    for _, id in ipairs(nextIds) do
        activeIds[id] = true
        if nextPhase == "round" and DisasterVisuals.get(id) then
            recognized += 1
        end
    end
    activeDisasterCount = math.max(1, math.min(3, recognized))

    if nextSignature ~= activeSignature or newRound then
        activeSignature = nextSignature
        rebuildCharacterEffects()
    end

    ensureShrinkVisuals()
    ensureBlackoutVisuals()
    -- Tear down local cyclone pieces as soon as the hazard ends; do not
    -- leave them visible during the result screen or next-round voting.
    if currentPhase ~= "round" or not has("Tornado") then
        TornadoSpiralKit.clear(tornadoSpiral)
    end

    if ensureRenderLoop then
        ensureRenderLoop()
    end
end

stateEvent.OnClientEvent:Connect(applyState)
workspace.ChildRemoved:Connect(function(child)
    if child.Name ~= "GeneratedMap" then return end
    -- A streamed-out/rotated arena must not retain its old locally
    -- constructed shrinking perimeter or darkness guidance pillars.
    if shrinkBase and shrinkBase:IsDescendantOf(child) then
        clearShrink()
    end
    if blackoutArena and blackoutArena:IsDescendantOf(child) then
        clearBlackout()
    end
end)
player.CharacterAdded:Connect(function()
    task.wait(0.15)
    rebuildCharacterEffects()
end)
local function onParticipationChanged()
    rebuildCharacterEffects()
    if not blackoutParticipant() then clearBlackout() end
end
player:GetAttributeChangedSignal("RoundParticipant"):Connect(onParticipationChanged)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(onParticipationChanged)
player:GetAttributeChangedSignal("VfxQualityTier"):Connect(rebuildCharacterEffects)
player:GetAttributeChangedSignal("ReduceMotion"):Connect(rebuildCharacterEffects)

local function worldDisasterActive()
    return currentPhase == "round"
        and (has("ShrinkingArena") or blackoutParticipant() or has("Tornado"))
end

ensureRenderLoop = function()
    if loopStarted or not worldDisasterActive() then return end
    loopStarted = true
    task.spawn(function()
        while worldDisasterActive() do
            local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled)
            local dt = task.wait(VfxQuality.decorativeInterval(tier.Name,
                player:GetAttribute("ReduceMotion") == true))
            if not worldDisasterActive() then break end
            -- Events may arrive while waiting: use the current hazard set.
            clock += dt

            if has("ShrinkingArena") then
                ensureShrinkVisuals()
                updateShrink()
            elseif #shrinkParts > 0 then
                clearShrink()
            end

            if blackoutParticipant() then
                ensureBlackoutVisuals()
                updateBlackout(tier, os.clock())
            elseif #blackoutParts > 0 then
                clearBlackout()
            end

            if has("Tornado") then
                refreshTornado(tier)
            elseif #tornadoSpiral.parts > 0 then
                TornadoSpiralKit.clear(tornadoSpiral)
            end
        end
        loopStarted = false
    end)
end

-- Attributes can arrive after the initial round packet.
player:GetAttributeChangedSignal("RoundParticipant"):Connect(ensureRenderLoop)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(ensureRenderLoop)
ensureRenderLoop()
