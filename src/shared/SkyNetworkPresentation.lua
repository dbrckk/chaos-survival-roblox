-- Read-only presentation for the real shared Sky Spine switchyard.
local SkyNetwork = {}
SkyNetwork.CueSeconds = 4.5
local TOLERANCE = 0.06

local function finite(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

function SkyNetwork.cueKey(cue, roundNumber, userId, now)
    if type(cue) ~= "table" or not finite(roundNumber) or roundNumber < 1
        or roundNumber % 1 ~= 0 or cue.roundNumber ~= roundNumber
        or cue.gaps ~= 23 or not finite(cue.openedAt) or cue.openedAt <= 0
        or not finite(now) then return nil end
    local age = now - cue.openedAt
    if age < -0.15 or age >= SkyNetwork.CueSeconds then return nil end
    if cue.byBot ~= true and finite(cue.userId) and cue.userId > 0 and cue.userId == userId then
        return "SKY_NETWORK_YOU_OPENED"
    end
    return cue.byBot == true and "SKY_NETWORK_ALLY_OPENED" or "SKY_NETWORK_OPEN"
end

-- Authored same-lane gaps only. This deliberately does not extrapolate
-- through a junction turn or treat a glow/ghost bridge as walkable.
function SkyNetwork.gapKey(from, to)
    local spineA, spineB = from:GetAttribute("SkySpineStep"), to:GetAttribute("SkySpineStep")
    if from:GetAttribute("SkySpineInterchange") == true
        and to:GetAttribute("SkySpineInterchange") == true
        and finite(spineA) and finite(spineB) and spineA % 1 == 0 and spineB % 1 == 0
        and spineA >= 1 and spineB >= 1 and spineA <= 10 and spineB <= 10
        and math.abs(spineA - spineB) == 1 then
        return "SpineGapBridge" .. math.min(spineA, spineB), false
    end
    local lane = from:GetAttribute("PromenadeLane")
    local a, b = from:GetAttribute("PromenadeStep"), to:GetAttribute("PromenadeStep")
    if (lane == 1 or lane == 2) and to:GetAttribute("PromenadeLane") == lane
        and finite(a) and finite(b) and a % 1 == 0 and b % 1 == 0
        and a >= 1 and b >= 1 and a <= 8 and b <= 8 and math.abs(a - b) == 1 then
        return ("PromenadeGapBridge%d_%d"):format(lane, math.min(a,b)), true
    end
    return nil
end

function SkyNetwork.spans(a, aWidth, b, bWidth, fill, fillWidth)
    if not finite(a) or not finite(b) or not finite(fill) or not finite(aWidth)
        or not finite(bWidth) or not finite(fillWidth) or aWidth <= 0
        or bWidth <= 0 or fillWidth <= 0 then return false end
    if a > b then a, b, aWidth, bWidth = b, a, bWidth, aWidth end
    local left, right = a + aWidth * 0.5, b - bWidth * 0.5
    local gap = right - left
    return gap > 0.15 and gap <= 3.05 and fill - fillWidth * 0.5 <= left + TOLERANCE
        and fill + fillWidth * 0.5 >= right - TOLERANCE
end

local function solid(part)
    return part and part:IsA("BasePart") and part.Parent and part.Anchored
        and part.CanCollide and part.Transparency < 0.75
end

function SkyNetwork.connectedFill(arena, from, to)
    if not arena or not solid(from) or not solid(to) or from.Parent ~= to.Parent
        or from.Parent.Parent ~= arena then return nil end
    local name, alongX = SkyNetwork.gapKey(from, to)
    if not name then return nil end
    local folder = arena:FindFirstChild("SkySpineSwitchyard")
    if not folder or folder:GetAttribute("ServerAuthoritative") ~= true
        or folder:GetAttribute("SkyNetworkConnected") ~= true then return nil end
    local fill = folder:FindFirstChild(name)
    if not solid(fill) or fill.Parent ~= folder
        or fill:GetAttribute(alongX and "SkyPromenadeRescueBridge" or "SkySpineRescueBridge") ~= true then
        return nil
    end
    local top = fill.Position.Y + fill.Size.Y * 0.5
    if math.abs(from.Position.Y + from.Size.Y * 0.5 - top) > TOLERANCE
        or math.abs(to.Position.Y + to.Size.Y * 0.5 - top) > TOLERANCE then return nil end
    local crossA = alongX and from.Position.Z or from.Position.X
    local crossB = alongX and to.Position.Z or to.Position.X
    local cross = alongX and fill.Position.Z or fill.Position.X
    local crossWidth = alongX and fill.Size.Z or fill.Size.X
    if math.abs(cross - crossA) > 0.1 or math.abs(cross - crossB) > 0.1 or crossWidth < 3 then return nil end
    local covered = SkyNetwork.spans(
        alongX and from.Position.X or from.Position.Z, alongX and from.Size.X or from.Size.Z,
        alongX and to.Position.X or to.Position.Z, alongX and to.Size.X or to.Size.Z,
        alongX and fill.Position.X or fill.Position.Z, alongX and fill.Size.X or fill.Size.Z)
    return covered and fill or nil
end

return SkyNetwork
