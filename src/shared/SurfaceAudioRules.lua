local SurfaceAudioRules = {}

local DEFAULT = {
    Low = 0,
    Mid = 0,
    High = 0,
    Wet = -42,
    Decay = 0.12,
}

local PROFILES = {
    [Enum.Material.DiamondPlate] = {
        Low = -2.2,
        Mid = 2.4,
        High = 1.6,
        Wet = -31,
        Decay = 0.20,
    },
    [Enum.Material.Metal] = {
        Low = -0.8,
        Mid = 1.8,
        High = 0.8,
        Wet = -29,
        Decay = 0.24,
    },
    -- The Harbor's weathered gantries should not sound like its timber.
    [Enum.Material.CorrodedMetal] = {
        Low = 0.6,
        Mid = 2.0,
        High = -1.1,
        Wet = -32,
        Decay = 0.22,
    },
    [Enum.Material.Slate] = {
        Low = 1.8,
        Mid = 0.4,
        High = -2.8,
        Wet = -36,
        Decay = 0.16,
    },
    [Enum.Material.SmoothPlastic] = {
        Low = -2.6,
        Mid = 0.2,
        High = 2.0,
        Wet = -40,
        Decay = 0.12,
    },
    [Enum.Material.Ice] = {
        Low = -4.0,
        Mid = -0.8,
        High = 3.6,
        Wet = -27,
        Decay = 0.32,
    },
    -- Short, low-mid knock on the Harbor's timber planks.
    [Enum.Material.WoodPlanks] = {
        Low = 2.4,
        Mid = 1.4,
        High = -3.4,
        Wet = -41,
        Decay = 0.13,
    },
    [Enum.Material.CeramicTiles] = {
        Low = -3.1,
        Mid = 0.5,
        High = 2.7,
        Wet = -35,
        Decay = 0.17,
    },
    [Enum.Material.Concrete] = {
        Low = 1.2,
        Mid = 0.5,
        High = -1.8,
        Wet = -38,
        Decay = 0.14,
    },
}

function SurfaceAudioRules.profile(material)
    return PROFILES[material] or DEFAULT
end

return SurfaceAudioRules
