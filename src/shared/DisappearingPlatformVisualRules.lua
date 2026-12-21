-- Pure ownership/visibility checks for client-only collapse contours.
-- Gameplay collapse phases and physical collision remain server-authoritative.
local Rules = {}

function Rules.ownsPart(part, platforms)
    return typeof(part) == "Instance" and part:IsA("BasePart")
        and typeof(platforms) == "Instance"
        and part.Parent == platforms
end

function Rules.shouldDisplay(part, platforms)
    if not Rules.ownsPart(part, platforms) then return false end
    return part:GetAttribute("CollapsePhase") == "Warning"
        and part.CanCollide and part.Transparency < 0.75
end

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Return a stable fallback if either attribute has not streamed yet.
-- Keep danger visible at zero until collision/phase actually changes.
function Rules.remaining(now, started, deadline)
    if not finite(now) or not finite(started) or not finite(deadline)
        or deadline <= started then
        return 1
    end
    return math.clamp((deadline - now) / (deadline - started), 0, 1)
end

function Rules.layout(width, depth, remaining, fixed, thickness)
    local x, z = width * 0.5, depth * 0.5
    local longX = x >= z
    local bridge = math.max(x,z) > math.min(x,z) * 2.8
    local inset = math.min(thickness, math.min(x,z) * 0.25)
    local innerX, innerZ = x - inset, z - inset
    local markX, markZ = innerX * 0.71, innerZ * 0.71
    local progress = fixed and 1 or (0.25 + 0.75 * math.clamp(remaining, 0, 1))
    return innerX, innerZ, progress, bridge, longX,
        2 * math.sqrt(markX * markX + markZ * markZ), math.atan2(markZ, markX)
end

return Rules
