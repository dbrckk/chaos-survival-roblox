local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local ResultPresentation = require(ReplicatedStorage.Shared.ResultPresentation)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local folder = Instance.new("Folder")
folder.Name = "ResultSurvivorSpotlightsLocal"
folder.Parent = workspace

local active = {}
local touchDevice = UserInputService.TouchEnabled
local lastResultRound = nil
local lastStyle = nil
local resultVisible = false

local function remove(key)
    local entry = active[key]
    if not entry then return end
    for _, instance in ipairs(entry.instances) do
        if instance.Parent then instance:Destroy() end
    end
    active[key] = nil
end

local function clear()
    for key in pairs(active) do remove(key) end
end

local function spotlightModel(key, model, labelText, localFocus, champion, style)
    local head = model and model:FindFirstChild("Head")
    local root = model and model:FindFirstChild("HumanoidRootPart")
    local humanoid = model and model:FindFirstChildOfClass("Humanoid")
    if not model or not head or not head:IsA("BasePart")
        or not root or not root:IsA("BasePart") or not humanoid
        or humanoid.Health <= 0 then
        remove(key)
        return
    end
    local previous = active[key]
    if previous and previous.model == model and previous.head == head
        and previous.root == root and previous.champion == champion
        and previous.style == style and previous.gui.Parent == folder then
        return
    end
    remove(key)

    local tier = style.tier
    local bundle = {}
    -- The frozen server champion is a distinct accomplishment, not the
    -- same green/blue survivor badge. High and Low tiers share the
    -- identical readable golden identity without extra draw calls.
    local accent = champion and Color3.fromRGB(255, 204, 95)
        or (localFocus and Color3.fromRGB(95, 215, 255)
            or Color3.fromRGB(85, 235, 165))
    local textColor = champion and Color3.fromRGB(255, 241, 200)
        or (localFocus and Color3.fromRGB(215, 248, 255)
            or Color3.fromRGB(175, 255, 205))

    local featured = champion or localFocus
    if not touchDevice or featured then
        local highlight = Instance.new("Highlight")
        highlight.Name = "ResultSurvivorHighlight"
        highlight.Adornee = model
        highlight.FillColor = accent
        highlight.FillTransparency = localFocus and 0.80 or 0.88
        highlight.OutlineColor = accent:Lerp(Color3.new(1, 1, 1), 0.52)
        highlight.OutlineTransparency = localFocus and 0.02 or 0.08
        highlight.DepthMode = Enum.HighlightDepthMode.Occluded
        highlight.Parent = model
        table.insert(bundle, highlight)
    end

    local gui = Instance.new("BillboardGui")
    gui.Name = "ResultSurvivorBadge"
    gui.Adornee = head
    gui.AlwaysOnTop = false
    gui.LightInfluence = 0
    gui.Size = touchDevice
        and UDim2.fromOffset(champion and 150 or (localFocus and 138 or 104), 27)
        or UDim2.fromOffset(champion and 192 or (localFocus and 178 or 150), 38)
    gui.StudsOffsetWorldSpace = Vector3.new(0, localFocus and 3.6 or 3.3, 0)
    gui.MaxDistance = touchDevice and (featured and 105 or 64) or 150
    gui.Parent = folder
    table.insert(bundle, gui)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundColor3 = champion and Color3.fromRGB(48, 35, 13)
        or (localFocus and Color3.fromRGB(15, 38, 52)
            or Color3.fromRGB(14, 40, 30))
    label.BackgroundTransparency = 0.12
    label.BorderSizePixel = 0
    label.Font = Enum.Font.GothamBlack
    label.Text = labelText or CoreLocalization.text(localeId, "SURVIVOR_LABEL")
    label.TextColor3 = textColor
    label.TextScaled = true
    label.TextTransparency = style.animate and 1 or 0
    label.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = label

    local stroke = Instance.new("UIStroke")
    stroke.Color = accent
    stroke.Thickness = localFocus and 1.6 or 1.2
    stroke.Transparency = localFocus and 0.12 or 0.28
    stroke.Parent = label

    if style.animate then
        TweenService:Create(label, TweenInfo.new(0.18), {TextTransparency = 0}):Play()
    end

    if tier.Name ~= "Low" and not style.reduced and not touchDevice and featured then
        local motes = Instance.new("Attachment")
        motes.Name = "ResultSurvivorMotes"
        motes.Position = Vector3.new(0, 0.4, 0)
        motes.Parent = root
        table.insert(bundle, motes)

        local emitter = Instance.new("ParticleEmitter")
        emitter.Name = "ResultSurvivorMotesEmitter"
        emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        emitter.Rate = (localFocus and 5 or 3) * tier.ParticleScale
        emitter.Lifetime = NumberRange.new(0.55, 0.95)
        emitter.Speed = NumberRange.new(0.25, localFocus and 1.0 or 0.75)
        emitter.Acceleration = Vector3.new(0, 1.4, 0)
        emitter.SpreadAngle = Vector2.new(55, 55)
        emitter.LightEmission = 0.88
        emitter.LightInfluence = 0
        emitter.Color = ColorSequence.new(
            accent:Lerp(Color3.new(1, 1, 1), 0.18),
            accent
        )
        emitter.Size = NumberSequence.new({
            NumberSequenceKeypoint.new(0, localFocus and 0.18 or 0.14),
            NumberSequenceKeypoint.new(0.62, localFocus and 0.11 or 0.09),
            NumberSequenceKeypoint.new(1, 0),
        })
        emitter.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.18),
            NumberSequenceKeypoint.new(1, 1),
        })
        emitter.Parent = motes

        local light = Instance.new("PointLight")
        light.Name = "ResultSurvivorGlow"
        light.Color = accent
        light.Brightness = (localFocus and 1.35 or 1.0)
            * tier.Scale
        light.Range = (localFocus and 12 or 9) + 3 * tier.Scale
        light.Shadows = false
        light.Parent = root
        table.insert(bundle, light)
    end

    active[key] = {model = model, head = head, root = root, champion = champion,
        style = style, gui = gui, instances = bundle}
