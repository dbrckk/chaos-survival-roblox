local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local UIResponsive = require(ReplicatedStorage.Shared.UIResponsive)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)
local PickupFeedback = require(ReplicatedStorage.Shared.PickupFeedback)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)
local Detail = require(ReplicatedStorage.Shared.ShardDetailRules)

local player = Players.LocalPlayer
local french = string.sub(string.lower(LocalizationService.RobloxLocaleId), 1, 2) == "fr"
local event = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ChaosShardCollected")

local gui = Instance.new("ScreenGui")
gui.Name = "ChaosShardFeedback"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 24
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.Name = "Reward"
label.AnchorPoint = Vector2.new(0.5, 0.5)
-- Centered above the Android control cluster; player survival actions
-- remain unobstructed during an optional pickup.
label.Position = UDim2.fromScale(0.5, 0.66)
label.Size = UDim2.fromOffset(300, 54)
label.BackgroundColor3 = UITheme.Colors.Panel
label.BackgroundTransparency = 1
label.BorderSizePixel = 0
label.Font = Enum.Font.GothamBlack
label.Text = ""
label.TextColor3 = UITheme.Colors.Cyan
label.TextStrokeTransparency = 0.65
label.TextScaled = true
label.TextWrapped = not UserInputService.TouchEnabled
label.TextTruncate = UserInputService.TouchEnabled
    and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None
label.TextTransparency = 1
label.Visible = false
label.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 14)
corner.Parent = label

local stroke = Instance.new("UIStroke")
stroke.Color = UITheme.Colors.Violet
stroke.Thickness = 1.5
stroke.Transparency = 0.35
stroke.Parent = label

local scale = Instance.new("UIScale")
scale.Scale = 0.78
scale.Parent = label

local token = 0
local touchDevice = UserInputService.TouchEnabled
local pendingReward = nil
local rewardFits = true
local toastTweens = {}
local activeBurst
local toastHiding = false

local function cancelToastTweens()
    for _, tween in ipairs(toastTweens) do tween:Cancel() end
    table.clear(toastTweens)
end

local function hideToast(releaseLane)
    token += 1
    cancelToastTweens()
    toastHiding = false
    label.Visible = false
    if releaseLane and touchDevice then MobileHudNotices.release("shard") end
end

local function clearBurst()
    if not activeBurst then return end
    for _, part in ipairs(activeBurst) do part:Destroy() end
    activeBurst = nil
end

local rewardTextLimit = UITheme.addTextConstraint(label, 12, 23)

local viewportConnection
local function updateRewardLayout()
    if not touchDevice then
        label.Position = UDim2.fromScale(0.5, 0.66)
        label.Size = UDim2.fromOffset(300, 54)
        rewardTextLimit.MaxTextSize = 23
        return
    end
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local layout = UIResponsive.mobileShardToast(viewport)
    label.Position = UDim2.fromScale(layout.centerXScale, layout.centerYScale)
    label.Size = UDim2.fromOffset(layout.width, layout.height)
    rewardTextLimit.MaxTextSize = 17
    rewardFits = layout.fits
    if not rewardFits and label.Visible then
        -- A viewport rotation can invalidate the lane while a toast is live.
        -- The gameplay reward remains authoritative on the server.
        pendingReward = nil
        hideToast(true)
    end
end

local function bindRewardCamera()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end
    local camera = workspace.CurrentCamera
    if camera then
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize")
            :Connect(updateRewardLayout)
    end
    updateRewardLayout()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindRewardCamera)
bindRewardCamera()

