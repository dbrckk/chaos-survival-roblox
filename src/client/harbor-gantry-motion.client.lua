-- Four ORIGINAL distant Storm Harbor cranes now operate visibly:
-- trolleys traverse their real overhead rails, actual hoist cables
-- shorten as suspended loads rise, and the ship radar sweeps the port.
-- All movement is CLIENT-ONLY on existing anchored/noncolliding Parts.
-- Never changes hazard/parkour collision, server position, or rewards.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local Motion = require(ReplicatedStorage.Shared.HarborGantryMotionRules)
local player = Players.LocalPlayer

local CRANE_NAMES = {
    "HarborGantryEastNorth",
    "HarborGantryEastSouth",
    "HarborGantryWestNorth",
    "HarborGantryWestSouth",
}
local fleet = nil
local cranes = {}
local radar = nil
local clock = 0
local lastScanAt = -math.huge
local touch = UserInputService.TouchEnabled
local moving = false

local function isDecorative(part)
    return part and part:IsA("BasePart") and part.Anchored
        and not part.CanCollide and not part.CanTouch and not part.CanQuery
end

local function recordComplete(record)
    if not record or record.reference.Parent ~= record.model then return false end
    for _, entry in ipairs(record.parts) do
        if entry.part.Parent ~= record.model or not isDecorative(entry.part) then return false end
    end
    return true
end

local function restore(record)
    if not record or not record.animated then return end
    for _, entry in ipairs(record.parts) do
        local part = entry.part
        if part.Parent == record.model and isDecorative(part) then
            part.CFrame = entry.localFrame and record.reference.CFrame * entry.localFrame or entry.frame
            if entry.role == "cable" then
                part.Size = entry.size
            end
        end
    end
    record.animated = false
    record.fade = 0
end

local function clear()
    for _, record in pairs(cranes) do restore(record) end
    restore(radar)
    table.clear(cranes)
    radar = nil
    fleet = nil
    clock = 0
end

local function capturePart(parts, part, vessel)
    if not isDecorative(part) then
        return
    end
    local role = Motion.role(part.Name, vessel)
    if role then
        parts[#parts + 1] = {
            part = part, role = role,
            frame = part.CFrame, size = part.Size,
        }
    end
end

local function captureCrane(model, index)
    if not model or not model:IsA("Model")
        or model:GetAttribute("HarborGantryScenery") ~= true
        or model:GetAttribute("CosmeticOnly") ~= true then return nil end
    local crossgirder = model:FindFirstChild("MainCrossgirder")
    if not isDecorative(crossgirder) then
        return nil
    end
    local record = {
        model = model,
        index = index,
        reference = crossgirder,
        parts = {},
        fade = 0,
        animated = false,
    }
    for _, child in ipairs(model:GetChildren()) do
        capturePart(record.parts, child, false)
    end
    local counts = {trolley = 0, cable = 0, load = 0}
    for _, entry in ipairs(record.parts) do
        counts[entry.role] += 1
        entry.localFrame = crossgirder.CFrame:ToObjectSpace(entry.frame)
    end
    return Motion.completeMovingAssembly(index, counts.trolley, counts.cable, counts.load)
        and record or nil
end

local function captureRadar(model)
    if not model or not model:IsA("Model")
        or model:GetAttribute("HarborVesselScenery") ~= true then return nil end
    local entry = {}
    capturePart(entry, model:FindFirstChild("RadarBoom"), true)
    if #entry ~= 1 then return nil end
    return {model = model, reference = entry[1].part,
        parts = entry, fade = 0, animated = false}
end

local function findFleet()
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    if not arena or arena:GetAttribute("VariantId") ~= "Harbor" then
        return nil
    end
    local decor = arena:FindFirstChild("Decor")
    return decor and decor:FindFirstChild("StormHarborGantryFleet")
end

local function refresh()
    local nextFleet = findFleet()
    if nextFleet ~= fleet then
        clear()
        fleet = nextFleet
    end
    if not fleet then return end

    -- Atomic model streaming may bring in a crane AFTER the arena root.
    -- Reacquire only missing/destroyed models, preserving captured rest
    -- poses of parts already being animated on this client.
    for index, name in ipairs(CRANE_NAMES) do
        local model = fleet:FindFirstChild(name)
        local record = cranes[index]
        if record and (record.model ~= model or not recordComplete(record)) then
            restore(record)
            cranes[index] = nil
            record = nil
        end
        if not record then
            cranes[index] = captureCrane(model, index)
        end
    end
    local vessel = fleet:FindFirstChild("HarborCargoVessel")
    if radar and (radar.model ~= vessel or not recordComplete(radar)) then
        restore(radar)
        radar = nil
    end
    if not radar then radar = captureRadar(vessel) end
end

local function applyCrane(record, time)
    record.fade = math.min(1, record.fade + 0.12)
    local drive, hoist = Motion.pose(time, record.index, record.fade)
    local frame = record.reference.CFrame
    local trolleyOffset = frame:VectorToWorldSpace(
        Vector3.new(0, 0, drive))
    local loadOffset = frame:VectorToWorldSpace(
        Vector3.new(0, hoist, drive))
    local cableOffset = frame:VectorToWorldSpace(
        Vector3.new(0, hoist * 0.5, drive))

    for _, entry in ipairs(record.parts) do
        local part = entry.part
        if isDecorative(part) and part.Parent == record.model then
            local rest = frame * entry.localFrame
            if entry.role == "trolley" then
                part.CFrame = CFrame.new(trolleyOffset) * rest
            elseif entry.role == "cable" then
                part.CFrame = CFrame.new(cableOffset) * rest
                part.Size = Vector3.new(
                    entry.size.X, math.max(7, entry.size.Y - hoist),
                    entry.size.Z)
            else
                part.CFrame = CFrame.new(loadOffset) * rest
            end
        end
    end
    record.animated = true
