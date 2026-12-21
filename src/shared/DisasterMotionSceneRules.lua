--!strict
-- Client-only arena crisis geometry policy. No server authority, collision,
-- extra graphics loops or external assets. Pure recipe for engine coverage.
local DisasterMotionSceneRules = {}

local function finite(value)
    return type(value) == "number" and value == value
        and math.abs(value) ~= math.huge
end

function DisasterMotionSceneRules.pose(base, kind, index)
    if not base or not base:IsA("BasePart") or not base.Parent
        or kind ~= "shrink"
        or type(index) ~= "number" or index % 1 ~= 0
        or index < 1 or index > 4 then
        return nil
    end
    local size = base.Size
    if not finite(size.X) or not finite(size.Y) or not finite(size.Z)
        or size.X <= 0 or size.Y <= 0 or size.Z <= 0 then
        return nil
    end
    local halfX, halfZ = size.X * 0.5, size.Z * 0.5
    local point
    local extent
    local y = size.Y * 0.5 + 0.18
    if index == 1 then
        point = Vector3.new(0, y, -halfZ)
        extent = Vector3.new(size.X, 0.24, 0.5)
    elseif index == 2 then
        point = Vector3.new(0, y, halfZ)
        extent = Vector3.new(size.X, 0.24, 0.5)
    elseif index == 3 then
        point = Vector3.new(-halfX, y, 0)
        extent = Vector3.new(0.5, 0.24, size.Z)
    else
        point = Vector3.new(halfX, y, 0)
        extent = Vector3.new(0.5, 0.24, size.Z)
    end

    return base.CFrame * CFrame.new(point), extent
end

-- A current scene needs exactly four live owned parts on the same Base.
function DisasterMotionSceneRules.needsRebuild(previousBase, base, parts)
    if previousBase ~= base or not base or not base.Parent
        or type(parts) ~= "table" or #parts ~= 4 then
        return true
    end
    for i = 1, 4 do
        if not parts[i] or not parts[i].Parent then return true end
    end
    return false
end

-- Geometry changes rarely; pulsing brightness may change each tick.
function DisasterMotionSceneRules.geometryChanged(lastFrame, lastSize, base)
    return not base or not base.Parent
        or lastFrame ~= base.CFrame or lastSize ~= base.Size
end

-- Flat markers sit inside the current physical support. Each index
-- always owns the same edge, and no marker is placed on an uphill ramp.
-- On the large floor only sample nearby edges; quantization keeps their
-- local marker span stable for several steps rather than chasing each footstep.
function DisasterMotionSceneRules.blackoutPose(size, index, onFloor, x, z)
    if typeof(size) ~= "Vector3" or not finite(size.X) or not finite(size.Y)
        or not finite(size.Z) or size.X < 2 or size.Y <= 0 or size.Z < 2
        or not finite(index) or index % 1 ~= 0 or index < 1 or index > 4
    then return nil end

    local alongX = index <= 2
    local side = (index == 1 or index == 3) and -1 or 1
    local length = alongX and size.X or size.Z
    local depth = alongX and size.Z or size.X
    local inset = math.min(0.52, depth * 0.16)
    local width = math.min(0.26, inset * 0.85)
    local span = math.min(onFloor and 7 or 6.5, length * 0.54)
    local offset = 0

    if onFloor then
        if not finite(x) or not finite(z) or math.abs(x) > size.X * 0.5
            or math.abs(z) > size.Z * 0.5 then return nil end
        local along, across = x, z
        if not alongX then along, across = z, x end
        if depth * 0.5 - side * across > 18 then return nil end
        local limit = length * 0.5 - span * 0.5 - math.min(0.58, length * 0.12)
        offset = math.clamp(math.floor(along / 8 + 0.5) * 8, -limit, limit)
    end

    local edge = side * (depth * 0.5 - inset)
    local aboveTop = size.Y * 0.5 + 0.24
    return if alongX then Vector3.new(offset, aboveTop, edge) else Vector3.new(edge, aboveTop, offset),
        if alongX then Vector3.new(span, 0.045, width) else Vector3.new(width, 0.045, span)
end

-- Darkness and restoration keep a flat signal with no beacon pulse on
-- any tier. Use the server's confirmed recovery window, not a local clock.
function DisasterMotionSceneRules.blackoutTransparency(stage, tier)
    if stage == "PowerReturn" then return 0.80 end
    return tier == "Low" and 0.37 or 0.45
end

return DisasterMotionSceneRules
