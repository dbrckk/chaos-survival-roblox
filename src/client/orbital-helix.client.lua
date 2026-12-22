-- Orbital Helix / directional luminous runners on nearby ramps.
-- Completely cosmetic: no server loop, no interactive collisions, no lights.
-- Streaming-safe and 0 parts on Low/ReduceMotion hardware.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local OrbitalPresentationRules = require(ReplicatedStorage.Shared.OrbitalPresentationRules)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local OrbitalRouteSignKit = require(script.Parent.OrbitalRouteSignKit)
local OrbitalRampRegistry = require(script.Parent.OrbitalRampRegistry)
local LocalizationService = game:GetService("LocalizationService")
local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local touch = UserInputService.TouchEnabled
local function tierName()
    return VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touch).Name
end

local folder = Instance.new("Folder")
folder.Name = "OrbitalHelixLocal"
folder.Parent = workspace

local currentCircuit = nil
local currentTier = nil
local currentReduced = nil
local runners = {}
local flowSensorConnections = {}
local signConnections = {}
local lastBurstAt = -math.huge
local routeSigns = {}
local flowFolder = nil
local flowConnections = {}

-- Palette cached once: the existing 8/24 glyph renderer already runs
-- often on High. Avoid allocating four new Color3 values per glyph.
local MASTER_GOLD = Color3.fromRGB(255, 246, 166)
local ACTIVE_GOLD = Color3.fromRGB(255, 215, 102)
local HELIX_MINT = Color3.fromRGB(121, 253, 209)
local HELIX_CYAN = Color3.fromRGB(95, 201, 255)

local function resolveCircuit()
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    return arena and arena:FindFirstChild("HelixCircuit")
end

-- Structural updates are event-driven: drawing animated glyphs must
-- not enumerate + sort the entire circuit every 75ms on a mobile phone.
local rampRegistry = OrbitalRampRegistry.new(OrbitalRouteSignKit)

local function flowBurst(sensor, mastery, pulseAward)
    if not sensor or not sensor.Parent or player:GetAttribute("ReduceMotion") == true then
        return
    end
    local tier = tierName()
    if tier == "Low" then return end
    local camera = workspace.CurrentCamera
    if not camera or (sensor.Position - camera.CFrame.Position).Magnitude > (touch and 66 or 100) then
        return
    end

    local now = os.clock()
    if now - lastBurstAt < 0.42 then return end
    lastBurstAt = now
    local count = touch and (mastery == 3 and 5 or 4)
        or (tier == "High" and (mastery == 3 and 12 or 8) or (mastery == 3 and 7 or 5))
    local origin = sensor.Position - Vector3.new(0, 1.6, 0)
    for index = 1, count do
        local angle = (index - 1) * math.pi * 2 / count
        local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
        local tangent = Vector3.new(-radial.Z, 0, radial.X)
        local inner = origin + radial * 1.5
        local outer = origin + radial * 3.5
        local piece = Instance.new("Part")
        piece.Name = "HelixFlowCelebrationFacet"
        piece.Size = Vector3.new(0.13, 0.075, 1.1)
        piece.CFrame = CFrame.lookAt(inner, inner + tangent)
        piece.Color = pulseAward
            and (index % 2 == 0 and Color3.fromRGB(255, 210, 112)
                or Color3.fromRGB(255, 241, 164))
            or (mastery == 3
                and (index % 2 == 0 and Color3.fromRGB(255, 210, 112)
                    or Color3.fromRGB(166, 252, 230))
                or (index % 2 == 0 and Color3.fromRGB(115, 255, 187)
                    or Color3.fromRGB(77, 201, 252)))
        piece.Material = Enum.Material.Neon
        piece.Transparency = 0.24
        piece.Anchored = true
        piece.CanCollide = false
        piece.CanTouch = false
        piece.CanQuery = false
        piece.CastShadow = false
        piece.Parent = folder
        TweenService:Create(piece,
            TweenInfo.new(0.42, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
            {
                CFrame = CFrame.lookAt(outer, outer + tangent),
                Size = Vector3.new(0.10, 0.06, 1.65),
                Transparency = 1,
            }
        ):Play()
        Debris:AddItem(piece, 0.52)
    end

    if mastery >= 2 then
        -- Tiny 3D-world celebration, not a HUD obstruction; spectators can
        -- recognize the skill chain even if they aren't the scoring player.
        local banner = Instance.new("BillboardGui")
        banner.Name = "HelixMasteryBanner"
        banner.Adornee = sensor
        banner.StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0)
        banner.Size = UDim2.fromOffset(175, 34)
        banner.MaxDistance = 75
        banner.AlwaysOnTop = false
        banner.Parent = folder

        local title = Instance.new("TextLabel")
        title.Name = "MasteryTitle"
        title.Size = UDim2.fromScale(1, 1)
        title.BackgroundColor3 = Color3.fromRGB(11, 24, 36)
        title.BackgroundTransparency = 0.18
        title.BorderSizePixel = 0
        title.Font = Enum.Font.GothamBlack
        title.TextScaled = true
        title.TextColor3 = mastery == 3 and Color3.fromRGB(255, 225, 133)
            or Color3.fromRGB(154, 255, 213)
        title.Text = CoreLocalization.text(localeId,
            mastery == 3 and "HELIX_WORLD_MASTER" or "HELIX_WORLD_CHAIN")
        title.Parent = banner
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = title
        Debris:AddItem(banner, 1.15)
    end
