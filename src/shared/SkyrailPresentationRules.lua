local Rules = {}

-- A collidable deck can still be closing or blocked by a real shutter.
-- Use the same gate for gameplay impulses and their cyan/gold signals.
function Rules.canBoost(collidable, collapsePhase, shutterPhase)
    return collidable == true and collapsePhase == nil
        and (shutterPhase == nil or shutterPhase == "Idle")
end

-- RightVector points toward local +X; LookVector points toward local -Z.
-- Project the position onto the SAME axis used for the travel sign.
function Rules.longitudinal(localX, localZ, alongX)
    return alongX and localX or -localZ
end

function Rules.stamp(at, rank, sign, offset)
    return string.format("%.3f:%d:%d:%.3f", at, rank, sign, offset)
end

function Rules.read(stamp, now)
    if type(stamp) ~= "string" or type(now) ~= "number" then return nil end
    local stampTime, rank, sign, offset = string.match(stamp,
        "^(%d+%.%d%d%d):([1-3]):(%-?1):(%-?%d+%.%d%d%d)$")
    local at = tonumber(stampTime)
    if not at then return nil end
    local age = now - at
    if not (age >= -0.15 and age <= 0.62) then return nil end
    return tonumber(rank), tonumber(sign), tonumber(offset)
end

function Rules.bounds(span, offset, sign)
    -- Account for facet length at both ends of a shrinking bridge.
    local limit = span * 0.5 - 1
    if limit <= 0 or math.abs(offset) > limit then return nil end
    local travel = math.min(5.4, limit - offset * sign)
    if travel < 1 then return nil end
    return travel
end

return Rules
