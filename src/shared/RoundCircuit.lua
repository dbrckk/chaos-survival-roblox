-- Independent, server-observed actions shared by the live HUD and the
-- server's settlement. Momentum is derived from other actions and must
-- never count as a second activity by itself.
local RoundCircuit = {}

RoundCircuit.ParkourTarget = 2

function RoundCircuit.actionStates(shards, pads, parkourBest)
    local shard = (tonumber(shards) or 0) >= 1
    local pad = (tonumber(pads) or 0) >= 1
    local route = (tonumber(parkourBest) or 0) >= RoundCircuit.ParkourTarget
    return shard, pad, route
end

function RoundCircuit.progress(shards, pads, parkourBest)
    local shard, pad, route = RoundCircuit.actionStates(shards, pads, parkourBest)
    return math.min(2, (shard and 1 or 0) + (pad and 1 or 0) + (route and 1 or 0))
end

function RoundCircuit.hintKey(shards, pads, parkourBest)
    local shard, pad, route = RoundCircuit.actionStates(shards, pads, parkourBest)
    if (shard and pad) or (route and (shard or pad)) then return nil end
    if shard then return "CIRCUIT_NEXT_PAD" end
    if pad then return "CIRCUIT_NEXT_SHARD" end
    return "CIRCUIT_SHARD_OR_PAD"
end

return RoundCircuit
