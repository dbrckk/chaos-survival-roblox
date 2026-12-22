-- Local FOV effects may only write the camera following this avatar.
-- Restore only our own last value; never overwrite another camera owner.
local CameraFovOwner = {}

local function finite(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

function CameraFovOwner.new(writeFov)
    local owned, neutral, written

    local function release()
        if owned and written and math.abs(owned.FieldOfView - written) < 0.01 then
            writeFov(owned, neutral)
        end
        owned, neutral, written = nil, nil, nil
    end

    local function update(camera, allowed, reduced, base, movement, damage)
        if camera ~= owned or not allowed then release() end
        if not camera or not allowed then return end
        if owned ~= camera then
            owned = camera
            neutral = camera.FieldOfView
        elseif written and math.abs(camera.FieldOfView - written) >= 0.01 then
            -- Another owner changed the native baseline between frames.
            -- Adopt the new value instead of restoring an obsolete zoom.
            neutral = camera.FieldOfView
        end
        local fov = neutral
        if not reduced then
            local offset = (finite(base) and base - 70 or 0)
                + (finite(movement) and movement or 0)
                + (finite(damage) and damage or 0)
            fov = math.clamp(neutral + math.clamp(offset, -10, 20),
                math.min(60, neutral), math.max(90, neutral))
        end
        if math.abs(camera.FieldOfView - fov) >= 0.005 then writeFov(camera, fov) end
        written = camera.FieldOfView
    end

    return {update = update, release = release}
end

return CameraFovOwner
