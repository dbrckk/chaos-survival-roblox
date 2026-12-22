-- Presentation-only flood guidance. The server still owns all damage,
-- its exact rise curve, and the final height computed from real decks.
local Rules = {}

local function finite(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

function Rules.matchesRound(lava, roundNumber)
    return lava ~= nil and lava:IsA("BasePart") and lava.Name == "RoundLava"
        and lava.Parent == workspace and finite(roundNumber)
        and lava:GetAttribute("Round") == roundNumber
end

function Rules.surfaceY(lava)
    return lava.Position.Y + lava.Size.Y * 0.5
end

local function withinFlood(lava, point)
    return math.abs(point.X - lava.Position.X) <= lava.Size.X * 0.5
        and math.abs(point.Z - lava.Position.Z) <= lava.Size.Z * 0.5
end

-- Don't tell someone already above the confirmed ceiling to climb,
-- even when the decorative surge is active. These are proximity bands,
-- not invented seconds to impact; hysteresis avoids bouncing mid-jump.
function Rules.climbMode(lava, root, previous)
    if not withinFlood(lava, root) then return nil end
    local final = lava:GetAttribute("FinalSurfaceY")
    local height = root.Y - 2.5
    if not finite(final) or not finite(height) or height > final then return nil end
    local clearance = height - Rules.surfaceY(lava)
    if clearance <= (previous == "urgent" and 3.9 or 2.9) then return "urgent" end
    if clearance <= (previous and 8.5 or 7.0) then return "climb" end
    return nil
end

function Rules.ceilingY(lava)
    local final = lava:GetAttribute("FinalSurfaceY")
    if not finite(final) then return nil end
    return math.max(final, Rules.surfaceY(lava))
end

-- Selection policy for existing refuge labels, independent of geometry.
-- A four-stud incumbent bias prevents markers switching on every step.
function Rules.chooseRefuges(candidates, limit)
    table.sort(candidates, function(a, b)
        local scoreA = a.distance - (a.retained and 4 or 0)
        local scoreB = b.distance - (b.retained and 4 or 0)
        if scoreA ~= scoreB then return scoreA < scoreB end
        return a.id < b.id
    end)
    local selected = {}
    for i = 1, math.min(limit, #candidates) do selected[candidates[i].platform] = true end
    return selected
end

function Rules.aboveFinalSurface(lava, deck)
    local ceiling = Rules.ceilingY(lava)
    if not ceiling then return false end
    -- All authored tier-four markers are rectangular decks. Evaluate
    -- the lowest top corner so even a tilted deck never lies to players.
    local cf, size = deck.CFrame, deck.Size
    local bottomTopY = deck.Position.Y + cf.UpVector.Y * size.Y * 0.5
        - math.abs(cf.RightVector.Y) * size.X * 0.5
        - math.abs(cf.LookVector.Y) * size.Z * 0.5
    return bottomTopY >= ceiling + 0.35
end

return Rules
