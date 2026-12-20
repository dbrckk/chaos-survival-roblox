local Players = game:GetService("Players")
local MovementSafety = if script then require(script.Parent.MovementSafety) else require("./MovementSafety")
local CrossroadsFluxRelay = if script then require(script.Parent.CrossroadsFluxRelay) else require("./CrossroadsFluxRelay")
local helixModule = script and script.Parent:FindFirstChild("OrbitalHelix")
local OrbitalHelix = if helixModule
    then require(helixModule)
    else require("./OrbitalHelix")
local gridModule = script and script.Parent:FindFirstChild("GridCircuitService")
local GridCircuitService = if gridModule
    then require(gridModule)
    else require("./GridCircuitService")
local skyrailModule = script and script.Parent:FindFirstChild("SkyrailSlipstream")
local SkyrailSlipstream = if skyrailModule
    then require(skyrailModule)
    else require("./SkyrailSlipstream")
local pressureModule = script and script.Parent:FindFirstChild("SkybridgePressure")
local SkybridgePressure = if pressureModule
    then require(pressureModule)
    else require("./SkybridgePressure")
local shutterModule = script and script.Parent:FindFirstChild("SkybridgeShutters")
local SkybridgeShutters = if shutterModule
    then require(shutterModule)
    else require("./SkybridgeShutters")
local switchyardModule = script and script.Parent:FindFirstChild("CrossroadsSwitchyard")
local CrossroadsSwitchyard = if switchyardModule
    then require(switchyardModule)
    else require("./CrossroadsSwitchyard")
local gridSweepModule = script and script.Parent:FindFirstChild("ClassicGridSweep")
local ClassicGridSweep = if gridSweepModule
    then require(gridSweepModule)
    else require("./ClassicGridSweep")
local harborSweepModule = script and script.Parent:FindFirstChild("HarborCargoSweep")
local HarborCargoSweep = if harborSweepModule
    then require(harborSweepModule)
    else require("./HarborCargoSweep")
local ArenaMechanics = {}

ArenaMechanics.Definitions = {
    Classic = {
        Name = "ESCAPE PADS",
        Hint = "Grid Circuit: four clockwise nodes; amber floor bands pulse red, jump or dodge",
        Color = Color3.fromRGB(90, 180, 255),
        Pads = {
            {offset = Vector3.new(18, 1.7, 0), impulse = Vector3.new(38, 10, 0)},
            {offset = Vector3.new(-18, 1.7, 0), impulse = Vector3.new(-38, 10, 0)},
            {offset = Vector3.new(0, 1.7, 18), impulse = Vector3.new(0, 10, 38)},
            {offset = Vector3.new(0, 1.7, -18), impulse = Vector3.new(0, 10, -38)},
        },
    },
    Towers = {
        Name = "UPDRAFT PADS",
        Hint = "Cyan lifts lead to the first tower landings; cross Skyrails or detour around warning bridges",
        Color = Color3.fromRGB(65, 220, 255),
        Pads = {
            -- Keep the four lift IDs, but place each on its actual approach
            -- rather than beneath the tower it cannot reach. At the maximum
            -- shrink both the pad and landing keep their separate footprints.
            {offset = Vector3.new(-5, 1.7, -27.5), impulse = Vector3.new(-2.5, 49, 32), lift = 1},
            {offset = Vector3.new(5, 1.7, -27.5), impulse = Vector3.new(2.5, 49, 32), lift = 4},
            {offset = Vector3.new(-5, 1.7, 27.5), impulse = Vector3.new(-2.5, 49, -32), lift = 7},
            {offset = Vector3.new(5, 1.7, 27.5), impulse = Vector3.new(2.5, 49, -32), lift = 10},
        },
    },
    Crossroads = {
        Name = "LANE BOOSTERS",
        Hint = "Climb four switchbacks; pink pads launch, cyan Flux returns, gold junctions cut sideways",
        Color = Color3.fromRGB(235, 105, 220),
        Pads = {
            {offset = Vector3.new(18, 1.7, 0), impulse = Vector3.new(46, 8, 0)},
            {offset = Vector3.new(-18, 1.7, 0), impulse = Vector3.new(-46, 8, 0)},
            {offset = Vector3.new(0, 1.7, 18), impulse = Vector3.new(0, 8, 46)},
            {offset = Vector3.new(0, 1.7, -18), impulse = Vector3.new(0, 8, -46)},
        },
    },
    Orbital = {
        Name = "ORBIT BOOSTERS",
        Hint = "Use outer access ramps, cross a Helix, then climb the glowing reactor spokes",
        Color = Color3.fromRGB(65, 255, 205),
        Pads = (function()
            local result = {}
            for index = 0, 7 do
                -- Pads stay at floor height, between access ramps and elevated
                -- decks, so they cannot be buried by a collision roof.
                local angle = math.rad(index * 45 + 22.5)
                local radius = 34
                local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
                table.insert(result, {
                    offset = Vector3.new(math.cos(angle) * radius, 1.7, math.sin(angle) * radius),
                    impulse = tangent * 42 + Vector3.new(0, 9, 0),
                })
            end
            return result
        end)(),
    },
    Harbor = {
        Name = "SQUALL TRANSFER PADS",
        Hint = "Cross two blue squall pads in 14s for a one-use dock boost; dodge the red cargo sweep",
        Color = Color3.fromRGB(78, 202, 222),
        Pads = {
            -- Clear of pier footprints and first eight spawn points.
            -- Strong directional transfers remain strictly capped by
            -- MovementSafety; no scripted boost or paid mobility.
            {offset = Vector3.new(35, 1.7, 0), impulse = Vector3.new(-32, 12, 22)},
            {offset = Vector3.new(-35, 1.7, 0), impulse = Vector3.new(32, 12, -22)},
            {offset = Vector3.new(0, 1.7, 35), impulse = Vector3.new(22, 12, -32)},
            {offset = Vector3.new(0, 1.7, -35), impulse = Vector3.new(-22, 12, 32)},
        },
    },
}

