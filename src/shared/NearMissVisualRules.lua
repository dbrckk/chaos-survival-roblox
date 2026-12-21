-- Pure cosmetic presentation decisions. No gameplay or damage changes.
local NearMissVisualRules = {}

local NORMAL = {Animate = true, WorldPulse = true, EdgeFlash = true}
local REDUCED = {Animate = false, WorldPulse = false, EdgeFlash = false}

function NearMissVisualRules.profile(reducedMotion)
    return reducedMotion == true and REDUCED or NORMAL
end

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- The server owns the dodge and its reward; all three feedback channels
-- agree on whether the packet belongs to the active, living contestant.
function NearMissVisualRules.isForRound(payload, phase, roundNumber, participant, eliminated)
    return type(payload) == "table" and phase == "round"
        and participant == true and eliminated ~= true
        and finite(roundNumber) and roundNumber >= 1
        and roundNumber == math.floor(roundNumber)
        and payload.roundNumber == roundNumber
        and (payload.kind == "Meteor" or payload.kind == "Bomb"
            or payload.kind == "JumpShock")
end

function NearMissVisualRules.clearance(payload)
    if type(payload) ~= "table" then return nil end
    local distance, radius = payload.distance, payload.radius
    if not finite(distance) or not finite(radius) or radius <= 0
        or distance <= radius then
        return nil
    end
    return distance - radius
end

function NearMissVisualRules.feedbackStrength(payload)
    if type(payload) == "table" and payload.kind == "JumpShock" then return 0.86 end
    local clearance = NearMissVisualRules.clearance(payload)
    return clearance and (1 - 0.70 * math.clamp(clearance / 3.5, 0, 1)) or 0.55
end

return NearMissVisualRules
