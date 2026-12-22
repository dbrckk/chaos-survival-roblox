local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local DisasterResidue = require(ReplicatedStorage.Shared.DisasterResidue)
local ImpactSetpieceRules = require(ReplicatedStorage.Shared.ImpactSetpieceRules)
local VisualTheme = require(ReplicatedStorage.Shared.VisualTheme)
local AftermathSurfaceKit = require(script.Parent.AftermathSurfaceKit)
local ImpactSurfaceScarKit = require(script.Parent.ImpactSurfaceScarKit)
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local stateEvent = remotes:WaitForChild("RoundState")
local impactEvent = remotes:WaitForChild("HazardImpactFeedback")

local folder = Instance.new("Folder")
folder.Name = "DisasterResidueLocal"
folder.Parent = workspace

local phase = "waiting"
local previousPhase = "waiting"
local lastIds = {}
local lastRoundNumber = nil
local arenaId
local roundToken = 0

local function tier()
    -- Android must not start with a temporary desktop High residue budget.
    return VfxQuality.deviceTier(
        player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled
    )
end

local function clearResidue(duration)
    roundToken += 1
    local children = folder:GetChildren()
    if #children == 0 then
        return
    end

    for _, instance in ipairs(children) do
        if instance:IsA("BasePart") then
            TweenService:Create(
                instance,
                TweenInfo.new(duration or 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                {Transparency = 1}
            ):Play()
            Debris:AddItem(instance, (duration or 0.25) + 0.08)
        else
            instance:Destroy()
        end
    end
end

local function arenaBase()
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    local base = arena and arena:FindFirstChild("Base")
    if arenaId and arena and arena:GetAttribute("VariantId") ~= arenaId then return nil end
    return base and base:IsA("BasePart") and base or nil
end

local supportByPiece = {}
local observedSupports = {}

local function forgetSupport(support)
    local record = observedSupports[support]
    if not record then return end
    observedSupports[support] = nil
    for _, connection in ipairs(record.connections) do connection:Disconnect() end
    for piece in pairs(record.pieces) do
        supportByPiece[piece] = nil
        piece:Destroy()
    end
end

folder.ChildRemoved:Connect(function(piece)
    local support = supportByPiece[piece]
    if not support then return end
    supportByPiece[piece] = nil
    local record = observedSupports[support]
    if not record then return end
    record.pieces[piece] = nil
    if next(record.pieces) == nil then forgetSupport(support) end
end)

local function linkSurface(piece, support)
    local record = observedSupports[support]
    if not record then
        record = {connections = {}, pieces = {}}
        observedSupports[support] = record
        local function invalidate() forgetSupport(support) end
        for _, name in ipairs({"Size", "CFrame", "CanCollide", "Anchored"}) do
            table.insert(record.connections, support:GetPropertyChangedSignal(name):Connect(invalidate))
        end
        for _, name in ipairs({"CollapsePhase", "BridgeShutterPhase", "ShrinkBoundaryActive"}) do
            table.insert(record.connections, support:GetAttributeChangedSignal(name):Connect(invalidate))
        end
        table.insert(record.connections, support.AncestryChanged:Connect(invalidate))
    end
    record.pieces[piece] = true
    supportByPiece[piece] = support
end

local surfaceQuery = RaycastParams.new()
surfaceQuery.FilterType = Enum.RaycastFilterType.Include
surfaceQuery.IgnoreWater = true
surfaceQuery.RespectCanCollide = true

local function surfaceAt(position, floorOnly)
    if typeof(position) ~= "Vector3" then return nil end
    local base = arenaBase()
    if not base or base:GetAttribute("ShrinkBoundaryActive") == true then return nil end
    local platforms = base.Parent:FindFirstChild("Platforms")
    surfaceQuery.FilterDescendantsInstances = (floorOnly or not platforms)
        and {base} or {base, platforms}
    -- Impact positions are already authored near the ground: a distant
    -- roof above or a pretend floor under an empty spot is not the hit.
    local result = workspace:Raycast(position + Vector3.new(0, 2.5, 0),
        Vector3.new(0, -11, 0), surfaceQuery)
    local support = result and result.Instance
    if not support or not support:IsA("BasePart")
        or (support ~= base and (floorOnly or not platforms or support.Parent ~= platforms))
        or not support.CanCollide or not support.Anchored or support.Transparency >= 0.75
        or result.Normal.Y < 0.62 or support:GetAttribute("CollapsePhase") ~= nil then
        return nil
    end
    local shutter = support:GetAttribute("BridgeShutterPhase")
    if shutter ~= nil and shutter ~= "Idle" then return nil end
    local p, size = support.CFrame:PointToObjectSpace(result.Position), support.Size
    local clearance = DisasterResidue.edgeClearance(size.X, size.Z, p.X, p.Z)
    if clearance < 0.65 then return nil end
    return result.Position + result.Normal * 0.035, result.Normal,
        result.Material, support.Color, support, clearance
end

local function flatCFrame(position, normal, yaw)
    local up = normal.Magnitude > 0.01 and normal.Unit or Vector3.new(0, 1, 0)
    local tangent = math.abs(up:Dot(Vector3.new(0, 0, 1))) > 0.96
        and Vector3.new(1, 0, 0)
        or Vector3.new(0, 0, 1)
    local right = tangent:Cross(up).Unit
    local forward = up:Cross(right).Unit
    return CFrame.fromMatrix(position, right, up, forward)
        * CFrame.Angles(0, math.rad(yaw or 0), 0)
end

local function makePart(name, size, cframe, color, material, transparency)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.CFrame = cframe
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.Material = material or Enum.Material.SmoothPlastic
    part.Color = color
    part.Transparency = transparency or 0.45
    part:SetAttribute("ResidueCreatedAt", os.clock())
    part.Parent = folder
    return part
end

local function fadeLater(part, lifetime, settlement)
    local createdInRound = roundToken
    if settlement then
        -- Do not restart a color tween after the enclosing round or map
        -- has cleared. Old fading geometry is cleaned by Debris separately.
        task.delay(settlement.StartAfter, function()
            if createdInRound == roundToken and part.Parent then
                TweenService:Create(
                    part,
                    TweenInfo.new(settlement.Duration,
                        Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                    {
                        Color = settlement.Color,
                        Transparency = math.max(part.Transparency,
                            settlement.Transparency),
                    }
                ):Play()
            end
        end)
    end
    task.delay(math.max(0.2, lifetime - 0.8), function()
        if part.Parent then
            TweenService:Create(
                part,
                TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                {Transparency = 1}
            ):Play()
        end
    end)
    Debris:AddItem(part, lifetime + 0.05)
end

local function makeDisc(name, position, diameter, profile, transparency, lifetime, floorOnly)
    local surface, normal, _, _, support, clearance = surfaceAt(position, floorOnly)
    if not surface then
        return
    end

    diameter = math.min(diameter, clearance * 2)
    local disc = makePart(
        name,
        Vector3.new(0.035, diameter, diameter),
        flatCFrame(surface, normal, 0) * CFrame.Angles(0, 0, math.rad(90)),
        profile.Color,
        profile.Material,
        transparency
    )
    disc.Shape = Enum.PartType.Cylinder
    linkSurface(disc, support)
    fadeLater(disc, lifetime)
end

local function makeCracks(name, position, radius, profile, count, lifetime, floorOnly)
    local surface, normal, _, _, support, clearance = surfaceAt(position, floorOnly)
    if not surface then
        return
    end

    radius = math.min(radius, clearance)
    local base = flatCFrame(surface, normal, 0)
    for i = 1, count do
        local angle = ((i - 1) / count) * 360 + ((i * 31) % 17)
        local length = radius * (0.50 + ((i * 13) % 30) / 100)
        local line = makePart(
            name .. i,
            Vector3.new(0.10, 0.028, length),
            base
                * CFrame.Angles(0, math.rad(angle), 0)
                * CFrame.new(0, 0.01, -length * 0.42),
            profile.Color:Lerp(Color3.new(0, 0, 0), 0.22),
            profile.Material,
            0.38
        )
        linkSurface(line, support)
        fadeLater(line, lifetime)
    end
end

local function remainingParts(limit)
    return math.max(0, limit - #folder:GetChildren())
end

local function trimBudget(reserve)
    local children = folder:GetChildren()
    local totalLimit = DisasterResidue.impactPartLimit(tier().Name)
    local reserved = math.clamp(math.floor(tonumber(reserve) or 0), 0, totalLimit)
    local limit = totalLimit - reserved
    if #children <= limit then return end

    -- Make space BEFORE spawning another impact or result motif. Otherwise
    -- Double Chaos could allocate 6 new pieces and destroy 6 old pieces on
    -- each impact, spiking Android instance churn above the live cap.
    table.sort(children, function(a, b)
        return (a:GetAttribute("ResidueCreatedAt") or 0)
            < (b:GetAttribute("ResidueCreatedAt") or 0)
    end)
    for i = 1, #children - limit do
        children[i]:Destroy()
    end
end

local function makeFragments(position, radius, profile, count, lifetime, floorOnly)
    local surface, normal, _, _, support, clearance = surfaceAt(position, floorOnly)
    if not surface then
        return
    end

    radius = math.min(radius, clearance)
    local base = flatCFrame(surface, normal, 0)
    for i = 1, count do
        local angle = ((i - 1) / count) * math.pi * 2 + ((i * 17) % 13) * 0.04
        local distance = radius * (0.24 + ((i * 19) % 36) / 100)
        local localOffset = Vector3.new(
            math.cos(angle) * distance,
            0.06,
            math.sin(angle) * distance
        )
        local shard = makePart(
            "ResidueFragment" .. i,
            Vector3.new(
                0.18 + (i % 3) * 0.07,
                0.08 + (i % 2) * 0.05,
                0.26 + (i % 4) * 0.08
            ),
            base
                * CFrame.new(localOffset)
                * CFrame.Angles(
                    math.rad((i * 23) % 35),
                    math.rad((i * 41) % 180),
                    math.rad((i * 29) % 28)
                ),
            profile.Color:Lerp(Color3.fromRGB(28, 30, 36), 0.52),
            profile.Material,
            0.20
        )
        linkSurface(shard, support)
        fadeLater(shard, lifetime)
    end
end

local function impactResidue(payload)
    -- Same finite-coordinate/color guard as the transient client impact VFX.
    -- Reject before camera distance, arena raycast or constructing scars.
    if not ImpactSetpieceRules.isForRound(payload, phase, lastRoundNumber) then
        return
    end
    local kind = tostring(payload.kind or "")
    if kind ~= "Meteor" and kind ~= "Bomb" then return end

    local position = payload.position

    local quality = tier()
    local spectator = player:GetAttribute("RoundEliminated") == true
        or player:GetAttribute("RoundParticipant") ~= true
    local camera = workspace.CurrentCamera
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local viewer = spectator and camera and camera.CFrame.Position
        or (root and root.Position)
        or (camera and camera.CFrame.Position)
    if not viewer or not ImpactSurfaceScarKit.visible(
        phase, kind, quality.Name, (position - viewer).Magnitude
    ) then
        return
    end

    local disasterId = kind == "Meteor" and "Meteors" or "Bombs"
    local profile = DisasterResidue.get(disasterId)
    if not profile then return end

    local surface, normal, groundMaterial, groundColor, support, clearance = surfaceAt(position)
    if not surface then return end
    -- Exactly one arena raycast per eligible event; all pieces share the same
    -- surface normal. Ground scar silhouettes remain client-only.
    local frame = flatCFrame(surface, normal, 0)
    local radius = math.min(ImpactSetpieceRules.safeRadius(payload.radius), clearance / 0.64)
    if radius < 2 then return end
    local reduced = player:GetAttribute("ReduceMotion") == true
    trimBudget(ImpactSurfaceScarKit.partCount(quality.Name, reduced))
    local pieces = ImpactSurfaceScarKit.build(
        folder, frame, kind, quality.Name,
        groundMaterial, groundColor, profile.Color, radius, reduced
    )
    local lifetime = DisasterResidue.impactLifetime(quality.Name)
    for _, piece in ipairs(pieces) do
        linkSurface(piece, support)
        piece:SetAttribute("ResidueCreatedAt", os.clock())
        local aging = ImpactSurfaceScarKit.settlement(
            quality.Name, reduced, piece.Color, lifetime
        )
        fadeLater(piece, lifetime, aging)
    end
    trimBudget()
end

local function warningResidue(instance)
    if not instance:IsA("BasePart") then
        return
    end

    local id
    if instance.Name == "FreezeWarning" then
        id = "Freeze"
    elseif instance.Name == "JumpShockWarning" then
        id = "JumpShock"
    else
        return
    end

    local token = roundToken
    local duration = DisasterResidue.warningDuration(
        instance:GetAttribute("WarningDuration")
    )
    local position = instance.Position

    task.delay(duration + 0.03, function()
        if token ~= roundToken or phase ~= "round" then
            return
        end

        local profile = DisasterResidue.get(id)
        local quality = tier()
        if not profile then
            return
        end

        local capacity = DisasterResidue.impactPartLimit(quality.Name)
        if remainingParts(capacity) < 1 then return end
        makeDisc(
            id .. "PulseResidue",
            position,
            id == "Freeze" and 11 or 8,
            profile,
            quality.Name == "Low" and 0.80 or 0.68,
            quality.Name == "Low" and 1.4 or 2.4
        )

        if quality.Name == "High" then
            local cracks = math.min(4, remainingParts(capacity))
            if cracks > 0 then
                makeCracks(
                    id .. "PulseTrace",
                    position,
                    id == "Freeze" and 5.5 or 4.2,
                    profile, cracks, 2.2
                )
            end
        end
        trimBudget()
    end)
end

local function resultResidueFor(id, index, count, base, quality, partLimit)
    local profile = DisasterResidue.get(id)
    if not profile then
        return
    end

    local budget = DisasterResidue.resultBudget(quality.Name)
    local perDisaster = math.max(1, math.floor(budget / math.max(1, count)))
    local halfX = base.Size.X * 0.5
    local halfZ = base.Size.Z * 0.5
    local lifetime = quality.Name == "Low" and 2.2 or 3.8

    for i = 1, perDisaster do
        if remainingParts(partLimit) == 0 then return end
        local seed = i + index * 11
        local x = ((((seed * 37) % 101) / 100) * 2 - 1) * halfX * 0.68
        local z = ((((seed * 53) % 97) / 96) * 2 - 1) * halfZ * 0.68
        -- Local floor coordinates preserve placement on rotated arenas.
        local position = base.CFrame:PointToWorldSpace(
            Vector3.new(x, base.Size.Y * 0.5 + 0.08, z))

        if AftermathSurfaceKit.names(id) ~= nil then
            -- One motif is a coherent 2/3/4-piece silhouette. Do not
            -- construct and immediately evict its pieces above the cap.
            if remainingParts(partLimit) < AftermathSurfaceKit.count(quality.Name) then
                return
            end
            local surface, normal, _, _, support, clearance = surfaceAt(position, true)
            if surface and clearance >= 2.8 then
                local frame = flatCFrame(surface, normal, (seed * 47) % 180)
                local variant = tostring(base.Parent:GetAttribute("VariantId") or "Classic")
                local pieces = AftermathSurfaceKit.build(
                    folder, id, quality.Name, frame, profile,
                    0.88 + (i % 3) * 0.09,
                    tostring(index) .. "_" .. tostring(i),
                    VisualTheme.arena(variant))
                for _, piece in ipairs(pieces) do
                    linkSurface(piece, support)
                    piece:SetAttribute("ResidueCreatedAt", os.clock())
                    local settling = DisasterResidue.settlement(
                        id, quality.Name,
                        player:GetAttribute("ReduceMotion") == true,
                        piece.Color, lifetime)
                    fadeLater(piece, lifetime, settling)
                end
            end
        elseif profile.Kind == "fracture"
            or profile.Kind == "scrape"
            or profile.Kind == "streak"
            or profile.Kind == "edge"
        then
            local yaw = (seed * 47) % 180
            local surface, normal, _, _, support, clearance = surfaceAt(position, true)
            if surface then
                local length = math.min(profile.Kind == "edge" and 7.5 or 5.5, clearance * 1.95)
                local trace = makePart(
                    id .. "ResultTrace" .. i,
                    Vector3.new(0.12, 0.025, length),
                    flatCFrame(surface, normal, yaw),
                    profile.Color,
                    profile.Material,
                    quality.Name == "Low" and 0.76 or 0.62
                )
                linkSurface(trace, support)
                fadeLater(trace, lifetime)
            end
        else
            local diameter = profile.Kind == "frost" and 6.5
                or (profile.Kind == "crater" and 5.5 or 4.8)
            makeDisc(
                id .. "ResultResidue" .. i,
                position,
                diameter,
                profile,
                quality.Name == "Low" and 0.78 or 0.64,
                lifetime, true
            )

            if quality.Name == "High"
                and (profile.Kind == "crater"
                    or profile.Kind == "scorch"
                    or profile.Kind == "shock")
            then
                local cracks = math.min(3, remainingParts(partLimit))
                if cracks > 0 then
                    makeCracks(
                        id .. "ResultCrack" .. i .. "_",
                        position, diameter * 0.72, profile, cracks, lifetime, true
                    )
                end
                local fragments = math.min(
                    profile.Kind == "shock" and 2 or 3,
                    remainingParts(partLimit)
                )
                if fragments > 0 then
                    makeFragments(
                        position, diameter * 0.62, profile,
                        fragments, lifetime, true
                    )
                end
            elseif quality.Name == "High" and profile.Kind == "frost" then
                local fragments = math.min(3, remainingParts(partLimit))
                if fragments > 0 then
                    makeFragments(
                        position, diameter * 0.50, profile,
                        fragments, lifetime, true
                    )
                end
            end
        end
    end
end

local function playResultResidue()
    local base = arenaBase()
    if not base or base:GetAttribute("ShrinkBoundaryActive") == true then return false end
    local quality = tier()
    if #lastIds == 0 then return true end
    local partLimit = DisasterResidue.impactPartLimit(quality.Name)
    -- Prioritize short-lived result motifs over obsolete impact scars, but
    -- allocate no more than the same live per-tier Part limit.
    local expected = DisasterResidue.resultBudget(quality.Name)
        * AftermathSurfaceKit.count(quality.Name)
    trimBudget(math.min(partLimit, expected))
    for index, id in ipairs(lastIds) do
        if remainingParts(partLimit) == 0 then break end
        resultResidueFor(id, index, #lastIds, base, quality, partLimit)
    end
    return true
end

local function resultWithRetry(token, attemptsLeft)
    if token ~= roundToken or phase ~= "result" then return end
    if playResultResidue() then return end
    if attemptsLeft > 0 then
        -- RoundState may precede Arena.Base replication on slow Android
        -- clients. Retries are short, bounded and cancelled on phase change.
        task.delay(0.30, function()
            resultWithRetry(token, attemptsLeft - 1)
        end)
    end
end

impactEvent.OnClientEvent:Connect(impactResidue)
workspace.ChildAdded:Connect(warningResidue)

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    -- A malformed snapshot must not tear down the client visual controller.
    local snapshot = type(state) == "table" and state or {}
    local incoming = tonumber(snapshot.roundNumber)
    if not incoming or incoming ~= incoming or incoming <= 0
        or incoming == math.huge or incoming ~= math.floor(incoming) then
        incoming = nil
    end
    if incoming and lastRoundNumber and incoming < lastRoundNumber then
        return
    end
    local newRound = incoming ~= nil and lastRoundNumber ~= nil
        and incoming ~= lastRoundNumber
    if incoming then lastRoundNumber = incoming end

    previousPhase = phase
    phase = tostring(snapshot.phase or "waiting")
    arenaId = snapshot.arenaId

    if phase == "round" then
        local ids = {}
        local incomingIds = type(snapshot.disasterIds) == "table"
            and snapshot.disasterIds or {}
        for _, id in ipairs(incomingIds) do
            table.insert(ids, tostring(id))
        end
        lastIds = ids

        if previousPhase ~= "round" or newRound then
            -- A same-phase new round must invalidate delayed warning
            -- scars from the previous round as well as fade old surfaces.
            clearResidue(0.18)
        end
    elseif previousPhase == "round" and phase == "result" and not newRound then
        roundToken += 1
        resultWithRetry(roundToken, 3)
    elseif (phase == "ready" or phase == "intermission"
        or phase == "waiting") and (phase ~= previousPhase or newRound) then
        -- Avoid re-tweening the same scars every RoundState heartbeat.
        clearResidue(0.28)
    end
end))

-- Avoid carrying residue from a discarded map into the next streamed arena.
workspace.ChildRemoved:Connect(function(child)
    if child.Name == "GeneratedMap" then
        roundToken += 1
        folder:ClearAllChildren()
    end
end)

-- Downgrading graphics while scars are visible must honor the new tier cap.
player:GetAttributeChangedSignal("VfxQualityTier"):Connect(trimBudget)
