-- Client-only art direction for the existing atmosphere, grade and cloud
-- layers. Close-range readability and true Darkness always take priority.
local ArenaRoundArtRules = {}

local IDENTITIES = {
    Classic = {
        -- Broadcast grid: cold glass, ink-blue distance, clean white floor.
        Air = Color3.fromRGB(178, 204, 235),
        Decay = Color3.fromRGB(48, 65, 103),
        Cloud = Color3.fromRGB(193, 212, 239),
        NearTint = Color3.fromRGB(247, 252, 255),
        Density = 0.145, Haze = 0.85, Cover = 0.34, CloudDensity = 0.21,
    },
    Towers = {
        -- Industrial lift shafts: steel in diffused grey-green daylight.
        Air = Color3.fromRGB(152, 190, 202),
        Decay = Color3.fromRGB(47, 76, 80),
        Cloud = Color3.fromRGB(166, 194, 204),
        NearTint = Color3.fromRGB(244, 254, 252),
        Density = 0.172, Haze = 1.02, Cover = 0.52, CloudDensity = 0.29,
    },
    Crossroads = {
        -- Transit interchange: lilac dusk and old concrete, not red fog.
        Air = Color3.fromRGB(204, 171, 218),
        Decay = Color3.fromRGB(86, 50, 103),
        Cloud = Color3.fromRGB(216, 186, 218),
        NearTint = Color3.fromRGB(254, 246, 255),
        Density = 0.149, Haze = 0.81, Cover = 0.43, CloudDensity = 0.24,
    },
    Orbital = {
        -- High-altitude reactor: thin turquoise air around cool ceramic.
        Air = Color3.fromRGB(143, 213, 203),
        Decay = Color3.fromRGB(28, 91, 87),
        Cloud = Color3.fromRGB(176, 223, 215),
        NearTint = Color3.fromRGB(245, 255, 249),
        Density = 0.119, Haze = 0.64, Cover = 0.22, CloudDensity = 0.15,
    },
    Harbor = {
        -- Sea haze and salt-worn steel; warm warning colors remain local.
        Air = Color3.fromRGB(165, 201, 188),
        Decay = Color3.fromRGB(76, 94, 89),
        Cloud = Color3.fromRGB(189, 207, 195),
        NearTint = Color3.fromRGB(253, 254, 245),
        Density = 0.178, Haze = 1.10, Cover = 0.46, CloudDensity = 0.28,
    },
}

local NEUTRAL = {
    Air = Color3.fromRGB(189, 199, 215),
    Decay = Color3.fromRGB(66, 75, 96),
    Cloud = Color3.fromRGB(203, 210, 221),
    NearTint = Color3.new(1, 1, 1),
    Density = 0.147, Haze = 0.83, Cover = 0.35, CloudDensity = 0.22,
}
local LIMITS = {
    Low = {Tint = 0.24, Air = 0.27, Bloom = 0.18, Density = 0.165, Haze = 0.86},
    Medium = {Tint = 0.31, Air = 0.34, Bloom = 0.29, Density = 0.195, Haze = 1.06},
    High = {Tint = 0.36, Air = 0.40, Bloom = 0.40, Density = 0.215, Haze = 1.20},
}

local BLACKOUT_DECAY = Color3.fromRGB(40, 47, 69)

function ArenaRoundArtRules.atmosphereDecay(grade, darkness)
    if darkness == true then return BLACKOUT_DECAY end
    return grade and grade.Decay or NEUTRAL.Decay
end

-- Dominant sky weather is independent of which catastrophe won the
-- first slot. A secondary blackout never inherits a bright storm sky.
function ArenaRoundArtRules.skyWeather(ids, darkness)
    if darkness == true then return "Darkness" end
    if type(ids) ~= "table" then return nil end
    if ids[1] == "Tornado" or ids[2] == "Tornado" then return "Tornado" end
    return ids[1]
end

function ArenaRoundArtRules.grade(arena, profile, tier, doubleChaos, reducedMotion, darkness, phase)
    -- Preserve the complete legacy blackout grade, even when Darkness
    -- occupies slot two. No brightness/visibility or hazard rule changes.
    if not profile or darkness == true or (phase ~= "ready" and phase ~= "round") then
        return nil
    end
    local edition = IDENTITIES[arena] or NEUTRAL
    local caps = LIMITS[tier] or LIMITS.Medium
    local amplitude = doubleChaos == true and 0.81 or 1
    local intensity = (phase == "ready" and 0.68 or 1) * amplitude
    return {
        Tint = edition.NearTint:Lerp(profile.Tint, caps.Tint * intensity),
        Atmosphere = edition.Air:Lerp(profile.Atmosphere, caps.Air * intensity),
        -- Distance shadows keep the identity of this arena; a restrained
        -- weather contribution never tints foreground hazard decals.
        Decay = edition.Decay:Lerp(profile.Atmosphere,
            (tier == "Low" and 0.06 or 0.12) * intensity),
        Density = math.min(caps.Density, edition.Density + (profile.Density - edition.Density) * 0.31 * intensity),
        Haze = math.min(caps.Haze, edition.Haze + (profile.Haze - edition.Haze) * 0.30 * intensity),
        Contrast = math.min(tier == "Low" and 0.08 or 0.13, profile.Contrast * 0.70 * amplitude),
        Saturation = math.min(tier == "Low" and 0.10 or 0.17, profile.Saturation * 0.66 * amplitude),
        Bloom = math.min(caps.Bloom, profile.Bloom * 0.46)
            * amplitude * (reducedMotion == true and 0.55 or 1),
        Threshold = tier == "Low" and 1.48 or (tier == "Medium" and 1.39 or 1.34),
        BloomSize = tier == "Low" and 12 or (tier == "Medium" and 16 or 21),
        Cloud = edition.Cloud,
        Cover = edition.Cover,
        CloudDensity = edition.CloudDensity,
    }
end

function ArenaRoundArtRules.cloudWeather(grade, cover, density, color, storm)
    if not grade then return cover, density, color end
    -- Peaks keep tension in the sky, but the cloud bank is an
    -- arena-specific distance layer, not a second fullscreen tint.
    local blend = storm == true and 0.44 or 0.29
    return grade.Cover + (cover - grade.Cover) * blend,
        grade.CloudDensity + (density - grade.CloudDensity) * blend,
        grade.Cloud:Lerp(color, blend)
end

return ArenaRoundArtRules
