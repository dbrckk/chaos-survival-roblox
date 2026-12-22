local SpeedFeelRules = {}

function SpeedFeelRules.budget(tier, touch, pressure, reduced, blackout, urgent)
    local load = tonumber(pressure) or 0
    if tier == "Low" or load >= 2 or reduced or blackout or urgent then return 0 end
    if touch or load >= 1 then return 2 end
    return tier == "High" and 6 or 4
end

function SpeedFeelRules.signal(vx, vz, screenRightX, screenRightZ)
    local speed = math.sqrt(vx * vx + vz * vz)
    if speed ~= speed or speed >= math.huge or speed <= 19 then return 0, 0 end
    local strength = math.clamp((speed - 19) / 17, 0, 1)
    local rightLength = math.sqrt(screenRightX * screenRightX + screenRightZ * screenRightZ)
    local bias = rightLength > 0.01
        and math.clamp((vx * screenRightX + vz * screenRightZ) / (speed * rightLength), -1, 1)
        or 0
    if bias ~= bias then bias = 0 end
    return strength, bias
end

function SpeedFeelRules.edgeOpacity(strength, bias, side, layer, touch)
    -- Looking along travel keeps both edges balanced; strafing gently
    -- favors the trailing side, without suggesting an aim or safe route.
    local weight = (1 - 0.20 * side * bias) * (1 - (layer - 1) * 0.19)
    return math.clamp(strength * weight * (touch and 0.28 or 0.42), 0, touch and 0.32 or 0.48)
end

return SpeedFeelRules
