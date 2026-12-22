-- A single, depth-tested world-space NEXT JUMP cue for new players.
-- The source deck must be under the character's feet. All targets are
-- server-owned, collision-checked, and sourced from the live arena.
-- No new Parts, collision, rewards, network traffic, lights or RenderStepped.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local FirstTimeExperience = require(ReplicatedStorage.Shared.FirstTimeExperience)
local JumpRouteCueRules = require(ReplicatedStorage.Shared.JumpRouteCueRules)
local JumpRouteClearance = require(ReplicatedStorage.Shared.JumpRouteClearance)
local JumpRouteHazards = require(ReplicatedStorage.Shared.JumpRouteHazards)
local RoundCircuit = require(ReplicatedStorage.Shared.RoundCircuit)
local SkyNetworkPresentation = require(ReplicatedStorage.Shared.SkyNetworkPresentation)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)
local HAZARD_OWNER = "imminent-hazard"

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local currentPhase = "waiting"
local roundNumber, roundArenaId
local currentChallenge = nil
local currentDisasters = {}
local finalRush = false
-- Recovery is session-local cosmetic state, never a server score or entitlement.
local recoveryDeck = nil
local recoveryAnchor = nil
local recoverySince = 0
local recoveryCharacter = nil
-- Track actual contacted decks, not camera heading or guessed joystick
-- intent. This lets the SAME physical upper Harbor gangway guide jumps
-- in either direction, including backtracking during a storm.
local lastSkywayDeck = nil
local skywayDirection = nil
local skywayArrival = nil
-- Also follow the genuinely walkable five-map H-shaped upper network.
-- Its direction is inferred from already-landed physical platforms, not
-- the direction the player's camera happens to face.
local lastSkyNetworkDeck = nil
local skyNetworkDirection = nil
local function resetSkyway()
    lastSkywayDeck, skywayDirection, skywayArrival = nil, nil, nil
    lastSkyNetworkDeck, skyNetworkDirection = nil, nil
end
local function skyRouteDirection(from)
    if from:GetAttribute("PromenadeLane") ~= nil
        or from:GetAttribute("SkySpineStep") ~= nil
        or (from:GetAttribute("BranchRoute") ~= nil
            and from:GetAttribute("BranchStep") == 4) then
        return skyNetworkDirection
    end
    return skywayDirection
end
local function resetRecovery()
    recoveryDeck, recoveryAnchor, recoverySince = nil, nil, 0
end

-- This optional sign must not recommend a deck already submerged by
-- the live server-owned lava. Use the same hazard geometry for every
-- candidate checked during this update.
local function safeGuidedTargetPath(fromPosition, target, warnings, lava)
    if not target or not target:IsA("BasePart") then return false end
    if target.Parent and target.Parent.Name == "Platforms" then
        return JumpRouteHazards.landingPathIsSafe(fromPosition, target, warnings, lava)
    end
    -- Cargo still uses the real pickup position. A helix ramp uses its entry.
    local rampStart = target.Parent and target.Parent.Name == "HelixCircuit"
        and target:GetAttribute("HelixStart") or nil
    local toPosition = typeof(rampStart) == "Vector3"
        and rampStart + Vector3.new(0, 2.5, 0) or target.Position
    if not JumpRouteCueRules.safeGuidedPath(
        fromPosition, toPosition, warnings
    ) then
        return false
    end
    if typeof(rampStart) == "Vector3" then
        return not JumpRouteCueRules.lavaAtRoot(toPosition, lava)
    end
    return not JumpRouteCueRules.lavaOnDeck(target, lava)
end

local marker
local caption
local currentTarget
local currentWalkingFill
local showingLavaAscent = false
local showingChallengeGuide = false
local targetConnections = {}
local currentMap
local mapPlatforms
local routeClearance
local floorClearance
local escapeClearance

local function firstFloorEntry(pieces, floorPoint, base, lava, underLava, canApproach, isSafe)
    local function nearest(canUse)
        if underLava then
            return JumpRouteCueRules.nearestLavaClimbEntry(
                pieces, floorPoint, lava, 106, canUse)
        end
        return JumpRouteCueRules.nearestEntry(pieces, floorPoint, 42, canUse)
    end
    -- Harbor keeps its existing traversal path and selection logic.
    if routeClearance or not floorClearance then
        return nearest(canApproach)
    end
    return JumpRouteCueRules.firstClearFloorEntry(nearest, isSafe, function(deck)
        return floorClearance(base, deck, floorPoint)
    end)
end


local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true
rayParams.RespectCanCollide = true

local function hide()
    for _, connection in ipairs(targetConnections) do
        connection:Disconnect()
    end
    table.clear(targetConnections)
    if marker then
        marker.Enabled = false
        marker.Adornee = nil
    end
    currentTarget = nil
    currentWalkingFill = nil
    showingLavaAscent = false
    showingChallengeGuide = false
