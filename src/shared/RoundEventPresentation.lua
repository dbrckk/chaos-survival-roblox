local RoundEventPresentation = {}

function RoundEventPresentation.accent(disasterIds, accentResolver)
    local ids = type(disasterIds) == "table" and disasterIds or {}
    local resolve = type(accentResolver) == "function"
        and accentResolver
        or function()
            return Color3.fromRGB(72, 205, 255)
        end

    local first = resolve(ids[1])
    if #ids < 2 then
        return first
    end

    local second = resolve(ids[2])
    return first:Lerp(second, 0.50)
end

function RoundEventPresentation.roundTitle(state)
    state = type(state) == "table" and state or {}

    if state.doubleChaos == true and state.fusionName then
        return "SURVIVE THE FUSION!", tostring(state.fusionName) .. " • TWO HAZARDS ACTIVE"
    end

    local title = tostring(state.title or "CHAOS")
    title = title:gsub("^SOLO RUSH:%s*", "")
    title = title:gsub("^CHAOS FUSION:%s*", "")
    return "SURVIVE!", title
end

function RoundEventPresentation.countdownValue(state, previousPhase)
    state = type(state) == "table" and state or {}
    if tostring(state.phase or "") ~= "ready" then
        return nil
    end

    local seconds = math.floor(tonumber(state.seconds) or 0)
    if seconds < 1 or seconds > 3 then
        return nil
    end

    if previousPhase ~= "ready" or seconds <= 3 then
        return seconds
    end
    return nil
end

function RoundEventPresentation.cameraKick(previousPhase, state, lastFinalRush, lastOverdrive)
    state = type(state) == "table" and state or {}

    local phase = tostring(state.phase or "waiting")
    local finalRush = phase == "round" and state.finalRush == true
    local overdrive = phase == "round" and state.overdrive == true

    if phase == "round" and previousPhase ~= "round" then
        return state.doubleChaos == true and 1.0 or 0.82
    elseif finalRush and lastFinalRush ~= true then
        return 0.72
    elseif overdrive and lastOverdrive ~= true then
        return 0.50
    elseif phase == "ready" and previousPhase ~= "ready" and state.doubleChaos == true then
        return 0.38
    end

    return 0
end

-- Avoid resetting identical camera tweens for each countdown packet.
function RoundEventPresentation.cameraTargetChanged(previous, requested)
    local target = tonumber(requested)
    if not target then return false end
    local last = tonumber(previous)
    return not last or math.abs(target - last) >= 0.05
end

-- A delayed client-only pulse belongs to one precise transition and
-- one physical source. Reject callbacks after phase change, map replacement
-- or avatar respawn rather than drawing stale rings over results/next round.
function RoundEventPresentation.pulseStillCurrent(expectedEpoch, actualEpoch,
        source, currentSource)
    return type(expectedEpoch) == "number"
        and expectedEpoch == actualEpoch
        and typeof(source) == "Instance"
        and source.Parent ~= nil
        and source == currentSource
end

-- A delayed victory accent may only paint over its original avatar
-- during the same active/result round. A new READY or respawn invalidates
-- it even if the old avatar still exists in Workspace for a short time.
function RoundEventPresentation.celebrationStillCurrent(
        expectedEpoch, actualEpoch, source, currentSource,
        phase, expectedRound, observedRound)
    if phase ~= "result" and phase ~= "round" then
        return false
    end
    local expected = tonumber(expectedRound)
    local observed = tonumber(observedRound)
    if not expected or not observed or expected < 1 or observed < 1
        or expected ~= expected or observed ~= observed
        or math.abs(expected) == math.huge or math.abs(observed) == math.huge
        or expected ~= math.floor(expected) or observed ~= math.floor(observed)
        or expected ~= observed then
        return false
    end
    return RoundEventPresentation.pulseStillCurrent(
        expectedEpoch, actualEpoch, source, currentSource
    )
end

-- A delayed/streamed Humanoid must never send hit flashes to a new
-- avatar. Keep this rule deterministic for Open Cloud engine regression.
-- Health eligibility and server-side damage authority stay independent.
function RoundEventPresentation.damageOwnerValid(
    boundSerial, currentSerial, boundCharacter, currentCharacter,
    boundHumanoid, currentHumanoid
)
    return type(boundSerial) == "number" and boundSerial == currentSerial
        and typeof(boundCharacter) == "Instance"
        and boundCharacter:IsA("Model")
        and boundCharacter.Parent ~= nil
        and boundCharacter == currentCharacter
        and typeof(boundHumanoid) == "Instance"
        and boundHumanoid:IsA("Humanoid")
        and boundHumanoid.Parent == boundCharacter
        and boundHumanoid == currentHumanoid
end

-- A hit should be clear without obscuring a mobile player's route or
-- overriding Blackout. Reduced/Low uses only static peripheral marks.
function RoundEventPresentation.hitProfile(damageRatio, touch, reduced, tier, blackout)
    local ratio = type(damageRatio) == "number" and damageRatio == damageRatio
        and math.abs(damageRatio) < math.huge and math.clamp(damageRatio, 0, 1) or 0
    local edgeOnly = touch == true or reduced == true or tier == "Low" or blackout == true
    local critical = ratio >= 0.22
    return {
        EdgeOnly = edgeOnly,
        Critical = critical,
        Hold = critical and 0.32 or 0.23,
        TintTransparency = edgeOnly and 1 or math.clamp(0.94 - ratio * 0.25, 0.79, 0.94),
        FovKick = edgeOnly and 0 or math.min(2.6, 0.6 + ratio * 2.4),
    }
end

