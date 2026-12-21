-- READY-only short strokes. Coordinates are base-local, not replicated.
-- Larger motions mark an existing architectural line, never a new route.
local ArenaRevealArt = {}

-- {x, z, rotation in degrees, travel along local X, start length, finish
-- length, start height, finish height, tone 1/2, delay, optional width}
local strokes = {
    Classic = {
        {0,-16,0,9,3,14,0,0,1,0},
        {0,16,180,9,3,14,0,0,2,.045},
        {-16,0,90,9,3,14,0,0,2,.09},
        {16,0,-90,9,3,14,0,0,1,.135},
    },
    Towers = {
        {-6,-23,90,0,2.4,2.4,0,2.3,1,0,.24},
        {6,23,-90,0,2.4,2.4,0,2.3,2,.045,.24},
        {6,-23,90,0,2.4,2.4,0,2.3,2,.09,.24},
        {-6,23,-90,0,2.4,2.4,0,2.3,1,.135,.24},
    },
    Crossroads = {
        {30,0,180,7,2.4,9,0,0,1,0},
        {-30,0,0,7,2.4,9,0,0,2,.045},
        {0,-30,-90,7,2.4,9,0,0,2,.09},
        {0,30,90,7,2.4,9,0,0,1,.135},
    },
    Orbital = {
        {17,0,-90,4,2.8,7.2,0,0,1,0},
        {-17,0,90,4,2.8,7.2,0,0,2,.045},
        {0,-17,0,4,2.8,7.2,0,0,2,.09},
        {0,17,180,4,2.8,7.2,0,0,1,.135},
    },
    Harbor = {
        {35,4,-90,5,3.8,8.5,0,0,1,0,.34},
        {-35,-4,90,5,3.8,8.5,0,0,2,.045,.34},
        {-4,35,180,5,3.8,8.5,0,0,2,.09,.34},
        {4,-35,0,5,3.8,8.5,0,0,1,.135,.34},
    },
}

function ArenaRevealArt.plan(variant, tier, reducedMotion, sizeX, sizeZ)
    local recipe = strokes[variant] or strokes.Classic
    local static = reducedMotion or tier == "Low"
    local count = static and 1 or (tier == "High" and 4 or 2)
    -- Same positions on the authored 320-stud layouts. Keep sensible
    -- proportions on smaller fixtures without exploding their highlights.
    local scale = math.clamp(math.min(sizeX, sizeZ) / 320, 0.1, 1)
    local plan = {}
    for i = 1, count do
        local row = recipe[i]
        plan[i] = {
            x = row[1] * scale, z = row[2] * scale,
            yaw = math.rad(row[3]),
            travel = static and 0 or row[4] * scale,
            length = (static and math.max(row[5], 4.2) or row[5]) * scale,
            finishLength = (static and math.max(row[5], 4.2) or row[6]) * scale,
            startHeight = row[7], finishHeight = static and row[7] or row[8],
            tone = row[9], delay = static and 0 or row[10],
            width = (row[11] or 0.28) * scale,
            duration = static and 0.32 or 0.48,
            alpha = static and 0.58 or 0.44,
        }
    end
    return plan
end

return ArenaRevealArt
