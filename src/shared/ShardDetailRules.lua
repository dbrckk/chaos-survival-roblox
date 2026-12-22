local Rules = {}

function Rules.profile(tier, touch, reduced, pressure)
    if reduced or tier == "Low" or (touch and pressure >= 2) then return 0, 0 end
    if touch then
        return pressure >= 1 and 1 or 3, 1
    end
    return tier == "High" and 5 or 3, tier == "High" and 3 or 2
end

function Rules.score(distanceSquared, mounted, valuable, touch)
    if not (distanceSquared >= 0 and distanceSquared < math.huge) then return nil end
    local maxRange = touch and 30 or 42
    local distance = math.sqrt(distanceSquared)
    if distance > maxRange + (mounted and 4 or 0) then return nil end
    return distance - (mounted and 3 or 0) - (valuable and 2 or 0)
end

function Rules.copy(reward, golden, cargo, french)
    local prefix = if golden then (french and "ÉCLAT DORÉ" or "GOLD SHARD")
        elseif cargo then (french and "CACHE DE FRET" or "CARGO CACHE")
        else (french and "ÉCLAT" or "SHARD")
    return prefix .. "  +" .. tostring(reward)
end

return Rules
