-- Stable spectator target selection; only changes presentation, not gameplay.
local SpectatorTargetRules = {}

function SpectatorTargetRules.isSpectating(roundActive, participant, eliminated)
    return roundActive == true
        and (eliminated == true or participant ~= true)
end

-- A late entrant is not on the committed round roster. They can learn
-- movement on the lobby practice pads, then return to spectating, without
-- granting participation, rewards or access to the active arena. Eliminated
-- contestants have a separate, verified spectator-to-lobby camera action.
function SpectatorTargetRules.canPractice(roundActive, participant, eliminated)
    return roundActive == true and participant == false and eliminated == false
end

-- Eliminated players keep their roster and result. This is only an
-- optional camera handoff once their new, live rig is inside the lobby.
function SpectatorTargetRules.canWatchFromLobby(roundActive, participant, eliminated,
    matchingElimination, insideLobby)
    return roundActive == true and participant == true and eliminated == true
        and matchingElimination == true and insideLobby == true
end

function SpectatorTargetRules.inLobbyFootprint(x, y, z, width, thickness, depth)
    return math.abs(x) <= width * 0.5 and math.abs(z) <= depth * 0.5
        and y >= thickness * 0.5 - 1 and y <= thickness * 0.5 + 24
end

-- Apply the default only to confirmed new touch-only arrivals. An
-- unavailable profile or a keyboard user keeps the normal spectator view.
function SpectatorTargetRules.preferArrivalPractice(touch, keyboard, dataLoaded, dataLoadFailed, games, entered)
    return touch == true and keyboard == false and dataLoaded == true and dataLoadFailed == false
        and games == 0 and (entered == nil or entered == 0)
end

-- A spectator card has room for one context line on compact Android.
-- Never offer training to an eliminated competitor or repeat an action
-- invitation while the player is already practicing.
function SpectatorTargetRules.lateJoinHintKey(participant, practiceAvailable, practiceMode)
    if participant ~= false or practiceMode == true then
        return nil
    end
    return practiceAvailable == true
        and "SPECTATOR_LATE_ACTIONS" or "SPECTATOR_LATE_WATCH"
end

-- Invalid RoundState packets must not crash or reset a live spectator camera.
-- A known non-round phase ends spectating; malformed payloads are ignored.
function SpectatorTargetRules.roundActive(snapshot)
    if type(snapshot) ~= "table" or type(snapshot.phase) ~= "string" then
        return nil
    end
    return snapshot.phase == "round"
end

-- A living AI rig may still be in the lobby, between respawn and ready.
-- Spectators must only follow active survivors from the current arena.
function SpectatorTargetRules.isEligibleBot(inRound, health)
    return inRound == true and type(health) == "number" and health > 0
end

function SpectatorTargetRules.orderedBefore(a, b)
    if a.IsBot ~= b.IsBot then return a.IsBot ~= true end
    return (a.SortKey or 0) < (b.SortKey or 0)
end

function SpectatorTargetRules.mayAssignSubject(subject, target, localSubject, ownedSubject)
    return subject == nil or subject == target or subject == localSubject
        or (ownedSubject ~= nil and subject == ownedSubject)
end

function SpectatorTargetRules.resolveIndex(targets, selectedCharacter, previousIndex, advance, previousTarget)
    local count = type(targets) == "table" and #targets or 0
    if count == 0 then
        return 0
    end

    if selectedCharacter ~= nil then
        for index, target in ipairs(targets) do
            if target.Character == selectedCharacter then
                if advance == true then
                    return (index % count) + 1
                end
                return index
            end
        end
    end

    if previousTarget then
        -- Use seat order, not a stale array index when several targets
        -- disappear between snapshots. A re-streamed rig owns its seat.
        for index, target in ipairs(targets) do
            if not SpectatorTargetRules.orderedBefore(target, previousTarget) then
                return index
            end
        end
        return 1
    end

    -- Legacy fallback if the previous seat wasn't known.
    local slot = math.max(1, math.floor(tonumber(previousIndex) or 1))
    return ((slot - 1) % count) + 1
end

return SpectatorTargetRules
