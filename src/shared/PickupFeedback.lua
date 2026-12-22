local PickupFeedback = {}

local EN = {DistrictSignal = "SIGNAL", DistrictCache = "CACHE", HarborCargo = "CARGO",
    Golden = "GOLD SHARD", ChaosShard = "SHARD"}
local FR = {DistrictSignal = "SIGNAL", DistrictCache = "CACHE", HarborCargo = "CARGAISON",
    Golden = "ÉCLAT DORÉ", ChaosShard = "ÉCLAT"}

local function count(value)
    local n = tonumber(value)
    if not n or n ~= n or n < 0 or n == math.huge then return 0 end
    return math.min(100, math.floor(n))
end

function PickupFeedback.accepts(payload, phase, roundNumber, participating)
    if type(payload) ~= "table" or participating ~= true or phase ~= "round" then return false end
    return payload.roundNumber == nil or payload.roundNumber == roundNumber
end

function PickupFeedback.text(payload, french)
    local copy = french and FR or EN
    local name = copy[payload.source] or copy.ChaosShard
    if (payload.source == "ChaosShard" or payload.source == nil) and payload.golden == true then
        name = copy.Golden
    end
    local credited = count(payload.creditedCoins == nil and payload.reward or payload.creditedCoins)
    local flow = count(payload.creditedFlowCoins == nil and payload.flowBonus or payload.creditedFlowCoins)
    if credited > 0 then
        return name .. " +" .. credited .. (flow > 0 and (" • COMBO +" .. flow) or "")
    end
    return name .. (count(payload.flowBonus) > 0 and " • COMBO"
        or (french and " • RÉCUPÉRÉ" or " • COLLECTED"))
end

return PickupFeedback
