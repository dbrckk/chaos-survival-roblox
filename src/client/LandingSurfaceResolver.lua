-- Resolve presentation from a verified physical contact without making
-- cosmetic MeshParts queryable. One named native owner lookup, no scans.
local Resolver = {}

local function covers(part, position)
    local p = part.CFrame:PointToObjectSpace(position)
    return math.abs(p.X) <= part.Size.X * 0.5
        and math.abs(p.Z) <= part.Size.Z * 0.5
end

function Resolver.clearance(width, depth, x, z)
    local edge = math.min(width * 0.5 - math.abs(x), depth * 0.5 - math.abs(z))
    return math.clamp((edge - 0.035) / 1.95, 0, 1)
end

-- Same 6x6 index and 9-stud native border as ArenaGroundArchitecture.
-- Convert through the original footprint because Shrinking Arena scales
-- the tiles along with the actual base. No descendant enumeration.
function Resolver.groundIndex(width, depth, localX, localZ, currentWidth, currentDepth)
    if type(width) ~= "number" or type(depth) ~= "number"
        or width < 160 or depth < 160 or currentWidth <= 0 or currentDepth <= 0
    then return nil end
    local x, z = localX * width / currentWidth, localZ * depth / currentDepth
    local ix = math.floor((x / (width - 18) + 0.5) * 6)
    local iz = math.floor((z / (depth - 18) + 0.5) * 6)
    if ix < 0 or ix >= 6 or iz < 0 or iz >= 6 then return nil end
    return ix * 6 + iz + 1
end

local function overlay(part, position, normal)
    if not part or not part:IsA("BasePart") or part.CanCollide
        or part.CanQuery or part.Transparency >= 0.75
        or part.CFrame.UpVector:Dot(normal) <= 0.99 or not covers(part, position)
    then return nil end
    local top = part.Position + part.CFrame.UpVector * (part.Size.Y * 0.5)
    local rise = (top - position):Dot(normal)
    return rise >= 0 and rise <= 0.22 and rise or nil
end

function Resolver.resolve(arena, carrier, position, normal, material)
    if not carrier or not carrier:IsA("BasePart") or not carrier.CanCollide
        or carrier.Transparency >= 0.75 or normal.Y < 0.56 then return nil end

    local phase = carrier:GetAttribute("CollapsePhase")
    local shutter = carrier:GetAttribute("BridgeShutterPhase")
    if phase == "Warning" or phase == "Gone" or
        (shutter ~= nil and shutter ~= "Idle") then return nil end

    local visualMaterial, color = material, carrier.Color
    local offset, fit = 0.04, 1
    local platforms = arena and arena:FindFirstChild("Platforms")
    local decor = arena and arena:FindFirstChild("Decor")
    local onPlatform = carrier.Parent == platforms and platforms ~= nil
    local onBase = arena ~= nil and carrier.Parent == arena and carrier.Name == "Base"
    -- Restrict edge scaling to slab owners. A ramp or other collider
    -- keeps its actual contact frame.
    local point = (onPlatform or onBase) and carrier.CFrame:PointToObjectSpace(position)
    if point then
        fit = Resolver.clearance(carrier.Size.X, carrier.Size.Z, point.X, point.Z)
        if fit < 0.24 then return nil end
    end

    local skin, rise, relief = nil, nil, 0
    if onPlatform and decor then
        local index = carrier.Name:match("^Platform(%d+)$")
            or carrier.Name:match("^Skybridge(%d+)$")
        local panel = index and decor:FindFirstChild("PlatformPanel" .. index)
        if panel and panel:IsA("BasePart")
            and (panel.Position - carrier.Position).Magnitude < carrier.Size.Y * 0.5 + 0.20 then
            rise = overlay(panel, position, normal)
            if rise then
                skin = panel
                -- An approved Harbor timber replacement may stand 0.032
                -- taller than its native owner; LTM is intentional there.
                if panel.Material == Enum.Material.WoodPlanks then relief = 0.032 end
            end
        end
    elseif onBase and decor and point then
        local index = Resolver.groundIndex(carrier:GetAttribute("OriginalSizeX"),
            carrier:GetAttribute("OriginalSizeZ"), point.X, point.Z,
            carrier.Size.X, carrier.Size.Z)
        local tile = index and decor:FindFirstChild("PremiumGroundModule" .. index)
        if tile and tile:GetAttribute("OriginalGroundFinish") == true then
            rise = overlay(tile, position, normal)
            if rise then
                skin = tile
                if tile:GetAttribute("LocalApproved3DGroundResident") == true then relief = 0.015 end
            end
        end
        if not skin then
            local inset = decor:FindFirstChild("ArenaDeckInset")
            rise = overlay(inset, position, normal)
            if rise then skin = inset end
        end
    end
    if skin then
        visualMaterial, color = skin.Material, skin.Color
        offset += rise + relief
    end
    return visualMaterial, color, offset, fit, carrier.CFrame.LookVector
end

return Resolver
