local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local LocalizationService = game:GetService("LocalizationService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local VfxQuality = require(Shared.VfxQuality)
local CoreLocalization = require(Shared.CoreLocalization)
local MobileHudNotices = require(Shared.MobileHudNotices)
local RoundSnapshotOrder = require(Shared.RoundSnapshotOrder)
local UITheme = require(Shared.UITheme)

local localPlayer = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local touch = UserInputService.TouchEnabled
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local gold = Color3.fromRGB(255, 220, 133)

local gui = Instance.new("BillboardGui")
gui.Name = "LastSurvivorCrown"
gui.ResetOnSpawn = false
gui.AlwaysOnTop = false
gui.LightInfluence = 0.12
gui.Size = UDim2.fromOffset(touch and 148 or 172, touch and 30 or 34)
gui.StudsOffsetWorldSpace = Vector3.new(0, 3.18, 0)
gui.Enabled = false
gui.Parent = localPlayer:WaitForChild("PlayerGui")

local plaque = Instance.new("Frame")
plaque.Size = UDim2.fromScale(1, 1)
plaque.BackgroundColor3 = Color3.fromRGB(30, 25, 16)
plaque.BackgroundTransparency = 0.08
plaque.BorderSizePixel = 0
plaque.Parent = gui
UITheme.addCorner(plaque, UITheme.Corners.Small)
UITheme.addStroke(plaque, gold, 1.15, 0.33)

local crest = Instance.new("TextLabel")
crest.Size = UDim2.fromOffset(23, 22)
crest.Position = UDim2.new(0, 5, 0.5, -11)
crest.BackgroundColor3 = gold
crest.BorderSizePixel = 0
crest.Text = "★"
crest.TextColor3 = Color3.fromRGB(40, 29, 13)
crest.Font = Enum.Font.GothamBlack
crest.TextScaled = true
crest.Parent = plaque
UITheme.addCorner(crest, UITheme.Corners.Small)
UITheme.addTextConstraint(crest, 12, 16)

local label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -39, 1, -6)
label.Position = UDim2.fromOffset(33, 3)
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamBold
label.TextColor3 = Color3.fromRGB(255, 238, 193)
label.TextScaled = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.Parent = plaque
UITheme.addTextConstraint(label, 9, touch and 13 or 14)

local scale = Instance.new("UIScale")
scale.Parent = plaque

local desired, active, animation, retiredKey, presentedKey
local pendingRetry = false
local latestRound = 0

local function stopAnimation()
    if not animation then return end
    animation:Cancel()
    animation = nil
    scale.Scale = 1
end

local function clear()
    local previous = active
    active = nil
    gui.Enabled = false
    gui.Adornee = nil
    stopAnimation()
    if not previous then return end
    for _, connection in ipairs(previous.connections) do connection:Disconnect() end
    if previous.highlight then previous.highlight:Destroy() end
end

local function integer(value)
    return type(value) == "number" and value > 0
        and value < math.huge and value % 1 == 0
end

local function selectTarget(state)
    if state.phase ~= "round" or not integer(state.roundNumber) or state.survivorsAlive ~= 1
        or not integer(state.contestantCount) or state.contestantCount < 2 then return nil end
    local human, bot = state.lastSurvivorUserId, state.lastSurvivorBotSlot
    if type(human) == "number" and math.abs(human) < math.huge and human ~= 0 and human % 1 == 0
        and bot == nil and state.aiSurvivors == 0 then return "human", human, "RESULT_SOLE_SURVIVOR" end
    if human == nil and integer(bot) and state.aiSurvivors == 1 then
        local caption = state.botShowdownLastStanding == true and "BOT_SHOWDOWN_LAST" or "RESULT_SOLE_SURVIVOR"
        return "bot", bot, caption
    end
    return nil
end

local function ownsTarget(subject, mode)
    if mode == "human" then
        return subject:GetAttribute("RoundParticipant") == true
            and subject:GetAttribute("RoundEliminated") ~= true
    end
    return subject:GetAttribute("AISurvivorInRound") == true
end

local function findAvatar(target)
    if target.mode == "human" then
        local subject = Players:GetPlayerByUserId(target.id)
        return subject and subject.Character, subject
    end
    local folder = workspace:FindFirstChild("AISurvivors")
    if folder then
        for _, avatar in ipairs(folder:GetChildren()) do
            if avatar:IsA("Model") and avatar:GetAttribute("AISurvivor") == true
                and avatar:GetAttribute("AISurvivorSlot") == target.id then
                return avatar, avatar
            end
        end
    end
    return nil