end

local function applyRadar(record, time)
    local entry = record.parts[1]
    if not entry or not isDecorative(entry.part) then return end
    record.fade = math.min(1, record.fade + 0.12)
    entry.part.CFrame = entry.frame
        * CFrame.Angles(0, Motion.radarAngle(time, record.fade), 0)
    record.animated = true
end

local function viewScore(record, camera, range)
    if not recordComplete(record) or record.reference.LocalTransparencyModifier >= 0.9 then return nil end
    local position = record.reference.Position
    local screen = camera:WorldToViewportPoint(position)
    local viewport = camera.ViewportSize
    return Motion.visibilityScore(screen.X, screen.Y, screen.Z, viewport.X, viewport.Y,
        (position - camera.CFrame.Position).Magnitude, range, record.animated)
end

local function step(profile, dt)
    local camera = workspace.CurrentCamera
    if not camera or not fleet or not fleet.Parent
        or profile.Count == 0
        or player:GetAttribute("ReduceMotion") == true then
        for _, record in pairs(cranes) do restore(record) end
        restore(radar)
        return
    end

    -- Do not animate all visible native/approved geometry merely
    -- because it is close. Camera padding + retention prevents twitch
    -- when the player pans along the port skyline.
    local visible = {}
    local pressure = tonumber(player:GetAttribute("OptionalVfxPressure")) or 0
    local maxCount = touch and math.min(profile.Count, pressure >= 1 and 1 or 2) or profile.Count
    for _, record in pairs(cranes) do
        local score = viewScore(record, camera, profile.Range)
        if score then visible[#visible + 1] = {record = record, score = score} end
    end
    table.sort(visible, function(a, b)
        return a.score == b.score and a.record.index < b.record.index or a.score < b.score
    end)
    local chosen = {}
    for index = 1, math.min(maxCount, #visible) do
        chosen[visible[index].record] = true
    end

    clock += math.clamp(tonumber(dt) or 0, 0, 0.25)
    for _, record in pairs(cranes) do
        if chosen[record] then applyCrane(record, clock)
        else restore(record) end
    end
    if radar and not (touch and pressure >= 1) and viewScore(radar, camera, profile.Range) then
        applyRadar(radar, clock)
    else
        restore(radar)
    end
end

local function ensureMotion()
    if moving or not fleet then return end
    moving = true
    task.spawn(function()
        while fleet and fleet.Parent do
            local tier = VfxQuality.deviceTier(
                player:GetAttribute("VfxQualityTier"), touch).Name
            local profile = Motion.profile(tier, player:GetAttribute("ReduceMotion") == true)
            local dt = task.wait(profile.Interval)
            if os.clock() - lastScanAt > 1.8 then
                lastScanAt = os.clock()
                refresh()
            end
            if fleet then step(profile, dt) end
        end
        moving = false
        if fleet and not fleet.Parent then clear() end
    end)
end

local observedMap, addedConnection, removingConnection
local observedArena, variantConnection
local refreshQueued = false
local queueRefresh

local function bindArenaIdentity()
    local arena = observedMap and observedMap:FindFirstChild("Arena")
    if arena == observedArena then return end
    if variantConnection then variantConnection:Disconnect(); variantConnection = nil end
    observedArena = arena
    if arena then
        -- Streaming can deliver the arena identity after its descendants.
        variantConnection = arena:GetAttributeChangedSignal("VariantId"):Connect(queueRefresh)
    end
end

queueRefresh = function()
    if refreshQueued then return end
    refreshQueued = true
    task.defer(function()
        refreshQueued = false
        bindArenaIdentity()
        refresh()
        ensureMotion()
    end)
end

local function bindMap()
    local map = workspace:FindFirstChild("GeneratedMap")
    if observedMap == map then return end
    if addedConnection then addedConnection:Disconnect(); addedConnection = nil end
    if removingConnection then removingConnection:Disconnect(); removingConnection = nil end
    observedMap = map
    if map then
        addedConnection = map.DescendantAdded:Connect(function(node)
            if node.Name == "StormHarborGantryFleet" or node.Name == "Arena"
                or (fleet and node:IsDescendantOf(fleet)) then queueRefresh() end
        end)
        removingConnection = map.DescendantRemoving:Connect(function(node)
            if node == fleet or node.Name == "Arena"
                or (fleet and node:IsDescendantOf(fleet)) then queueRefresh() end
        end)
    end
    queueRefresh()
end

workspace.ChildAdded:Connect(function(child)
    if child.Name == "GeneratedMap" then bindMap() end
end)
workspace.ChildRemoved:Connect(function(child)
    if child == observedMap then bindMap() end
end)
player:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    if player:GetAttribute("ReduceMotion") == true then
        for _, record in pairs(cranes) do restore(record) end
        restore(radar)
    end
end)
bindMap()