end

local function removeFlowSensor(sensor)
    local connection = flowSensorConnections[sensor]
    if connection then connection:Disconnect(); flowSensorConnections[sensor] = nil end
end

local function bindFlowCircuit()
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    local mechanics = arena and arena:FindFirstChild("Mechanics")
    local current = mechanics and mechanics:FindFirstChild("HelixFlow")
    if flowFolder == current then return end
    for _, connection in ipairs(flowConnections) do connection:Disconnect() end
    for sensor in pairs(flowSensorConnections) do removeFlowSensor(sensor) end
    table.clear(flowConnections)
    flowFolder = current
    if not current then return end

    local function observeSensor(sensor)
        if not sensor:IsA("BasePart") or flowSensorConnections[sensor] then return end
        local lastStamp = sensor:GetAttribute("HelixFlowVisual")
        flowSensorConnections[sensor] = sensor:GetAttributeChangedSignal("HelixFlowVisual"):Connect(function()
            if sensor.Parent ~= flowFolder or flowFolder ~= current
                or not sensor:IsDescendantOf(workspace) then return end
            local stamp = sensor:GetAttribute("HelixFlowVisual")
            if stamp == lastStamp then return end
            lastStamp = stamp
            local mastery, pulseAward = OrbitalPresentationRules.readFlow(stamp, workspace:GetServerTimeNow())
            if mastery then flowBurst(sensor, mastery, pulseAward) end
        end)
    end
    table.insert(flowConnections, current.ChildAdded:Connect(observeSensor))
    table.insert(flowConnections, current.ChildRemoved:Connect(removeFlowSensor))
    for _, sensor in ipairs(current:GetChildren()) do observeSensor(sensor) end
end

local function reset()
    for _, connection in ipairs(signConnections) do connection:Disconnect() end
    table.clear(signConnections)
    for _, sign in ipairs(routeSigns) do sign:Destroy() end
    table.clear(routeSigns)
    folder:ClearAllChildren()
    table.clear(runners)
end

local function safeRamp(ramp)
    return currentCircuit ~= nil and ramp.Parent == currentCircuit and ramp.CanCollide and ramp.Transparency < 0.75
end

local function createRunner(ramp, index, lane, tier, count)
    local part = Instance.new("Part")
    part.Name = "HelixMotionGlyph"
    part.Size = tier == "High"
        and Vector3.new(1.05, 0.075, 0.27)
        or Vector3.new(0.72, 0.07, 0.24)
    part.Material = Enum.Material.Neon
    part.Color = lane % 2 == 0
        and Color3.fromRGB(121, 253, 209)
        or Color3.fromRGB(95, 201, 255)
    part.Transparency = tier == "High" and 0.24 or 0.40
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.Parent = folder
    return {Part = part, Lane = lane, Index = index, Count = count}
end

local function rebuild(circuit, tier, reduced, access)
    reset()
    currentCircuit = circuit
    currentTier = tier
    currentReduced = reduced
    -- Motion-free wayfinding belongs on real traversable ramps and stays
    -- legible on Low/ReduceMotion. A SurfaceGui follows shrinking/rotation
    -- automatically: unlike a Neon 3D part it costs no per-frame transform.
    for _, ramp in ipairs(access) do
        -- Roblox renders SurfaceGui reliably when it is parented to the
        -- adorned BasePart. Maintain explicit ownership to destroy local
        -- signs on quality changes and streamed arena replacement.
        local sign = OrbitalRouteSignKit.create(ramp, ramp, tier, localeId)
        if sign then
            local function sync()
                sign.Enabled = safeRamp(ramp)
            end
            sync()
            table.insert(routeSigns, sign)
            table.insert(signConnections, ramp:GetPropertyChangedSignal("CanCollide"):Connect(sync))
            table.insert(signConnections, ramp:GetPropertyChangedSignal("Transparency"):Connect(sync))
        end
    end
