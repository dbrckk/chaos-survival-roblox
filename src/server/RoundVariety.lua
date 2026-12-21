local RoundVariety = {}

-- Three choices should offer three different ways to play whenever the
-- pool allows it. Input is already shuffled; shuffle the result too so
-- the first card is not systematically the least restricted draw.
local playstyles = {
    Meteors = "impact", Bombs = "impact", Tornado = "impact",
    DisappearingPlatforms = "terrain", RisingLava = "terrain",
    ShrinkingArena = "terrain",
    Freeze = "timing", JumpShock = "timing", SpeedSurge = "timing",
    LowGravity = "timing",
    Darkness = "visibility",
}

function RoundVariety.playstyle(id)
    return playstyles[id] or id
end

function RoundVariety.distinctBallot(pool, size)
    local limit = math.min(#pool, math.max(0, math.floor(tonumber(size) or 3)))
    if limit == 0 then return {} end

    local choices, deferred, styles, seen = {}, {}, {}, {}
    for _, disaster in ipairs(pool) do
        if not seen[disaster.Id] then
            seen[disaster.Id] = true
            local style = RoundVariety.playstyle(disaster.Id)
            if not styles[style] then
                styles[style] = true
                table.insert(choices, disaster)
                if #choices == limit then return choices end
            else
                table.insert(deferred, disaster)
            end
        end
    end
    for _, disaster in ipairs(deferred) do
        table.insert(choices, disaster)
        if #choices == limit then break end
    end
    return choices
end

-- Keep the three-card vote mechanically distinct first, then vary what
-- regular players see. Only the last ballot that reached gameplay counts.
-- With eleven disasters this examines at most 165 three-card combinations,
-- once per ballot. Equal choices are randomized, not tied to module order.
function RoundVariety.rotatingBallot(pool, previousOptions, lastPlayed)
    if #pool < 3 or #previousOptions == 0 then
        return RoundVariety.distinctBallot(pool, 3)
    end
    local seen, played = {}, {}
    for _, disaster in ipairs(previousOptions) do seen[disaster.Id] = true end
    for _, id in ipairs(lastPlayed) do played[id] = true end
    local options, added = {}, {}
    for _, disaster in ipairs(pool) do
        if not added[disaster.Id] then
            local id = disaster.Id
            added[id] = true
            options[#options + 1] = {
                disaster = disaster,
                style = RoundVariety.playstyle(id),
                freshness = (seen[id] and 0 or 4) + (played[id] and 0 or 1),
            }
        end
    end
    if #options < 3 then return RoundVariety.distinctBallot(pool, 3) end
    local bestRank, ties = -1, {}
    for a = 1, #options - 2 do
        local first = options[a]
        for b = a + 1, #options - 1 do
            local second = options[b]
            local pairStyles = first.style == second.style and 1 or 2
            for c = b + 1, #options do
                local third = options[c]
                local styles = pairStyles
                    + (third.style ~= first.style and third.style ~= second.style and 1 or 0)
                local rank = styles * 16 + first.freshness + second.freshness + third.freshness
                if rank > bestRank then
                    bestRank = rank
                    table.clear(ties)
                end
                if rank == bestRank then ties[#ties + 1] = {first, second, third} end
            end
        end
    end
    local picked = ties[math.random(1, #ties)]
    return {picked[1].disaster, picked[2].disaster, picked[3].disaster}
end

-- A complete lap of the five arenas, not just "not the last two".
-- Avoid the previous two when a new lap begins. Do not spend a slot at
-- vote/READY: a round that cancels has not shown the map to a live roster.
function RoundVariety.arenaFromCycle(order, visited, recent)
    local unvisited, picked = {}, {}
    local recentSet = {}
    for _, id in ipairs(recent) do recentSet[id] = true end
    for _, id in ipairs(order) do
        if not visited[id] then unvisited[#unvisited + 1] = id end
    end
    local remaining = #unvisited > 0 and unvisited or order
    for _, id in ipairs(remaining) do
        if not recentSet[id] then picked[#picked + 1] = id end
    end
    if #picked == 0 then picked = remaining end
    return picked[math.random(1, #picked)]
end

function RoundVariety.markArenaPlayed(visited, arenaId, order)
    -- Clear only after a complete lap; the separate recent history still
    -- protects the two matches on either side of the lap boundary.
    visited[arenaId] = true
    for _, id in ipairs(order) do
        if not visited[id] then return end
    end
    table.clear(visited)
end

-- Prefer a different rhythm AND a fresh face over the last ROUND
-- (including its secondary disaster). Pair history and compatibility
-- have already been enforced by the caller and remain higher priority.
function RoundVariety.variedPartners(primaryId, candidates, lastPlayed)
    local prior = {}
    for _, id in ipairs(lastPlayed) do prior[id] = true end
    local bestRank, choices = -1, {}
    local primaryStyle = RoundVariety.playstyle(primaryId)
    for _, candidate in ipairs(candidates) do
        local rank = (prior[candidate.Id] and 0 or 2)
            + (RoundVariety.playstyle(candidate.Id) ~= primaryStyle and 1 or 0)
        if rank > bestRank then
            choices, bestRank = {}, rank
        end
        if rank == bestRank then table.insert(choices, candidate) end
    end
    return choices
end

function RoundVariety.excludeImmediateRepeat(pool, lastPrimaryId, minimumChoices)
    local required = math.max(1, tonumber(minimumChoices) or 3)

    if not lastPrimaryId or #pool <= required then
        return table.clone(pool)
    end

    local filtered = {}
    for _, disaster in ipairs(pool) do
        if disaster.Id ~= lastPrimaryId then
            table.insert(filtered, disaster)
        end
    end

    if #filtered < required then
        return table.clone(pool)
    end

    return filtered
end

function RoundVariety.excludeRecent(pool, recentIds, minimumChoices)
    local required = math.max(1, tonumber(minimumChoices) or 3)
    if #pool <= required or type(recentIds) ~= "table" or #recentIds == 0 then
        return table.clone(pool)
    end

    local excluded = {}
    for _, id in ipairs(recentIds) do
        if type(id) == "string" and id ~= "" then
            excluded[id] = true
        end
    end

    local filtered = {}
    for _, disaster in ipairs(pool) do
        if not excluded[disaster.Id] then
            table.insert(filtered, disaster)
        end
    end

    if #filtered >= required then
        return filtered
    end

    -- Relax oldest exclusions first until the vote can still offer enough choices.
    for index = 1, #recentIds do
        excluded[recentIds[index]] = nil
        filtered = {}
        for _, disaster in ipairs(pool) do
            if not excluded[disaster.Id] then
                table.insert(filtered, disaster)
            end
        end
        if #filtered >= required then
            return filtered
        end
    end

    return table.clone(pool)
end

function RoundVariety.pushRecent(recentIds, id, maximumHistory)
    local result = {}
    local maximum = math.max(1, tonumber(maximumHistory) or 2)

    if type(recentIds) == "table" then
        for _, existing in ipairs(recentIds) do
            if existing ~= id then
                table.insert(result, existing)
            end
        end
    end

    if type(id) == "string" and id ~= "" then
        table.insert(result, id)
    end

    while #result > maximum do
        table.remove(result, 1)
    end

    return result
end

-- Double Chaos used to choose its second catastrophe uniformly, which could
-- recreate the same fusion in successive matches despite 11 available kits.
-- Prefer an unseen *unordered pair*; retain the full compatible pool if all
-- choices are recent so this can never prevent a scheduled Double Chaos.
function RoundVariety.fusionKey(firstId, secondId)
    if type(firstId) ~= "string" or firstId == ""
        or type(secondId) ~= "string" or secondId == ""
        or firstId == secondId then
        return nil
    end
    if firstId < secondId then
        return firstId .. "+" .. secondId
    end
    return secondId .. "+" .. firstId
end

function RoundVariety.freshFusionCandidates(primaryId, compatible, recentPairs)
    if type(compatible) ~= "table" then return {} end
    local recent = {}
    if type(recentPairs) == "table" then
        for _, key in ipairs(recentPairs) do
            if type(key) == "string" then recent[key] = true end
        end
    end
    local eligible = {}
    local fresh = {}
    for _, candidate in ipairs(compatible) do
        if type(candidate) == "table" then
            local key = RoundVariety.fusionKey(primaryId, candidate.Id)
            if key then
                table.insert(eligible, candidate)
                if not recent[key] then
                    table.insert(fresh, candidate)
                end
            end
        end
    end
    if #fresh > 0 then return fresh end
    -- Preserve a playable round when every pair is already familiar, but
    -- never admit the same hazard twice even if the caller's pool is bad.
    return eligible
end

return RoundVariety
