local RoundCircuit = if script
    then require(game:GetService("ReplicatedStorage").Shared.RoundCircuit)
    else require("../shared/RoundCircuit")

local RoundChallenge = {}

RoundChallenge.FirstRoundDefinition = {
    Id = "FIRST_SURVIVAL",
    Title = "SURVIVE YOUR FIRST CHAOS",
    Short = "STAY ALIVE",
    Metric = "survive",
    Target = 1,
    Coins = 8,
    XP = 8,
}

RoundChallenge.Definitions = {
    {
        Id = "SHARD_HUNT",
        Title = "SHARD HUNT",
        Short = "SHARDS",
        Metric = "shards",
        Target = 2,
        Coins = 6,
        XP = 6,
    },
    {
        Id = "MOBILITY_MASTER",
        Title = "MOBILITY MASTER",
        Short = "PADS",
        Metric = "pads",
        Target = 2,
        Coins = 6,
        XP = 6,
    },
    {
        Id = "DANGER_DANCE",
        Title = "DANGER DANCE",
        Short = "CLOSE CALL",
        Metric = "nearMisses",
        Target = 1,
        Coins = 7,
        XP = 7,
    },
    {
        Id = "MOMENTUM_3",
        Title = "KEEP THE FLOW",
        Short = "MOMENTUM",
        Metric = "momentum",
        Target = 3,
        Coins = 7,
        XP = 7,
    },
    {
        Id = "FLOW_CHAIN",
        Title = "FLOW CHAIN",
        Short = "FLOW",
        Metric = "flow",
        Target = 1,
        Coins = 8,
        XP = 8,
    },
    {
        Id = "ARENA_CIRCUIT",
        Title = "ARENA CIRCUIT",
        Short = "CIRCUIT",
        Metric = "circuit",
        Target = 2,
        Coins = 7,
        XP = 7,
    },
    {
        Id = "PARKOUR_RUN",
        Title = "TWO CLEAN JUMPS",
        Short = "ROUTE JUMPS",
        Metric = "parkour",
        Target = RoundCircuit.ParkourTarget,
        Coins = 8,
        XP = 8,
    },
}

-- A real platform-based challenge on every third experienced round.
-- One objective per distinct arena; all reuse the existing single HUD
-- challenge and the existing once-per-round Coins/XP payout.
RoundChallenge.HighGround = {
    Classic = {
        Id = "CLASSIC_RIDGE", Title = "RADAR RIDGE", Short = "RIDGE",
        Metric = "highGround", Target = 3, Coins = 8, XP = 9,
    },
    Towers = {
        Id = "TOWER_SUMMIT", Title = "TOWER SUMMIT", Short = "SUMMIT",
        Metric = "highGround", Target = 3, Coins = 8, XP = 9,
    },
    Crossroads = {
        Id = "CROSSROADS_HIGH", Title = "CROSSROADS OVERPASS",
        Short = "OVERPASS", Metric = "highGround", Target = 3,
        Coins = 8, XP = 9,
    },
    Orbital = {
        Id = "ORBITAL_HIGH", Title = "REACTOR LOOKOUT",
        -- Orbital has real RouteTier 1, 2 and 4 decks. Tier 3 does
        -- not exist: completing the Reactor objective means ascending
        -- the certified core ramp and standing on the tier-four podium.
        Short = "REACTOR", Metric = "highGround", Target = 4,
        Coins = 10, XP = 11,
    },
    Harbor = {
        Id = "HARBOR_HIGH", Title = "STORM GANTRY LOOKOUT",
        Short = "GANTRY", Metric = "highGround", Target = 3,
        Coins = 8, XP = 9,
    },
}

function RoundChallenge.forRound(roundNumber)
    local count = #RoundChallenge.Definitions
    local index = ((math.max(1, math.floor(tonumber(roundNumber) or 1)) - 1) % count) + 1
    return RoundChallenge.Definitions[index]
end

-- Keep the entire protected three-round learning window focused on the
-- central survival objective. A new player joining a veteran server must not
-- inherit a shard/momentum challenge before learning the basic controls.
function RoundChallenge.forContext(roundNumber, firstRound, arenaId, activeDisasters, nextStandard)
    if firstRound == true then
        return RoundChallenge.FirstRoundDefinition
    end
    local sequence = math.floor(tonumber(roundNumber) or 1)
    local hasCloseCall, terrainUnstable, floodsFloor = false, false, false
    for _, disaster in ipairs(activeDisasters or {}) do
        local id = type(disaster) == "table" and disaster.Id or disaster
        if id == "Meteors" or id == "Bombs" or id == "JumpShock" then
            hasCloseCall = true
        elseif id == "DisappearingPlatforms" or id == "ShrinkingArena"
            or id == "RisingLava" then
            terrainUnstable = true
            floodsFloor = floodsFloor or id == "RisingLava"
        end
    end
    local routeMission = RoundChallenge.HighGround[tostring(arenaId)]
    local stableRoute = routeMission ~= nil and not terrainUnstable
        and (type(activeDisasters) ~= "table" or #activeDisasters <= 1)
    if routeMission and stableRoute and sequence > 0 and sequence % 3 == 0 then
        -- A high-ground round doesn't consume a standard rotation slot.
        return routeMission, nextStandard
    end

    local count = #RoundChallenge.Definitions
    local slot = math.max(1, math.floor(tonumber(nextStandard) or sequence))
    for offset = 0, count - 1 do
        local index = ((slot + offset - 1) % count) + 1
        local candidate = RoundChallenge.Definitions[index]
        -- The only servers which emit a genuine close call are Meteor,
        -- Bomb and Jump Shock. Don't promise the objective without one.
        local attainable = (candidate.Metric ~= "nearMisses" or hasCloseCall
            or type(activeDisasters) ~= "table")
            and ((candidate.Metric ~= "shards" and candidate.Metric ~= "flow") or not floodsFloor)
            and ((candidate.Metric ~= "parkour" and candidate.Metric ~= "circuit")
                or stableRoute)
        if attainable then
            return candidate, (index % count) + 1
        end
    end
    return RoundChallenge.Definitions[1], 2
end

function RoundChallenge.progress(definition, shards, pads, nearMisses, momentumBest, flowCoins, survived, highGround, parkourBest)
    if not definition then
        return 0
    end

    local value = 0
    if definition.Metric == "shards" then
        value = shards
    elseif definition.Metric == "pads" then
        value = pads
    elseif definition.Metric == "nearMisses" then
        value = nearMisses
    elseif definition.Metric == "momentum" then
        value = momentumBest
    elseif definition.Metric == "flow" then
        value = (tonumber(flowCoins) or 0) > 0 and 1 or 0
    elseif definition.Metric == "highGround" then
        value = math.max(0, tonumber(highGround) or 0)
    elseif definition.Metric == "survive" then
        value = survived == true and 1 or 0
    elseif definition.Metric == "parkour" then
        value = parkourBest
    elseif definition.Metric == "circuit" then
        value = RoundCircuit.progress(shards, pads, parkourBest)
    end

    return math.clamp(math.floor(tonumber(value) or 0), 0, definition.Target)
end

function RoundChallenge.completed(definition, shards, pads, nearMisses, momentumBest, flowCoins, survived, highGround, parkourBest)
    return RoundChallenge.progress(
        definition,
        shards,
        pads,
        nearMisses,
        momentumBest,
        flowCoins,
        survived,
        highGround,
        parkourBest
    ) >= (definition and definition.Target or math.huge)
end

return RoundChallenge
