-- Read server-authored Speed Surge metadata and the avatar's real motion.
-- Presentation only: never assign WalkSpeed or velocity from this module.
local Feedback = {}

local function finite(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

function Feedback.appliedBonus(profile, round, walkSpeed, tempo)
    if typeof(profile) ~= "Vector3" or not finite(round) or round < 1
        or profile.X ~= round or not finite(profile.Y) or not finite(profile.Z)
        or profile.Y < 0 or profile.Z - profile.Y <= 0.05 or not finite(walkSpeed) then
        return 0
    end
    if walkSpeed < profile.Y - 0.05 or walkSpeed > profile.Z + 0.05
        or (tempo ~= true and math.abs(walkSpeed - profile.Z) > 0.05) then
        return 0
    end
    return math.clamp((walkSpeed - profile.Y) / (profile.Z - profile.Y), 0, 1)
end

-- One quiet lower-HUD label, only for the real veteran tempo.
-- The main survival clock and urgent notices are not replaced.
function Feedback.statusKey(disasterId, tempoPhase, seconds)
    if disasterId ~= "SpeedSurge" or not finite(seconds) or seconds <= 5 then return nil end
    if tempoPhase == "Surge" then return "SPEED_STATUS_FAST" end
    if tempoPhase == "Recover" then return "SPEED_STATUS_CONTROL" end
    return nil
end

function Feedback.drive(bonus, speed, aligned, grounded, hasInput, reduced)
    if grounded ~= true or hasInput ~= true or reduced == true
        or not finite(bonus) or not finite(speed) or not finite(aligned) then return 0 end
    local traction = math.clamp((speed - 6) / 12, 0, 1)
    local wanted = math.clamp((aligned - 0.3) / 0.55, 0, 1)
    return math.clamp(bonus, 0, 1) * traction * wanted
end

return Feedback
