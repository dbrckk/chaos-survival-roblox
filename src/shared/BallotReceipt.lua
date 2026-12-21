-- Client presentation of an authoritative ballot, not a local vote tally.
-- Retain the receipt while the arena prepares so READY can name a real win.
local BallotReceipt = {}
local CONFIRM_TIMEOUT = 1.35
local TAP_INTERVAL = 0.25
BallotReceipt.MAX_REQUEST_ID = 2147483647

function BallotReceipt.validId(value)
    return type(value) == "number" and value >= 1
        and value <= BallotReceipt.MAX_REQUEST_ID and value == math.floor(value)
end

function BallotReceipt.new()
    return {serial = nil, isOpen = false, request = 0, acknowledged = 0, lastTap = -math.huge}
end

function BallotReceipt.sync(model, serial, open)
    if not BallotReceipt.validId(serial) then serial = nil end
    if serial ~= model.serial then
        model.serial = serial
        model.request = 0
        model.acknowledged = 0
        model.confirmed = nil
        model.pending = nil
        model.retry = nil
        model.lastTap = -math.huge
    end
    model.isOpen = serial ~= nil and open == true
    if not model.isOpen then
        model.pending = nil
        model.retry = nil
    end
end

function BallotReceipt.request(model, option, now)
    if not model.isOpen or now - model.lastTap < TAP_INTERVAL
        or model.request >= BallotReceipt.MAX_REQUEST_ID then return nil end
    if model.pending and model.pending.option == option then return nil end
    if model.pending == nil and model.confirmed == option then return nil end
    model.request += 1
    model.lastTap = now
    local intent = {serial = model.serial, id = model.request,
        option = option, expiresAt = now + CONFIRM_TIMEOUT}
    model.pending = intent
    model.retry = nil
    return intent
end

function BallotReceipt.confirm(model, serial, requestId, option)
    if serial == nil or serial ~= model.serial or not BallotReceipt.validId(requestId)
        or requestId <= model.acknowledged or requestId > model.request
        or type(option) ~= "string" or option == "" then return false end
    model.acknowledged = requestId
    model.confirmed = option
    if model.pending and model.pending.id <= requestId then model.pending = nil end
    if model.retry and model.retry.id <= requestId then model.retry = nil end
    return true
end

function BallotReceipt.expire(model, intent, now)
    if model.pending ~= intent or now < intent.expiresAt then return false end
    model.pending = nil
    model.retry = intent
    return true
end

function BallotReceipt.voteCount(raw)
    local value = tonumber(raw)
    if not value or value ~= value or value < 0 or value >= math.huge then return 0 end
    return math.floor(value)
end

function BallotReceipt.leadership(options)
    local maximum, leaders = 0, 0
    for _, option in ipairs(options) do
        local count = BallotReceipt.voteCount(option.votes)
        if count > maximum then
            maximum, leaders = count, 1
        elseif count > 0 and count == maximum then
            leaders += 1
        end
    end
    return maximum, leaders
end

function BallotReceipt.leaderStatus(count, maximum, leaders)
    if count <= 0 or count ~= maximum then return nil end
    return leaders == 1 and "leading" or (leaders > 1 and "tied" or nil)
end

-- Don't announce an acknowledgment superseded by a more recent tap.
-- The old vote still counts until the server confirms the replacement.
function BallotReceipt.shouldPlayConfirmation(model, requestId, previous)
    return model.isOpen and requestId == model.request and model.confirmed ~= previous
end

return BallotReceipt
