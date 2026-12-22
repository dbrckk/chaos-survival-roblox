-- Session feedback only. A receipt never authorizes or applies movement.
local Receipt = {}

function Receipt.encode(sequence, slot, at)
    return string.format("%d:%d:%.3f", sequence, slot, at)
end

function Receipt.observer()
    local latest = 0
    return function(value, now, earliest)
        if type(value) ~= "string" or type(now) ~= "number" or type(earliest) ~= "number" then return nil end
        local count, slot, at = string.match(value, "^(%d+):([1-4]):(%d+%.%d%d%d)$")
        local seq, sentAt = tonumber(count), tonumber(at)
        if not seq or seq >= math.huge or seq <= latest or not sentAt then return nil end
        local age = now - sentAt
        -- Allow only rounding at respawn; malformed, old or future
        -- packets can't play lobby feedback over the arena transition.
        if not (age >= -0.15 and age <= 0.95 and sentAt + 0.001 >= earliest) then return nil end
        latest = seq
        return tonumber(slot)
    end
end

function Receipt.liveLobby(player, world)
    local map = world:FindFirstChild("GeneratedMap")
    local lobby = map and map:FindFirstChild("Lobby")
    local floor = lobby and lobby:FindFirstChild("Floor")
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart")
        or not root:IsDescendantOf(world) or not floor or not floor:IsA("BasePart")
        or not floor.CanCollide then return nil end
    local point = floor.CFrame:PointToObjectSpace(root.Position)
    local rise = point.Y - floor.Size.Y * 0.5
    if math.abs(point.X) > floor.Size.X * 0.5 or math.abs(point.Z) > floor.Size.Z * 0.5
        or rise < 0 or rise > 24 then return nil end
    return lobby
end

return Receipt
