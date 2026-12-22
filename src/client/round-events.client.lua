local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")

local UITheme = require(ReplicatedStorage.Shared.UITheme)
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local UIResponsive = require(ReplicatedStorage.Shared.UIResponsive)
local RoundEventPresentation = require(ReplicatedStorage.Shared.RoundEventPresentation)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local playerGui = player:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "ChaosRoundEvents"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 27
gui.Parent = playerGui

local flash = Instance.new("Frame")
flash.Name = "EventFlash"
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = UITheme.Colors.Cyan
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.Visible = false
flash.Parent = gui

local flashGradient = Instance.new("UIGradient")
flashGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.72),
    NumberSequenceKeypoint.new(0.18, 0.96),
    NumberSequenceKeypoint.new(0.82, 0.96),
    NumberSequenceKeypoint.new(1, 0.72),
})
flashGradient.Rotation = 90
flashGradient.Parent = flash

local card = Instance.new("Frame")
card.Name = "EventCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.27)
card.Size = UDim2.new(0.54, 0, 0, 74)
card.BackgroundColor3 = UITheme.Colors.Panel
card.BackgroundTransparency = 1
card.BorderSizePixel = 0
card.Visible = false
card.Parent = gui
UITheme.addCorner(card, UITheme.Corners.Large)

local size = Instance.new("UISizeConstraint")
size.MinSize = Vector2.new(250, 62)
size.MaxSize = Vector2.new(520, 82)
size.Parent = card

local stroke = UITheme.addStroke(card, UITheme.Colors.Cyan, 1.8, 1)
local gradient = UITheme.addGradient(card, UITheme.Colors.PanelRaised, UITheme.Colors.Panel, 90)
UITheme.addMachinedFrame(card, UITheme.Colors.Cyan, true)

local accent = Instance.new("Frame")
accent.AnchorPoint = Vector2.new(0.5, 0)
accent.Position = UDim2.fromScale(0.5, 0.08)
accent.Size = UDim2.new(0.84, 0, 0, 4)
accent.BackgroundColor3 = UITheme.Colors.Cyan
accent.BorderSizePixel = 0
accent.Parent = card
UITheme.addCorner(accent, UITheme.Corners.Pill)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -24, 0.52, 0)
title.Position = UDim2.fromOffset(12, 7)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBlack
title.Text = CoreLocalization.text(localeId, "OVERDRIVE")
title.TextColor3 = UITheme.Colors.Text
title.TextScaled = true
title.Parent = card

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, -28, 0.28, 0)
subtitle.Position = UDim2.new(0, 14, 0.64, 0)
subtitle.BackgroundTransparency = 1
subtitle.Font = Enum.Font.GothamBold
subtitle.Text = CoreLocalization.text(localeId, "OVERDRIVE_SUB")
subtitle.TextColor3 = UITheme.Colors.Muted
subtitle.TextScaled = true
subtitle.TextWrapped = true
subtitle.Parent = card

local scale = Instance.new("UIScale")
scale.Scale = 0.80
scale.Parent = card

local titleTextLimit = UITheme.addTextConstraint(title, 15, 30)
local subtitleTextLimit = UITheme.addTextConstraint(subtitle, 12, 18)

local edgeTop = Instance.new("Frame")
edgeTop.Name = "EventEdgeTop"
edgeTop.AnchorPoint = Vector2.new(0.5, 0)
edgeTop.Position = UDim2.fromScale(0.5, 0)
edgeTop.Size = UDim2.new(0, 0, 0, 4)
edgeTop.BackgroundColor3 = UITheme.Colors.Cyan
edgeTop.BackgroundTransparency = 1
edgeTop.BorderSizePixel = 0
edgeTop.ZIndex = 3
edgeTop.Parent = gui

local edgeBottom = edgeTop:Clone()
edgeBottom.Name = "EventEdgeBottom"
edgeBottom.AnchorPoint = Vector2.new(0.5, 1)
edgeBottom.Position = UDim2.fromScale(0.5, 1)
edgeBottom.Parent = gui

local touchDevice = UserInputService.TouchEnabled
local OWNER = "escalation"
local token = 0
local latestState
local active, pending
local tweens = {}

local function applyResponsive()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)

    if touchDevice then
        local layout = UIResponsive.mobileEscalationToast(viewport)
        card.Position = UDim2.fromScale(layout.centerXScale, layout.centerYScale)
        card.Size = UDim2.new(layout.widthScale, 0, 0, layout.height)
        size.MinSize = Vector2.new(185, 38)
        size.MaxSize = Vector2.new(500, 52)
        titleTextLimit.MaxTextSize = layout.titleMaxTextSize
        subtitleTextLimit.MaxTextSize = layout.subtitleMaxTextSize
    else
        card.Position = UDim2.fromScale(0.5, 0.27)
        card.Size = UDim2.new(0.54, 0, 0, 74)
        size.MinSize = Vector2.new(250, 62)
        size.MaxSize = Vector2.new(520, 82)
        titleTextLimit.MaxTextSize = 30
        subtitleTextLimit.MaxTextSize = 18
    end
end

local function eligible()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    return player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
        and humanoid ~= nil and humanoid.Health > 0
end

local function stillCurrent(entry)
    return eligible() and RoundEventPresentation.escalationCurrent(entry, latestState)
        and entry.character == player.Character
end

local function animate(object, info, properties)
    local tween = TweenService:Create(object, info, properties)
    table.insert(tweens, tween)
    tween:Play()
end

local function stopAnimations()
    for _, tween in ipairs(tweens) do tween:Cancel() end
    table.clear(tweens)
end

