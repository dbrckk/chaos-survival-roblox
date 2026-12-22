local Rules = {}

function Rules.flowStamp(at, tier, boosted)
    return string.format("%.3f:%d:%s", at, tier, boosted and "1" or "0")
end

function Rules.readFlow(stamp, now)
    if type(stamp) ~= "string" or type(now) ~= "number" then return nil end
    local instant, tier, boosted = string.match(stamp, "^(%d+%.%d%d%d):([1-3]):([01])$")
    local at = tonumber(instant)
    if not at then return nil end
    local age = now - at
    if not (age >= -0.15 and age <= 0.65) then return nil end
    return tonumber(tier), boosted == "1"
end

function Rules.budget(tier, touch)
    if tier == "Low" then return 0, 0 end
    if touch then return tier == "High" and 3 or 2, 1 end
    return tier == "High" and 4 or 3, tier == "High" and 3 or 1
end

function Rules.residencyScore(distanceSquared, resident, touch)
    local reach = touch and 76 or 108
    if distanceSquared > (reach + (resident and 9 or 0)) ^ 2 then return nil end
    return math.max(0, math.sqrt(distanceSquared) - (resident and 7 or 0))
end

return Rules
