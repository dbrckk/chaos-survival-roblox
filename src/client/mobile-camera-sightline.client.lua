-- Keep the local avatar readable on Android when a nearby arena
-- support or another survivor blocks the third-person camera. Cosmetic
-- local fading only; no physics, replication or server gameplay changes.
local UserInputService = game:GetService("UserInputService")
if not UserInputService.TouchEnabled then return end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CameraOcclusionRules = require(ReplicatedStorage.Shared.CameraOcclusionRules)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)
local CameraSightlineFilterCache = require(script.Parent.CameraSightlineFilterCache)

local player = Players.LocalPlayer
local roundState = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local activePhase = "waiting"
-- Two ray samples protect both the head and torso on small Android
-- screens. One metal girder may hide the torso while another obscures the
-- head. Never soften more than TWO actual arena structural blockers.
local fadedStructures = {} -- BasePart -> original modifier and short-lived connections
local fadeValue = 0.72
local STRUCTURAL_SIGHTLINE_HEIGHTS = {1.25, 3.05}
local lastCamera = nil
local structuralFilter = CameraSightlineFilterCache.new(
    CameraOcclusionRules.arenaRaycastParams
)

-- The Android screenshots showed players overlapping directly in front
-- of the lens. Soften at most TWO actual sightline blockers, rather than
-- arbitrarily picking only one (which leaves the next one covering the
-- whole screen). A locally faded player remains recognisable and collidable.
local fadedAvatars = {} -- Model -> { BasePart -> original modifier }
local avatarConnections = {} -- Model -> RBXScriptConnection
local avatarFade = CameraOcclusionRules.localModifier()

local function restoreAvatar(model)
    local connection = avatarConnections[model]
    if connection then
        connection:Disconnect()
        avatarConnections[model] = nil
    end
    local originalParts = fadedAvatars[model]
    if not originalParts then return end
    for part, original in pairs(originalParts) do
        if part and part.Parent
            and math.abs(part.LocalTransparencyModifier - avatarFade) < 0.001 then
            -- Yield to native Roblox camera fade or other local cosmetics
            -- if they changed the value while we owned it.
            part.LocalTransparencyModifier = original
        end
    end
    fadedAvatars[model] = nil
end

local function restoreAvatars()
    for model in pairs(fadedAvatars) do
        restoreAvatar(model)
    end
end

local function fadeDescendant(originals, instance)
    if not instance:IsA("BasePart") or originals[instance] ~= nil
        or instance.LocalTransparencyModifier >= 0.55 then
        return
    end
    originals[instance] = instance.LocalTransparencyModifier
    instance.LocalTransparencyModifier = avatarFade
end

local function applyAvatarFades(selected)
    local wanted = {}
    for _, model in ipairs(selected) do
        wanted[model] = true
    end
    for model in pairs(fadedAvatars) do
        if not wanted[model] or not model.Parent then
            restoreAvatar(model)
        end
    end
    for _, model in ipairs(selected) do
        if model.Parent and not fadedAvatars[model] then
            local originals = {}
            fadedAvatars[model] = originals
            -- One initial scan per selected avatar, NOT a full
            -- GetDescendants traversal every 180 ms on Android.
            for _, part in ipairs(model:GetDescendants()) do
                fadeDescendant(originals, part)
            end
            -- Accessories and streamed body parts are faded as they
            -- arrive. Disconnect when the avatar stops blocking the lens
            -- or is removed, avoiding a permanent per-avatar subscription.
            avatarConnections[model] = model.DescendantAdded:Connect(function(descendant)
                if fadedAvatars[model] ~= originals then return end
                fadeDescendant(originals, descendant)
                -- Some streamed accessories arrive already populated.
                -- Scan only that NEW accessory (once), never the entire
                -- avatar on every camera tick.
                if descendant:IsA("Accessory") or descendant:IsA("Model") then
                    for _, piece in ipairs(descendant:GetDescendants()) do
                        fadeDescendant(originals, piece)
                    end
                end
            end)
        end
    end
end

