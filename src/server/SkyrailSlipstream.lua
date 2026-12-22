-- SKYRAIL SLIPSTREAM / Tower Run
-- A mid-bridge movement impulse activated only by a genuinely running
-- in-round survivor. Physical decks remain authoritative and anchored.
local Players = game:GetService("Players")
local MovementSafety = if script then
    require(script.Parent.MovementSafety)
    else require("./MovementSafety")

local SkyrailPresentationRules = if script
    then require(game:GetService("ReplicatedStorage").Shared.SkyrailPresentationRules)
    else require("../shared/SkyrailPresentationRules")

local SkyrailSlipstream = {}
SkyrailSlipstream.Cooldown = 4.5
SkyrailSlipstream.MinRunSpeed = 9
SkyrailSlipstream.Boost = 12
SkyrailSlipstream.AceBoost = 15
SkyrailSlipstream.SpeedCap = 42
SkyrailSlipstream.ComboWindow = 16
SkyrailSlipstream.ComboCap = 3

-- Require three unique bridge crossings for Skyrail Ace. Returning
-- to a previously used bridge never advances rank or refreshes the clock.
function SkyrailSlipstream.advanceChain(previous, bridgeName, now)
    if type(bridgeName) ~= "string"
        or not bridgeName:match("^Skybridge%d+$")
        or type(now) ~= "number" or now ~= now
    then
        return nil, false
    end
    local old = type(previous) == "table" and previous or nil
    if old and type(old.at) == "number" and now >= old.at
        and now - old.at <= SkyrailSlipstream.ComboWindow
    then
        local visited = type(old.visited) == "table"
            and old.visited or {[old.bridgeName] = true}
        if visited[bridgeName] then return old, false end
        local nextVisited = table.clone(visited)
        nextVisited[bridgeName] = true
        local previousTier = tonumber(old.tier) or 1
        local tier = math.min(SkyrailSlipstream.ComboCap, previousTier + 1)
        return {
            tier = tier, bridgeName = bridgeName,
            at = now, visited = nextVisited,
        }, tier > previousTier
    end
    return {
        tier = 1, bridgeName = bridgeName,
        at = now, visited = {[bridgeName] = true},
    }, true
end

-- On shrinking bridges, a full +12 impulse can launch someone over the
-- destination deck. Scale by actual remaining half-span, retaining a
-- safety margin at each end. Near an edge there is no activation.
function SkyrailSlipstream.boostForSpan(span, localLongitudinal, travelSign, mastered)
    local halfSpan = math.max(0, tonumber(span) or 0) * 0.5
    local offset = tonumber(localLongitudinal) or 0
    -- With no direction, use the safer nearest endpoint. Otherwise,
    -- compute runway toward the endpoint the survivor is approaching.
    local projected = travelSign == 1 and offset
        or (travelSign == -1 and -offset or math.abs(offset))
    local remaining = halfSpan - projected
    -- Real Tower bridges span 49 studs before shrink. A 15-stud
    -- cap alone would give a mere +1 at midspan (13 vs 12);
    -- slightly raise the runway-weighting for a tangible Ace cut
    -- while preserving the same 4.5-stud end margin and speed cap.
    local runway = math.max(0, remaining - 4.5)
    local multiplier = mastered == true and 0.80 or 0.65
    return math.clamp(runway * multiplier, 0,
        mastered == true and SkyrailSlipstream.AceBoost
            or SkyrailSlipstream.Boost)
end

function SkyrailSlipstream.direction(bridge, velocity)
    if not bridge or not bridge:IsA("BasePart")
        or typeof(velocity) ~= "Vector3"
    then
        return nil
    end
    local alongX = bridge.Size.X > bridge.Size.Z
    local axis = alongX and bridge.CFrame.RightVector
        or bridge.CFrame.LookVector
    local planar = Vector3.new(axis.X, 0, axis.Z)
    if planar.Magnitude < 0.1 then return nil end
    planar = planar.Unit
    local speed = velocity:Dot(planar)
    if math.abs(speed) < SkyrailSlipstream.MinRunSpeed then
        return nil
    end
    return speed > 0 and planar or -planar
end

