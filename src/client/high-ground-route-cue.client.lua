-- One real physical destination at a time during an experienced
-- high-ground mastery challenge. This is a *visual hint only*:
-- the server determines progress, standing time and Coins/XP.
--
-- No task loop, RenderStepped listener, custom Parts or new Remotes:
-- reuse the existing authoritative RoundState heartbeat (~1Hz) and
-- react to changes on the displayed landing.
-- Also respects rookie tutoring, live collapse warnings, streaming,
-- mobile graphic tiers and the optional Storm Harbor cargo objective.
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local FirstTimeExperience = require(ReplicatedStorage.Shared.FirstTimeExperience)
local JumpRouteClearance = require(ReplicatedStorage.Shared.JumpRouteClearance)
local JumpRouteHazards = require(ReplicatedStorage.Shared.JumpRouteHazards)
local JumpRouteCueRules = require(ReplicatedStorage.Shared.JumpRouteCueRules)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)

local player = Players.LocalPlayer
local touch = UserInputService.TouchEnabled
local french = string.sub(string.lower(LocalizationService.RobloxLocaleId), 1, 2) == "fr"
local watchedCharacter, removingCharacter
local rigConnections = {}
local floorConnection
local states = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local playerGui = player:WaitForChild("PlayerGui")
local marker, caption
local latestState = nil
local currentTarget = nil
local currentArena, routeClearance, mobileClearance
local targetConnections = {}

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true
rayParams.RespectCanCollide = true

local function disconnectTarget()
    for _, connection in ipairs(targetConnections) do
        connection:Disconnect()
    end
    table.clear(targetConnections)
end

local function hide()
    disconnectTarget()
    if marker then
        marker.Enabled = false
        marker.Adornee = nil
    end
    currentTarget = nil
end

local function liveSurface(part)
    if not part or not part:IsA("BasePart") or not part.Parent
        or not part.Anchored or not part.CanCollide
        or part.Transparency >= 0.75 then return false end
    local phase = part:GetAttribute("CollapsePhase")
    return phase ~= "Warning" and phase ~= "Gone"
end

local function rampEntry(part)
    local parent = part.Parent
    local entry = parent and parent.Name == "HelixCircuit"
        and part:GetAttribute("HelixStart")
    return if typeof(entry) == "Vector3" then entry else nil
end

local function eligibleTarget(part, rootPosition, required, entry)
    if not JumpRouteCueRules.safeLandingSurface(part)
        or (rootPosition - (entry or part.Position)).Magnitude > 48 then
        return false
    end
    local tier = tonumber(part:GetAttribute("RouteTier"))
    return tier == nil or tier <= required
end

local function findRealChild(folder, name)
    local part = folder and folder:FindFirstChild(name)
    if liveSurface(part) then return part end
    return nil
end

local function nearestOrbitalEntry(circuit, root, maxStartDistance, isSafe)
    local best, bestDistance = nil, maxStartDistance
    for i = 1, 8 do
        local ramp = findRealChild(circuit, "EntryRamp" .. i)
        if ramp then
            local start = ramp:GetAttribute("HelixStart")
            if typeof(start) == "Vector3" then
                local flat = Vector3.new(
                    start.X - root.Position.X, 0,
                    start.Z - root.Position.Z
                ).Magnitude
                if flat < bestDistance and isSafe(ramp) then
                    best, bestDistance = ramp, flat
                end
            end
        end
    end
    return best
end