end

player:GetAttributeChangedSignal("RoundParkourBest"):Connect(function()
    if showingChallengeGuide and (tonumber(player:GetAttribute("RoundParkourBest")) or 0)
        >= RoundCircuit.ParkourTarget then hide() end
end)

JumpRouteHazards.WarningsChanged:Connect(function()
    local target = currentTarget
    local character = player.Character
    local root = target and character and character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then return end
    local warnings, lava = JumpRouteHazards.read(mapPlatforms and mapPlatforms.Parent, roundNumber)
    if not safeGuidedTargetPath(root.Position, target, warnings, lava) then
        hide()
    end
end)

local function watchTarget(target, isLanding)
    local parent = target.Parent
    targetConnections[1] = target.AncestryChanged:Connect(function()
        if currentTarget == target and (target.Parent ~= parent
            or not target:IsDescendantOf(workspace)) then
            hide()
        end
    end)
    if not isLanding then return end

    local function onSurfaceChanged()
        if currentTarget == target and not JumpRouteCueRules.safeLandingSurface(target) then
            hide()
        end
    end
    for _, attribute in ipairs({"CollapsePhase", "BridgeShutterPhase"}) do
        table.insert(targetConnections,
            target:GetAttributeChangedSignal(attribute):Connect(onSurfaceChanged))
    end
    for _, property in ipairs({"CanCollide", "Anchored", "Transparency"}) do
        table.insert(targetConnections,
            target:GetPropertyChangedSignal(property):Connect(onSurfaceChanged))
    end
end

local function clearPlayerCue()
    hide()
    resetRecovery()
    resetSkyway()
end

local function onParticipationChanged()
    if player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true then
        clearPlayerCue()
    end
end

player:GetAttributeChangedSignal("RoundParticipant"):Connect(onParticipationChanged)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(onParticipationChanged)
player.CharacterRemoving:Connect(clearPlayerCue)

-- The real danger event can arrive between two 0.4-second guidance polls.
-- Hide the existing world sign in that SAME frame, without another loop.
-- Recovery is handled by the already-running coach when the alert releases.
MobileHudNotices.Changed:Connect(function(owner, intent)
    if UserInputService.TouchEnabled and owner == HAZARD_OWNER
        and not (intent == "lava" and showingLavaAscent) then
        hide()
    end
end)

stateEvent.OnClientEvent:Connect(require(ReplicatedStorage.Shared.RoundSnapshotOrder).observer(function(state)
    if type(state) ~= "table" then return end
    local previousPhase = currentPhase
    currentPhase = tostring(state.phase or "waiting")
    local roundChanged = roundNumber ~= state.roundNumber or roundArenaId ~= state.arenaId
    roundNumber, roundArenaId = state.roundNumber, state.arenaId
    currentChallenge = state.challengeMetric
    currentDisasters = type(state.disasterIds) == "table"
        and state.disasterIds or {}
    finalRush = state.finalRush == true
    if roundChanged or (currentPhase ~= "ready" and currentPhase ~= "round") then
        clearPlayerCue()
    elseif currentPhase ~= previousPhase then
        resetRecovery()
        resetSkyway()
    end
end))

local function gui()
    if marker and marker.Parent == playerGui then return marker end
    if marker then marker:Destroy() end
    marker = Instance.new("BillboardGui")
    marker.Name = "RookiePhysicalJumpCue"
    marker.Size = UDim2.fromOffset(144, 38)
    marker.MaxDistance = 48
    marker.AlwaysOnTop = false
    marker.LightInfluence = 0
    marker.Enabled = false
    marker.ResetOnSpawn = false
    marker.Parent = playerGui

    caption = Instance.new("TextLabel")
    caption.Name = "NextPhysicalJump"
    caption.Size = UDim2.fromScale(1, 1)
    caption.BackgroundColor3 = Color3.fromRGB(13, 27, 38)
    caption.BackgroundTransparency = 0.10
    caption.BorderSizePixel = 0
    caption.TextColor3 = Color3.fromRGB(210, 248, 236)
    caption.TextStrokeTransparency = 0.4
    caption.Font = Enum.Font.GothamBlack
    caption.TextScaled = true
    caption.Text = player.LocaleId:sub(1, 2) == "fr"
        and "SAUT SUIVANT  ↑" or "NEXT JUMP  ↑"
    caption.Parent = marker

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = caption
    local border = Instance.new("UIStroke")
    border.Color = Color3.fromRGB(70, 207, 185)
    border.Thickness = 1.6
    border.Parent = caption
    return marker
end

