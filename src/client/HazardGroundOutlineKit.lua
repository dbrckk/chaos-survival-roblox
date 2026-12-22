-- A hollow, world-space warning contour replaces an opaque duplicate disc.
-- Cosmetics only: no collision, extra lights, particles or render loops.
local Kit = {}

local RIM_SCALE = 0.93
local PALETTES = {
    Meteor = {Color3.fromRGB(255, 184, 72), Color3.fromRGB(255, 227, 133)},
    Bomb = {Color3.fromRGB(255, 79, 70), Color3.fromRGB(255, 165, 102)},
}

local function addContour(canvas, name, size, color, thickness, opacity)
    local frame = Instance.new("Frame")
    frame.Name = name
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.Position = UDim2.fromScale(0.5, 0.5)
    frame.Size = UDim2.fromScale(size, size)
    frame.BackgroundTransparency = 1
    frame.BorderSizePixel = 0
    frame.Parent = canvas
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = frame
    local stroke = Instance.new("UIStroke")
    stroke.Name = name .. "Stroke"
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Color = color
    stroke.Thickness = thickness
    stroke.Transparency = opacity
    stroke.Parent = frame
    return stroke
end

-- Both warnings keep a true round boundary. Teach their silhouettes
-- with the four existing bearing slots, not by drawing a square hazard.
-- Bearings differ in shape, angle and radial placement on all tiers.
function Kit.bearing(kind, index)
    local meteor = kind == "Meteor"
    local angle = math.rad((index - 1) * 90 + (meteor and 45 or 0))
    local radius = meteor and 0.365 or 0.426
    return {
        X = 0.5 + math.cos(angle) * radius,
        Y = 0.5 + math.sin(angle) * radius,
        Width = meteor and 0.052 or 0.10,
        Height = meteor and 0.052 or 0.027,
        Rotation = meteor and 45 or math.deg(angle) + 90,
    }
end

function Kit.fillTransparency(kind, progress, pulse, reduced, contourVisible)
    local base = kind == "Meteor" and 0.69 or 0.66
    local fallback = reduced and 0.62
        or math.clamp(base - progress * 0.10 - pulse * 0.05, 0.47, 0.78)
    -- Without the contour (culling, streaming), retain the old readable
    -- warning. With it, don't stack two opaque fills over an escape path.
    return contourVisible and math.max(0.79, fallback + 0.20) or fallback
end

function Kit.recipe(kind, diameter, progress, reduced, pulse, tier)
    if not PALETTES[kind] or type(diameter) ~= "number"
        or diameter ~= diameter or diameter <= 0 or diameter == math.huge then
        return nil
    end
    local d = math.clamp(diameter, 0.1, 220)
    local alpha = reduced and 0.35
        or math.clamp(tonumber(progress) or 0, 0, 1)
    local wave = reduced and 0.5 or math.clamp(tonumber(pulse) or 0.5, 0, 1)
    return {
        -- The UI border is 93% of the carrier width. Keep its radius at
        -- the final server diameter, not the current animated disc size.
        Diameter = d / RIM_SCALE,
        OuterTransparency = reduced and 0.25
            or math.clamp(0.34 - alpha * 0.16 + wave * 0.018, 0.16, 0.36),
        InnerTransparency = reduced and 0.56
            or math.clamp(0.62 - alpha * 0.13, 0.47, 0.64),
        Thickness = tier == "Low" and 3 or (tier == "High" and 6 or 5),
        InnerVisible = tier ~= "Low",
        TicksVisible = true,
    }
end

-- Cap raster resolution rather than reduce the number or true size of
-- nearby warning rings. The sizing direction is independent of geometry.
local MAX_CANVAS = {Low = 384, Medium = 560, High = 768}
function Kit.canvasPixels(worldWidth, tier)
    if type(worldWidth) ~= "number" or worldWidth ~= worldWidth or worldWidth <= 0
        or worldWidth == math.huge then return 64 end
    return math.clamp(math.ceil(worldWidth * 32), 64, MAX_CANVAS[tier] or MAX_CANVAS.Low)
end

function Kit.create(parent, kind)
    local palette = PALETTES[kind]
    if typeof(parent) ~= "Instance" or not palette then return nil end
    local carrier = Instance.new("Part")
    carrier.Name = kind .. "WarningOutlineLocal"
    carrier.Size = Vector3.new(5.5, 0.08, 5.5)
    carrier.Anchored = true
    carrier.CanCollide = false
    carrier.CanTouch = false
    carrier.CanQuery = false
    carrier.CastShadow = false
    carrier.Transparency = 1
    carrier.Material = Enum.Material.SmoothPlastic

    local canvas = Instance.new("SurfaceGui")
    canvas.Name = "HollowImpactOutline"
    canvas.Face = Enum.NormalId.Top
    canvas.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
    canvas.CanvasSize = Vector2.new(64, 64)
    canvas.LightInfluence = 0
    canvas.AlwaysOnTop = false
    canvas.Parent = carrier

    local outer = addContour(canvas, "PrimaryHollowContour", RIM_SCALE, palette[1], 4, 0.22)
    local inner = addContour(canvas, "SecondaryHollowContour", 0.80, palette[2], 2, 0.62)
    local ticks = {}
    for index = 1, 4 do
        local bearing = Kit.bearing(kind, index)
        local tick = Instance.new("Frame")
        tick.Name = (kind == "Meteor" and "MeteorDiamond" or "BombDash") .. index
        tick.AnchorPoint = Vector2.new(0.5, 0.5)
        tick.Position = UDim2.fromScale(bearing.X, bearing.Y)
        tick.Size = UDim2.fromScale(bearing.Width, bearing.Height)
        tick.Rotation = bearing.Rotation
        tick.BackgroundColor3 = palette[2]
        tick.BackgroundTransparency = 0.13
        tick.BorderSizePixel = 0
        tick.Visible = false
        tick.Parent = canvas
        local stroke = Instance.new("UIStroke")
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Thickness = 2
        stroke.Color = Color3.fromRGB(28, 21, 28)
        stroke.Transparency = 0.16
        stroke.Parent = tick
        ticks[index] = tick
    end

    carrier.Parent = parent
    return {part = carrier, canvas = canvas, outer = outer, inner = inner, ticks = ticks}