local function orbitalNext(arena, from, root, isSafe)
    -- Orbital's eight authored stair-free paths are physical inclined
    -- ramps, NOT jump-sized gaps. Always guide to a real server-owned
    -- collidable EntryRamp / HelixRamp / CoreRamp or its actual deck.
    local circuit = arena:FindFirstChild("HelixCircuit")
    local platforms = arena:FindFirstChild("Platforms")
    local base = arena:FindFirstChild("Base")
    if not circuit or not platforms or not base then return nil end

    if from == base then
        return nearestOrbitalEntry(circuit, root, 44, isSafe)
    end

    if from.Parent == platforms then
        local id = tonumber(from.Name:match("^Platform(%d+)$"))
        if not id then return nil end
        if id == 17 then
            -- The low central rescue hub is NOT under the reactor's
            -- climbable core. Players must descend safely to the floor
            -- and take a real outer entry ramp. Without this route,
            -- the mastery sign vanishes at the most confusing fork.
            return nearestOrbitalEntry(circuit, root, 56, isSafe)
        end
        if id >= 1 and id <= 8 then
            return findRealChild(circuit, "HelixRamp" .. id)
        elseif id >= 9 and id <= 16 then
            local lane = id - 8
            return findRealChild(
                circuit, lane == 2 and "HelixRamp9"
                    or ("CoreRamp" .. lane)
            )
        end
    elseif from.Parent == circuit then
        local entry = tonumber(from.Name:match("^EntryRamp(%d+)$"))
        if entry then
            return findRealChild(platforms, "Platform" .. entry)
        end
        local helix = tonumber(from.Name:match("^HelixRamp(%d+)$"))
        if helix then
            return findRealChild(
                platforms, "Platform" .. (helix == 9 and 18 or helix + 8)
            )
        end
        local core = tonumber(from.Name:match("^CoreRamp(%d+)$"))
        if core then
            return findRealChild(platforms, "Platform18")
        end
    end
    return nil
end

local function syncMarkerOffset(target)
    local rampStart = rampEntry(target)
    local offset = rampStart and (rampStart + Vector3.new(0, 3.0, 0) - target.Position)
        or Vector3.new(0, target.Size.Y * 0.5 + 2.7, 0)
    if marker.StudsOffsetWorldSpace ~= offset then marker.StudsOffsetWorldSpace = offset end
end

local function watchTarget(target, refresh)
    local function onAncestryChanged()
        if currentTarget == target then refresh() end
    end
    local function onSurfaceChanged()
        if currentTarget ~= target then return end
        if not JumpRouteCueRules.safeLandingSurface(target) then
            refresh()
        end
    end
    targetConnections = {
        target:GetAttributeChangedSignal("CollapsePhase"):Connect(onSurfaceChanged),
        target:GetAttributeChangedSignal("BridgeShutterPhase"):Connect(onSurfaceChanged),
        target:GetPropertyChangedSignal("CanCollide"):Connect(onSurfaceChanged),
        target:GetPropertyChangedSignal("Anchored"):Connect(onSurfaceChanged),
        target:GetPropertyChangedSignal("Transparency"):Connect(onSurfaceChanged),
        target.AncestryChanged:Connect(onAncestryChanged),
    }
    if rampEntry(target) then
        -- ShrinkingArena moves the inclined ramp and its authored entry.
        -- Recompute only for the one visible ramp, not every world part.
        local function onRampMoved()
            if currentTarget == target then syncMarkerOffset(target) end
        end
        table.insert(targetConnections, target:GetAttributeChangedSignal("HelixStart"):Connect(onRampMoved))
        table.insert(targetConnections, target:GetPropertyChangedSignal("CFrame"):Connect(onRampMoved))
    end
end

local function show(target, isRamp, achieved, required, returnToRamp)
    if not marker then
        marker = Instance.new("BillboardGui")
        marker.Name = "GroundedMasteryRouteCue"
        marker.AlwaysOnTop = false
        marker.LightInfluence = 0
        marker.ResetOnSpawn = false
        marker.Size = touch and UDim2.fromOffset(98, 26) or UDim2.fromOffset(144, 34)
        marker.Parent = playerGui

        caption = Instance.new("TextLabel")
        caption.Name = "PhysicalRouteHint"
        caption.Size = UDim2.fromScale(1, 1)
        caption.BackgroundColor3 = Color3.fromRGB(17, 31, 38)
        caption.BackgroundTransparency = 0.12
        caption.BorderSizePixel = 0
        caption.Font = Enum.Font.GothamBold
        caption.TextScaled = true
        caption.TextStrokeTransparency = 0.65
        caption.TextColor3 = Color3.fromRGB(158, 242, 198)
        caption.Parent = marker

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 7)
        corner.Parent = caption

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(87, 214, 162)
        stroke.Thickness = 1.3
        stroke.Parent = caption
    end

    local message
    if touch then
        message = isRamp and (french and "RAMPE" or "RAMP")
            or (french and "MONTE" or "CLIMB")
    elseif returnToRamp then
        message = french and "SORS DU HUB  •  RAMPE" or "EXIT HUB  •  RAMP"
    elseif isRamp then
        message = french and "SUIS LA RAMPE  ↑" or "FOLLOW RAMP  ↑"
    else
        message = french and "VERS LE SOMMET  ↑" or "CLIMB HIGHER  ↑"
    end
    -- Explicit progress is more actionable than an indefinite arrow.
    -- Use only the player's server-replicated peak and the current
    -- server-issued requirement; never count local raycasts as score.
    local progress = string.format("  %d/%d",
        math.min(achieved, required), required)
    local text = message .. progress
    if caption.Text ~= text then caption.Text = text end
    local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touch).Name
    local distance = touch and (tier == "Low" and 30 or 36)
        or (tier == "Low" and 36 or (tier == "Medium" and 44 or 48))
    if marker.MaxDistance ~= distance then marker.MaxDistance = distance end
    if currentTarget ~= target then
        disconnectTarget()
        currentTarget = target
        marker.Adornee = target
    end
    syncMarkerOffset(target)
    marker.Enabled = achieved < required