-- Experienced players get the same SINGLE physical-next-jump marker
-- when a genuine two-coin Harbor cargo cache is active. Resolve route
-- and step only from server-owned deck/shard attributes; do not invent
-- waypoints, scan for off-route roofs, or obscure disaster warnings.
local function cargoWaypoint(from, pieces, base, root, arena, french, isClear, canApproach, isSafe)
    if arena:GetAttribute("VariantId") ~= "Harbor" then
        return nil, nil
    end
    local collectibles = workspace:FindFirstChild("RoundChaosShards")
    if not collectibles then return nil, nil end

    local bestTarget, bestHint, bestDistance = nil, nil, math.huge
    for _, shard in ipairs(collectibles:GetChildren()) do
        if shard:IsA("BasePart") and shard.Parent == collectibles
            and shard:GetAttribute("ChaosShardCargo") == true then
            local route = shard:GetAttribute("HarborCargoRoute")
            local goalStep = shard:GetAttribute("HarborCargoStep")
            if type(route) == "number" and route >= 1 and route <= 4
                and type(goalStep) == "number"
                and (goalStep == 4 or goalStep == 6) then
                local nextStep, destination, atCache = 0, nil, false
                if from == base then
                    -- Only a verified, floor-accessible first deck.
                    for _, deck in ipairs(pieces) do
                        if deck:GetAttribute("HarborRoute") == route
                            and deck:GetAttribute("HarborStep") == 1
                            and JumpRouteCueRules.safeLandingTarget(deck)
                            and deck.Position.Y + deck.Size.Y * 0.5
                                - (base.Position.Y + base.Size.Y * 0.5) <= 5.2
                            and (not canApproach or canApproach(deck)) then
                            destination = deck
                            break
                        end
                    end
                elseif from.Parent == base.Parent:FindFirstChild("Platforms")
                    and from:GetAttribute("HarborRoute") == route then
                    local step = from:GetAttribute("HarborStep")
                    if type(step) == "number" and step >= 1
                        and step <= goalStep then
                        nextStep = step
                        if step == goalStep
                            and JumpRouteCueRules.safeLandingTarget(from) then
                            destination = shard
                            atCache = true
                        else
                            local nextDeck = JumpRouteCueRules.nextPhysical(
                                from, pieces, base.Position, "Harbor", nil, isClear)
                            if nextDeck
                                and nextDeck:GetAttribute("HarborRoute") == route
                                and nextDeck:GetAttribute("HarborStep") == step + 1 then
                                destination = nextDeck
                            end
                        end
                    end
                end

                if destination and isSafe(destination) then
                    local distance = (root.Position - destination.Position).Magnitude
                    if distance <= 46 and distance < bestDistance then
                        bestDistance = distance
                        bestTarget = destination
                        if atCache then
                            bestHint = french and "CARGAISON +2  •  ICI"
                                or "CARGO +2  •  HERE"
                        else
                            local remaining = goalStep - nextStep
                            bestHint = french
                                and ("CARGAISON +2  •  " .. remaining .. " SAUTS")
                                or ("CARGO +2  •  " .. remaining .. " JUMPS")
                        end
                    end
                end
            end
        end
    end
    return bestTarget, bestHint
end

-- Orbital's vertical escape is a continuous, server-built ramp network.
-- Generic deck-jump rules deliberately refuse this arena, so the mobile
-- rookie marker must follow its REAL entry/helix/core ramp transitions.
local function orbitalRampNext(arena, from, root, base, platforms,
    lavaEmergency)
    if arena:GetAttribute("VariantId") ~= "Orbital" then return nil end
    local circuit = arena:FindFirstChild("HelixCircuit")
    if not circuit then return nil end
    local function real(folder, name)
        local part = folder and folder:FindFirstChild(name)
        return JumpRouteCueRules.safeLandingSurface(part) and part or nil
    end
    local function nearestEntry(maxDistance)
        local closest, distance = nil, maxDistance
        for i = 1, 8 do
            local part = real(circuit, "EntryRamp" .. i)
            local start = part and part:GetAttribute("HelixStart")
            if typeof(start) == "Vector3" then
                local delta = start - root.Position
                local flat = Vector3.new(delta.X, 0, delta.Z).Magnitude
                if flat < distance then
                    closest, distance = part, flat
                end
            end
        end
        return closest
    end
    if from == base then
        return nearestEntry(lavaEmergency and 104 or 44)
    end
    if from.Parent == platforms then
        local id = tonumber(from.Name:match("^Platform(%d+)$"))
        if id == 17 then return nearestEntry(56) end
        if id and id >= 1 and id <= 8 then
            return real(circuit, "HelixRamp" .. id)
        elseif id and id >= 9 and id <= 16 then
            local lane = id - 8
            return real(circuit, lane == 2 and "HelixRamp9"
                or ("CoreRamp" .. lane))
        end
    elseif from.Parent == circuit then
        local entry = tonumber(from.Name:match("^EntryRamp(%d+)$"))
        if entry then return real(platforms, "Platform" .. entry) end
        local helix = tonumber(from.Name:match("^HelixRamp(%d+)$"))
        if helix then
            return real(platforms, "Platform" .. (helix == 9 and 18
                or helix + 8))
        end
        local core = tonumber(from.Name:match("^CoreRamp(%d+)$"))
        if core then return real(platforms, "Platform18") end
    end
    return nil