end

-- Hollow outlines are optional local cosmetics. The server warning marker,
-- full blast diameter and the close-range escape HUD never get culled.
-- A small hysteresis band keeps distant Android GUI layers from flashing
-- on/off whenever the camera skims a distance boundary.
local DISTANCE_BUDGET = {Low = 92, Medium = 132, High = 180}

function Kit.inRange(tier, distance, wasVisible)
    if distance == nil then return true end
    if type(distance) ~= "number" or distance ~= distance
        or distance < 0 or math.abs(distance) == math.huge then
        return false
    end
    local maximum = DISTANCE_BUDGET[tier] or DISTANCE_BUDGET.Low
    return distance <= maximum + (wasVisible == true and 12 or 0)
end

function Kit.syncVisibility(visual, tier, distance)
    if not visual or not visual.canvas or not visual.canvas.Parent then
        return false
    end
    local visible = Kit.inRange(tier, distance, visual.visible)
    if visual.visible ~= visible or visual.canvas.Enabled ~= visible then
        visual.canvas.Enabled = visible
    end
    visual.visible = visible
    return visible
end

-- Keep the 3D footprint and four UI-bearing ticks in sync, but do not
-- rewrite identical geometry/colors every 30 Hz in ReduceMotion or when
-- an impact marker is stationary. Cache *recipes*, not server hitboxes.
function Kit.update(visual, worldPosition, diameter, progress, reduced, pulse, tier)
    if not visual or not visual.part or not visual.part.Parent
        or typeof(worldPosition) ~= "Vector3" then
        return
    end
    -- Reduced-motion contours are stationary. Reuse the authored silhouette
    -- until the warning moves, final radius changes, tier changes, or
    -- normal animation resumes. Visibility is owned independently by
    -- syncVisibility and is still evaluated every warning update.
    local static = visual.staticPose
    if reduced == true and static and visual.canvas and visual.canvas.Parent
        and static.position == worldPosition
        and static.diameter == diameter and static.tier == tier then
        return
    end
    local kind = string.match(visual.part.Name, "^(%a+)WarningOutlineLocal$")
    local recipe = Kit.recipe(kind, diameter, progress, reduced, pulse, tier)
    if not recipe then return end

    local newSize = Vector3.new(recipe.Diameter, 0.08, recipe.Diameter)
    if visual.lastSize ~= newSize then
        visual.part.Size = newSize
        visual.lastSize = newSize
    end
    -- Separate perfectly overlapping warning canvases in depth.
    local lift = kind == "Meteor" and 0.09 or 0.08
    local newFrame = CFrame.new(worldPosition + Vector3.new(0, lift, 0))
    if visual.lastFrame ~= newFrame then
        visual.part.CFrame = newFrame
        visual.lastFrame = newFrame
    end
    local pixels = Kit.canvasPixels(recipe.Diameter, tier)
    if visual.lastCanvasPixels ~= pixels then
        visual.canvas.CanvasSize = Vector2.new(pixels, pixels)
        visual.lastCanvasPixels = pixels
    end
    local previous = visual.lastRecipe
    if not previous or previous.Thickness ~= recipe.Thickness then
        visual.outer.Thickness = recipe.Thickness
    end
    if not previous or math.abs(previous.OuterTransparency - recipe.OuterTransparency) > 0.0001 then
        visual.outer.Transparency = recipe.OuterTransparency
    end
    if not previous or previous.InnerVisible ~= recipe.InnerVisible then
        visual.inner.Enabled = recipe.InnerVisible
    end
    if not previous or math.abs(previous.InnerTransparency - recipe.InnerTransparency) > 0.0001 then
        visual.inner.Transparency = recipe.InnerTransparency
    end
    if not previous or previous.TicksVisible ~= recipe.TicksVisible then
        for _, tick in ipairs(visual.ticks) do
            tick.Visible = recipe.TicksVisible
        end
    end
    visual.lastRecipe = recipe
    visual.staticPose = reduced == true and {
        position = worldPosition,
        diameter = diameter,
        tier = tier,
    } or nil
end

function Kit.destroy(visual)
    if visual and visual.part then visual.part:Destroy() end
end

return Kit
