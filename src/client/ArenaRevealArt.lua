-- READY-only short strokes. Coordinates are base-local, not replicated.
-- Larger motions mark an existing architectural line, never a new route.
local ArenaRevealArt = {}

-- {x, z, rotation in degrees, travel along local X, start length, finish
-- length, start height, finish height, tone 1/2, delay, optional width}
local strokes = {
    -- Classic: the central grid wakes up from opposing axes.
    Classic = {
        {-25,0,0,10,3.8,15,0,0,1,0,.24},
        {0,25,90,10,3.8,15,0,0,2,.040,.24},
        {25,0,180,10,3.8,15,0,0,1,.085,.24},
        {0,-25,-90,10,3.8,15,0,0,2,.125,.24},
    },
    -- Tower Run: rising calibration bars at the four tower anchors.
    Towers = {
        {-23,-23,45,0,2.4,2.4,0,2.3,1,0,.24},
        {23,23,45,0,2.4,2.4,0,2.3,2,.045,.24},
        {23,-23,-45,0,2.4,2.4,0,2.3,2,.09,.24},
        {-23,23,-45,0,2.4,2.4,0,2.3,1,.135,.24},
    },
    -- Crossroads: start by the junction, fire outward along separate arms.
    Crossroads = {
        {7,0,0,16,2.4,10,0,0,1,0,.31},
        {-7,0,180,16,2.4,10,0,0,1,.025,.31},
        {0,-7,90,16,2.4,10,0,0,2,.10,.27},
        {0,7,-90,16,2.4,10,0,0,2,.125,.27},
    },
    -- Orbital: short tangents around the authored center orbital ring.
    Orbital = {
        {38.4,0,-90,4,2.8,7.2,0,0,1,0,.22},
        {-38.4,0,90,4,2.8,7.2,0,0,2,.045,.22},
        {0,38.4,180,4,2.8,7.2,0,0,1,.095,.22},
        {0,-38.4,0,4,2.8,7.2,0,0,2,.135,.22},
    },
    -- Storm Harbor: parallel port/starboard deck lines, not a center cross.
    Harbor = {
        {-29.44,-9,90,8,3.8,9,0,0,1,0,.30},
        {29.44,9,-90,8,3.8,9,0,0,2,.045,.30},
        {-29.44,9,-90,8,3.8,9,0,0,1,.09,.30},
        {29.44,-9,90,8,3.8,9,0,0,2,.135,.30},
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