-- Optional dynamic challenges are deliberately disabled in early or
-- incompatible rounds. Never teach a newcomer to search for a nonexistent
-- collapsing bridge, gold impulse lane or floor shockwave.
ArenaMechanics.BaselineHints = {
    Classic = "Blue escape pads launch outward; four Grid Circuit nodes lead clockwise",
    Towers = "Step on a cyan lift to reach the first landing, then jump up the tower",
    Crossroads = "Reach the hub, then climb an outer lane and its elevated side branch",
    Orbital = "Follow a floor-level green booster to an outer ramp and cross a Helix",
    Harbor = "Follow cargo switchbacks; two different blue squall pads in 14s earn a transfer boost",
}

function ArenaMechanics.effectiveHint(variantId, dynamicStarted)
    local definition = ArenaMechanics.Definitions[variantId]
    if not definition then return nil end
    if dynamicStarted == true then return definition.Hint end
    return ArenaMechanics.BaselineHints[variantId] or definition.Hint
end

-- This is the actual SERVER-STARTED arena challenge, not the mere
-- possibility that a mechanic exists on the map. Clients may localize
-- only these enumerated modes; they must never invent an active danger
-- in a rookie or incompatible disaster round.
function ArenaMechanics.mode(variantId, dynamicStarted, shuttersStarted)
    if not ArenaMechanics.Definitions[variantId] then return nil end
    if variantId == "Towers" and dynamicStarted == true
        and shuttersStarted == true then
        return "TowersShutters"
    end
    return variantId .. (dynamicStarted == true and "Active" or "Safe")
end

local function createPad(folder, center, definition, index)
    local padDefinition = definition.Pads[index]
    local pad = Instance.new("Part")
    pad.Name = "MobilityPad" .. tostring(index)
    pad.Size = Vector3.new(6.5, 0.35, 6.5)
    pad.Position = center + padDefinition.offset
    pad.Anchored = true
    pad.CanCollide = false
    pad.CanTouch = true
    pad.CanQuery = false
    pad.CastShadow = false
    pad.Material = Enum.Material.Neon
    pad.Color = definition.Color
    pad.Transparency = 0.12
    pad.TopSurface = Enum.SurfaceType.Smooth
    pad.BottomSurface = Enum.SurfaceType.Smooth
    pad:SetAttribute("ArenaMobilityPad", true)
    -- Authoritative index for two distinct Harbor transfers; no client
    -- touch claims or string parsing of prefabs.
    pad:SetAttribute("ArenaMobilityPadIndex", index)
    if padDefinition.lift then
        pad:SetAttribute("TowerLiftPlatform", padDefinition.lift)
    end
    pad:SetAttribute("ImpulseX", padDefinition.impulse.X)
    pad:SetAttribute("ImpulseY", padDefinition.impulse.Y)
    pad:SetAttribute("ImpulseZ", padDefinition.impulse.Z)
    pad.Parent = folder

    local light = Instance.new("PointLight")
    light.Name = "MobilityPadLight"
    light.Color = definition.Color
    light.Brightness = 0.75
    light.Range = 11
    light.Shadows = false
    light.Parent = pad

    return pad, padDefinition.impulse
end

