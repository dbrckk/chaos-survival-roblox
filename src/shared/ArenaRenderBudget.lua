-- Budget native effects, not geometry/gameplay. Ready and active play
-- keep the whole view sharp; simulated optics belong to presentation.
local Budget = {}

function Budget.resolve(tier, touch, pressure, phase, reducedMotion, darkness)
    local low, high = tier == "Low", tier == "High"
    local load = tonumber(pressure) or 0
    local pressureLevel = if touch == true and load == load then math.clamp(load, 0, 2) else 0
    local active = phase == "round"
    local playing = active or phase == "ready"
    local blackout = playing and darkness == true
    local depth = high and touch ~= true and not playing and reducedMotion ~= true
    local rays = not low and not active and not blackout and pressureLevel < 1
        and reducedMotion ~= true and (touch ~= true or high)
    local bloom = not low and not blackout and pressureLevel < 2
    local bloomCap = if active then (high and 0.17 or 0.095)
        elseif playing then (high and 0.11 or 0.065)
        else (high and 0.105 or 0.070)
    if reducedMotion or pressureLevel >= 1 then bloomCap *= 0.48 end
    return {
        -- Keep real sunlight shadows on capable devices, without adding
        -- contact-shadow volumes or extra casters to floors/decals.
        Shadows = blackout or (not low and pressureLevel < 2),
        Clouds = not low and pressureLevel < 1,
        Depth = depth,
        FarIntensity = depth and (phase == "result" and 0.09 or 0.06) or 0,
        Rays = rays,
        Bloom = bloom,
        BloomCap = bloom and bloomCap or 0,
        BloomThreshold = playing and 1.48 or 1.32,
        BloomSize = high and 20 or 15,
    }
end

return Budget