end

local function refreshAppearance()
    if not active then return end
    local tier = VfxQuality.deviceTier(localPlayer:GetAttribute("VfxQualityTier"), touch)
    local reduced = localPlayer:GetAttribute("ReduceMotion") == true
    local visible = not touch or MobileHudNotices.current() ~= "imminent-hazard"
    gui.MaxDistance = if touch then (tier.Name == "Low" and 58 or 78) else 115
    gui.Enabled = visible
    if not visible or reduced then stopAnimation() end

    local outline = not touch and not reduced and tier.Name ~= "Low"
    if not outline and active.highlight then
        active.highlight:Destroy()
        active.highlight = nil
    elseif outline and not active.highlight then
        local highlight = Instance.new("Highlight")
        highlight.Name = "LastSurvivorHighlightLocal"
        highlight.Adornee = active.character
        highlight.FillColor = gold
        highlight.FillTransparency = 0.96
        highlight.OutlineColor = gold
        highlight.OutlineTransparency = 0.44
        highlight.DepthMode = Enum.HighlightDepthMode.Occluded
        highlight.Parent = active.character
        active.highlight = highlight
    end
end

local function refreshTarget()
    local target = desired
    if not target or target.key == retiredKey then clear(); return false end
    local character, subject = findAvatar(target)
    local head = character and character:FindFirstChild("Head")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not subject or not head or not head:IsA("BasePart") or not head:IsDescendantOf(workspace)
        or not humanoid or humanoid.Health <= 0 or not ownsTarget(subject, target.mode) then
        clear()
        return false
    end

    label.Text = CoreLocalization.text(localeId, target.caption)
    if active and active.key == target.key and active.character == character and gui.Adornee == head then
        return true
    end
    clear()

    local bound = {key = target.key, character = character, subject = subject, connections = {}}
    active = bound
    gui.Adornee = head
    local function onDeath()
        if active ~= bound then return end
        retiredKey = bound.key
        clear()
    end
    local function onEnrollmentChanged()
        if active == bound and not ownsTarget(subject, target.mode) then clear() end
    end
    table.insert(bound.connections, humanoid.Died:Connect(onDeath))
    table.insert(bound.connections, head.AncestryChanged:Connect(function()
        if active == bound and (head.Parent ~= character or not head:IsDescendantOf(workspace)) then
            clear()
        end
    end))
    if target.mode == "human" then
        table.insert(bound.connections, subject.CharacterRemoving:Connect(function(leaving)
            if leaving == character then onDeath() end
        end))
        table.insert(bound.connections, subject:GetAttributeChangedSignal("RoundEliminated"):Connect(onEnrollmentChanged))
        table.insert(bound.connections, subject:GetAttributeChangedSignal("RoundParticipant"):Connect(onEnrollmentChanged))
    else
        table.insert(bound.connections, subject:GetAttributeChangedSignal("AISurvivorInRound"):Connect(onEnrollmentChanged))
    end

    refreshAppearance()
    if presentedKey ~= target.key then
        presentedKey = target.key
        if gui.Enabled and localPlayer:GetAttribute("ReduceMotion") ~= true then
            scale.Scale = 0.90
            animation = TweenService:Create(scale,
                TweenInfo.new(0.17, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1})
            animation:Play()
        end
    end
    return true
end

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    if integer(state.roundNumber) and state.roundNumber < latestRound then return end
    if integer(state.roundNumber) then latestRound = state.roundNumber end
    local mode, id, caption = selectTarget(state)
    if not mode then
        desired = nil
        clear()
        return
    end
    desired = {
        key = tostring(latestRound) .. ":" .. mode .. ":" .. tostring(id),
        mode = mode, id = id, caption = caption,
    }
    -- One retry for split replication of the actual rig/head/enrolment.
    -- No idle animation worker, frame callbacks, lights or emitter.
    if not refreshTarget() and desired.key ~= retiredKey and not pendingRetry then
        pendingRetry = true
        task.delay(0.18, function()
            pendingRetry = false
            if desired then refreshTarget() end
        end)
    end
end))

Players.PlayerRemoving:Connect(function(subject)
    if active and active.subject == subject then
        retiredKey = active.key
        clear()
    end
end)
localPlayer:GetAttributeChangedSignal("ReduceMotion"):Connect(refreshAppearance)
localPlayer:GetAttributeChangedSignal("VfxQualityTier"):Connect(refreshAppearance)
if touch then MobileHudNotices.Changed:Connect(refreshAppearance) end
