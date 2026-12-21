-- Display rules only. Damage, coverage and phase ownership remain on the server.
local ShieldPresentation = {}

function ShieldPresentation.countdown(phase, activeUntil, readyAt, now)
    local deadline
    if phase == "Protected" or phase == "Linked" then
        deadline = activeUntil
    elseif phase == "Recharging" then
        deadline = readyAt
    end
    if type(deadline) ~= "number" or deadline ~= deadline
        or deadline == math.huge then return nil end
    local remaining = deadline - now
    if remaining <= 0 then return nil end
    return math.ceil(remaining), phase == "Recharging"
end

-- A short tangent inset so even the outer corners lie INSIDE the
-- real protected circle. Gaps keep the blast warning outlines distinct.
function ShieldPresentation.perimeterInset(radius, length, width, clearance)
    return math.sqrt(radius * radius - (length * 0.5) ^ 2)
        - width * 0.5 - clearance
end

return ShieldPresentation