end

local function update()
    local state = latestState
    local owner = touch and MobileHudNotices.current()
    -- A small depth-tested mobile marker is useful during an optional
    -- climb, but not during the endgame or a competing escape cue.
    if not state or state.phase ~= "round" or state.finalRush == true
        or state.challengeMetric ~= "highGround"
        or player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true
        or owner == "imminent-hazard" or owner == "shrinking-edge" then
        hide()
        return
    end
    local games = FirstTimeExperience.effectiveGames(
        player:GetAttribute("Games"),
        player:GetAttribute("SessionRoundsPlayed")
    )
    if FirstTimeExperience.isGuidedPhase(games, state.phase) then
        hide()
        return
    end
    local required = math.max(1, math.floor(tonumber(state.challengeTarget) or 3))
    local achieved = math.max(0, math.floor(tonumber(
        player:GetAttribute("RoundPeakTier")) or 0))
    if achieved >= required then
        hide()
        return
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if character == removingCharacter or not humanoid or humanoid.Health <= 0
        or not root or not root:IsA("BasePart")
        or humanoid.FloorMaterial == Enum.Material.Air then
        hide()
        return
    end

    -- The pre-existing ONE-sign rookie/cargo coach wins if active.
    -- This prevents duplicate targets where a Harbor cargo cache
    -- coincides with a mastery objective on a veteran round.
    local existingGuide = playerGui:FindFirstChild("RookiePhysicalJumpCue")
    if existingGuide and existingGuide:IsA("BillboardGui")
        and existingGuide.Enabled then
        hide()
        return
    end

    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    local variant = arena and arena:GetAttribute("VariantId")
    if type(variant) ~= "string" or (state.arenaId and state.arenaId ~= variant) then
        hide()
        return
    end
    if arena ~= currentArena then
        hide()
        currentArena = arena
        routeClearance = variant == "Harbor" and JumpRouteClearance.forArena(arena) or nil
        mobileClearance = touch and variant ~= "Orbital"
            and (routeClearance or JumpRouteClearance.forArena(arena)) or nil
    end

    local platforms = arena and arena:FindFirstChild("Platforms")
    local base = arena and arena:FindFirstChild("Base")
    if not arena or not platforms or not liveSurface(base) then
        hide()
        return
    end

    rayParams.FilterDescendantsInstances = {character}
    local hit = workspace:Raycast(
        root.Position, Vector3.new(0, -9, 0), rayParams
    )
    local from = hit and hit.Instance
    if not liveSurface(from) or hit.Normal.Y < 0.65 then
        hide()
        return
    end

    local warnings, lava = JumpRouteHazards.read(arena, state.roundNumber)
    local function safeLanding(target)
        if not target then return false end
        if touch then
            local aim = rampEntry(target) or target.Position
            if (root.Position - aim).Magnitude > 34 then return false end
        end
        local entry = rampEntry(target)
        return eligibleTarget(target, root.Position, required, entry)
            and JumpRouteHazards.landingPathIsSafe(root.Position, target, warnings, lava, entry)
    end

    local target
    local isRamp = false
    local returnToRamp = false
    if variant == "Orbital" then
        target = orbitalNext(arena, from, root, safeLanding)
        local circuit = arena:FindFirstChild("HelixCircuit")
        isRamp = circuit ~= nil and target ~= nil
            and target.Parent == circuit
        returnToRamp = from.Parent == platforms and from.Name == "Platform17"
    elseif from == base or from.Parent == platforms then
        local decks = platforms:GetChildren()
        local checks, checked = 0, {}
        local function clearMobile(source, destination, floorPoint, deckPoint)
            local clear = checked[destination]
            if clear ~= nil then return clear end
            if checks >= 4 then return false end
            checks += 1
            clear = mobileClearance(source, destination, floorPoint, deckPoint)
            checked[destination] = clear
            return clear
        end
        if from == base and mobileClearance then
            target = JumpRouteCueRules.firstClearFloorEntry(function(canApproach)
                return JumpRouteCueRules.nearestEntry(decks, hit.Position, 34, canApproach)
            end, safeLanding, function(destination)
                return clearMobile(base, destination, hit.Position)
            end)
        elseif from == base then
            target = JumpRouteCueRules.nearestEntry(decks, hit.Position, 42, function(destination)
                return safeLanding(destination)
                    and (not routeClearance or routeClearance(base, destination, hit.Position))
            end)
        else
            target = JumpRouteCueRules.nextPhysical(from, decks, base.Position, variant, nil,
                function(source, destination)
                    if not safeLanding(destination) then return false end
                    if mobileClearance then return clearMobile(source, destination, nil, hit.Position) end
                    return not routeClearance or routeClearance(source, destination, nil, hit.Position)
                end)
        end
    end

    if not safeLanding(target) then
        hide()
        return
    end
    show(target, isRamp, achieved, required, returnToRamp)
    if #targetConnections == 0 then
        watchTarget(target, update)
    end