function SkyrailSlipstream.velocity(current, direction, boost, mastered)
    if typeof(direction) ~= "Vector3"
        or direction.Magnitude < 0.99
    then
        return current
    end
    local maxImpulse = mastered == true and SkyrailSlipstream.AceBoost
        or SkyrailSlipstream.Boost
    local impulse = math.clamp(tonumber(boost) or maxImpulse,
        0, maxImpulse)
    return MovementSafety.addImpulse(
        current, direction.Unit * impulse,
        SkyrailSlipstream.SpeedCap, -52, 48
    )
end

local function subject(hit)
    local cursor = hit
    while cursor and cursor ~= workspace do
        if cursor:IsA("Model") then
            local player = Players:GetPlayerFromCharacter(cursor)
            local bot = cursor:GetAttribute("AISurvivor") == true
                and cursor:GetAttribute("AISurvivorInRound") == true
            if player or bot then
                local hum = cursor:FindFirstChildOfClass("Humanoid")
                local root = cursor:FindFirstChild("HumanoidRootPart")
                if hum and root and root:IsA("BasePart") then
                    return cursor, hum, root, player, bot
                end
                return nil
            end
        end
        cursor = cursor.Parent
    end
    return nil
end

function SkyrailSlipstream.tryTrigger(ctx, sensor, bridge, hit, ready, now)
    if not ctx or not ctx.Active or not ctx.Active()
        or not sensor or not sensor.Parent
        or not bridge or not bridge.Parent or not bridge.CanCollide
        or bridge:GetAttribute("ChaosSkybridge") ~= true
        or (bridge:GetAttribute("BridgeShutterPhase") ~= nil
            and bridge:GetAttribute("BridgeShutterPhase") ~= "Idle")
    then
        -- A timed physical gate is forming at the checkpoint itself:
        -- NEVER add a speed impulse that launches a player or bot into
        -- the raised metal bar. They can jump, wait, or pick another bridge.
        return false
    end
    local rig, hum, root, player, bot = subject(hit)
    if not rig or hum.Health <= 0 then return false end
    local eligible = bot == true or (player ~= nil
        and ctx.IsContestantActive
        and ctx.IsContestantActive(player) == true)
    if not eligible or (ready[rig] or 0) > now then
        return false
    end
    -- Accessories may touch the trigger several studs from the actual rig.
    local offset = sensor.CFrame:PointToObjectSpace(root.Position)
    if math.abs(offset.X) > sensor.Size.X * 0.5 + 1
        or math.abs(offset.Z) > sensor.Size.Z * 0.5 + 1
        or math.abs(offset.Y) > sensor.Size.Y * 0.5 + 1
        or math.abs(root.AssemblyLinearVelocity.Y) > 24
    then
        return false
    end
    local direction = SkyrailSlipstream.direction(
        bridge, root.AssemblyLinearVelocity
    )
    if not direction then return false end
    local relative = bridge.CFrame:PointToObjectSpace(root.Position)
    local span = math.max(bridge.Size.X, bridge.Size.Z)
    local along = SkyrailPresentationRules.longitudinal(
        relative.X, relative.Z, bridge.Size.X > bridge.Size.Z)
    local axis = bridge.Size.X > bridge.Size.Z
        and bridge.CFrame.RightVector or bridge.CFrame.LookVector
    local travelSign = direction:Dot(axis) >= 0 and 1 or -1
    -- Consume the one earned Ace surge only on a valid running,
    -- solid bridge. Never waste it on a bridge about to collapse.
    local aceReady = (if player then
        player:GetAttribute("RoundSkyrailAceBoostReady") == true
        else rig:GetAttribute("SkyrailAceBoostReady") == true)
        and bridge:GetAttribute("CollapsePhase") == nil
    local boost = SkyrailSlipstream.boostForSpan(
        span, along, travelSign, aceReady)
    if boost < 0.5 then return false end

    ready[rig] = now + SkyrailSlipstream.Cooldown
    root.AssemblyLinearVelocity = SkyrailSlipstream.velocity(
        root.AssemblyLinearVelocity, direction, boost, aceReady
    )
    if aceReady then
        if player then
            player:SetAttribute("RoundSkyrailAceBoostReady", false)
        else
            rig:SetAttribute("SkyrailAceBoostReady", false)
        end
    end
    local chains = ctx.SkyrailChainStates
    local oldChain = type(chains) == "table" and chains[rig] or nil
    local nextChain, advanced = SkyrailSlipstream.advanceChain(
        oldChain, bridge.Name, now
    )
    if type(chains) == "table" and nextChain then
        chains[rig] = nextChain
    end
    local tier = nextChain and nextChain.tier or 1
    -- Three distinct physically crossed Skyrails earn exactly ONE
    -- future Ace surge per round. This newly earned charge is never
    -- consumed on the same crossing that completes the third step.
    if advanced and tier == SkyrailSlipstream.ComboCap then
        if player then
            if player:GetAttribute("RoundSkyrailAceBoostEarned") ~= true then
                player:SetAttribute("RoundSkyrailAceBoostEarned", true)
                player:SetAttribute("RoundSkyrailAceBoostReady", true)
            end
        elseif bot and rig:GetAttribute("SkyrailAceBoostEarned") ~= true then
            rig:SetAttribute("SkyrailAceBoostEarned", true)
            rig:SetAttribute("SkyrailAceBoostReady", true)
        end
    end
    local usedAt = workspace:GetServerTimeNow()
    -- Set tier first, timestamp last to let clients render the exact rank.
    sensor:SetAttribute("SkyrailFlowTier", tier)
    bridge:SetAttribute("SkyrailFlowTier", tier)
    bridge:SetAttribute("SkyrailRunDirection", travelSign)
    sensor:SetAttribute("SkyrailRunDirection", travelSign)
    sensor:SetAttribute("SkyrailUsedAt", usedAt)
    bridge:SetAttribute("SkyrailUsedAt", usedAt)
    bridge:SetAttribute("SkyrailVisualReceipt", SkyrailPresentationRules.stamp(usedAt, tier, travelSign, along))
    if player then
        player:SetAttribute("RoundSkyrailFlowCombo", tier)
        player:SetAttribute("RoundSkyrailFlowBest", math.max(
            tonumber(player:GetAttribute("RoundSkyrailFlowBest")) or 0,
            tier
        ))
        if ctx.OnArenaMechanicUsed and (advanced or aceReady) then
            local label = aceReady and "ACE SURGE"
                or (tier >= 3 and advanced and "SKYRAIL ACE - SURGE READY"
                    or (tier == 2 and "SKYRAIL CHAIN x2"
                        or "SKYRAIL SLIPSTREAM"))
            pcall(ctx.OnArenaMechanicUsed, player, "Towers", label, false)
        end
    end
    return true
