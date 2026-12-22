-- Display rules only. Damage, coverage and phase ownership remain on the server.
local ShieldPresentation = {}

function ShieldPresentation.countdown(phase, activeUntil, readyAt, now, linkStartUntil)
    local deadline, mode
    if phase == "Protected" or phase == "Linked" then
        deadline, mode = activeUntil, "protection"
    elseif phase == "Recharging" then
        deadline, mode = readyAt, "recharge"
    elseif phase == "Ready" then
        deadline, mode = linkStartUntil, "link"
    end
    if type(deadline) ~= "number" or deadline ~= deadline
        or math.abs(deadline) == math.huge then return nil end
    local remaining = deadline - now
    if remaining <= 0 then return nil end
    return math.ceil(remaining), mode
end

-- Client presentation uses the bounds authored by the actual server
-- station/corridor. This cannot authorize or modify damage reduction.
function ShieldPresentation.withinVolume(rx, ry, rz, ax, ay, az, bx, bz, radius, height, halfWidth)
    if ry < ay - 2 or ry > ay + height then return false end
    local x, z = rx - ax, rz - az
    if bx == nil or bz == nil then return x * x + z * z <= radius * radius end
    local dx, dz = bx - ax, bz - az
    local span = dx * dx + dz * dz
    if not (span >= 64 and span < math.huge) then return false end
    local along = (x * dx + z * dz) / span
    if along < 0 or along > 1 then return false end
    local ox, oz = x - dx * along, z - dz * along
    return ox * ox + oz * oz <= halfWidth * halfWidth
end

function ShieldPresentation.clockCopy(mode, seconds, now, linkDeadline, sheltered, french)
    local prefix
    if mode == "link" then
        local remaining = linkDeadline - now
        if remaining <= 1.5 then
            local short = string.format("%.1f", math.max(0.1, math.ceil(remaining * 10) / 10))
            if french then short = string.gsub(short, "%.", ",") end
            return (french and "RELIE SOUS " or "LINK WITHIN ") .. short .. " s", "last-call"
        end
        prefix = french and "RELIE SOUS " or "LINK WITHIN "
    elseif mode == "recharge" then
        prefix = french and "RECHARGE " or "READY IN "
    elseif sheltered then
        prefix = french and "DANS L’ABRI " or "IN SHELTER "
    else
        prefix = french and "PROTECTION " or "PROTECTED "
    end
    return prefix .. seconds .. " s", sheltered and "covered" or nil
end

-- A short tangent inset so even the outer corners lie INSIDE the
-- real protected circle. Gaps keep the blast warning outlines distinct.
function ShieldPresentation.perimeterInset(radius, length, width, clearance)
    return math.sqrt(radius * radius - (length * 0.5) ^ 2)
        - width * 0.5 - clearance
end

return ShieldPresentation