-- Escalation notifications belong only to living players mid-round.
-- Cancel them immediately at result/READY/lobby boundaries so they never
-- overlap the victory card or the next action prompt.
function RoundEventPresentation.shouldClearRoundToast(previousPhase, nextPhase, eliminated)
    return (previousPhase == "round" and nextPhase ~= "round")
        or (nextPhase == "round" and eliminated == true)
end

-- Server stages are mirrored in RoundState. Announce a change only once
-- after the client has already observed a valid stage this round. Never
-- synthesize a warning for a joining spectator or an invalid payload.
function RoundEventPresentation.gravityTideCue(previous, current)
    local stages = {
        Float = true,
        PullRising = true,
        Pull = true,
        FloatReturning = true,
    }
    if not stages[previous] or not stages[current] or previous == current then
        return nil
    end
    if current == "PullRising" or
        (previous == "Float" and current == "Pull") then
        return "GRAVITY_PULL_RISING"
    end
    if current == "FloatReturning" or
        (previous == "Pull" and current == "Float") then
        return "GRAVITY_FLOAT_RETURNING"
    end
    return nil
end

-- The UI observes authoritative stage transitions, not its own lava timer.
-- Joining halfway through a round must never fabricate a warning.
function RoundEventPresentation.lavaSurgeCue(previous, current)
    local valid = {
        Climb = true,
        SurgeSoon = true,
        Surge = true,
        FinalRise = true,
    }
    if not valid[previous] or not valid[current] or previous == current then
        return nil
    end
    if current == "SurgeSoon" then return "LAVA_SURGE_SOON" end
    if current == "Surge" then return "LAVA_SURGE_ACTIVE" end
    if current == "FinalRise" then return "LAVA_FINAL_RISE" end
    return nil
end

-- Avoid fabricated stage announcements on first packet, late join or
-- phase rollover. Only react to real consecutive server-confirmed stages.
function RoundEventPresentation.blackoutCue(previous, current)
    if previous == "Dark" and current == "PowerReturn" then
        return "BLACKOUT_POWER_RETURN"
    elseif previous == "PowerReturn" and current == "Dark" then
        return "BLACKOUT_LIGHTS_DIM"
    end
    return nil
end

function RoundEventPresentation.priority(kind)
    local priorities = {
        finalRush = 50,
        roundStart = 40,
        fusion = 35,
        overdrive = 30,
        impactWave = 25,
        collapseWave = 25,
        speedTempo = 25,
        gravityTide = 25,
        lavaSurge = 25,
        blackoutWindow = 25,
        readyCountdown = 20,
    }
    return priorities[kind] or 0
end

local function roundIdentity(state)
    if type(state) ~= "table" or state.phase ~= "round" or state.botShowdown == true then
        return nil
    end
    local round = state.roundNumber
    if type(round) == "number" and round >= 1 and round < math.huge
        and round == math.floor(round) then
        return round
    end
    return nil
end

function RoundEventPresentation.escalation(previous, current)
    local round = roundIdentity(current)
    if not round or roundIdentity(previous) ~= round
        or previous.arenaId ~= current.arenaId then return nil end

    local function cue(kind, field, key, color, hold)
        return {round = round, arena = current.arenaId, kind = kind,
            field = field, value = current[field], key = key, color = color, hold = hold}
    end

    if current.finalRush == true and previous.finalRush ~= true then
        return cue("finalRush", "finalRush", "FINAL_RUSH", "Orange", 1.05)
    end
    if current.overdrive == true and previous.overdrive ~= true then
        return cue("overdrive", "overdrive", "OVERDRIVE", "Gold", 1.20)
    end
    local impact = current.impactWaveMode
    if impact ~= previous.impactWaveMode and (impact == "Sweep" or impact == "Flanks") then
        return cue("impactWave", "impactWaveMode",
            impact == "Sweep" and "IMPACT_WAVE_SWEEP" or "IMPACT_WAVE_FLANKS",
            impact == "Sweep" and "Orange" or "Red", 0.95)
    end
    if current.doubleCollapseUnlocked == true and previous.doubleCollapseUnlocked ~= true then
        return cue("collapseWave", "doubleCollapseUnlocked", "DOUBLE_COLLAPSE", "Orange", 0.95)
    end
    local speed, pastSpeed = current.speedTempoPhase, previous.speedTempoPhase
    if speed ~= pastSpeed and (speed == "Surge" or speed == "Recover")
        and (pastSpeed == "Surge" or pastSpeed == "Recover") then
        return cue("speedTempo", "speedTempoPhase",
            speed == "Recover" and "SPEED_TEMPO_RECOVER" or "SPEED_TEMPO_SURGE",
            speed == "Recover" and "Cyan" or "Gold", 0.95)
    end
    local lava = RoundEventPresentation.lavaSurgeCue(previous.lavaStage, current.lavaStage)
    if lava then
        return cue("lavaSurge", "lavaStage", lava, lava == "LAVA_SURGE_ACTIVE" and "Red" or "Orange", 0.95)
    end
    local blackout = RoundEventPresentation.blackoutCue(previous.blackoutStage, current.blackoutStage)
    if blackout then
        return cue("blackoutWindow", "blackoutStage", blackout,
            current.blackoutStage == "PowerReturn" and "Cyan" or "Violet", 0.95)
    end
    local gravity = RoundEventPresentation.gravityTideCue(previous.gravityTideStage, current.gravityTideStage)
    if gravity then
        return cue("gravityTide", "gravityTideStage", gravity,
            gravity == "GRAVITY_PULL_RISING" and "Orange" or "Cyan", 0.95)
    end
    return nil
end

function RoundEventPresentation.escalationCurrent(entry, state)
    return entry ~= nil and roundIdentity(state) == entry.round
        and state.arenaId == entry.arena and state[entry.field] == entry.value
end

return RoundEventPresentation