local function worldBurst(position, reward, source)
    if typeof(position) ~= "Vector3" or not (position.Magnitude < 1e7) then return end

    clearBurst()
    local pressure = tonumber(player:GetAttribute("OptionalVfxPressure")) or 0
    if touchDevice and (pressure >= 2 or MobileHudNotices.current() == "imminent-hazard") then
        return
    end

    local tier = VfxQuality.deviceTier(
        player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled)
    local golden = (tonumber(reward) or 1) >= 3
    local signal = source == "DistrictSignal"
    local supply = source == "DistrictCache"
    local cargo = source == "HarborCargo"
    local reduced = player:GetAttribute("ReduceMotion") == true
    local compact = reduced or tier.Name == "Low" or (touchDevice and pressure >= 1)
    -- The server source already distinguishes pickups; match that source
    -- with recognizably different shapes and color, not extra geometry.
    local primary = signal and Color3.fromRGB(255, 178, 72)
        or (supply and (golden and Color3.fromRGB(255, 222, 110)
            or Color3.fromRGB(109, 244, 193)))
        or (cargo and Color3.fromRGB(94, 226, 170))
        or (golden and Color3.fromRGB(255, 215, 75) or UITheme.Colors.Cyan)
    local secondary = signal and Color3.fromRGB(255, 107, 76)
        or (supply and (golden and Color3.fromRGB(240, 162, 75)
            or Color3.fromRGB(75, 193, 229)))
        or (cargo and Color3.fromRGB(82, 188, 227))
        or (golden and Color3.fromRGB(255, 145, 45) or UITheme.Colors.Violet)

    local core = Instance.new("Part")
    core.Name = "ShardPickupCoreLocal"
    core.Shape = Enum.PartType.Ball
    core.Size = Vector3.new(0.8, 0.8, 0.8)
    core.Position = position
    core.Anchored = true
    core.CanCollide = false
    core.CanTouch = false
    core.CanQuery = false
    core.CastShadow = false
    core.Material = Enum.Material.Neon
    core.Color = primary
    core.Transparency = 0.04
    core.Parent = workspace
    activeBurst = {core}
    Debris:AddItem(core, 0.40)
    if compact then
        -- A brief stationary glint: no expanding ring, light or motes.
        TweenService:Create(core, TweenInfo.new(0.20), {Transparency = 1}):Play()
        return
    end

    local ring = Instance.new("Part")
    ring.Name = "ShardPickupRingLocal"
    ring.Shape = Enum.PartType.Cylinder
    ring.Size = Vector3.new(0.10, 1.2, 1.2)
    -- Live signals project a vertical radio-wave ring; supply crates and
    -- collectible shards retain their familiar horizontal pickup rings.
    ring.CFrame = CFrame.new(position) * (signal
        and CFrame.Angles(0, math.rad(45), 0)
        or CFrame.Angles(0, 0, math.rad(90)))
    ring.Anchored = true
    ring.CanCollide = false
    ring.CanTouch = false
    ring.CanQuery = false
    ring.CastShadow = false
    ring.Material = Enum.Material.Neon
    ring.Color = secondary
    ring.Transparency = 0.16
    ring.Parent = workspace
    table.insert(activeBurst, ring)

    TweenService:Create(
        core,
        TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {
            Size = (signal or supply or cargo) and Vector3.new(5.2, 5.2, 5.2)
                or (golden and Vector3.new(5.6, 5.6, 5.6) or Vector3.new(4.2, 4.2, 4.2)),
            Transparency = 1,
        }
    ):Play()

    TweenService:Create(
        ring,
        TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {
            Size = (signal or supply or cargo) and Vector3.new(0.10, 12.0, 12.0)
                or (golden and Vector3.new(0.10, 11.5, 11.5) or Vector3.new(0.10, 8.5, 8.5)),
            Transparency = 1,
        }
    ):Play()

    if tier.Name ~= "Low" and not reduced then
        local attachment = Instance.new("Attachment")
        attachment.Parent = core

        local emitter = Instance.new("ParticleEmitter")
        emitter.Name = "ShardPickupMotes"
        emitter.Rate = 0
        emitter.Lifetime = NumberRange.new(0.28, 0.48)
        emitter.Speed = NumberRange.new(3.5, 7.5)
        emitter.SpreadAngle = Vector2.new(180, 180)
        emitter.LightEmission = 1
        emitter.Color = ColorSequence.new(primary, secondary)
        emitter.Size = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.22),
            NumberSequenceKeypoint.new(1, 0),
        })
        emitter.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.05),
            NumberSequenceKeypoint.new(1, 1),
        })
        emitter.Parent = attachment
        emitter:Emit(VfxQuality.particleCount(tier.Name, golden and 28 or 18, golden and 10 or 7))
    end

    if tier.Name == "High" and not reduced then
        local light = Instance.new("PointLight")
        light.Color = primary
        light.Brightness = golden and 2.6 or 1.8
        light.Range = golden and 14 or 10
        light.Shadows = false
        light.Parent = core
        TweenService:Create(light, TweenInfo.new(0.22), {Brightness = 0}):Play()
    end

    Debris:AddItem(ring, 0.40)
end



