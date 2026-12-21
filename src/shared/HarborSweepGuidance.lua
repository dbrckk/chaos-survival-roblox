-- A tiny read-only spatial model for Storm Harbor's server-owned
-- crane sweeps. No collision, rewards or timing decisions originate here:
-- only the actual replicated lane phase, dimensions, timestamps and
-- the player's current position are used for the local warning.
local HarborSweepVolume = if script
    then require(script.Parent.HarborSweepVolume)
    else require("./HarborSweepVolume")

local HarborSweepGuidance = {}

local function finite(value)
    return type(value) == "number"
        and value == value
        and value < math.huge
        and value > -math.huge
end

local function phaseTime(band, phase, now)
    local start = band:GetAttribute(
        phase == "Pulse" and "HarborSweepPulseAt"
            or "HarborSweepWarningAt"
    )
    local duration = band:GetAttribute(
        phase == "Pulse" and "HarborSweepPulseSeconds"
            or "HarborSweepWarningSeconds"
    )
    if not finite(start) or not finite(duration)
        or duration <= 0 or duration > 10 then
        return nil
    end
    local remaining = start + duration - now
    if remaining <= 0 or remaining > duration + 0.4 then
        return nil
    end
    return remaining
end

local function exitSign(coordinate, centerCoordinate)
    if coordinate > 0.05 then return 1 end
    if coordinate < -0.05 then return -1 end
    -- Standing at the exact midpoint: choose the edge toward the SAFE
    -- arena centre rather than an arbitrary outward direction.
    return centerCoordinate >= 0 and 1 or -1
end

function HarborSweepGuidance.read(band, playerPosition, arenaCenter, serverNow)
    if not band or not band:IsA("BasePart")
        or not band.Parent
        or typeof(playerPosition) ~= "Vector3"
        or typeof(arenaCenter) ~= "Vector3"
        or not finite(serverNow) then
        return nil
    end

    local phase = band:GetAttribute("HarborSweepPhase")
    if phase ~= "Warning" and phase ~= "Pulse" then
        return nil
    end
    local remaining = phaseTime(band, phase, serverNow)
    if not remaining then return nil end

    local localPoint = band.CFrame:PointToObjectSpace(playerPosition)
    -- The visible world stripe still warns nearby players. Only tell a
    -- player to act urgently when the authoritative volume includes them.
    local size = band.Size
    if not HarborSweepVolume.contains(localPoint, size) then return nil end
    local halfX, halfZ = size.X * 0.5, size.Z * 0.5
    local centerLocal = band.CFrame:PointToObjectSpace(arenaCenter)
    -- Order the four real edges by walking distance. At a tie, prefer
    -- the side facing the centre, then the original X-first convention.
    -- The range check and actual floor probe are done only for the
    -- selected band, so overlap does not multiply the raycast budget.
    local xSign = exitSign(localPoint.X, centerLocal.X)
    local zSign = exitSign(localPoint.Z, centerLocal.Z)
    local edges = {
        {x = xSign, z = 0, distance = halfX - localPoint.X * xSign, rank = 1},
        {x = 0, z = zSign, distance = halfZ - localPoint.Z * zSign, rank = 2},
        {x = -xSign, z = 0, distance = halfX + localPoint.X * xSign, rank = 3},
        {x = 0, z = -zSign, distance = halfZ + localPoint.Z * zSign, rank = 4},
    }
    table.sort(edges, function(a, b)
        if a.distance == b.distance then return a.rank < b.rank end
        return a.distance < b.distance
    end)

    return {
        phase = phase,
        remaining = remaining,
        frame = band.CFrame,
        edges = edges,
        band = band,
    }
end

-- Some exits are geometrically close but lead into a wall, the sea, or
-- another hazard. Try alternate sides before dropping the world arrow.
-- A fast timing/danger rejection does not consume a physical probe.
function HarborSweepGuidance.findWalkExit(guide, speed, canFollow, probe, maxProbes)
    if not guide or not finite(speed) or speed < 1
        or type(canFollow) ~= "function" or type(probe) ~= "function" then return nil end
    local usableSpeed = math.min(speed, 36)
    local timeLimit = usableSpeed * math.max(0, guide.remaining - 0.08)
    local limit = math.clamp(maxProbes or 2, 1, 3)
    local probes = 0
    for _, edge in ipairs(guide.edges) do
        -- At least 4.5 studs keep the whole ground chevron on the verified
        -- path. A pulse has already started: keep offering an escape.
        local distance = math.max(4.5, edge.distance + 1.65)
        if distance <= 18 and (guide.phase == "Pulse" or distance <= timeLimit) then
            local world = guide.frame:VectorToWorldSpace(Vector3.new(edge.x, 0, edge.z))
            local flat = Vector3.new(world.X, 0, world.Z)
            if flat.Magnitude >= 0.2 then
                local direction = flat.Unit
                if canFollow(direction, distance) then
                    probes += 1
                    if probe(direction, distance) then return direction end
                    if probes >= limit then break end
                end
            end
        end
    end
    return nil
end

function HarborSweepGuidance.select(folder, playerPosition, arenaCenter, serverNow)
    if not folder or not folder:IsA("Folder") then return nil end
    local best, bestPriority
    -- Only the four real bands, not their 3D BillboardGui warning labels.
    for _, band in ipairs(folder:GetChildren()) do
        if band:IsA("BasePart")
            and band:GetAttribute("HarborSweepIndex") ~= nil then
            local candidate = HarborSweepGuidance.read(
                band, playerPosition, arenaCenter, serverNow
            )
            if candidate then
                -- Active pulse > amber warning, then earliest event.
                -- Only one local instruction even if strips overlap.
                local priority = (candidate.phase == "Pulse" and 0 or 10)
                    + candidate.remaining * 0.01
                if not bestPriority or priority < bestPriority then
                    best, bestPriority = candidate, priority
                end
            end
        end
    end
    return best
end

return HarborSweepGuidance