local function hide()
    token += 1
    active = nil
    stopAnimations()
    card.Visible = false
    flash.Visible = false
    edgeTop.BackgroundTransparency = 1
    edgeBottom.BackgroundTransparency = 1
    if touchDevice then MobileHudNotices.release(OWNER) end
end

local function clearRoundToast()
    pending = nil
    if active then hide() end
end

local function suppressBehindHazard()
    local hazardGui = playerGui:FindFirstChild("HazardReadabilityCue")
    local hazard = hazardGui and hazardGui:FindFirstChild("NearestHazardCue")
    return hazard ~= nil and hazard.Visible
end

local function show(entry)
    if not stillCurrent(entry) or os.clock() > entry.deadline then return end
    if active and active.priority > entry.priority then return end
    if suppressBehindHazard() then return end
    if touchDevice and not MobileHudNotices.claim(OWNER, 70) then
        -- A nearby urgent hazard makes this optional toast irrelevant.
        -- Only a short intro can defer it, and never extend its deadline.
        if MobileHudNotices.current() == "intro"
            and (not pending or entry.priority >= pending.priority) then
            pending = entry
        end
        return
    end

    pending = nil
    stopAnimations()
    token += 1
    local current = token
    active = entry
    local color = UITheme.Colors[entry.color]
    local reduced = player:GetAttribute("ReduceMotion") == true
    local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touchDevice)
    local animateCard = not reduced and tier.Name ~= "Low"
    local cinematic = animateCard and not touchDevice and latestState.blackoutStage ~= "Dark"

    title.Text = CoreLocalization.text(localeId, entry.key)
    subtitle.Text = CoreLocalization.text(localeId, entry.key .. "_SUB")
    accent.BackgroundColor3 = color
    stroke.Color = color
    gradient.Color = ColorSequence.new(color:Lerp(UITheme.Colors.PanelRaised, 0.72), UITheme.Colors.Panel)
    card.BackgroundTransparency = animateCard and 0.35 or 0.06
    stroke.Transparency = animateCard and 0.45 or 0.16
    title.TextTransparency = 0
    subtitle.TextTransparency = 0
    scale.Scale = cinematic and 0.92 or 1
    card.Visible = true
    flash.Visible = cinematic
    edgeTop.BackgroundTransparency = cinematic and 0.20 or 1
    edgeBottom.BackgroundTransparency = edgeTop.BackgroundTransparency

    if animateCard then
        animate(card, TweenInfo.new(0.13), {BackgroundTransparency = 0.06})
        animate(stroke, TweenInfo.new(0.13), {Transparency = 0.16})
    end
    if cinematic then
        edgeTop.BackgroundColor3, edgeBottom.BackgroundColor3 = color, color
        edgeTop.Size = UDim2.new(0, 0, 0, 3)
        edgeBottom.Size = edgeTop.Size
        flash.BackgroundColor3 = color
        flash.BackgroundTransparency = 0.94
        animate(flash, TweenInfo.new(0.22), {BackgroundTransparency = 1})
        animate(scale, TweenInfo.new(0.18), {Scale = 1})
        animate(edgeTop, TweenInfo.new(0.20), {Size = UDim2.new(0.78, 0, 0, 3)})
        animate(edgeBottom, TweenInfo.new(0.20), {Size = UDim2.new(0.78, 0, 0, 3)})
    end

    task.delay(entry.hold, function()
        if current == token then hide() end
    end)
end

if touchDevice then
    MobileHudNotices.Changed:Connect(function(owner)
        if owner ~= MobileHudNotices.current() then return end
        if owner and owner ~= OWNER then
            if owner ~= "intro" then pending = nil end
            if active then hide() end
        elseif owner == nil and pending then
            local entry = pending
            pending = nil
            task.defer(function() show(entry) end)
        end
    end)
end

for _, key in ipairs({"RoundParticipant", "RoundEliminated"}) do
    player:GetAttributeChangedSignal(key):Connect(function()
        if not eligible() then clearRoundToast() end
    end)
end
player.CharacterRemoving:Connect(clearRoundToast)
local function applyStaticPreference()
    local reduced = player:GetAttribute("ReduceMotion") == true
    local low = player:GetAttribute("VfxQualityTier") == "Low"
    if not active or (not reduced and not low) then return end
    stopAnimations()
    scale.Scale = 1
    flash.Visible = false
    edgeTop.BackgroundTransparency, edgeBottom.BackgroundTransparency = 1, 1
    card.BackgroundTransparency, stroke.Transparency = 0.06, 0.16
end
player:GetAttributeChangedSignal("ReduceMotion"):Connect(applyStaticPreference)
player:GetAttributeChangedSignal("VfxQualityTier"):Connect(applyStaticPreference)

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local previous = latestState
    latestState = state
    if not eligible() then clearRoundToast() return end
    if pending and not stillCurrent(pending) then pending = nil end
    if active and not stillCurrent(active) then hide() end

    -- The primary READY/start is owned by ChaosHUD. Presentation here
    -- reacts only to a witnessed stage change inside the same round.
    local entry = RoundEventPresentation.escalation(previous, state)
    if entry then
        entry.priority = RoundEventPresentation.priority(entry.kind)
        entry.character = player.Character
        entry.deadline = os.clock() + 1.25
        show(entry)
    end
end))

local responsiveCamera = nil
local viewportConnection = nil

local function bindResponsiveCamera(camera)
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end

    responsiveCamera = camera
    if responsiveCamera then
        applyResponsive()
        viewportConnection = responsiveCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyResponsive)
    end
end

bindResponsiveCamera(workspace.CurrentCamera)

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    bindResponsiveCamera(workspace.CurrentCamera)
end)
