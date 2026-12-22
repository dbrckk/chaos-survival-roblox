-- Presentation only. The server still owns the gate and its collider.
local Cue = {}
local ACTIVE = {Warning = true, Raising = true, Raised = true}

local function finite(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

function Cue.activePhase(phase)
    return ACTIVE[phase] == true
end

-- Coordinates are in the real bridge's local axes. Allow a short run-up
-- at each end, but never advertise a gate on a different altitude/lane.
function Cue.inApproach(along, across, heightAboveDeck, length, width)
    if not finite(along) or not finite(across) or not finite(heightAboveDeck)
        or not finite(length) or not finite(width) or length <= 0 or width <= 0 then return false end
    return math.abs(along) <= length * 0.5 + 6
        and math.abs(along) <= 29
        and math.abs(across) <= width * 0.5 + 1.25
        and heightAboveDeck >= 1.0 and heightAboveDeck <= 7.5
end

-- Suppress the sign after a player has cleared or retreated from the
-- midpoint; keep it while stationary, near the gate, or coming back.
function Cue.isMovingAway(along, alongVelocity)
    return finite(along) and finite(alongVelocity) and math.abs(along) >= 5
        and ((along >= 0 and alongVelocity >= 4) or (along < 0 and alongVelocity <= -4))
end

function Cue.readClock(raw, phase)
    if type(raw) ~= "string" then return nil, nil end
    local recorded, start, finish = raw:match("^(%a+):(%d+%.%d+):(%d+%.%d+)$")
    if recorded ~= phase then return nil, nil end
    return tonumber(start), tonumber(finish)
end

function Cue.caption(phase, collidable, startedAt, endsAt, now)
    if not Cue.activePhase(phase) then return nil end
    if phase == "Raising" or (phase == "Raised" and not collidable)
        or (phase == "Warning" and collidable) then
        return "TOWER_SHUTTER_MOVING"
    end
    local fallback = phase == "Warning" and "TOWER_SHUTTER_GET_READY" or "TOWER_SHUTTER_JUMP"
    -- Never infer that the bridge opens at zero: the server can cancel
    -- an occupied closure, or its phase replication can arrive late.
    if not finite(startedAt) or not finite(endsAt) or not finite(now)
        or startedAt <= 0 or endsAt <= startedAt or now < startedAt - 0.2 or now >= endsAt
        or endsAt - startedAt > 4 then return fallback end
    local remaining = math.min(endsAt - startedAt, endsAt - now)
    return phase == "Warning" and "TOWER_SHUTTER_RISE_IN" or "TOWER_SHUTTER_REOPEN_IN",
        math.ceil(remaining * 10) / 10,
        math.clamp(math.ceil(remaining / (endsAt - startedAt) * 8), 1, 8)
end

return Cue
