local HapticFeedbackRules = {}

function HapticFeedbackRules.canPulse(now, lastAt, activeUntil, priority, lastPriority, reduced)
    if priority > lastPriority then return true end
    return now >= activeUntil and now - lastAt >= (reduced and 0.12 or 0.075)
end

function HapticFeedbackRules.dashStamp(round, serverNow, shared)
    return string.format("%.0f:%.0f:%s", round, math.floor(serverNow * 1000),
        shared and "relay" or "dash")
end

function HapticFeedbackRules.dashKind(stamp, round, serverNow)
    if type(stamp) ~= "string" or type(round) ~= "number" or round < 1
        or type(serverNow) ~= "number" then return nil end
    local observed, milliseconds, kind = stamp:match("^(%d+):(%d+):([a-z]+)$")
    if tonumber(observed) ~= round or (kind ~= "relay" and kind ~= "dash") then return nil end
    local age = serverNow - tonumber(milliseconds) / 1000
    return age >= -0.07 and age <= 0.45 and kind or nil
end

return HapticFeedbackRules
