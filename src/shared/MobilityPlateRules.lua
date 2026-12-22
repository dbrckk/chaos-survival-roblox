local Rules = {}

local function slot(index)
    return type(index) == "number" and index >= 1 and index <= 4 and index % 1 == 0
end

-- This is only the private plate status: the server still checks touch
-- geometry, cooldown, physical landing and the exact character.
function Rules.personal(variant, pad, active, overdrive, gridReady, harborReady,
    origin, step, deadline, now)
    if active ~= true then return nil end
    if variant == "Classic" and gridReady == true then
        return overdrive and "held" or "ready"
    end
    if variant ~= "Harbor" or not slot(origin) or not slot(pad) or pad == origin then return nil end
    if harborReady == true then
        return overdrive and "held" or "ready"
    end
    if step == 1 and type(deadline) == "number" and type(now) == "number"
        and deadline < math.huge and deadline > now then
        return "link", math.min(14, math.ceil(deadline - now))
    end
    return nil
end

function Rules.particleRate(tier, scale, live, reduced, overdrive)
    if not live or reduced or tier == "Low" then return 0 end
    return 6 * scale * (overdrive and 1.75 or 1)
end

return Rules
