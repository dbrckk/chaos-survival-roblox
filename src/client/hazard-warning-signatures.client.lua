-- Client-only, budgeted physical warning signatures. The server warning
-- remains authoritative for impact position, lifetime, damage and collisions.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local WARNING_TAG = "ChaosDisappearingWarning"

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local WarningRules = require(ReplicatedStorage.Shared.HazardWarningSignatureRules)

local player = Players.LocalPlayer
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local folder = Instance.new("Folder")
folder.Name = "HazardWarningSignaturesLocal"
folder.Parent = workspace

local disappearingActive = false
local platformHighlights = {}
local currentPhase = "waiting"
local lastRoundNumber = nil

local warningEntries = {}
local touch = UserInputService.TouchEnabled
local ordinal = 0
local queued = false
local running = false
local reconcileWarnings
local ensureSampler
local updatePlatformHighlights

local function profile()
    -- Until the adaptive sampler publishes the first tier, Android must
    -- use Medium rather than briefly instantiating desktop High effects.
    return VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"),
        UserInputService.TouchEnabled)
end

local function localPart(group, className, name, size, frame, color, transparency)
    local part = Instance.new(className)
    part.Name = name
    part.Size = size
    part.CFrame = frame
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.Material = Enum.Material.Neon
    part.Color = color
    part.Transparency = transparency
    part.Parent = group
    return part
end

local function suspendSignature(entry)
    if entry.group then entry.group:Destroy(); entry.group = nil end
    entry.tier = nil
end

local function releaseWarning(warning)
    local entry = warningEntries[warning]
    if not entry then return end
    warningEntries[warning] = nil
    for _, connection in ipairs(entry.connections) do connection:Disconnect() end
    table.clear(entry.connections)
    suspendSignature(entry)
end

local function meteorSignature(warning, group, tierName, reduced, remaining, progress)
    local duration = remaining
    local center = warning.Position
    local initialHeight = reduced and 21 or (18 + 10 * progress)
    local column = localPart(
        group, "Part", "MeteorIncomingColumn",
        Vector3.new(0.45 + 0.30 * progress, initialHeight, 0.45 + 0.30 * progress),
        CFrame.new(center + Vector3.new(0, initialHeight * 0.5, 0)),
        Color3.fromRGB(255, 145, 55),
        reduced and 0.62 or (tierName == "Low" and 0.58 or 0.40)
    )
    if not reduced then
        TweenService:Create(column,
            TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            {
                Size = Vector3.new(0.75, 28, 0.75),
                CFrame = CFrame.new(center + Vector3.new(0, 14, 0)),
                Transparency = 0.88,
            }
        ):Play()
    end

    if tierName ~= "Low" and not reduced then
        local startY = 17.5 + (3 - 17.5) * progress
        local cap = localPart(
            group, "Part", "MeteorIncomingCap",
            Vector3.new(2.4, 0.20, 2.4),
            CFrame.new(center + Vector3.new(0, startY, 0)),
            Color3.fromRGB(255, 210, 100), 0.34 + 0.58 * progress
        )
        cap.Shape = Enum.PartType.Ball
        TweenService:Create(cap,
            TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            {Position = center + Vector3.new(0, 3, 0), Transparency = 0.92}
        ):Play()

        -- Hand-authored angular incoming fracture fins: only High can
        -- afford both blades; never obscure the actual warning disc.
        if tierName == "High" then
            for side = -1, 1, 2 do
                local offset = Vector3.new(side * 1.35, 0, 0)
                local blade = localPart(
                    group, "WedgePart", "MeteorEntryFin",
                    Vector3.new(0.18, 0.78, 2.0),
                    CFrame.new(center + offset + Vector3.new(0, startY + 1.2, 0))
                        * CFrame.Angles(math.rad(side * 30), math.rad(side * 25), math.rad(side * 20)),
                    Color3.fromRGB(255, 179, 77), 0.46
                )
                TweenService:Create(blade,
                    TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                    {
                        Position = center + offset + Vector3.new(0, 3.9, 0),
                        Transparency = 0.94,
                    }
                ):Play()
            end
        end
    end