local function refreshAvatarOccluder(camera, localRoot, localCharacter)
    local focus = localRoot.Position + Vector3.new(0, 1.25, 0)
    local cameraPosition = camera.CFrame.Position
    local candidates = {}
    local function consider(model)
        if not model or not model.Parent or model == localCharacter then
            return
        end
        local humanoid = model:FindFirstChildOfClass("Humanoid")
        local root = model:FindFirstChild("HumanoidRootPart")
        if not humanoid or humanoid.Health <= 0
            or not root or not root:IsA("BasePart") then
            return
        end
        local score = CameraOcclusionRules.avatarOcclusion(
            cameraPosition, focus, root.Position + Vector3.new(0, 1.0, 0)
        )
        local head = model:FindFirstChild("Head")
        if head and head:IsA("BasePart") then
            local headScore = CameraOcclusionRules.avatarOcclusion(
                cameraPosition, focus, head.Position
            )
            -- Raised avatars on ramps can obscure the camera with their
            -- upper body even when their HumanoidRootPart is out of line.
            if headScore and (not score or headScore < score) then
                score = headScore
            end
        end
        if score then
            -- Prefer incumbents slightly to prevent alternating between
            -- similarly close teammates in a dense round.
            if fadedAvatars[model] then
                score -= 0.4
            end
            candidates[#candidates + 1] = { model = model, score = score }
        end
    end

    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player then
            consider(other.Character)
        end
    end
    local bots = workspace:FindFirstChild("AISurvivors")
    if bots then
        local inspected = 0
        for _, model in ipairs(bots:GetChildren()) do
            if model:IsA("Model") then
                consider(model)
                inspected += 1
                if inspected >= 32 then break end
            end
        end
    end
    applyAvatarFades(CameraOcclusionRules.chooseOccluders(candidates, 2))
end

local function protectedRoute(part)
    return CameraOcclusionRules.protectRoute(part:GetAttribute("CollapsePhase"),
        part:GetAttribute("BridgeShutterPhase"))
end

local function restoreStructural(part)
    local record = fadedStructures[part]
    if not record then return end
    fadedStructures[part] = nil
    for _, connection in ipairs(record.connections) do connection:Disconnect() end
    if part.Parent and math.abs(part.LocalTransparencyModifier - fadeValue) < 0.001 then
        -- Yield to the native camera when another visibility owner has
        -- already replaced this local modifier.
        part.LocalTransparencyModifier = record.original
    end
end

local function softenStructural(part)
    if fadedStructures[part] or not part.Parent or not part.CanCollide
        or protectedRoute(part) then return end
    local original = part.LocalTransparencyModifier
    if original >= 0.55 then return end
    local record = {original = original, connections = {}}
    fadedStructures[part] = record
    local function releaseWhenUnsafe()
        if fadedStructures[part] == record
            and (not part:IsDescendantOf(workspace) or not part.CanCollide or protectedRoute(part)) then
            restoreStructural(part)
        end
    end
    -- At most two currently faded blockers own listeners. Restore the
    -- server's solid warning deck immediately, not at the next ray sample.
    for _, key in ipairs({"CollapsePhase", "BridgeShutterPhase"}) do
        table.insert(record.connections, part:GetAttributeChangedSignal(key):Connect(releaseWhenUnsafe))
    end
    table.insert(record.connections, part:GetPropertyChangedSignal("CanCollide"):Connect(releaseWhenUnsafe))
    table.insert(record.connections, part.AncestryChanged:Connect(releaseWhenUnsafe))
    part.LocalTransparencyModifier = fadeValue
end

local function restoreStructures()
    for part in pairs(fadedStructures) do
        restoreStructural(part)
    end
end

local function restore()
    structuralFilter:clear()
    restoreAvatars()
    restoreStructures()
    lastCamera = nil
end

-- Camera ownership can change between two 180 ms Android sightline
-- samples. Release every local fade immediately when Roblox hands the
-- camera to a spectator/cinematic, rather than showing a foreign view with
-- locally hidden players for another sampling interval. One pair of
-- property listeners is owned by the current Camera and disconnected on
-- replacement; no extra polling loop or camera transform writes.
local cameraWatch = nil
local cameraConnections = {}
local function bindCameraWatch()
    local camera = workspace.CurrentCamera
    if camera == cameraWatch then return end
    for _, connection in ipairs(cameraConnections) do
        connection:Disconnect()
    end
    table.clear(cameraConnections)
    restore()
    cameraWatch = camera
    if not camera then return end
    local function releaseForeignCamera()
        if camera ~= workspace.CurrentCamera then return end
        local localCharacter = player.Character
        local localHumanoid = localCharacter
            and localCharacter:FindFirstChildOfClass("Humanoid")
        local subject = camera.CameraSubject
        if camera.CameraType == Enum.CameraType.Scriptable
            or not localHumanoid or localHumanoid.Health <= 0
            or not subject
            or (subject ~= localHumanoid
                and not subject:IsDescendantOf(localCharacter)) then
            restore()
        end
    end
    table.insert(cameraConnections,
        camera:GetPropertyChangedSignal("CameraSubject")
            :Connect(releaseForeignCamera))
    table.insert(cameraConnections,
        camera:GetPropertyChangedSignal("CameraType")
            :Connect(releaseForeignCamera))
    releaseForeignCamera()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCameraWatch)
bindCameraWatch()

