-- Local-only handoff from the existing personal hazard controller.
-- No second detector, timer, RemoteEvent, or repeated polling for audio.
local signal = Instance.new("BindableEvent")
local kind, token, round = nil, nil, nil
local Focus = {Changed = signal.Event}

function Focus.set(nextKind, nextToken, nextRound)
    if kind == nextKind and token == nextToken and round == nextRound then return end
    kind, token, round = nextKind, nextToken, nextRound
    signal:Fire()
end

function Focus.current()
    return kind, token, round
end

return Focus
