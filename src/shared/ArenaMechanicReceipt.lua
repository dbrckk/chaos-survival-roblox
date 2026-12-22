-- Optional feedback shares a single clock and round across all clients.
-- This does not grant, change, or predict an impulse or a dash charge.
local ArenaMechanicReceipt = {}

local function finite(value)
    return type(value) == "number" and value > -math.huge and value < math.huge
end

function ArenaMechanicReceipt.isCurrent(payload, phase, round, player, now)
    if type(payload) ~= "table" or phase ~= "round"
        or not finite(round) or round < 1 or round % 1 ~= 0
        or payload.roundNumber ~= round or not finite(payload.occurredAt)
        or not finite(now) or player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true then return false end
    local age = now - payload.occurredAt
    return age >= -0.15 and age <= 1.25
end

return ArenaMechanicReceipt
