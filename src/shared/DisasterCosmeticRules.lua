-- Pure, client-only disaster decoration policy for Lua/Lest tests.
-- Does not affect server-authoritative hazards, collisions or damage.
local DisasterCosmeticRules = {}

-- Shared pressure for OPTIONAL ambient emitters. The physical warning
-- footprint, damage zones, player escape cues and server hazards are never
-- gated by this multiplier. Existing two-argument callers default to 1.
function DisasterCosmeticRules.pressureMultiplier(simultaneous)
    local count = tonumber(simultaneous) or 1
    if count ~= count or math.abs(count) == math.huge or count < 1 then
        count = 1
    end
    if count >= 3 then return 0.70 end
    if count >= 2 then return 0.85 end
    return 1
end

-- Tornado fragments are decorative and separate from the amber wind
-- boundary. Share the same Double Chaos pressure as optional particles,
-- but keep a recognizable minimum silhouette on weaker devices.
function DisasterCosmeticRules.tornadoDebrisCount(tier, reducedMotion, simultaneous)
    local base = tier == "High" and 12
        or (tier == "Medium" and 8 or (tier == "Low" and 5 or 0))
    if base == 0 then return 0 end
    if reducedMotion == true then base = math.min(base, 5) end
    local amount = math.floor(base
        * DisasterCosmeticRules.pressureMultiplier(simultaneous) + 0.5)
    return math.max(3, math.min(base, amount))
end

-- This budget only applies to the flying shards; the real wind
-- perimeter and the storm silhouette are never visibility-gated here.
function DisasterCosmeticRules.tornadoNearfieldCount(base, distance, depth, touch, pressure, resident)
    if type(distance) ~= "number" or not (distance >= 0 and distance < math.huge)
        or type(depth) ~= "number" or not (math.abs(depth) < math.huge) then return 0 end
    pressure = tonumber(pressure) or 0
    if pressure >= 2 then return 0 end
    local reach = (touch and 74 or 112) + (resident and 12 or 0)
    local close = resident and 25 or 18
    if distance > reach or (distance > close and depth < distance * (resident and -0.32 or -0.12)) then
        return 0
    end
    return pressure >= 1 and math.min(base, 4) or base
end

function DisasterCosmeticRules.lavaEmberRate(particleScale, reducedMotion, simultaneous)
    local scale = math.max(0, tonumber(particleScale) or 0)
    return 10 * scale * (reducedMotion == true and 0.35 or 1)
        * DisasterCosmeticRules.pressureMultiplier(simultaneous)
end

-- Local camera coordinates relative to the lava slab. Only the optional
-- warmth changes; the native surface stays visible at every distance.
function DisasterCosmeticRules.lavaNearfield(x, y, z, width, height, depth, touch, pressure, resident)
    local halfX, halfZ = width * 0.5, depth * 0.5
    local above = y - height * 0.5
    local edgeX, edgeZ = math.max(0, math.abs(x) - halfX), math.max(0, math.abs(z) - halfZ)
    local reach = (touch and 27 or 38) + (resident and 5 or 0)
    if not (above >= -2 and above * above + edgeX * edgeX + edgeZ * edgeZ <= reach * reach)
        or (tonumber(pressure) or 0) >= 2 then return nil end
    -- Birth points snap to a local 6-stud grid, never outside the slab.
    -- Keep a margin even if a streamed hazard is temporarily narrower.
    local limitX, limitZ = math.max(0, halfX - 1.2), math.max(0, halfZ - 1.2)
    return math.clamp(math.floor(x / 6 + 0.5) * 6, -limitX, limitX),
        math.clamp(math.floor(z / 6 + 0.5) * 6, -limitZ, limitZ)
end

function DisasterCosmeticRules.freezeMistRate(particleScale, reducedMotion, simultaneous)
    if reducedMotion == true then return 0 end
    return 8 * math.max(0, tonumber(particleScale) or 0)
        * DisasterCosmeticRules.pressureMultiplier(simultaneous)
end

-- Quality switches reuse the same cosmetic lava instances. A destroyed
-- child forces a rebuild, including when a new server lava host appears.
function DisasterCosmeticRules.reusableLava(state, lava)
    return state ~= nil and lava ~= nil and state.lava == lava
        and state.surface ~= nil and state.surface.Parent ~= nil
        and state.attachment ~= nil and state.attachment.Parent == lava
        and state.embers ~= nil and state.embers.Parent == state.attachment
        and state.light ~= nil and state.light.Parent == lava
end

-- Only reuse a warning while every cosmetic child is still correctly parented.
function DisasterCosmeticRules.reusableFreeze(state, warning)
    if state == nil or warning == nil or state.warning ~= warning
        or state.attachment == nil or state.attachment.Parent ~= warning
        or state.mist == nil or state.mist.Parent ~= state.attachment
        or type(state.segments) ~= "table" or #state.segments == 0 then
        return false
    end
    for _, part in ipairs(state.segments) do
        if not part:IsA("WedgePart") or part.Parent == nil then return false end
    end
    return true
end
return DisasterCosmeticRules
