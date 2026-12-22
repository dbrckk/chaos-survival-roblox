-- Local presentation bridge from the world clocks to the existing HUD.
-- Nothing here authorizes mitigation or sends anything to the server.
local signal = Instance.new("BindableEvent")
local ShieldCoverageNotice = {Changed = signal.Event}
local ownerRound, deadline, shownSeconds

function ShieldCoverageNotice.publish(roundNumber, activeUntil, now)
    local seconds = activeUntil and math.ceil(activeUntil - now) or nil
    if not seconds or seconds <= 0 then
        roundNumber, activeUntil, seconds = nil, nil, nil
    end
    local changed = ownerRound ~= roundNumber or shownSeconds ~= seconds
    ownerRound, deadline, shownSeconds = roundNumber, activeUntil, seconds
    if changed then signal:Fire() end
end

function ShieldCoverageNotice.seconds(roundNumber, now)
    if deadline and ownerRound == roundNumber and deadline > now then
        return math.ceil(deadline - now)
    end
    return nil
end

return ShieldCoverageNotice