end

local function applyResultSpotlights(state)
    if state.phase ~= "result" then
        if resultVisible then clear() end
        resultVisible = false
        lastStyle = nil
        return
    end

    local round = tonumber(state.roundNumber)
    local sameRound = resultVisible and lastResultRound == round
    if not sameRound then clear() end
    resultVisible = true
    lastResultRound = round
    local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touchDevice)
    local reduced = player:GetAttribute("ReduceMotion") == true
    if not sameRound or not lastStyle or lastStyle.tier ~= tier or lastStyle.reduced ~= reduced then
        lastStyle = {tier = tier, reduced = reduced, animate = not touchDevice and not sameRound and not reduced}
    end

    local desired = {}
    local ids = type(state.survivorUserIds) == "table" and state.survivorUserIds or {}
    for _, userId in ipairs(ids) do
        local numericId = tonumber(userId)
        if numericId then
            local key = "player:" .. tostring(numericId)
            local target = Players:GetPlayerByUserId(numericId)
            desired[key] = true
            local isLocal = target == player
            local champion = numericId == tonumber(state.soleSurvivorUserId)
            spotlightModel(key, target and target.Character,
                CoreLocalization.text(localeId, ResultPresentation.spotlightLabelKey(champion, isLocal)),
                isLocal, champion, lastStyle)
        end
    end

    local slots = ResultPresentation.resultAISlots(state)
    local folderAI = workspace:FindFirstChild("AISurvivors")
    if folderAI and next(slots) ~= nil then
        for _, model in ipairs(folderAI:GetChildren()) do
            local slot = tonumber(model:GetAttribute("AISurvivorSlot"))
            if slot and slots[slot] and model:IsA("Model")
                and model:GetAttribute("AISurvivor") == true
                and model:GetAttribute("AISurvivorInRound") == true then
                local key = "ai:" .. tostring(slot)
                local champion = slot == tonumber(state.soleSurvivorAISlot)
                desired[key] = true
                spotlightModel(key, model,
                    CoreLocalization.text(localeId, ResultPresentation.spotlightLabelKey(champion, false)),
                    false, champion, lastStyle)
            end
        end
    end
    for key in pairs(active) do
        if not desired[key] then remove(key) end
    end
    lastStyle.animate = false
end

-- Result countdown snapshots already arrive every second. Reconcile from
-- the latest frozen roster, without a second timer holding an older packet.
local lastState
stateEvent.OnClientEvent:Connect(require(ReplicatedStorage.Shared.RoundSnapshotOrder).observer(function(state)
    lastState = state
    applyResultSpotlights(state)
end))
for _, key in ipairs({"VfxQualityTier", "ReduceMotion"}) do
    player:GetAttributeChangedSignal(key):Connect(function()
        if resultVisible then applyResultSpotlights(lastState) end
    end)
end
Players.PlayerRemoving:Connect(function(target)
    remove("player:" .. tostring(target.UserId))
end)
