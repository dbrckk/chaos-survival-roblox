-- The server's 84-stud wind footprint is authoritative. Keep the
-- client-only amber escape contour locked to it even when veteran tornado
-- drift changes the center. No forces, damage or replication here.
local TornadoBoundaryRules = {}

local COUNTS = {Low = 8, Medium = 12, High = 16}

local function finite(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

function TornadoBoundaryRules.profile(size, tier)
    if typeof(size) ~= "Vector3"
        or not finite(size.Y) or not finite(size.Z)
        or size.Y <= 0 or size.Z <= 0 then
        return nil
    end
    local count = COUNTS[tostring(tier or "")]
    if not count then return nil end
    -- Draw chords, not tangents: tangent endcaps projected past the
    -- real footprint by more than half a stud on Low. Allow space for
    -- width and use a deliberate gap so this never looks like a wall.
    local limit = math.min(size.Y, size.Z) * 0.5
    if limit <= 0.5 then return nil end
    local width = math.min(tier == "Low" and 0.28 or 0.23, limit * 0.10)
    local endpointRadius = limit - width * 0.5 - 0.06
    local halfArc = math.pi / count * 0.68
    return {
        Count = count,
        Radius = endpointRadius * math.cos(halfArc),
        Length = 2 * endpointRadius * math.sin(halfArc),
        Width = width,
        Transparency = tier == "Low" and 0.30 or 0.37,
    }
end

function TornadoBoundaryRules.frame(center, index, profile)
    if typeof(center) ~= "Vector3" or type(profile) ~= "table"
        or not finite(center.X) or not finite(center.Y) or not finite(center.Z)
        or not finite(index) or index % 1 ~= 0
        or not finite(profile.Count) or profile.Count < 1
        or not finite(profile.Radius) or profile.Radius < 0.5
        or index < 1 or index > profile.Count then
        return nil
    end
    local angle = ((index - 0.5) / profile.Count) * math.pi * 2
    local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
    local tangent = Vector3.new(-radial.Z, 0, radial.X)
    return CFrame.fromMatrix(center + radial * profile.Radius, tangent, Vector3.yAxis)
end

return TornadoBoundaryRules