end

-- BombChargeKit (hazard-warning-visuals) is the sole 3D bomb renderer.
-- This system owns ONLY the readable ground target cross. Previously both
-- scripts spawned falling spherical bombs, producing double silhouettes and
-- up to five unnecessary duplicate Parts per concurrent warning on Android.
local function bombSignature(warning, group, tierName, reduced, remaining, progress)
    local center = warning.Position
    local length = tierName == "Low" and 6.5 or 8.5
    local displayedLength = reduced and length or (length * (1 - 0.58 * progress))
    local axes = tierName == "Low" and not reduced and 1 or 2

    for axis = 1, axes do
        local size = axis == 1
            and Vector3.new(displayedLength, 0.11, 0.55)
            or Vector3.new(0.55, 0.11, displayedLength)
        local arm = localPart(
            group, "Part", axis == 1 and "BombCrossA" or "BombCrossB",
            size, CFrame.new(center + Vector3.new(0, 0.14, 0)),
            axis == 1 and Color3.fromRGB(255, 65, 65)
                or Color3.fromRGB(255, 115, 80), reduced and 0.37 or 0.28
        )
        if not reduced then
            TweenService:Create(arm,
                TweenInfo.new(remaining, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
                {
                    Size = axis == 1
                        and Vector3.new(length * 0.42, 0.11, 0.55)
                        or Vector3.new(0.55, 0.11, length * 0.42),
                    Transparency = 0.76,
                }
            ):Play()
        end
    end
end

local function paint(candidate, tier)
    local warning, entry = candidate.warning, candidate.entry
    if entry.group and entry.group.Parent and entry.tier == tier then return end
    suspendSignature(entry)
    local snapshot = candidate.snapshot
    local group = Instance.new("Folder")
    group.Name = snapshot.Kind .. "WarningSignature"
    group.Parent = folder
    entry.group, entry.tier = group, tier

    if snapshot.Kind == "Meteor" then
        meteorSignature(warning, group, tier, false, candidate.remaining, snapshot.Progress)
    else
        bombSignature(warning, group, tier, false, candidate.remaining, snapshot.Progress)
    end
    Debris:AddItem(group, candidate.remaining + 0.06)
end

local function liveRoot(camera)
    if player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true then return nil end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local subject = camera and camera.CameraSubject
    return root and root:IsA("BasePart") and humanoid and humanoid.Health > 0
        and subject and (subject == humanoid or subject:IsDescendantOf(character)) and root or nil
end

reconcileWarnings = function()
    if currentPhase ~= "round" then return end
    local camera = workspace.CurrentCamera
    local tier = profile().Name
    local limit = WarningRules.decorationLimit(tier, touch,
        player:GetAttribute("ReduceMotion") == true, player:GetAttribute("OptionalVfxPressure"))
    local viewer = camera and camera.CFrame.Position
    local look = camera and camera.CFrame.LookVector
    local root = camera and liveRoot(camera)
    local now = workspace:GetServerTimeNow()
    local candidates, wanted = {}, {}
    for warning, entry in pairs(warningEntries) do
        local round = WarningRules.roundId(warning:GetAttribute("WarningRound"))
        local start, duration = warning:GetAttribute("WarningStartedAt"), warning:GetAttribute("WarningDuration")
        local finished = type(start) == "number" and type(duration) == "number"
            and duration > 0 and now >= start + duration
        if warning.Parent ~= workspace or (round and lastRoundNumber and round < lastRoundNumber)
            or finished or (not round and now - entry.seenAt > 5) then
            releaseWarning(warning)
        elseif limit > 0 and viewer and look then
            local snapshot = WarningRules.snapshot(warning, now)
            if snapshot and WarningRules.matchesRound(snapshot.RoundNumber, currentPhase, lastRoundNumber) then
                local offset = warning.Position - viewer
                local clearance = root and (root.Position - warning.Position - Vector3.new(0, 1, 0)).Magnitude
                    - snapshot.EndSize * 0.5 or nil
                local remaining = snapshot.StartedAt + snapshot.Duration - now
                local urgency, bucket, distance = WarningRules.decorationRank(
                    offset.Magnitude, offset:Dot(look), clearance, remaining, touch, entry.group ~= nil)
                if urgency ~= nil then
                    candidates[#candidates + 1] = {warning = warning, entry = entry,
                        snapshot = snapshot, remaining = remaining, urgency = urgency,
                        bucket = bucket, distance = distance}
                end
            end
        end
    end
    table.sort(candidates, function(a, b)
        if a.urgency ~= b.urgency then return a.urgency < b.urgency end
        if a.bucket ~= b.bucket then return a.bucket < b.bucket end
        if a.distance ~= b.distance then return a.distance < b.distance end
        return a.entry.ordinal < b.entry.ordinal
    end)
    for i = 1, math.min(limit, #candidates) do wanted[candidates[i].warning] = true end
    -- Release first so a camera turn or tier change never exceeds budget.
    for warning, entry in pairs(warningEntries) do
        if not wanted[warning] or entry.tier ~= tier then suspendSignature(entry) end
    end
    for i = 1, math.min(limit, #candidates) do paint(candidates[i], tier) end
end

local function queueRefresh()
    if queued then return end
    queued = true
    task.defer(function()
        queued = false
        reconcileWarnings()
        ensureSampler()
    end)
end

local function bindWarning(warning)
    if not warning:IsA("BasePart") or warning.Parent ~= workspace
        or (warning.Name ~= "MeteorWarning" and warning.Name ~= "BombWarning")
        or warningEntries[warning] then return end

    ordinal += 1
    local entry = {connections = {}, ordinal = ordinal, seenAt = workspace:GetServerTimeNow()}
    warningEntries[warning] = entry
    for _, name in ipairs({"WarningKind", "WarningStartedAt", "WarningDuration",
        "WarningStartSize", "WarningEndSize", "WarningRound"}) do
        table.insert(entry.connections, warning:GetAttributeChangedSignal(name):Connect(queueRefresh))
    end
    queueRefresh()
end

workspace.ChildAdded:Connect(bindWarning)
workspace.ChildRemoved:Connect(function(child)
    if warningEntries[child] then
        releaseWarning(child)
        queueRefresh()
    end
end)
for _, child in ipairs(workspace:GetChildren()) do bindWarning(child) end

for _, key in ipairs({"ReduceMotion", "VfxQualityTier", "OptionalVfxPressure"}) do
    player:GetAttributeChangedSignal(key):Connect(queueRefresh)
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(queueRefresh)

local function removePlatformHighlight(part)
    local highlight = platformHighlights[part]
    if highlight then
        platformHighlights[part] = nil
        if highlight.Parent then
            highlight:Destroy()
        end
    end
end

local function clearPlatformHighlights()
    for part in pairs(platformHighlights) do
        removePlatformHighlight(part)
    end
end

updatePlatformHighlights = function()
    if not disappearingActive then
        clearPlatformHighlights()
        return
    end

    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    local platforms = arena and arena:FindFirstChild("Platforms")
    if not platforms then
        -- Streaming or map replacement can remove the deck while the
        -- disaster is still active. Local Highlights keep an Adornee
        -- reference alive, so clear them rather than retaining old maps.
        clearPlatformHighlights()
        return
    end

    local tier = profile()
    local style = WarningRules.platformHighlightStyle(tier.Name)
    local camera = workspace.CurrentCamera
    local seen = {}

    -- The server tags only the physical warning deck(s), usually one
    -- or two. Never scan 200+ normal platforms at 8Hz on Android;
    -- their Neon material alone was never proof of a collapse.
    for _, part in ipairs(CollectionService:GetTagged(WARNING_TAG)) do
        if part:IsA("BasePart")
            and part.Parent == platforms
            and part:GetAttribute("CollapsePhase") == "Warning"
            and part.CanCollide
            and part.Transparency < 0.75
        then
            if not camera then continue end
            local relative = part.CFrame:PointToObjectSpace(camera.CFrame.Position)
            local size = part.Size
            local x = math.max(0, math.abs(relative.X) - size.X * 0.5)
            local y = math.max(0, math.abs(relative.Y) - size.Y * 0.5)
            local z = math.max(0, math.abs(relative.Z) - size.Z * 0.5)
            local reach = (touch and 64 or 100) + (platformHighlights[part] and 7 or 0)
            if x*x + y*y + z*z > reach*reach then continue end
            seen[part] = true
            if not platformHighlights[part] then
                local highlight = Instance.new("Highlight")
                highlight.Name = "DisappearingPlatformWarningLocal"
                highlight.Adornee = part
                highlight.DepthMode = Enum.HighlightDepthMode.Occluded
                highlight.FillColor = Color3.fromRGB(255, 190, 45)
                highlight.OutlineColor = Color3.fromRGB(255, 235, 120)
                highlight.Parent = folder
                platformHighlights[part] = highlight
            end
            -- Auto-quality can change mid-disaster. Reconfigure the same
            -- Highlight; no new Instance or per-frame tween is required.
            local highlight = platformHighlights[part]
            -- Roblox stores Highlight transparencies as float32. Exact
            -- equality would rewrite the same value every 0.12 seconds
            -- (for example 0.92 becomes 0.9200000167 on readback).
            if math.abs(highlight.FillTransparency - style.FillTransparency) > 0.0001 then
                highlight.FillTransparency = style.FillTransparency
            end
            if math.abs(highlight.OutlineTransparency - style.OutlineTransparency) > 0.0001 then
                highlight.OutlineTransparency = style.OutlineTransparency
            end
        end
    end

    for part in pairs(platformHighlights) do
        if not seen[part] or not part.Parent then
            removePlatformHighlight(part)
        end
    end
end

local collapseCount = 0
local collapseTagged = {}
local function noteCollapse(part, present)
    if present and not collapseTagged[part] then
        collapseTagged[part] = true
        collapseCount += 1
    elseif not present and collapseTagged[part] then
        collapseTagged[part] = nil
        collapseCount -= 1
        removePlatformHighlight(part)
    end
    queueRefresh()
end
for _, part in ipairs(CollectionService:GetTagged(WARNING_TAG)) do noteCollapse(part, true) end
CollectionService:GetInstanceAddedSignal(WARNING_TAG):Connect(function(part) noteCollapse(part, true) end)
CollectionService:GetInstanceRemovedSignal(WARNING_TAG):Connect(function(part) noteCollapse(part, false) end)

ensureSampler = function()
    if running or currentPhase ~= "round" then return end
    if disappearingActive then updatePlatformHighlights() end
    if next(warningEntries) == nil and (not disappearingActive or collapseCount == 0) then return end
    running = true
    task.spawn(function()
        while currentPhase == "round"
            and (next(warningEntries) ~= nil or (disappearingActive and collapseCount > 0)) do
            task.wait(0.13)
            if currentPhase == "round" then
                reconcileWarnings()
                if disappearingActive then updatePlatformHighlights() end
            end
        end
        running = false
    end)
end

stateEvent.OnClientEvent:Connect(require(ReplicatedStorage.Shared.RoundSnapshotOrder).observer(function(state)
    local incoming = WarningRules.roundId(state.roundNumber)
    if incoming and lastRoundNumber and incoming < lastRoundNumber then return end
    local phaseChanged = currentPhase ~= state.phase
    local newRound = incoming and incoming ~= lastRoundNumber
    if incoming then lastRoundNumber = incoming end
    currentPhase = state.phase
    disappearingActive = currentPhase == "round" and type(state.disasterIds) == "table"
        and table.find(state.disasterIds, "DisappearingPlatforms") ~= nil

    if not disappearingActive then clearPlatformHighlights() end
    if currentPhase ~= "round" then
        if phaseChanged or newRound then
            for warning in pairs(warningEntries) do
                local round = WarningRules.roundId(warning:GetAttribute("WarningRound"))
                if not round or not lastRoundNumber or round <= lastRoundNumber then
                    releaseWarning(warning)
                end
            end
        end
        return
    end

    if phaseChanged or newRound then
        for _, child in ipairs(workspace:GetChildren()) do bindWarning(child) end
    end
    queueRefresh()
end))