end

states.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    latestState = state
    update()
end))

MobileHudNotices.Changed:Connect(function()
    if not touch or not currentTarget then return end
    local owner = MobileHudNotices.current()
    if owner == "imminent-hazard" or owner == "shrinking-edge" then hide() end
end)

local rookieConnection
local function bindOtherGuide(guide)
    if guide.Name ~= "RookiePhysicalJumpCue" or not guide:IsA("BillboardGui") then return end
    if rookieConnection then rookieConnection:Disconnect() end
    local function yieldIfVisible()
        if guide.Enabled then hide() end
    end
    rookieConnection = guide:GetPropertyChangedSignal("Enabled"):Connect(yieldIfVisible)
    yieldIfVisible()
end
playerGui.ChildAdded:Connect(bindOtherGuide)
for _, child in ipairs(playerGui:GetChildren()) do bindOtherGuide(child) end

JumpRouteHazards.WarningsChanged:Connect(function()
    local target = currentTarget
    local character = player.Character
    local root = target and character and character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then return end
    local warnings, lava = JumpRouteHazards.read(currentArena, latestState and latestState.roundNumber)
    if not JumpRouteHazards.landingPathIsSafe(root.Position, target, warnings, lava, rampEntry(target)) then
        hide()
    end
end)

player:GetAttributeChangedSignal("RoundPeakTier"):Connect(update)
for _, attribute in ipairs({"RoundParticipant", "RoundEliminated"}) do
    player:GetAttributeChangedSignal(attribute):Connect(update)
end
local function disconnectRig()
    if floorConnection then floorConnection:Disconnect(); floorConnection = nil end
    for _, connection in ipairs(rigConnections) do connection:Disconnect() end
    table.clear(rigConnections)
end

local function bindRig(character)
    disconnectRig()
    watchedCharacter = character
    removingCharacter = nil
    if not character then hide(); return end
    local function bindHumanoid()
        if floorConnection then floorConnection:Disconnect(); floorConnection = nil end
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not humanoid then hide(); return end
        floorConnection = humanoid:GetPropertyChangedSignal("FloorMaterial"):Connect(function()
            -- Remove the optional guidance when takeoff starts; the
            -- regular heartbeat can choose the next deck after landing.
            if watchedCharacter == character and humanoid.FloorMaterial == Enum.Material.Air then hide() end
        end)
    end
    table.insert(rigConnections, character.ChildAdded:Connect(function(child)
        if watchedCharacter == character and child:IsA("Humanoid") then bindHumanoid() end
    end))
    bindHumanoid()
end
player.CharacterAdded:Connect(bindRig)
player.CharacterRemoving:Connect(function(character)
    if watchedCharacter ~= character then return end
    removingCharacter, watchedCharacter = character, nil
    disconnectRig()
    hide()
end)
bindRig(player.Character)