local function rootAndPlayerFromHit(hit)
    local current = hit
    while current and current ~= workspace do
        if current:IsA("Model") then
            local player = Players:GetPlayerFromCharacter(current)
            if player then
                local humanoid = current:FindFirstChildOfClass("Humanoid")
                local root = current:FindFirstChild("HumanoidRootPart")
                if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
                    return root, player
                end
                return nil, nil
            end
        end
        current = current.Parent
    end

    return nil, nil
end

function ArenaMechanics.get(variantId)
    return ArenaMechanics.Definitions[variantId]
end

function ArenaMechanics.impulseFor(impulse, overdrive)
    local multiplier = overdrive == true and 1.28 or 1
    return impulse * multiplier
end

ArenaMechanics.HarborTransferWindow = 14

-- One complete cross-dock link (two DIFFERENT real pads within 14 s)
-- earns a single capped 1.28x transfer. A repeated pad cannot progress
-- the run or extend the original deadline. Both player Touched and NPC
-- server movement use this exact pure rule. Invalid inputs never award.
function ArenaMechanics.advanceHarborTransfer(previous, rawIndex, rawNow)
    local index, now = tonumber(rawIndex), tonumber(rawNow)
    if not index or index % 1 ~= 0 or index < 1 or index > 4
        or not now or now ~= now or math.abs(now) == math.huge
    then return previous, false end
    local old = type(previous) == "table" and previous or nil
    if old and old.earned == true then return old, false end
    if old and type(old.at) == "number" and now >= old.at
        and now - old.at <= ArenaMechanics.HarborTransferWindow then
        if old.index == index then return old, false end
        return {index = index, at = now, earned = true}, true
    end
    return {index = index, at = now, earned = false}, false
end

function ArenaMechanics.readPadImpulse(pad, fallback)
    local default = typeof(fallback) == "Vector3" and fallback or Vector3.zero
    if not pad or not pad:IsA("BasePart") then
        return default
    end

    return Vector3.new(
        tonumber(pad:GetAttribute("ImpulseX")) or default.X,
        tonumber(pad:GetAttribute("ImpulseY")) or default.Y,
        tonumber(pad:GetAttribute("ImpulseZ")) or default.Z
    )
end

-- Award and spending pads are distinct: a lingering hit or repeated
-- use of the same slab cannot automatically consume a new charge.
function ArenaMechanics.canSpendHarborTransfer(state, padIndex, overdrive)
    return overdrive ~= true and type(state) == "table"
        and state.earned == true and type(padIndex) == "number"
        and padIndex % 1 == 0 and padIndex >= 1 and padIndex <= 4
        and state.index ~= padIndex
end

-- Aim a single bounded impulse at the LIVE landing footprint. No tween,
-- teleport or lock on the character: normal steering still applies.
function ArenaMechanics.towerLiftTrajectory(origin, landing, rise, gravity)
    if type(gravity) ~= "number" or gravity ~= gravity or gravity < 35
        or gravity > 235 or type(rise) ~= "number" or rise ~= rise
        or rise < 1 or rise > 4.7 then return nil end
    local delta = Vector3.new(landing.X - origin.X, 0, landing.Z - origin.Z)
    local apex = rise + 2.1
    local vy = math.sqrt(2 * gravity * apex)
    local time = (vy + math.sqrt(2 * gravity * (apex - rise))) / gravity
    local planar = delta * (1 / time)
    if planar.Magnitude > 55 or vy > 58 then return nil end
    return Vector3.new(planar.X, vy, planar.Z), time
end

