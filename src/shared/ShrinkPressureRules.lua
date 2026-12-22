local ShrinkPressureRules = {}

function ShrinkPressureRules.boundary(halfX, halfZ, x, z)
    halfX, halfZ = math.max(0.1, halfX), math.max(0.1, halfZ)
    local warningDistance = math.clamp(math.min(halfX, halfZ) * 0.24, 6, 11)
    local pressureX = 1 - math.clamp((halfX - math.abs(x)) / warningDistance, 0, 1)
    local pressureZ = 1 - math.clamp((halfZ - math.abs(z)) / warningDistance, 0, 1)
    return math.sign(x) * pressureX, math.sign(z) * pressureZ, math.max(pressureX, pressureZ)
end

-- Pass each edge separately: summing normals can cancel a true edge
-- when the camera is diagonal to a corner. Positive up = screen top.
function ShrinkPressureRules.screenSides(xRight, xUp, zRight, zUp)
    return math.max(0, -xRight, -zRight), math.max(0, xRight, zRight),
        math.max(0, xUp, zUp), math.max(0, -xUp, -zUp)
end

return ShrinkPressureRules
