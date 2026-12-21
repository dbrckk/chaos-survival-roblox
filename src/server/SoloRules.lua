local SoloRules = {}

function SoloRules.resolve(config, playerCount)
    local solo = playerCount <= 1
    local soloConfig = config.Solo or {}

    if solo then
        return {
            Solo = true,
            IntermissionSeconds = soloConfig.IntermissionSeconds or 6,
            VoteSeconds = soloConfig.VoteSeconds or 4,
            ReadySeconds = soloConfig.ReadySeconds or 2,
            RoundSeconds = soloConfig.RoundSeconds or 30,
            PostRoundSeconds = soloConfig.PostRoundSeconds or 4,
            WinCoinMultiplier = soloConfig.WinCoinMultiplier or 1.4,
            WinXPMultiplier = soloConfig.WinXPMultiplier or 1.25,
            DoubleChaosEvery = soloConfig.DoubleChaosEvery or 4,
            DoubleChaosChance = soloConfig.DoubleChaosChance or config.DoubleChaosChance,
        }
    end

    return {
        Solo = false,
        IntermissionSeconds = config.IntermissionSeconds,
        VoteSeconds = config.VoteSeconds,
        ReadySeconds = config.ReadySeconds or 3,
        RoundSeconds = config.RoundSeconds,
        PostRoundSeconds = config.PostRoundSeconds,
        WinCoinMultiplier = 1,
        WinXPMultiplier = 1,
        DoubleChaosEvery = config.DoubleChaosEvery,
        DoubleChaosChance = config.DoubleChaosChance,
    }
end

function SoloRules.reward(baseAmount, multiplier)
    return math.max(0, math.floor((baseAmount * multiplier) + 0.5))
end

-- Only invoked after the final human falls. Keep the remaining bots and
-- hazards real but give a solo player a shorter path back to a vote.
-- Monotonic: a new spectator or a change in the bot count cannot extend it.
function SoloRules.botFinaleDeadline(previous, now, physicalEnd, nominalRemaining, solo, livingBots)
    if previous and not solo then return previous end
    local budget = solo and (livingBots == 1 and 1.25 or 3) or 6
    local nextDeadline = math.min(physicalEnd, now + math.min(nominalRemaining, budget))
    return previous and math.min(previous, nextDeadline) or nextDeadline
end

return SoloRules