-- Shared by the real touch and the NPC's checked contact. The existing
-- directional impulse attributes remain usable for guide art and all
-- other arenas; only lifts use a ballistic target.
function ArenaMechanics.towerLiftVelocity(pad, root, gravity, overdrive)
    local targetIndex = pad:GetAttribute("TowerLiftPlatform")
    local expected = ArenaMechanics.Definitions.Towers.Pads[
        pad:GetAttribute("ArenaMobilityPadIndex")]
    if not expected or expected.lift ~= targetIndex then return nil end
    local mechanics = pad.Parent
    local arena = mechanics and mechanics.Parent
    local base = arena and arena:FindFirstChild("Base")
    local platforms = arena and arena:FindFirstChild("Platforms")
    local target = platforms and platforms:FindFirstChild("Platform" .. targetIndex)
    if not arena or arena:GetAttribute("VariantId") ~= "Towers"
        or not pad.CanTouch or not base or not base:IsA("BasePart")
        or not target or not target:IsA("BasePart") or not target.Anchored
        or not target.CanCollide or target.Transparency >= 0.75
        or target:GetAttribute("RouteTier") ~= 1
        or target:GetAttribute("CollapsePhase") ~= nil then
        return nil
    end
    local offset = root.Position - pad.Position
    if math.abs(offset.X) > pad.Size.X * 0.61
        or math.abs(offset.Z) > pad.Size.Z * 0.61
        or offset.Y < -0.5 or offset.Y > 4.8 then return nil end

    local mass = root.AssemblyMass
    local gravityForce = root:FindFirstChild("MoonGravityForce")
    if gravityForce and gravityForce:IsA("VectorForce") and gravityForce.Enabled
        and mass > 0 then
        gravity -= math.max(0, gravityForce.Force.Y / mass)
    end
    local rise = target.Position.Y + target.Size.Y * 0.5
        - base.Position.Y - base.Size.Y * 0.5
    local aim = target.Position
    if overdrive then
        -- Overdrive carries a bit farther onto the SAME landing without
        -- raising the arc into the overhead bridge or overshooting it.
        local heading = target.Position - pad.Position
        local flat = Vector3.new(heading.X, 0, heading.Z)
        if flat.Magnitude > 0.1 then
            aim += flat.Unit * (math.min(target.Size.X, target.Size.Z) * 0.16)
        end
    end
    return ArenaMechanics.towerLiftTrajectory(root.Position, aim, rise, gravity)
end

function ArenaMechanics.cooldownFor(finalRush)
    return finalRush == true and 0.65 or 1.1
end

function ArenaMechanics.safeVelocity(currentVelocity, impulse)
    return MovementSafety.addImpulse(
        currentVelocity,
        impulse,
        60,
        -52,
        58
    )
end