local phase, currentRound = "waiting", nil
local function eligible(payload)
    return PickupFeedback.accepts(payload, phase, currentRound,
        player:GetAttribute("RoundParticipant") == true
            and player:GetAttribute("RoundEliminated") ~= true)
end

local function clearPickupNotice()
    pendingReward = nil
    hideToast(true)
    clearBurst()
end

local function tweenToast(target, info, properties)
    local tween = TweenService:Create(target, info, properties)
    table.insert(toastTweens, tween)
    tween:Play()
end

local function show(pending)
    if pendingReward ~= pending then return end
    local payload = pending.payload
    if os.clock() > pending.deadline or not eligible(payload) or not rewardFits then
        pendingReward = nil
        return
    end
    if touchDevice and not MobileHudNotices.claim("shard", 10) then
        return -- keep the same deadline; retrying never extends it
    end
    pendingReward = nil
    token += 1
    local current = token
    cancelToastTweens()
    toastHiding = false
    local reward, total, goldenFlag, source = payload.reward, payload.total, payload.golden, payload.source

    local golden = goldenFlag == true or (tonumber(reward) or 1) >= 3
    local shardTotal = math.max(1, math.floor(tonumber(total) or 1))
    label.Text = PickupFeedback.text(payload, french)
    label.TextColor3 = source == "DistrictSignal"
        and Color3.fromRGB(255, 199, 113)
        or (source == "DistrictCache"
            and (golden and Color3.fromRGB(255, 225, 105)
                or Color3.fromRGB(135, 244, 199)))
        or (source == "HarborCargo"
            and Color3.fromRGB(126, 255, 194))
        or (golden and Color3.fromRGB(255, 225, 105) or UITheme.Colors.Cyan)
    stroke.Color = source == "DistrictSignal"
        and Color3.fromRGB(255, 135, 90)
        or (source == "DistrictCache"
            and Color3.fromRGB(119, 218, 181))
        or (source == "HarborCargo"
            and Color3.fromRGB(61, 174, 155))
        or (golden and Color3.fromRGB(255, 165, 55) or UITheme.Colors.Violet)
    label.Visible = true
    local reduced = player:GetAttribute("ReduceMotion") == true
    label.TextTransparency = reduced and 0 or 1
    label.BackgroundTransparency = reduced and 0.12 or 1
    scale.Scale = reduced and 1 or 0.78

    if not reduced then
        tweenToast(label, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {TextTransparency = 0, BackgroundTransparency = 0.12})
        tweenToast(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            {Scale = 1})
    end

    local holdSeconds = (source == "DistrictSignal"
        or source == "DistrictCache" or source == "HarborCargo")
        and 1.50 or ((not golden and shardTotal == 1) and 1.65 or 1.05)
    task.delay(holdSeconds, function()
        if current ~= token then return end
        if player:GetAttribute("ReduceMotion") == true then
            hideToast(true)
            return
        end
        cancelToastTweens()
        toastHiding = true
        tweenToast(label, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            {TextTransparency = 1, BackgroundTransparency = 1})
        tweenToast(scale, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            {Scale = 0.9})
        task.wait(0.23)
        if current == token then hideToast(true) end
    end)
end

if touchDevice then
    MobileHudNotices.Changed:Connect(function()
        local owner = MobileHudNotices.current()
        if owner == "imminent-hazard" then clearBurst() end
        if owner ~= nil and owner ~= "shard" and label.Visible then
            hideToast(false)
        elseif owner == nil and pendingReward then
            -- Read the record again before showing it. A new pickup or
            -- phase change can supersede this deferred release callback.
            task.defer(show, pendingReward)
        end
    end)
end

player:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    if player:GetAttribute("ReduceMotion") ~= true then return end
    clearBurst()
    if toastHiding then
        hideToast(true)
    elseif label.Visible then
        cancelToastTweens()
        label.TextTransparency, label.BackgroundTransparency, scale.Scale = 0, 0.12, 1
    end
end)

player:GetAttributeChangedSignal("OptionalVfxPressure"):Connect(function()
    if touchDevice and (tonumber(player:GetAttribute("OptionalVfxPressure")) or 0) >= 1 then
        clearBurst()
    end
end)

ReplicatedStorage.Remotes.RoundState.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local nextRound = tonumber(state.roundNumber)
    if nextRound and currentRound and nextRound < currentRound then return end
    local changed = phase ~= state.phase or currentRound ~= nextRound
    phase, currentRound = state.phase, nextRound
    if changed then clearPickupNotice() end