end

function SkyrailSlipstream.start(ctx, mechanics, arena)
    local platforms = arena and arena:FindFirstChild("Platforms")
    if not ctx or not mechanics or not platforms then return nil end
    local folder = Instance.new("Folder")
    folder.Name = "SkyrailSlipstream"
    folder.Parent = mechanics
    local ready = setmetatable({}, {__mode = "k"})
    ctx.SkyrailChainStates = setmetatable({}, {__mode = "k"})

    for _, bridge in ipairs(platforms:GetChildren()) do
        if bridge:IsA("BasePart")
            and bridge:GetAttribute("ChaosSkybridge") == true
        then
            local alongX = bridge.Size.X > bridge.Size.Z
            local trigger = Instance.new("Part")
            trigger.Name = "SkyrailSlipstreamTrigger" .. bridge.Name
            trigger.Size = alongX
                and Vector3.new(3, 4.4, bridge.Size.Z + 0.6)
                or Vector3.new(bridge.Size.X + 0.6, 4.4, 3)
            trigger.CFrame = bridge.CFrame * CFrame.new(
                0, bridge.Size.Y * 0.5 + 2.1, 0
            )
            trigger.Transparency = 1
            trigger.Anchored = false
            trigger.Massless = true
            trigger.CanCollide = false
            trigger.CanQuery = false
            trigger.CanTouch = true
            trigger.CastShadow = false
            trigger:SetAttribute("SkyrailBridge", bridge.Name)
            trigger.Parent = folder

            -- Attach to the *physical* span. Shrinking Arena can change
            -- midpoint, length and size without stranding its checkpoint.
            local weld = Instance.new("WeldConstraint")
            weld.Name = "SkyrailFollowBridge"
            weld.Part0 = bridge
            weld.Part1 = trigger
            weld.Parent = trigger

            trigger.Touched:Connect(function(hit)
                SkyrailSlipstream.tryTrigger(
                    ctx, trigger, bridge, hit, ready, os.clock()
                )
            end)
        end
    end
    return folder
end

return SkyrailSlipstream