function ArenaMechanics.start(ctx, variantId)
    local definition = ArenaMechanics.get(variantId)
    if not definition then
        return nil
    end

    local generatedMap = workspace:FindFirstChild("GeneratedMap")
    local arena = generatedMap and generatedMap:FindFirstChild("Arena")
    local base = arena and arena:FindFirstChild("Base")
    if not arena or not base or not base:IsA("BasePart") then
        return nil
    end

    local oldFolder = arena:FindFirstChild("Mechanics")
    if oldFolder then
        oldFolder:Destroy()
    end

    local folder = Instance.new("Folder")
    folder.Name = "Mechanics"
    folder:SetAttribute("MechanicName", definition.Name)
    folder:SetAttribute("MechanicHint", ArenaMechanics.effectiveHint(variantId, false))
    folder.Parent = arena
    table.insert(ctx.Cleanup, folder)

    local cooldownUntil = {}
    -- Local server-owned chain state, born and discarded with this round.
    local harborTransferStates = {}

    for index = 1, #definition.Pads do
        local pad, impulse = createPad(folder, base.Position, definition, index)

        pad.Touched:Connect(function(hit)
            if not ctx.Active() then
                return
            end

            local root, player = rootAndPlayerFromHit(hit)
            if not root or not player or not ctx.IsContestantActive(player) then
                return
            end
            -- The actual HumanoidRootPart must be on the physical pad.
            -- An oversized accessory's distant Touched signal cannot
            -- launch a player or fake one of two Harbor transfer touches.
            local offset = root.Position - pad.Position
            if math.abs(offset.Y) > 5
                or Vector3.new(offset.X, 0, offset.Z).Magnitude > 4.8
            then
                return
            end

            local now = os.clock()
            if (cooldownUntil[player.UserId] or 0) > now then
                return
            end
            local finalRush = ctx.FinalRush and ctx.FinalRush() == true
            local overdrive = ctx.Overdrive and ctx.Overdrive() == true
            local liftVelocity
            if variantId == "Towers" then
                liftVelocity = ArenaMechanics.towerLiftVelocity(
                    pad, root, workspace.Gravity, overdrive)
                if not liftVelocity then return end
            end
            cooldownUntil[player.UserId] = now + ArenaMechanics.cooldownFor(finalRush)

            -- A Harbor combo is recorded only AFTER a real eligible pad
            -- contact; random movement or client input cannot claim it.
            local harborNewClear = false
            local harborNewStart = false
            if variantId == "Harbor" then
                local previousState = harborTransferStates[player]
                local nextState
                nextState, harborNewClear = ArenaMechanics.advanceHarborTransfer(
                    previousState, index, now)
                harborTransferStates[player] = nextState
                harborNewStart = nextState ~= nil
                    and nextState ~= previousState and not harborNewClear
                if harborNewClear
                    and player:GetAttribute("RoundHarborTransferEarned") ~= true
                then
                    player:SetAttribute("RoundHarborTransferEarned", true)
                    player:SetAttribute("RoundHarborTransferReady", true)
                end
                player:SetAttribute("RoundHarborTransferPad", nextState and nextState.index or 0)
                player:SetAttribute("RoundHarborTransferStep",
                    nextState and nextState.earned and 2 or 1)
                player:SetAttribute("RoundHarborTransferDeadline",
                    nextState and not nextState.earned
                        and workspace:GetServerTimeNow()
                            + math.max(0, ArenaMechanics.HarborTransferWindow
                                - (now - nextState.at)) or 0)
            end
            -- Both bonus charges are individual, single-use and cannot
            -- be wasted in global overdrive. Keep every existing speed,
            -- cooldown and physics limit.
            local circuitBoost = variantId == "Classic" and not overdrive
                and player:GetAttribute("RoundGridCircuitBoostReady") == true
            local harborBoost = variantId == "Harbor"
                and player:GetAttribute("RoundHarborTransferReady") == true
                and ArenaMechanics.canSpendHarborTransfer(
                    harborTransferStates[player], index, overdrive)
            local currentImpulse = ArenaMechanics.readPadImpulse(pad, impulse)
            local appliedImpulse = ArenaMechanics.impulseFor(
                currentImpulse, overdrive or circuitBoost or harborBoost)
            if circuitBoost then
                player:SetAttribute("RoundGridCircuitBoostReady", false)
            end
            if harborBoost then
                player:SetAttribute("RoundHarborTransferReady", false)
            end

            root.AssemblyLinearVelocity = liftVelocity or ArenaMechanics.safeVelocity(
                root.AssemblyLinearVelocity, appliedImpulse)
            if ctx.OnArenaMechanicUsed then
                local label = definition.Name
                if variantId == "Harbor" then
                    -- A repeated pad must not spam a center-screen
                    -- achievement on mobile. Only announce a genuinely
                    -- started, completed or spent route; ordinary pads
                    -- keep their original low-priority VFX.
                    label = harborBoost and "SQUALL RUN BOOST"
                        or (harborNewClear and "SQUALL RUN - BOOST READY"
                            or (harborNewStart and "SQUALL RUN 1/2"
                                or definition.Name))
                end
                pcall(ctx.OnArenaMechanicUsed, player, variantId, label,
                    overdrive)
            end
        end)
    end

    local dynamicStarted = false
    local shuttersStarted = false
    if variantId == "Classic" then
        -- The four-station skill course and blue pads remain available even
        -- in a beginner-friendly round with no floor waves.
        GridCircuitService.start(ctx, folder, base.Position)
        dynamicStarted = ClassicGridSweep.start(ctx, arena) ~= nil
    elseif variantId == "Towers" then
        SkyrailSlipstream.start(ctx, folder, arena)
        -- Alternate two DIFFERENT course skills. Never run physical
        -- shutters together with disappearing-bridge pressure or let
        -- Skyrail boosts force survivors through a forming metal gate.
        local oddRound = math.floor(tonumber(ctx.RoundNumber) or 0) % 2 == 1
        if oddRound and SkybridgeShutters.allowed(ctx) then
            shuttersStarted = SkybridgeShutters.start(ctx, arena) == true
            dynamicStarted = shuttersStarted
        else
            dynamicStarted = SkybridgePressure.start(ctx, arena) == true
        end
    elseif variantId == "Crossroads" then
        CrossroadsFluxRelay.start(ctx, folder, base.Position)
        dynamicStarted = CrossroadsSwitchyard.start(
            ctx, folder, base.Position
        ) ~= nil
    elseif variantId == "Orbital" then
        -- Skill chains always work; only the charged movement bonuses are
        -- disabled by rookie and externally forced movement safeguards.
        OrbitalHelix.startFlow(ctx, folder, arena)
        dynamicStarted = type(ctx.HelixPulseClaims) == "table"
    elseif variantId == "Harbor" then
        -- The blue squall transfer pads remain available every round;
        -- crane cargo sweeps join only after the shared tutorial period.
        dynamicStarted = HarborCargoSweep.start(ctx, arena) ~= nil
    end

    local hint = ArenaMechanics.effectiveHint(variantId, dynamicStarted)
    if shuttersStarted then
        hint = "Timed bridge shutters rise: JUMP the low bar or WAIT for an open crossing"
    end
    local mode = ArenaMechanics.mode(
        variantId, dynamicStarted, shuttersStarted
    )
    folder:SetAttribute("MechanicHint", hint)
    folder:SetAttribute("DynamicRouteActive", dynamicStarted)
    folder:SetAttribute("MechanicMode", mode)
    return {
        name = definition.Name,
        hint = hint,
        mode = mode,
        dynamicStarted = dynamicStarted,
    }
end

return ArenaMechanics
