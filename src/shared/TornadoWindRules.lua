-- Shared gameplay geometry. The server alone applies velocity and credits contact.
local TornadoWindRules = {
    Radius = 42,
    ZoneHeightOffset = 1.12,
    ContactStrength = 0.12,
}

function TornadoWindRules.verticalExposure(height)
    local altitude = tonumber(height)
    if not altitude or altitude ~= altitude then return 0 end
    if altitude <= 12 then return 1 end
    return math.clamp((28 - altitude) / 16, 0, 1)
end

function TornadoWindRules.strength(distance, height)
    if not (distance >= 0 and distance < TornadoWindRules.Radius) then return 0 end
    return ((TornadoWindRules.Radius - distance) / TornadoWindRules.Radius)
        * TornadoWindRules.verticalExposure(height)
end

-- Replicated marker sits just above the physical center. Do not compare
-- root height against its render plane (upper platforms are counterplay).
function TornadoWindRules.zoneStrength(root, marker)
    local dx, dz = root.X - marker.X, root.Z - marker.Z
    return TornadoWindRules.strength(math.sqrt(dx * dx + dz * dz),
        root.Y - (marker.Y - TornadoWindRules.ZoneHeightOffset))
end

function TornadoWindRules.showExitCue(strength, wasExposed)
    -- Schmitt trigger prevents flicker at the contact threshold.
    return strength >= (wasExposed and TornadoWindRules.ContactStrength or 0.15)
end

-- Determine how much uninterrupted walking reaches a quieter part of the
-- current wind field. The caller still has to verify floor and threats.
local ROTATIONS = {0, 35, -35, 60, -60}
function TornadoWindRules.walkRetreat(root, marker, walkSpeed, maxProbes, canWalk)
    if type(walkSpeed) ~= "number" or not (walkSpeed >= 6 and walkSpeed < math.huge)
        or type(canWalk) ~= "function" then return nil end
    local x, z = root.X - marker.X, root.Z - marker.Z
    local radius = math.sqrt(x * x + z * z)
    local height = root.Y - (marker.Y - TornadoWindRules.ZoneHeightOffset)
    if not (radius > 0.1 and radius < TornadoWindRules.Radius)
        or TornadoWindRules.strength(radius, height) < TornadoWindRules.ContactStrength then
        return nil
    end
    local exposure = TornadoWindRules.verticalExposure(height)
    -- Aim below the exit hysteresis, with a small buffer for a moving funnel.
    local quietRadius = TornadoWindRules.Radius * (1 - 0.09 / exposure) + 2.5
    local limit = math.min(15, walkSpeed * 0.90)
    local probes = math.clamp(math.floor(tonumber(maxProbes) or 2), 1, 3)
    for _, degrees in ipairs(ROTATIONS) do
        local projection = radius * math.cos(math.rad(degrees))
        local target = math.max(4.5, -projection + math.sqrt(
            projection * projection + quietRadius * quietRadius - radius * radius))
        if target <= limit then
            local angle = math.rad(degrees)
            local dx = (x * math.cos(angle) - z * math.sin(angle)) / radius
            local dz = (x * math.sin(angle) + z * math.cos(angle)) / radius
            probes -= 1
            if canWalk(dx, dz, target) then return dx, dz end
            if probes == 0 then return nil end
        end
    end
    return nil
end

return TornadoWindRules
