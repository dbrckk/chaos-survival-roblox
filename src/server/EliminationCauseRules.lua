local EliminationCauseRules = {}

local DEFAULT_RECENT_WINDOW = 2.25

function EliminationCauseRules.recentHazardKind(recent, now, window)
    if type(recent) ~= "table" then
        return nil
    end

    local kind = recent.kind
    local at = tonumber(recent.at)
    local current = tonumber(now)
    local maxAge = math.max(0, tonumber(window) or DEFAULT_RECENT_WINDOW)

    if type(kind) ~= "string" or kind == "" or not at or not current then
        return nil
    end

    local age = current - at
    if age ~= age or maxAge ~= maxAge or age < 0 or age > maxAge
        or age == math.huge then
        return nil
    end

    return kind
end

-- Do not infer a cause from the disasters selected for the round.
-- A fatal signal needs a same-avatar, immediate health transition. An
-- impulse can explain a fall only before the player lands again.
function EliminationCauseRules.resolve(evidence, now, fell)
    evidence = type(evidence) == "table" and evidence or {}
    local fatal = EliminationCauseRules.recentHazardKind(evidence.fatal, now, 0.35)
    if fatal then return fatal end
    if fell == true then
        return EliminationCauseRules.recentHazardKind(evidence.impulse, now, 2.25) or "Fall"
    end
    return "Unknown"
end

return EliminationCauseRules
