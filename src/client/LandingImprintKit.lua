-- Material-aware landing imprints without a solid floor-covering cylinder.
-- Count-limited to the existing GroundContactRules budget, including Low=1.
-- Cosmetic only: no collision, raycasts, animations, sounds, lights or forces.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local LandingImprintKit = {}

local MAX_PIECES = 6

local function finite(value)
    return type(value) == "number" and value == value
        and value ~= math.huge and value ~= -math.huge
end

function LandingImprintKit.signature(style, index, total, strength)
    if not finite(index) or not finite(total) or not finite(strength)
        or index % 1 ~= 0 or total % 1 ~= 0
        or index < 1 or total < 1 or index > total or total > MAX_PIECES then
        return nil
    end
    local t = math.clamp(tonumber(strength) or 0, 0, 1)
    if style == "Timber" then
        -- Long, split splinters follow the board grain instead of
        -- scattering like dust. The first piece survives the Low budget.
        local side = index % 2 == 0 and -1 or 1
        local row = math.floor((index - 1) / 2)
        return {
            Wedge = index > 1,
            Offset = Vector3.new(side * (0.09 + row * 0.13), 0.046, -side * 0.15),
            Angle = side * (0.055 + row * 0.11),
            Size = Vector3.new(index == 1 and 0.145 or 0.105, 0.046,
                (0.78 - row * 0.19) * (0.83 + 0.17 * t)),
            Travel = Vector3.new(side * (0.08 + row * 0.07), 0.05 + row * 0.02,
                -side * (0.36 + t * 0.28)),
            Transparency = 0.24,
            Duration = 0.24 + row * 0.022,
        }
    elseif style == "Ceramic" then
        -- Pale square chips and a thin diamond contact, not glass frost.
        local angle = math.pi / 4 + ((index - 1) / total) * 2 * math.pi
        local x, z = math.cos(angle), math.sin(angle)
        local width = index == 1 and 0.29 or (0.17 + index % 2 * 0.07)
        return {
            Wedge = false,
            Offset = Vector3.new(x * 0.30, 0.046, z * 0.30),
            Angle = angle,
            Size = Vector3.new(width, 0.042, width * 1.21),
            Travel = Vector3.new(x * (0.28 + t * 0.22), 0.04, z * (0.28 + t * 0.22)),
            Transparency = 0.17,
            Duration = 0.26 + index % 3 * 0.023,
        }
    end
    local crystal = style == "Crystal"
    local mineral = style == "Mineral"
    local mechanical = style == "Mechanical"
    local angle = ((index - 1) / total) * math.pi * 2
        + (crystal and 0.34 or (mineral and 0.20
            or (mechanical and 0.04 or 0.11)))
    local radius = index == 1 and 0.20 or (crystal and 0.32 or 0.36) + 0.10 * t
    local width = index == 1 and 0.11 or (crystal and 0.085
        or (mechanical and 0.16 or (mineral and 0.12 or 0.10)))
    local length = index == 1 and 0.78 or (
        (crystal and 0.69 or (mechanical and 0.58
            or (mineral and 0.52 or 0.65))) * (0.72 + 0.28 * t))
    -- Frost splinters curl outwards; rock chips eject radially. The
    -- resulting distinct 3D silhouettes reuse the exact same part count.
    local travel = crystal
        and Vector3.new(math.cos(angle) * (0.28 + 0.20 * t)
            - math.sin(angle) * 0.23, 0.06,
            math.sin(angle) * (0.28 + 0.20 * t)
            + math.cos(angle) * 0.23)
        or Vector3.new(math.cos(angle) * (0.40 + 0.50 * t),
            0.05 + 0.09 * t, math.sin(angle) * (0.40 + 0.50 * t))
    return {
        Wedge = (mineral or crystal) and index > 1,
        Offset = Vector3.new(math.cos(angle) * radius, 0.045,
            math.sin(angle) * radius),
        Angle = angle,
        Size = Vector3.new(width, 0.045, length),
        Travel = travel,
        Transparency = crystal and 0.43 or (mechanical and 0.30
            or (mineral and 0.28 or 0.46)),
        Duration = (crystal and 0.30 or 0.23) + (index % 3) * 0.04,
    }
end

function LandingImprintKit.build(parent, surfaceFrame, color,
        style, material, count, strength, reduced, clearanceScale, heavy)
    local pieces = {}
    if not parent or typeof(surfaceFrame) ~= "CFrame"
        or typeof(color) ~= "Color3" or typeof(material) ~= "EnumItem"
        or not finite(count) or count < 1 or count > MAX_PIECES
        or count % 1 ~= 0 or not finite(strength)
        or material.EnumType ~= Enum.Material then
        return pieces
    end
    local scale = finite(clearanceScale) and math.clamp(clearanceScale, 0.24, 1) or 1
    local horizontal = Vector3.new(scale, 1, scale)
    local durationScale = reduced and 0.67 or 1
    for i = 1, count do
        local design = LandingImprintKit.signature(style, i, count, strength)
        -- A hard impact compresses wider at the point of contact and
        -- lifts the existing outer chips. Never push fragments farther
        -- horizontally on narrow platforms or add extra pieces.
        if heavy == true and not reduced then
            local impact = math.clamp(strength, 0, 1)
            if i == 1 then
                design.Size = Vector3.new(design.Size.X * (1.45 + 0.35 * impact),
                    design.Size.Y, design.Size.Z)
            else
                design.Travel += Vector3.new(0, 0.08 + 0.13 * impact, 0)
            end
            design.Transparency = math.max(0.13, design.Transparency - 0.09)
        end
        local part = Instance.new(design.Wedge and "WedgePart" or "Part")
        part.Name = "CharacterLanding" .. tostring(style or "Neutral")
            .. (i == 1 and "Contact" or "Shard") .. i
        part.Size = design.Size * horizontal
        part.CFrame = surfaceFrame * CFrame.new(design.Offset * horizontal)
            * CFrame.Angles(0, design.Angle, 0)
        part.Material = style == "Crystal" and Enum.Material.Glass
            or (style == "Mechanical" and Enum.Material.Metal or material)
        part.Color = color
        part.Transparency = design.Transparency
        part.Anchored = true
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.CastShadow = false
        part:SetAttribute("ChaosLandingImprint", true)
        part:SetAttribute("LandingSurfaceStyle", tostring(style or "Neutral"))
        part.Parent = parent
        table.insert(pieces, part)

        local duration = design.Duration * durationScale
        local goal = {Transparency = 1}
        if not reduced then
            goal.CFrame = surfaceFrame * CFrame.new((design.Offset + design.Travel) * horizontal)
                * CFrame.Angles(0, design.Angle, 0)
            goal.Size = Vector3.new(design.Size.X * 0.54, 0.025, design.Size.Z * 1.30) * horizontal
        end
        TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Quad,
            Enum.EasingDirection.Out), goal):Play()
        Debris:AddItem(part, duration + 0.06)
    end
    return pieces
end

return LandingImprintKit
