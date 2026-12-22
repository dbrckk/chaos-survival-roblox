-- Deterministic trace for the complete visible round flow.
local RoundJourneyRules = {}
function RoundJourneyRules.advance(progress, phase)
    local stage = math.clamp(math.floor(tonumber(progress) or 0), 0, 4)
    local current = tostring(phase or "")
    if current == "waiting" then
        return 0, false
    elseif current == "intermission" then
        return 1, false
    elseif current == "ready" then
        return (stage == 1 or stage == 2) and 2 or 0, false
    elseif current == "round" then
        return (stage == 2 or stage == 3) and 3 or 0, false
    elseif current == "result" then
        if stage == 3 then return 4, true end
        return stage == 4 and 4 or 0, false
    end
    return stage, false
end
-- RESULT must lead to a later, server-numbered READY. This additional
-- contract is intentionally separate from the four-stage intro journey:
-- a pretty victory card is not proof the server actually starts a new game.
function RoundJourneyRules.replayStarted(lastFinishedRound, nextState)
    if type(nextState) ~= "table" or nextState.phase ~= "ready" then
        return false
    end
    local finished = tonumber(lastFinishedRound)
    local nextId = tonumber(nextState.roundNumber)
    -- Infinity + 1 is still infinity in IEEE-754. It must never count as
    -- proof that the server launched a new match after RESULTS.
    return finished ~= nil and nextId ~= nil
        and finished == finished and nextId == nextId
        and finished > 0 and finished < math.huge
        and nextId < math.huge
        and finished == math.floor(finished)
        and nextId == math.floor(nextId)
        and nextId == finished + 1
end

-- Local presentation only: a spectator or a client joining mid-round
-- must not mistake a global state update for its own starting signal.
function RoundJourneyRules.countdownCue(model, state, admitted)
    if type(state) ~= "table" or type(state.phase) ~= "string" then return "ignore" end
    local number = tonumber(state.roundNumber)
    if not number or number < 1 or number >= math.huge
        or number ~= math.floor(number) then number = nil end
    local phase = state.phase
    if number and model.round and number < model.round then return "ignore" end
    if number and number ~= model.round then
        model.round, model.ballot = number, nil
        model.ready, model.started, model.closed = false, false, false
    end
    -- Cancelled READY does not spend the server's round number. A new
    -- ballot may legitimately launch the same number on its next attempt.
    local ballot = tonumber(state.ballotSerial)
    if phase == "ready" and ballot and ballot >= 1 and ballot < math.huge
        and ballot == math.floor(ballot) then
        if model.ballot and ballot < model.ballot then return "ignore" end
        if model.ballot and ballot > model.ballot and not model.started then
            model.ready, model.closed = false, false
        end
        model.ballot = ballot
    end

    if phase == "ready" then
        if not number or model.closed or model.started then return "ignore" end
        model.ready = admitted == true
        return model.ready and "ready" or "hide"
    elseif phase == "round" then
        if not number or model.closed then return "ignore" end
        if admitted ~= true then
            model.started = true
            return "hide"
        end
        if model.started then return "hold" end
        model.started = true
        return model.ready and "go" or "hide"
    end
    if model.round then model.closed = true end
    model.ready = false
    return "hide"
end

return RoundJourneyRules