end

local function updateResidency(ramps, tier, reduced)
    local maxRamps, perRamp = OrbitalPresentationRules.budget(tier, touch)
    local camera = workspace.CurrentCamera
    local candidates, keep = {}, {}
    if camera and not reduced and maxRamps > 0 then
        local position = camera.CFrame.Position
        for index, ramp in ipairs(ramps) do
            if safeRamp(ramp) then
                local delta = position - ramp.Position
                local score = OrbitalPresentationRules.residencyScore(delta:Dot(delta), runners[ramp] ~= nil, touch)
                if score then
                    candidates[#candidates + 1] = {ramp = ramp, index = index, score = score}
                end
            end
        end
        table.sort(candidates, function(a, b)
            return a.score == b.score and a.index < b.index or a.score < b.score
        end)
        for index = 1, math.min(maxRamps, #candidates) do
            keep[candidates[index].ramp] = candidates[index]
        end
    end
    for ramp, group in pairs(runners) do
        if not keep[ramp] then
            for _, runner in ipairs(group) do runner.Part:Destroy() end
            runners[ramp] = nil
        end
    end
    for ramp, entry in pairs(keep) do
        if not runners[ramp] then
            local group = {}
            for lane = 1, perRamp do
                group[lane] = createRunner(ramp, entry.index, lane, tier, perRamp)
            end
            runners[ramp] = group
        end
    end
end

local function draw(time)
    -- Only genuine active pulse ramps can spend Orbit Master charge.
    -- Recolor the existing moving 3D glyphs, never paint an uncharged
    -- ramp as powered or imply an unsafe shortcut across open air.
    local masterReady = player:GetAttribute("RoundHelixMasterPulseReady") == true
        and player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
    for ramp, group in pairs(runners) do
        local visible = safeRamp(ramp)
        for _, runner in ipairs(group) do
            if not visible then runner.Part.Transparency = 1; continue end
            local count = runner.Count
            local t = (time * 0.44 + ((runner.Lane - 1) / count)
                + runner.Index * 0.037) % 1
            -- Local -Z is the inner-ring direction of each inclined ramp.
            local z = (0.5 - t) * (ramp.Size.Z - 1.8)
            local x = count == 1 and 0
                or (runner.Lane - 2) * (ramp.Size.X * 0.26)
            runner.Part.CFrame = ramp.CFrame * CFrame.new(
                x, ramp.Size.Y * 0.5 + 0.13, z
            )
            -- Reuse the nearby moving glyphs to signal which two
            -- routes are charged. Low/ReduceMotion see server gold rails.
            local charged = ramp:GetAttribute("HelixPulseActive") == true
            local masterLane = charged and masterReady
            local targetColor = masterLane and MASTER_GOLD
                or (charged and ACTIVE_GOLD
                    or (runner.Lane % 2 == 0
                        and HELIX_MINT or HELIX_CYAN))
            if runner.Part.Color ~= targetColor then
                runner.Part.Color = targetColor
            end
            runner.Part.Transparency = masterLane and 0.045
                or (charged and 0.12
                    or (currentTier == "High" and 0.24 or 0.40))
        end
    end
end

task.spawn(function()
    local nextFlowCheck = 0
    local nextResidency = 0
    while folder.Parent do
        local circuit = resolveCircuit()
        local tier = tierName()
        local reduced = player:GetAttribute("ReduceMotion") == true
        local ramps, access, geometryChanged = rampRegistry:snapshot(circuit)
        local circuitChanged = circuit ~= currentCircuit
        if geometryChanged or circuitChanged
            or tier ~= currentTier or reduced ~= currentReduced
        then
            rebuild(circuit, tier, reduced, access)
            nextResidency = 0
        end

        local now = os.clock()
        -- The flow-sensor network can replicate after the circuit. Binding
        -- every ~0.5 seconds is sufficient; individual sensor rewards still
        -- create immediate event-driven bursts via atomic visual stamps.
        if circuitChanged or now >= nextFlowCheck then
            bindFlowCircuit()
            nextFlowCheck = now + 0.55
        end

        if now >= nextResidency then
            updateResidency(ramps, tier, reduced)
            nextResidency = now + 0.26
        end
        if next(runners) then
            draw(now)
            task.wait(not touch and tier == "High" and 0.075 or 0.14)
        else
            task.wait(circuit and 0.30 or 0.60)
        end
    end
    rampRegistry:destroy()
    for _, connection in ipairs(flowConnections) do connection:Disconnect() end
    for sensor in pairs(flowSensorConnections) do removeFlowSensor(sensor) end
end)