end

local function update()
    local games = FirstTimeExperience.effectiveGames(
        player:GetAttribute("Games"),
        player:GetAttribute("SessionRoundsPlayed")
    )
    -- Rookie guidance stays focused on survival. Experienced players
    -- see a cargo cue only while an actual timed Harbor objective exists.
    local rookie = FirstTimeExperience.isGuidedPhase(games, currentPhase)
    -- Rising lava is lethal to beginners AND veteran avatars alike.
    -- Reuse this ONE existing depth-tested marker to direct a genuine
    -- ascent instead of creating a competing Android objective card.
    local lavaClimbActive = currentPhase == "round"
        and table.find(currentDisasters, "RisingLava") ~= nil
    local parkourGoal = currentPhase == "round" and currentChallenge == "parkour"
        and not rookie and not finalRush
        and (tonumber(player:GetAttribute("RoundParkourBest")) or 0) < RoundCircuit.ParkourTarget
    if (currentPhase ~= "ready" and currentPhase ~= "round")
        or (not rookie and currentPhase ~= "round")
        or (currentPhase == "ready" and player:GetAttribute("ArenaSpawnClear") ~= true)
        or player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true then
        hide()
        resetRecovery()
        return false
    end

    local character = player.Character
    if character ~= recoveryCharacter then
        recoveryCharacter = character
        resetRecovery()
        resetSkyway()
    end
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or humanoid.Health <= 0 then
        hide()
        resetRecovery()
        return true
    end
    if humanoid.FloorMaterial == Enum.Material.Air then
        -- Hide guidance while airborne, but retain the same-deck timer.
        -- A failed jump should NOT restart the veteran's recovery delay.
        hide()
        return true
    end

    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    local platforms = arena and arena:FindFirstChild("Platforms")
    local base = arena and arena:FindFirstChild("Base")
    if not platforms or not base or not base:IsA("BasePart") then
        hide()
        resetRecovery()
        return true
    end

    -- The old platform folder can be destroyed when the map changes.
    -- Do not keep a stale target, array or listener from a previous round.
    local variant = arena:GetAttribute("VariantId")
    if type(variant) ~= "string" or (roundArenaId and variant ~= roundArenaId) then
        clearPlayerCue()
        return true
    end
    if generated ~= currentMap or platforms ~= mapPlatforms then
        currentMap, mapPlatforms = generated, platforms
        -- Orbital has authored ramp entries and its own guide.
        floorClearance = variant ~= "Orbital" and JumpRouteClearance.forArena(arena) or nil
        routeClearance = variant == "Harbor" and floorClearance or nil
        escapeClearance = nil
        hide()
        resetRecovery()
        resetSkyway()
    end

    rayParams.FilterDescendantsInstances = {character}
    local hit = workspace:Raycast(
        root.Position, Vector3.new(0, -9, 0), rayParams
    )
    local from = hit and hit.Instance
    if not from or hit.Normal.Y < 0.65 then
        hide()
        resetRecovery()
        return true
    end

    -- A skyway bridge has no scripted jump, only genuine, raised steel
    -- landing Parts. Preserve last completed direction across a freefall
    -- and do not point straight BACK at the roof after reaching its end.
    if from ~= lastSkywayDeck then
        local lane = from:GetAttribute("HarborSkywayLane")
        local previous = lastSkywayDeck
        if lane ~= nil then
            local formerLane = previous and previous:GetAttribute(
                "HarborSkywayLane"
            )
            local formerStep = previous and previous:GetAttribute(
                "HarborSkywayStep"
            )
            local step = from:GetAttribute("HarborSkywayStep")
            if formerLane == lane and type(formerStep) == "number"
                and type(step) == "number" and formerStep ~= step then
                skywayDirection = step > formerStep and 1 or -1
            elseif previous and previous:GetAttribute("HarborStep") == 7 then
                skywayDirection = previous.Position.X < base.Position.X
                    and 1 or -1
            else
                skywayDirection = from.Position.X < base.Position.X
                    and 1 or -1
            end
            skywayArrival = nil
        elseif from:GetAttribute("HarborStep") == 7 and previous
            and previous:GetAttribute("HarborSkywayLane") ~= nil then
            skywayArrival = from
            skywayDirection = nil
        else
            skywayDirection = nil
            skywayArrival = nil
        end
        lastSkywayDeck = from
    end

    -- On first arrival at a promenade end, point inward. Once a player
    -- actually lands on its next deck, preserve that real travel direction
    -- even when retreating during a disaster. The Sky Spine's north/south
    -- ends similarly preserve the player's actual sequence of landings.
    if from ~= lastSkyNetworkDeck then
        local previous = lastSkyNetworkDeck
        local lane = from:GetAttribute("PromenadeLane")
        local promenadeStep = from:GetAttribute("PromenadeStep")
        local spineStep = from:GetAttribute("SkySpineStep")
        if (lane == 1 or lane == 2)
            and type(promenadeStep) == "number" then
            if previous and previous:GetAttribute("PromenadeLane") == lane
                and type(previous:GetAttribute("PromenadeStep")) == "number"
                and previous:GetAttribute("PromenadeStep") ~= promenadeStep then
                skyNetworkDirection = promenadeStep
                    > previous:GetAttribute("PromenadeStep") and 1 or -1
            elseif previous and previous:GetAttribute("BranchStep") == 4 then
                skyNetworkDirection = previous.Position.X < base.Position.X
                    and 1 or -1
            else
                skyNetworkDirection = promenadeStep <= 4 and 1 or -1
            end
        elseif type(spineStep) == "number"
            and from:GetAttribute("SkySpineInterchange") == true then
            if previous and type(previous:GetAttribute("SkySpineStep"))
                    == "number"
                and previous:GetAttribute("SkySpineStep") ~= spineStep then
                skyNetworkDirection = spineStep
                    > previous:GetAttribute("SkySpineStep") and 1 or -1
            else
                skyNetworkDirection = spineStep <= 5 and 1 or -1
            end
        else
            skyNetworkDirection = nil
        end
        lastSkyNetworkDeck = from
    end

    local now = os.clock()
    -- Walking several studs or reaching another real deck immediately
    -- removes the optional recovery sign; no HUD spam for skilled runs.
    local traveled = JumpRouteCueRules.horizontalProgressDistance(
        recoveryAnchor, root.Position
    )
    if from ~= recoveryDeck or not recoveryAnchor
        or traveled > JumpRouteCueRules.RecoveryTravel then
        recoveryDeck = from
        recoveryAnchor = root.Position
        recoverySince = now
    end

    local collapseEscape = from.Parent == platforms
        and from:GetAttribute("CollapsePhase") == "Warning"
    if skywayArrival == from and not collapseEscape then
        -- This is a completed, genuine harbor-to-harbor crossing. The
        -- destination's own cargo route has no forced continuation and
        -- should not immediately nag a newcomer to reverse direction.
        hide()
        return true
    end
    local pieces = platforms:GetChildren()
    local dangerWarnings, lava = JumpRouteHazards.read(arena, roundNumber)
    local safeTargets = {}
    local function isSafe(destination)
        local safe = safeTargets[destination]
        if safe == nil then
            safe = safeGuidedTargetPath(root.Position, destination, dangerWarnings, lava)
            safeTargets[destination] = safe
        end
        return safe
    end

    local isClear, canApproach
    if routeClearance then
        if from == base then
            canApproach = function(deck)
                return isSafe(deck) and routeClearance(base, deck, hit.Position)
            end
        elseif from.Parent == platforms then
            -- Selection and junction labels may inspect the same deck.
            local checked = {}
            isClear = function(source, destination)
                local clear = checked[destination]
                if clear == nil then
                    clear = isSafe(destination)
                        and routeClearance(source, destination, nil, hit.Position)
                    checked[destination] = clear
                end
                return clear
            end
        end
    end
    local target = nil
    local french = player.LocaleId:sub(1, 2) == "fr"
    local hint = french and "SAUT SUIVANT  ↑" or "NEXT JUMP  ↑"
    if collapseEscape then
        -- Use only checked live exits. Where a fall is imminent, moving
        -- back along the actual route is better than refusing to guide a
        -- player whose forward landing is gone or covered by a hazard.
        escapeClearance = escapeClearance or floorClearance
            or JumpRouteClearance.forArena(arena)
        local function clearExit(source, destination)
            if isClear then return isClear(source, destination) end
            return isSafe(destination)
                and escapeClearance(source, destination, nil, hit.Position)
        end
        local exitKind
        target, exitKind = JumpRouteCueRules.collapseExit(
            from, pieces, base.Position, variant, skyRouteDirection(from), clearExit
        )
        if exitKind == "retreat" then
            hint = french and "REVIENS SUR TES PAS" or "BACKTRACK NOW"
        elseif target then
            hint = french and "QUITTE LA PLATEFORME  ↑"
                or "LEAVE THE PLATFORM  ↑"
        end
    elseif lavaClimbActive then
        -- Never point to a painted floor arrow or a distant invented
        -- refuge. The target is one actual live server PlatformN or
        -- a genuine Orbital helix ramp with its physical entry.
        if variant == "Orbital" then
            target = orbitalRampNext(arena, from, root, base, platforms, true)
            if not target and from.Parent == platforms then
                target = JumpRouteCueRules.nextPhysical(
                    from, pieces, base.Position, variant,
                    skyRouteDirection(from))
            end
        elseif from == base then
            target = firstFloorEntry(pieces, hit.Position, base, lava, true, canApproach, isSafe)
        elseif from.Parent == platforms then
            target = JumpRouteCueRules.nextPhysical(
                from, pieces, base.Position, variant,
                skyRouteDirection(from),isClear)
        end
        if target then
            if from == base then
                hint = french and "VERS LES HAUTEURS  ↑"
                    or "FIND HIGH GROUND  ↑"
            else
                local nextTop = target.Position.Y + target.Size.Y * 0.5
                local currentTop = from.Position.Y + from.Size.Y * 0.5
                if nextTop > currentTop + 0.35 then
                    hint = french and "GRIMPE PLUS HAUT  ↑"
                        or "CLIMB HIGHER  ↑"
                else
                    -- The genuinely level Sky Spine / promenades
                    -- should never be labelled as a higher step.
                    hint = french and "SUIS LA PASSERELLE  ↑"
                        or "FOLLOW THE SKYWAY  ↑"
                end
            end
        end
    elseif parkourGoal then
        -- Same marker and existing clearance owner. A normal ramp,
        -- decorative side path or walkable sky crosswalk cannot score.
        local courseClearance = floorClearance or escapeClearance
        if not courseClearance then
            courseClearance = JumpRouteClearance.forArena(arena)
            escapeClearance = courseClearance
        end
        if from == base then
            target = JumpRouteCueRules.firstClearFloorEntry(function(canUse)
                return JumpRouteCueRules.nearestEntry(pieces, hit.Position, 42, canUse)
            end, isSafe, function(entry)
                -- Before sending the player to their starting deck,
                -- find an authored course with two real successor jumps.
                -- Only the immediate approach needs a collision cast;
                -- each later arrow checks its own live path before use.
                local function safeLaterJump(source, destination)
                    local stand = source.Position + Vector3.new(0, source.Size.Y * 0.5 + 2.6, 0)
                    return safeGuidedTargetPath(stand, destination, dangerWarnings, lava)
                end
                local first = JumpRouteCueRules.nextScoredJump(
                    entry, pieces, base.Position, variant, nil, safeLaterJump)
                local second = first and JumpRouteCueRules.nextScoredJump(
                    first, pieces, base.Position, variant, nil, safeLaterJump)
                return second ~= nil and courseClearance(base, entry, hit.Position)
            end)
            hint = french and "DÉPART DU PARCOURS  ↑" or "ROUTE START  ↑"
        elseif from.Parent == platforms then
            target = JumpRouteCueRules.nextScoredJump(
                from, pieces, base.Position, variant, skyRouteDirection(from),
                isClear or function(source, destination)
                    return isSafe(destination)
                        and courseClearance(source, destination, nil, hit.Position)
                end)
            hint = french and "SAUT DU DÉFI  ↑" or "CHALLENGE JUMP  ↑"
        end
    elseif not rookie then
        -- Mastery already owns its own physical objective marker. An
        -- optional hint only assists a genuinely stalled platform runner.
        target, hint = cargoWaypoint(
            from, pieces, base, root, arena, french, isClear, canApproach, isSafe)
        if not target and currentChallenge ~= "highGround"
            and not finalRush and from.Parent == platforms
            and JumpRouteCueRules.recoveryHintReady(
                now - recoverySince,
                traveled,
                true
            ) then
            target = JumpRouteCueRules.nextPhysical(
                from, pieces, base.Position, variant, skyRouteDirection(from), isClear
            )
            if target then
                hint = french and "REPRENDS LE PARCOURS  ↑"
                    or "RESUME THE ROUTE  ↑"
            end
        end
    elseif variant == "Orbital" then
        -- This world uses physical ramps instead of tiered jump gaps.
        -- Preserve the SAME one-sign Android guide, not a second HUD.
        target = orbitalRampNext(arena, from, root, base, platforms)
        if target then
            hint = french and "SUIS LA RAMPE  ↑" or "FOLLOW THE RAMP  ↑"
        end
    elseif from == base then
        -- The largest missing first-session cue was *before* the first
        -- jump. Guide from the actual floor to a short, grounded entry.
        target = firstFloorEntry(pieces, hit.Position, base, lava, false, canApproach, isSafe)
        if target then
            hint = french and "PREMIER PALIER  ↑" or "FIRST LANDING  ↑"
        end
    elseif from.Parent == platforms then
        target = JumpRouteCueRules.nextPhysical(
            from, pieces, base.Position, variant, skyRouteDirection(from), isClear
        )
        -- Do not advertise a second route just because its geometry exists.
        -- On Harbor the existing collision check also validates live hazards;
        -- elsewhere reuse the cached hazard check without adding casts.
        local function availableFork(candidate)
            if not candidate then return nil end
            if isClear then
                return isClear(from, candidate) and candidate or nil
            end
            return isSafe(candidate) and candidate or nil
        end
        if from:GetAttribute("PromenadeLane") ~= nil
            or from:GetAttribute("SkySpineStep") ~= nil
            or (from:GetAttribute("BranchRoute") ~= nil
                and from:GetAttribute("BranchStep") == 4) then
            local isJunction = from:GetAttribute("PromenadeStep") == 4
                or from:GetAttribute("SkySpineStep") == 1
                or from:GetAttribute("SkySpineStep") == 10
            if isJunction then
                local forward, crossing = JumpRouteCueRules.skyNetworkOptions(
                    from, pieces, skyRouteDirection(from))
                forward, crossing = availableFork(forward), availableFork(crossing)
                if forward and crossing then
                    hint = french and "2 CHEMINS EN HAUTEUR"
                        or "2 SKY ROUTES"
                end
            end
            if target and JumpRouteCueRules.gap(from, target) <= 0.15
                and hint == (french and "SAUT SUIVANT  ↑"
                    or "NEXT JUMP  ↑") then
                hint = french and "PASSAGE EN HAUTEUR  ↑"
                    or "SKY CROSSING  ↑"
            end
        end
        if from:GetAttribute("PerimeterStep") == 5 then
            local forward, flank = JumpRouteCueRules.forkOptions(
                from, pieces
            )
            forward, flank = availableFork(forward), availableFork(flank)
            if forward and flank then
                -- A genuine, server-authored choice. The physical fork
                -- arrows show the side direction; keep only ONE nearby
                -- billboard rather than obscuring danger telegraphs.
                hint = french and "2 ROUTES  •  CHOISIS"
                    or "2 PATHS  •  CHOOSE"
            elseif flank and not forward then
                hint = french and "DÉTOUR SÛR  ↑"
                    or "SAFE DETOUR  ↑"
            end
        end
        if from:GetAttribute("PerimeterStep") == 6 then
            local forward, detour = JumpRouteCueRules.crosslinkOptions(
                from, pieces
            )
            forward, detour = availableFork(forward), availableFork(detour)
            if forward and detour then
                hint = french and "2 ROUTES  •  CHOISIS"
                    or "2 PATHS  •  CHOOSE"
            elseif detour and not forward then
                hint = french and "PASSAGE SÛR  ↑"
                    or "SAFE CROSSING  ↑"
            end
        elseif from:GetAttribute("CrosslinkRoute") ~= nil then
            hint = french and "VERS LE BELVÉDÈRE  ↑"
                or "TO LOOKOUT  ↑"
        end
    end
    -- Harbor has already excluded hazards before choosing a target.
    -- Other arenas keep their existing post-selection detour rules.
    if not routeClearance and target and not isSafe(target) then
        local alternative = nil
        if (rookie or lavaClimbActive) and from == base then
            -- Don't simply hide the very first actionable cue when a
            -- meteor covers the nearest entry; look for another REAL
            -- first-tier takeoff in range, only during a live warning.
            if lavaClimbActive then
                alternative = JumpRouteCueRules.nearestLavaClimbEntry(
                    pieces, hit.Position, lava, 106, isSafe)
            else
                alternative = JumpRouteCueRules.nearestEntry(pieces,hit.Position,42,isSafe)
            end
        elseif from.Parent == platforms then
            if from:GetAttribute("PerimeterStep") == 5 then
                local forward, flank = JumpRouteCueRules.forkOptions(from, pieces)
                alternative = target == forward and flank or forward
            elseif from:GetAttribute("PerimeterStep") == 6 then
                local forward, crossing = JumpRouteCueRules.crosslinkOptions(from, pieces)
                alternative = target == forward and crossing or forward
            elseif from:GetAttribute("PromenadeStep") == 4
                or from:GetAttribute("SkySpineStep") == 1
                or from:GetAttribute("SkySpineStep") == 10 then
                local forward, crossing = JumpRouteCueRules.skyNetworkOptions(
                    from, pieces, skyRouteDirection(from))
                alternative = target == forward and crossing or forward
            end
        end
        if alternative and isSafe(alternative)
            and (not parkourGoal or collapseEscape or lavaClimbActive) then
            target = alternative
            hint = french and "DÉTOUR SÛR  ↑" or "SAFE DETOUR  ↑"
        else
            target = nil
        end
    end
    -- A long orbital ramp's CENTER can be far from its actionable entry.
    -- Only for server-authored ramps, use the real HelixStart takeoff
    -- coordinate rather than suppressing the guide or marking midair.
    local rampStart = target and target.Parent
        and target.Parent.Name == "HelixCircuit"
        and target:GetAttribute("HelixStart") or nil
    local guideDistance = typeof(rampStart) == "Vector3"
        and (root.Position - rampStart).Magnitude
        or (target and (root.Position - target.Position).Magnitude
            or math.huge)
    local maxGuideDistance = lavaClimbActive
        and from == base and 108 or 46
    if not target or guideDistance > maxGuideDistance then
        hide()
        -- Retry only during a live collapse. A candidate can stream in
        -- or become clear before this specific floor loses collision.
        return rookie, collapseEscape
    end

    local walkingFill
    if not collapseEscape and not lavaClimbActive and not parkourGoal
        and (hint == (french and "SAUT SUIVANT  ↑" or "NEXT JUMP  ↑")
            or hint == (french and "REPRENDS LE PARCOURS  ↑" or "RESUME THE ROUTE  ↑")) then
        walkingFill = SkyNetworkPresentation.connectedFill(arena, from, target)
        if walkingFill then hint = french and "PASSE À PIED  ↑" or "WALK ACROSS  ↑" end
    end

    -- Only standard jump/recovery cues announce the late precision grade.
    -- Never replace cargo objectives, fork choices or an emergency
    -- safe-detour hint. Reuse the one existing depth-tested BillboardGui.
    local grade = tonumber(target:GetAttribute("ParkourGrade"))
    if grade and (hint == (french and "SAUT SUIVANT  ↑" or "NEXT JUMP  ↑")
        or hint == (french and "REPRENDS LE PARCOURS  ↑"
            or "RESUME THE ROUTE  ↑")) then
        if grade >= 4 then
            hint = french and "SAUT EXPERT  ↑" or "EXPERT JUMP  ↑"
        elseif grade >= 3 then
            hint = french and "SAUT PRÉCIS  ↑" or "PRECISION JUMP  ↑"
        end
    end

    -- A verified ascent is the world-space continuation of "MONTE",
    -- not a second instruction. An incompatible danger still preempts
    -- the marker, as does a collapsing deck that needs a different exit.
    local lavaAscent = lavaClimbActive and not collapseEscape
    if UserInputService.TouchEnabled and MobileHudNotices.current() == HAZARD_OWNER
        and not (lavaAscent and MobileHudNotices.intent(HAZARD_OWNER) == "lava") then
        hide()
        return true
    end
    local sign = gui()
    sign.MaxDistance = lavaClimbActive and from == base and 112 or 48
    -- Calm teal for normal rookie guidance, sea-green for cargo. Retain
    -- depth testing and a single HUD owner on all Android tiers.
    local challengeGuide = parkourGoal and not collapseEscape and not lavaAscent
    local guideColor = lavaClimbActive
        and Color3.fromRGB(208, 255, 227)
        or (challengeGuide and Color3.fromRGB(255, 222, 141))
        or (rookie and Color3.fromRGB(210, 248, 236)
            or Color3.fromRGB(146, 255, 196))
    if caption.TextColor3 ~= guideColor then
        caption.TextColor3 = guideColor
    end
    if caption.Text ~= hint then caption.Text = hint end
    if currentTarget ~= target or currentWalkingFill ~= walkingFill then
        hide()
        currentTarget = target
        currentWalkingFill = walkingFill
        sign.Adornee = target
        sign.StudsOffsetWorldSpace = typeof(rampStart) == "Vector3"
            and (rampStart + Vector3.new(0, 3.1, 0) - target.Position)
            or Vector3.new(0, target.Size.Y * 0.5 + 3.1, 0)
        local targetParent = target.Parent
        watchTarget(target, targetParent == platforms
            or (targetParent ~= nil and targetParent == arena:FindFirstChild("HelixCircuit")))
        if walkingFill then
            local function invalidateWalk()
                if currentWalkingFill == walkingFill
                    and SkyNetworkPresentation.connectedFill(arena, from, target) ~= walkingFill then
                    hide()
                end
            end
            table.insert(targetConnections, walkingFill.AncestryChanged:Connect(invalidateWalk))
            table.insert(targetConnections, walkingFill:GetPropertyChangedSignal("CanCollide"):Connect(invalidateWalk))
            table.insert(targetConnections, walkingFill:GetPropertyChangedSignal("Transparency"):Connect(invalidateWalk))
        end
    end
    showingLavaAscent = lavaAscent
    showingChallengeGuide = challengeGuide
    sign.Enabled = true
    return true, collapseEscape
end

task.spawn(function()
    while true do
        local active, collapseEscape = update()
        -- Only a real, server-confirmed collapse under the player's
        -- feet warrants faster existing-loop refresh; otherwise retain
        -- the original Android-friendly 0.40/0.85 second cadence.
        task.wait(collapseEscape and 0.12 or (active and 0.40 or 0.85))
    end
end)
