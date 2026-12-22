local ShrinkPressureRules = {}

function ShrinkPressureRules.boundary(halfX, halfZ, x, z)
    halfX, halfZ = math.max(0.1, halfX), math.max(0.1, halfZ)
    local warningDistance = math.clamp(math.min(halfX, halfZ) * 0.24, 6, 11)
    local pressureX = 1 - math.clamp((halfX - math.abs(x)) / warningDistance, 0, 1)
    local pressureZ = 1 - math.clamp((halfZ - math.abs(z)) / warningDistance, 0, 1)
    return math.sign(x) * pressureX, math.sign(z) * pressureZ, math.max(pressureX, pressureZ)
end

-- Look ahead only in the direction the avatar is already travelling,
-- and only by a small, bounded distance. This drives the soft side rails,
-- never the action prompt or the real collision boundary.
function ShrinkPressureRules.anticipation(halfX, halfZ, x, z, vx, vz, px, pz)
    local function projected(position, velocity)
        if position * velocity <= 0 or math.abs(velocity) < 3 then return position end
        return position + math.clamp(velocity * 0.26, -6, 6)
    end
    local xAhead, zAhead = ShrinkPressureRules.boundary(
        halfX, halfZ, projected(x, vx), projected(z, vz))
    return if math.abs(xAhead) > math.abs(px) then px + (xAhead - px) * 0.52 else px,
        if math.abs(zAhead) > math.abs(pz) then pz + (zAhead - pz) * 0.52 else pz
end

-- Pass each edge separately: summing normals can cancel a true edge
-- when the camera is diagonal to a corner. Positive up = screen top.
function ShrinkPressureRules.screenSides(xRight, xUp, zRight, zUp)
    return math.max(0, -xRight, -zRight), math.max(0, xRight, zRight),
        math.max(0, xUp, zUp), math.max(0, -xUp, -zUp)
end

return ShrinkPressureRules
