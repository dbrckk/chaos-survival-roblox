-- Client-only conservative walking hints. Failure means "no verified
-- arrow", never immunity or a prediction of server collision.
local Escape = {}
local HEADINGS = {0, 55, -55, 90, -90, 30, -30, 115, -115, 145, -145, 180}
local HEADING_ROTATIONS = {}
for _, angle in ipairs(HEADINGS) do
    HEADING_ROTATIONS[#HEADING_ROTATIONS + 1] = {
        math.cos(math.rad(angle)), math.sin(math.rad(angle)),
    }
end

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function flatUnit(bearing)
    if typeof(bearing) ~= "Vector3" or not finite(bearing.X)
        or not finite(bearing.Z) then return nil end
    local horizontal = Vector3.new(bearing.X, 0, bearing.Z)
    return horizontal.Magnitude > 0.1 and horizontal.Unit or nil
end

local function routeLength(origin, direction, speed, hazards, minimum)
    local length = minimum
    -- First find how far this heading must travel to leave the already
    -- occupied blast spheres, using their actual 3D cross-section.
    local outside = {}
    for _, blast in ipairs(hazards) do
        if typeof(blast.center) ~= "Vector3" or not finite(blast.radius)
            or not finite(blast.remaining) or blast.radius <= 0
            or blast.remaining <= 0 then return nil end
        local radius = blast.radius + 1.15
        local offset = origin - blast.center
        local gap = offset:Dot(offset) - radius * radius
        local projection = offset:Dot(direction)
        if gap <= 0 then
            -- A suggested retreat must never start by moving nearer an
            -- impact center. Near-tangent corrections are allowed.
            if projection < -0.02 then return nil end
            local exitDistance = -projection
                + math.sqrt(math.max(0, projection * projection - gap))
                + 0.25
            if exitDistance > speed * math.max(0, blast.remaining - 0.08) then return nil end
            length = math.max(length, exitDistance)
        else
            outside[#outside + 1] = {gap = gap, projection = projection}
        end
    end
    if length > 18 then return nil end

    -- Don't enter any OTHER imminent footprint along the walk, even
    -- when the endpoint itself is outside. A clear endpoint isn't enough.
    for _, blast in ipairs(outside) do
        local closest = math.clamp(-blast.projection, 0, length)
        if blast.gap + 2 * blast.projection * closest + closest * closest <= 0 then
            return nil
        end
    end
    return length
end

function Escape.choose(origin, preferred, speed, hazards, physicalCheck, maxProbes)
    local bearing = flatUnit(preferred)
    if typeof(origin) ~= "Vector3" or not bearing or not finite(speed)
        or speed < 1 or type(hazards) ~= "table" or type(physicalCheck) ~= "function" then
        return nil
    end
    local cappedSpeed = math.min(speed, 36)
    local limit = math.clamp(math.floor(tonumber(maxProbes) or 2), 1, 3)
    local attempts = 0
    for _, rotation in ipairs(HEADING_ROTATIONS) do
        local c, s = rotation[1], rotation[2]
        local direction = Vector3.new(bearing.X * c - bearing.Z * s, 0,
            bearing.X * s + bearing.Z * c)
        local distance = routeLength(origin, direction, cappedSpeed, hazards, 4.5)
        if distance then
            attempts += 1
            if physicalCheck(direction, distance) then return direction, distance end
            if attempts >= limit then break end
        end
    end
    return nil
end

function Escape.canFollow(origin, preferred, speed, hazards, distance)
    local direction = flatUnit(preferred)
    if typeof(origin) ~= "Vector3" or not direction or not finite(speed) or speed < 1
        or not finite(distance) or distance < 1 or type(hazards) ~= "table" then
        return false
    end
    local result = routeLength(origin, direction, math.min(speed, 36), hazards, distance)
    return result ~= nil and result <= distance
end

return Escape
