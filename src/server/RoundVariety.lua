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