local function supportedTarget(part, arena, base)
    local platforms = arena:FindFirstChild("Platforms")
    local mechanics = arena:FindFirstChild("Mechanics")
    local spawns = arena:FindFirstChild("Spawns")
    local decor = arena:FindFirstChild("Decor")
    local helixCircuit = arena:FindFirstChild("HelixCircuit")
    -- Never fade disappearing floors, mobility pads or ordinary platforms:
    -- players need to see their actual traversable routes. A designated
    -- skybridge may soften slightly when it occludes the local avatar.
    if platforms and part:IsDescendantOf(platforms)
        and part:GetAttribute("ChaosSkybridge") ~= true then
        return false
    end
    return part ~= base
        and part:IsA("BasePart")
        and part:IsDescendantOf(arena)
        and part.Anchored
        and part.CanCollide
        and not protectedRoute(part)
        and part.Transparency < 0.35
        and part.Material ~= Enum.Material.Neon
        -- Decorations, warning areas, lifts, and mobile wayfinding are
        -- never faded: they carry essential gameplay information.
        and (not mechanics or not part:IsDescendantOf(mechanics))
        and (not spawns or not part:IsDescendantOf(spawns))
        and (not decor or not part:IsDescendantOf(decor))
        -- Helix, entry and core ramps carry real Orbital collision routes.
        -- Keep them readable even if a future camera filter is broadened.
        and (not helixCircuit or not part:IsDescendantOf(helixCircuit))
end

local function canSample()
    return (activePhase == "ready" or activePhase == "round")
        and player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
end

local function update()
    local camera = workspace.CurrentCamera
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local subject = camera and camera.CameraSubject
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    local base = arena and arena:FindFirstChild("Base")
    if camera ~= lastCamera then
        restore()
        lastCamera = camera
    end
    -- The round/participation attributes can lag behind spectator and
    -- respawn camera handoffs. Never fade world geometry or other avatars
    -- while Roblox is following another player's Humanoid/Part. Mirror
    -- the stricter ownership rule already used by movement-feel.
    if not camera or camera.CameraType == Enum.CameraType.Scriptable
        or camera.ViewportSize.X <= 0 or camera.ViewportSize.Y <= 0
        or not humanoid or humanoid.Parent ~= character
        or humanoid.Health <= 0
        or not subject
        or (subject ~= humanoid and not subject:IsDescendantOf(character))
        or not root or not root:IsA("BasePart") or root.Parent ~= character
        or not arena or not base or not base:IsA("BasePart") then
        restore()
        return
    end

    local start = camera.CFrame.Position
    local focus = root.Position + Vector3.new(0, 1.25, 0)
    local toAvatar = focus - start
    local distance = toAvatar.Magnitude
    -- First-person views and spectator/zoomed-out cameras must not alter
    -- the appearance of the surrounding arena.
    if distance < 4 or distance > 32 then
        restore()
        return
    end

    -- Include only the replicated arena for structural occlusion. A
    -- different survivor, bot, local particle shell or hazard marker may
    -- stand closer to the lens than an opaque column; none should prevent
    -- the column from being tested. Avatars are handled independently.
    -- Reuse the same include-only filter for unchanged streamed geometry.
    -- Two bounded rays per 180 ms sample (not per frame) are enough to
    -- capture a waist-level girder AND an upper-head blocking support.
    local params = structuralFilter:get(arena, base)
    local candidates = {}
    if params then
        for _, height in ipairs(STRUCTURAL_SIGHTLINE_HEIGHTS) do
            local target = root.Position + Vector3.new(0, height, 0)
            local hit = workspace:Raycast(start, target - start, params)
            if hit and supportedTarget(hit.Instance, arena, base) then
                candidates[#candidates + 1] = hit.Instance
            end
        end
    end
    local wanted = {}
    for _, part in ipairs(
        CameraOcclusionRules.chooseStructuralBlockers(candidates, 2)
    ) do
        wanted[part] = true
    end
    for part in pairs(fadedStructures) do
        if not wanted[part] or not part.Parent then
            restoreStructural(part)
        end
    end
    for part in pairs(wanted) do softenStructural(part) end

    refreshAvatarOccluder(camera, root, character)
end

local sampling = false
local sampleGeneration = 0

local syncSampling
local function runSample(generation)
    if generation ~= sampleGeneration then return end
    if not canSample() then
        syncSampling()
        return
    end
    update()
    task.delay(0.18, runSample, generation)
end

syncSampling = function()
    local needed = canSample()
    if needed == sampling then return end
    sampling = needed
    sampleGeneration += 1
    if needed then
        runSample(sampleGeneration)
    else
        -- Restore immediately on elimination or return to lobby. A
        -- callback already queued for the last sample cannot fade again.
        restore()
    end
end

roundState.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    activePhase = state.phase
    syncSampling()
end))
player:GetAttributeChangedSignal("RoundParticipant"):Connect(syncSampling)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(syncSampling)
player.CharacterRemoving:Connect(restore)
