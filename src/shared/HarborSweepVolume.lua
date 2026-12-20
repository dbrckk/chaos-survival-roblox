-- Common spatial gate for the cargo sweep force and its personal warning.
-- The point is expressed in the replicated band's own frame, not world axes.
local HarborSweepVolume = {}

function HarborSweepVolume.contains(localPoint, size)
    return math.abs(localPoint.X) <= size.X * 0.5 + 0.3
        and math.abs(localPoint.Z) <= size.Z * 0.5 + 0.3
        and localPoint.Y >= 1 and localPoint.Y <= 5.1
end

return HarborSweepVolume
