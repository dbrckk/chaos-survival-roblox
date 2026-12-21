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

return TornadoWindRules