end))
player:GetAttributeChangedSignal("RoundEliminated"):Connect(function()
    if player:GetAttribute("RoundEliminated") == true then clearPickupNotice() end
end)

player:GetAttributeChangedSignal("RoundParticipant"):Connect(function()
    if player:GetAttribute("RoundParticipant") ~= true then clearPickupNotice() end
end)

event.OnClientEvent:Connect(function(payload)
    if not eligible(payload) then return end
    local reward = math.clamp(math.floor(tonumber(payload.reward) or 1), 1, 100)
    pendingReward = {deadline = os.clock() + 2.5, payload = payload}
    show(pendingReward)
    worldBurst(payload.position, reward, payload.source)
end)


-- Only real round pickups own detail records. Distant/native bodies and
-- labels remain readable even when no optional meshes or lights are present.
local SHARD_TAG = "ChaosRoundShard"
local shards, mounted = {}, {}
local touch = UserInputService.TouchEnabled
local running, dirty = false, true

local function appearance(shard, record, tier, enabled, reduced)
    local labelGui = shard:FindFirstChild("ShardLabel")
    local caption = labelGui and labelGui:FindFirstChildOfClass("TextLabel")
    local reward = shard:GetAttribute("ChaosShardReward")
    local golden = shard:GetAttribute("ChaosShardGolden") == true
    local cargo = shard:GetAttribute("ChaosShardCargo") == true
    record.valuable = golden or cargo
    if caption and type(reward) == "number" then
        local copy = Detail.copy(reward, golden, cargo, french)
        if caption.Text ~= copy then caption.Text = copy end
    end
    local glow = shard:FindFirstChild("ShardGlow")
    if glow and glow:IsA("PointLight") then
        local on = enabled and not reduced
        if glow.Enabled ~= on then glow.Enabled = on end
        local brightness = enabled and (golden and 1.65 or 1.05) or 0
        if glow.Brightness ~= brightness then glow.Brightness = brightness end
        local range = golden and 12 or 8
        if glow.Range ~= range then glow.Range = range end
    end
    local attachment = shard:FindFirstChild("ShardVfx")
    local motes = attachment and attachment:FindFirstChild("ShardMotes")
    if motes and motes:IsA("ParticleEmitter") then
        local rate = if enabled and not reduced then (tier == "High" and not touch and 6 or 3) else 0
        if motes.Rate ~= rate then motes.Rate = rate end
        if motes.Enabled ~= (rate > 0) then motes.Enabled = rate > 0 end
    end
    local sparkles = shard:FindFirstChild("GoldenShardSparkles")
    if sparkles and sparkles:IsA("Sparkles") then
        local on = enabled and not reduced and not touch and tier == "High"
        if sparkles.Enabled ~= on then sparkles.Enabled = on end
    end
end

local function removeDetail(shard)
    local bundle = mounted[shard]
    if not bundle then return end
    mounted[shard] = nil
    bundle.folder:Destroy()
end

local function orientation(part, shard, i, time, valuable)
    local angle = time * (valuable and 1.45 or 1.15) + math.rad((i - 1) * 60)
    part.CFrame = shard.CFrame * CFrame.Angles(0, angle, math.rad(22))
end

local function mountDetail(shard, record, count)
    local folder = Instance.new("Folder")
    folder.Name = "LocalShardPolish"
    local facets = {}
    local contrast = record.valuable and shard.Color:Lerp(Color3.new(1, 1, 1), 0.52)
        or Color3.fromRGB(209, 157, 255)
    local highlight = Instance.new("Highlight")
    highlight.Name = "ShardHighlight"
    highlight.Adornee = shard
    highlight.FillColor = shard.Color
    highlight.FillTransparency = 0.66
    highlight.OutlineColor = contrast
    highlight.OutlineTransparency = 0.19
    highlight.DepthMode = Enum.HighlightDepthMode.Occluded
    highlight.Parent = folder
    for i = 1, count do
        local part = Instance.new("Part")
        part.Name = "ShardFacet" .. i
        part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
        part.CastShadow = false
        part.Material = Enum.Material.Neon
        part.Color = i % 2 == 0 and contrast or shard.Color
        part.Size = Vector3.new(0.25, 2.15, 0.52)
        part.Transparency = 0.27
        orientation(part, shard, i, os.clock(), record.valuable)
        part.Parent = folder
        facets[i] = part
    end
    folder.Parent = shard
    mounted[shard] = {folder = folder, facets = facets}
