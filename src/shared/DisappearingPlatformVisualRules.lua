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

function Rules.bridgeStripeOffset(length, skybridge)
    -- Approach stripes sit near the two ends of a real skybridge. On
    -- generic narrow decks, retain the original compact warning.
    if skybridge then
        return math.max(0, length - math.clamp(length * 0.30, 2, 5))
    end
    return length * 0.31
end

-- Use distance to the true oriented deck, not its center: a survivor
-- at the end of a long bridge still needs the nearby warning.
function Rules.surfaceDistanceSquared(x, y, z, width, height, depth)
    local dx = math.max(0, math.abs(x) - width * 0.5)
    local dz = math.max(0, math.abs(z) - depth * 0.5)
    local dy = y - height * 0.5
    return dx * dx + dy * dy + dz * dz
end

function Rules.drawDistance(tier, alreadyDrawn)
    local base = tier == "Low" and 66 or (tier == "Medium" and 88 or 112)
    return base + (alreadyDrawn and 9 or 0)
end

function Rules.audibleWindow(now, started, deadline, distanceSquared, bridge)
    local reach = bridge and 24 or 16
    return finite(now) and finite(started) and finite(deadline)
        and now >= started - 0.15 and deadline > started and deadline - now >= 0.16
        and distanceSquared <= reach * reach
end

-- Prefer the warning nearest the player's feet; then the one that
-- disappears first. Ordinal only breaks an otherwise equivalent tie.
function Rules.prefersAudible(distance, deadline, ordinal, current)
    return not current or distance < current.distance
        or (distance == current.distance and (deadline < current.finish
            or (deadline == current.finish and ordinal < current.ordinal)))
end

return Rules
