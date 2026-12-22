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

-- Each presentation channel owns its own cursor. A replay, a delayed
-- success or an older total must not make a new card/sound/vibration.
function NearMissVisualRules.receiptObserver()
    local latestRound, latestTotal = 0, 0
    return function(payload, phase, roundNumber, participant, eliminated, now)
        if not NearMissVisualRules.isForRound(payload, phase, roundNumber, participant, eliminated)
            or not finite(now) or not finite(payload.occurredAt)
            or not finite(payload.total) or payload.total < 1
            or payload.total ~= math.floor(payload.total) then return false end
        local age = now - payload.occurredAt
        if age < -0.25 or age > 1.25 or roundNumber < latestRound
            or (roundNumber == latestRound and payload.total <= latestTotal) then return false end
        latestRound, latestTotal = roundNumber, payload.total
        return true
    end
end

function NearMissVisualRules.nextChain(previousAt, previousCount, now)
    if finite(previousAt) and finite(previousCount) and previousCount >= 1
        and now >= previousAt and now - previousAt <= 5 then
        return previousCount + 1
    end
    return 1
end

function NearMissVisualRules.pulseDiameter(preferred, width, depth, x, z)
    local room = math.min(width * 0.5 - math.abs(x), depth * 0.5 - math.abs(z))
    local fit = math.min(preferred, (room - 0.22) * 2)
    return fit >= 1.8 and fit or nil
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