end

local function readQuality()
    local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touch).Name
    local reduced = player:GetAttribute("ReduceMotion") == true
    local pressure = tonumber(player:GetAttribute("OptionalVfxPressure")) or 0
    return tier, reduced, pressure
end

local function reconcile()
    local tier, reduced, pressure = readQuality()
    local budget, perShard = Detail.profile(tier, touch, reduced, pressure)
    local camera = workspace.CurrentCamera
    local candidates, keep = {}, {}
    if camera and budget > 0 then
        local point = camera.CFrame.Position
        for shard, record in pairs(shards) do
            if shard.Parent and shard:GetAttribute("ChaosShard") == true then
                local delta = shard.Position - point
                local score = Detail.score(delta:Dot(delta), mounted[shard] ~= nil, record.valuable, touch)
                if score then
                    candidates[#candidates + 1] = {shard = shard, score = score}
                end
            end
        end
        table.sort(candidates, function(a, b)
            return a.score == b.score and a.shard.Name < b.shard.Name or a.score < b.score
        end)
        for i = 1, math.min(budget, #candidates) do keep[candidates[i].shard] = true end
    end
    for shard, bundle in pairs(mounted) do
        if not keep[shard] or #bundle.facets ~= perShard or bundle.folder.Parent ~= shard then
            removeDetail(shard)
        end
    end
    for shard, record in pairs(shards) do
        if keep[shard] and not mounted[shard] then mountDetail(shard, record, perShard) end
        appearance(shard, record, tier, mounted[shard] ~= nil, reduced)
    end
end

local function canAnimate()
    local tier, reduced, pressure = readQuality()
    return Detail.profile(tier, touch, reduced, pressure) > 0
end

local function ensureLoop()
    if running or next(shards) == nil or not canAnimate() then return end
    running = true
    task.spawn(function()
        local nextSelection = 0
        while next(shards) and canAnimate() do
            local now = os.clock()
            if dirty or now >= nextSelection then
                dirty = false
                reconcile()
                nextSelection = now + 0.24
            end
            for shard, bundle in pairs(mounted) do
                local record = shards[shard]
                if record and shard.Parent then
                    for i, facet in ipairs(bundle.facets) do orientation(facet, shard, i, now, record.valuable) end
                end
            end
            local interval = next(mounted) and (touch and 0.10 or 0.055) or 0.24
            task.wait(interval)
        end
        running = false
    end)
end

local function unbind(shard)
    local record = shards[shard]
    if not record then return end
    shards[shard] = nil
    for _, c in ipairs(record.connections) do c:Disconnect() end
    removeDetail(shard)
    appearance(shard, record, "Low", false, true)
end

local function bind(shard)
    if shards[shard] or not shard:IsA("BasePart") or not shard:IsDescendantOf(workspace) then return end
    local record = {connections = {}, valuable = false}
    shards[shard] = record
    local function retune()
        if shards[shard] ~= record then return end
        local tier, reduced = readQuality()
        appearance(shard, record, tier, mounted[shard] ~= nil, reduced)
        dirty = true
    end
    for _, attr in ipairs({"ChaosShard", "ChaosShardReward", "ChaosShardGolden", "ChaosShardCargo"}) do
        table.insert(record.connections, shard:GetAttributeChangedSignal(attr):Connect(retune))
    end
    table.insert(record.connections, shard.DescendantAdded:Connect(function(instance)
        local name = instance.Name
        if name == "ShardLabel" or name == "ShardGlow" or name == "ShardMotes"
            or name == "GoldenShardSparkles" or instance:IsA("TextLabel") then retune() end
    end))
    retune()
    ensureLoop()
end

CollectionService:GetInstanceAddedSignal(SHARD_TAG):Connect(bind)
CollectionService:GetInstanceRemovedSignal(SHARD_TAG):Connect(function(shard)
    unbind(shard)
    if shard:IsDescendantOf(workspace) and CollectionService:HasTag(shard, SHARD_TAG) then bind(shard) end
end)
for _, shard in ipairs(CollectionService:GetTagged(SHARD_TAG)) do bind(shard) end

for _, attr in ipairs({"VfxQualityTier", "ReduceMotion", "OptionalVfxPressure"}) do
    player:GetAttributeChangedSignal(attr):Connect(function()
        dirty = true
        reconcile()
        ensureLoop()
    end)
end
