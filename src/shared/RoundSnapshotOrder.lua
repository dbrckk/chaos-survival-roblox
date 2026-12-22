-- Round numbers cannot order lobby/result messages within the same match.
-- Keep a separate monotonic server sequence and an independent cursor per
-- UI subscriber. Never let a cached snapshot rewind a fresh broadcast.
local RoundSnapshotOrder = {}
local PHASES = {waiting = true, intermission = true, ready = true, round = true, result = true}

local function positiveInteger(value)
    return type(value) == "number" and value >= 1
        and value < math.huge and value == math.floor(value)
end

function RoundSnapshotOrder.observer(apply)
    local newest
    return function(snapshot)
        if type(snapshot) ~= "table" or type(snapshot.phase) ~= "string"
            or not PHASES[snapshot.phase] then return false end
        local serial = snapshot.snapshotSerial
        if serial == nil then
            -- Existing offline fixtures and old snapshots still work
            -- until this connection observes its first numbered packet.
            if newest ~= nil then return false end
        elseif not positiveInteger(serial) or (newest ~= nil and serial <= newest) then
            return false
        else
            newest = serial
        end
        apply(snapshot)
        return true
    end
end

return RoundSnapshotOrder
