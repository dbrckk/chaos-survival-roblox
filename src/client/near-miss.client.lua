local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")

local UITheme = require(ReplicatedStorage.Shared.UITheme)
local UIResponsive = require(ReplicatedStorage.Shared.UIResponsive)
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local NearMissVisualRules = require(ReplicatedStorage.Shared.NearMissVisualRules)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)
local LandingSurfaceResolver = require(script.Parent.LandingSurfaceResolver)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local touchDevice = UserInputService.TouchEnabled
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local event = remotes:WaitForChild("HazardNearMiss")
local stateEvent = remotes:WaitForChild("RoundState")
local phaseKnown = false
local currentPhase = "waiting"
local lastRoundNumber = nil
-- Only local cosmetic near-miss geometry is owned by this controller.
-- Weak keys avoid retaining effects once their cleanup timer expires.
local worldEffects = setmetatable({}, {__mode = "k"})

local function clearWorldEffects()
    for object in pairs(worldEffects) do
        worldEffects[object] = nil
        if object.Parent then object:Destroy() end
    end
end

local function mobileWorldPulseAllowed()
    if not touchDevice then return true end
    local liveRings = 0
    for object in pairs(worldEffects) do
        if not object.Parent then
            worldEffects[object] = nil
        else
            liveRings += 1
        end
    end
    -- Double Chaos may send adjacent near-miss rewards. Keep their HUD
    -- information but never layer three world-space shock circles.
    return liveRings < 2
end

local gui = Instance.new("ScreenGui")
gui.Name = "ChaosNearMiss"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 28
gui.Parent = player:WaitForChild("PlayerGui")

local flash = Instance.new("Frame")
flash.Name = "EdgeFlash"
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = UITheme.Colors.Green
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.Visible = false
flash.Parent = gui

local gradient = Instance.new("UIGradient")
gradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.35),
    NumberSequenceKeypoint.new(0.18, 0.92),
    NumberSequenceKeypoint.new(0.82, 0.92),
    NumberSequenceKeypoint.new(1, 0.35),
})
gradient.Rotation = 90
gradient.Parent = flash

local card = Instance.new("Frame")
card.Name = "NearMissCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.34)
card.Size = UDim2.new(0.48, 0, 0, 62)
card.BackgroundColor3 = UITheme.Colors.Panel
card.BackgroundTransparency = 1
card.BorderSizePixel = 0
card.Visible = false
card.Parent = gui

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MinSize = Vector2.new(220, 54)
sizeConstraint.MaxSize = Vector2.new(420, 72)
sizeConstraint.Parent = card

local viewportConnection = nil
local nearMissFits = true
local token = 0

local function applyResponsiveLayout()
    if not touchDevice then
        card.Position = UDim2.fromScale(0.5, 0.34)
        card.Size = UDim2.new(0.48, 0, 0, 62)
        sizeConstraint.MinSize = Vector2.new(220, 54)
        sizeConstraint.MaxSize = Vector2.new(420, 72)
        return
    end

    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local layout = UIResponsive.mobileEscalationToast(viewport)
    nearMissFits = UIResponsive.mobileOptionalNoticeFits(viewport)
    if not nearMissFits and card.Visible then
        token += 1
        card.Visible = false
        flash.Visible = false
        clearWorldEffects()
        MobileHudNotices.release("near-miss")
    end
    card.Position = UDim2.fromScale(layout.centerXScale, layout.centerYScale)
    card.Size = UDim2.new(layout.widthScale, 0, 0, layout.height)
    sizeConstraint.MinSize = Vector2.new(185, layout.height)
    sizeConstraint.MaxSize = Vector2.new(500, layout.height)
end

local function bindResponsiveCamera()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end

    local camera = workspace.CurrentCamera
    if camera then
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyResponsiveLayout)
    end
    applyResponsiveLayout()
end

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindResponsiveCamera)
bindResponsiveCamera()

local corner = Instance.new("UICorner")
corner.CornerRadius = UITheme.Corners.Large
corner.Parent = card

local stroke = Instance.new("UIStroke")
stroke.Color = UITheme.Colors.Green
stroke.Thickness = 1.5
stroke.Transparency = 0.35
stroke.Parent = card

local accentLine = Instance.new("Frame")
accentLine.Size = UDim2.new(0, 3, 0.68, 0)
accentLine.AnchorPoint = Vector2.new(0, 0.5)
accentLine.Position = UDim2.new(0, 7, 0.5, 0)
accentLine.BackgroundColor3 = UITheme.Colors.Green
accentLine.BorderSizePixel = 0
accentLine.Parent = card
UITheme.addCorner(accentLine, UITheme.Corners.Pill)

local scale = Instance.new("UIScale")
scale.Scale = 0.82
scale.Parent = card

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -32, 0.46, 0)
title.Position = UDim2.new(0, 16, 0.08, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBlack
title.Text = CoreLocalization.text(localeId, "NEAR_MISS_TITLE")
title.TextColor3 = UITheme.Colors.Gold
title.TextScaled = true
title.Parent = card

local detail = Instance.new("TextLabel")
detail.Size = UDim2.new(1, -32, 0.31, 0)
detail.Position = UDim2.new(0, 16, 0.57, 0)
detail.BackgroundTransparency = 1
detail.Font = Enum.Font.GothamBold
detail.Text = ""
detail.TextColor3 = UITheme.Colors.Muted
detail.TextScaled = true
detail.Parent = card

local acceptReceipt = NearMissVisualRules.receiptObserver()
local activeCardTweens = {}

local function cancelCardTweens()
    for _, tween in ipairs(activeCardTweens) do
        tween:Cancel()
    end
    table.clear(activeCardTweens)
end

local function clearPresentation()
    -- Hide optional reward visuals at real phase/character boundaries.
    -- Never alter server-computed combo, XP, rewards or hazard warnings.
    token += 1
    cancelCardTweens()
    card.Visible = false
    flash.Visible = false
    clearWorldEffects()
    if touchDevice then MobileHudNotices.release("near-miss") end
end

-- Priority changes invalidate old delayed fade callbacks immediately.
if touchDevice then
    MobileHudNotices.Changed:Connect(function(owner)
        if owner == "near-miss" or not card.Visible then return end
        token += 1
        cancelCardTweens()
        card.Visible = false
        flash.Visible = false
        -- An imminent hazard also preempts the optional ring, not merely
        -- the reward toast on Android.
        clearWorldEffects()
    end)
end

local function playCardTween(instance, info, goals)
    local tween = TweenService:Create(instance, info, goals)
    table.insert(activeCardTweens, tween)
    tween:Play()
end

local function quality()
    return VfxQuality.deviceTier(
        player:GetAttribute("VfxQualityTier"), touchDevice)
end

local groundQuery = RaycastParams.new()
groundQuery.FilterType = Enum.RaycastFilterType.Include
groundQuery.RespectCanCollide = true

local function pulseWorld(color, severity, character, humanoid)
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") or root.Parent ~= character
        or humanoid.FloorMaterial == Enum.Material.Air
        or quality().Name == "Low" or not mobileWorldPulseAllowed() then
        return
    end

    local map = workspace:FindFirstChild("GeneratedMap")
    local arena = map and map:FindFirstChild("Arena")
    if not arena then return end
    groundQuery.FilterDescendantsInstances = {arena}
    local reach = math.clamp(humanoid.HipHeight + root.Size.Y * 0.5 + 0.9, 3.6, 7)
    local contact = workspace:Raycast(root.Position, Vector3.new(0, -reach, 0), groundQuery)
    local floor = contact and contact.Instance
    if not floor or not floor:IsA("Part") or floor.Shape ~= Enum.PartType.Block
        or contact.Normal.Y < 0.99 or floor.CFrame.UpVector.Y < 0.99
        or not ((floor.Parent == arena and floor.Name == "Base")
            or floor.Parent == arena:FindFirstChild("Platforms")) then return end
    local _, _, skinOffset = LandingSurfaceResolver.resolve(
        arena, floor, contact.Position, contact.Normal, contact.Material)
    if not skinOffset then return end

    local relative = floor.CFrame:PointToObjectSpace(contact.Position)
    local strength = math.clamp(tonumber(severity) or 0.5, 0.2, 1)
    local diameter = NearMissVisualRules.pulseDiameter(
        3.8 + 2.8 * strength, floor.Size.X, floor.Size.Z, relative.X, relative.Z)
    if not diameter then return end
    local initial = math.min(2.6, diameter * 0.72)
    local ring = Instance.new("Part")
    ring.Name = "NearMissWorldPulse"
    ring.Shape = Enum.PartType.Cylinder
    ring.Size = Vector3.new(0.05, initial, initial)
    ring.CFrame = CFrame.fromMatrix(
        contact.Position + contact.Normal * (skinOffset + 0.025),
        contact.Normal, floor.CFrame.LookVector)
    ring.Anchored = true
    ring.CanCollide = false
    ring.CanTouch = false
    ring.CanQuery = false
    ring.CastShadow = false
    ring.Material = Enum.Material.Neon
    ring.Color = color
    ring.Transparency = 0.76
    ring.Parent = workspace
    worldEffects[ring] = true

    TweenService:Create(
        ring,
        TweenInfo.new(
            0.19,
            Enum.EasingStyle.Quad,
            Enum.EasingDirection.Out
        ),
        {
            Size = Vector3.new(0.05, diameter, diameter),
            Transparency = 1,
        }
    ):Play()

    task.delay(0.34, function()
        worldEffects[ring] = nil
        if ring.Parent then ring:Destroy() end
    end)
end

local function readableKind(kind)
    local value = tostring(kind or "HAZARD")
    local hazardId = ({
        Meteor = "Meteors",
        Bomb = "Bombs",
        JumpShock = "JumpShock",
    })[value]

    if hazardId then
        return CoreLocalization.hazardTitle(localeId, {hazardId}, value)
    end

    value = value:gsub("([a-z])([A-Z])", "%1 %2")
    return string.upper(value)
end

local function show(payload)
    if not acceptReceipt(payload, currentPhase, lastRoundNumber,
        player:GetAttribute("RoundParticipant"), player:GetAttribute("RoundEliminated"),
        workspace:GetServerTimeNow()) then return end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end
    local visual = NearMissVisualRules.profile(
        player:GetAttribute("ReduceMotion") == true
    )
    local consecutive = payload.consecutive
    local combo = type(consecutive) == "number" and consecutive >= 2
        and consecutive <= payload.total and consecutive % 1 == 0 and consecutive or 1

    if touchDevice and (not nearMissFits
        or not MobileHudNotices.claim("near-miss", 30)) then
        -- Suppress only the optional visual, not the server-authoritative
        -- reward or the count of consecutive near misses.
        return
    end
    -- A new accepted cue may arrive during an old exit tween.
    cancelCardTweens()
    token += 1
    local current = token

    local clearance = NearMissVisualRules.clearance(payload)
    local strength = NearMissVisualRules.feedbackStrength(payload)
    local timedJump = payload.kind == "JumpShock"
    -- Green signals success, not another dangerous blast. The timed jump
    -- keeps its own gold cue, backed by an explicit text label.
    local accent = timedJump and UITheme.Colors.Gold or UITheme.Colors.Green

    title.Text = timedJump
        and CoreLocalization.text(localeId, "JUMP_SHOCK_DODGED")
        or (combo >= 2
            and CoreLocalization.text(localeId, "NEAR_MISS_COMBO", combo)
            or CoreLocalization.text(localeId, "NEAR_MISS_TITLE"))
    title.TextColor3 = accent:Lerp(UITheme.Colors.Text, 0.18)
    stroke.Color = accent
    accentLine.BackgroundColor3 = accent
    flash.BackgroundColor3 = accent
    detail.Text = timedJump and CoreLocalization.text(localeId, "JUMP_SHOCK_GOOD_TIMING")
        or readableKind(payload.kind)
    if not timedJump and clearance then
        local margin = clearance < 0.10
            and CoreLocalization.text(localeId, "NEAR_MISS_HAIRLINE")
            or CoreLocalization.text(localeId, "NEAR_MISS_CLEARANCE", clearance)
        detail.Text ..= "  •  " .. margin
    end

    -- Reduced motion retains the readable near-miss result, but removes
    -- the expanding ground shock, edge flash and spring-scale card reveal.
    if visual.WorldPulse then
        pulseWorld(accent, strength, character, humanoid)
    end

    card.Visible = true
    card.BackgroundTransparency = visual.Animate and 1 or 0.08
    scale.Scale = visual.Animate and 0.82 or 1
    flash.Visible = visual.EdgeFlash and not touchDevice and quality().Name ~= "Low"
    flash.BackgroundTransparency = 0.88

    if visual.Animate then
        playCardTween(
            card,
            TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {BackgroundTransparency = 0.08}
        )
        playCardTween(
            scale,
            TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            {Scale = 1}
        )
        if flash.Visible then
            playCardTween(
                flash,
                TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                {BackgroundTransparency = 1}
            )
        end
    end

    task.delay(0.85, function()
        if current ~= token then
            return
        end
        if not visual.Animate or player:GetAttribute("ReduceMotion") == true then
            card.Visible = false
            flash.Visible = false
            if touchDevice then MobileHudNotices.release("near-miss") end
            return
        end

        playCardTween(
            card,
            TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            {BackgroundTransparency = 1}
        )
        playCardTween(
            scale,
            TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            {Scale = 0.90}
        )

        task.wait(0.21)
        if current == token then
            card.Visible = false
            flash.Visible = false
            if touchDevice then MobileHudNotices.release("near-miss") end
        end
    end)
end

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    if type(state) ~= "table" or type(state.phase) ~= "string" then
        return
    end
    local candidate = tonumber(state.roundNumber)
    local number = candidate and candidate == candidate
        and candidate >= 1 and candidate < math.huge
        and candidate == math.floor(candidate) and candidate or nil
    if number and lastRoundNumber and number < lastRoundNumber then
        return
    end
    local newRound = number ~= nil and lastRoundNumber ~= nil
        and number ~= lastRoundNumber
    if number then lastRoundNumber = number end

    local nextPhase = state.phase
    -- The optional cue never guesses the round on a slow join; wait for
    -- the authoritative phase and keep it separate from server rewards.
    local changed = (phaseKnown and nextPhase ~= currentPhase)
        or newRound or (not phaseKnown and nextPhase ~= "round")
    phaseKnown = true
    currentPhase = nextPhase
    if changed then
        clearPresentation()
    end
end))

player.CharacterRemoving:Connect(clearPresentation)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(function()
    if player:GetAttribute("RoundEliminated") == true then
        clearPresentation()
    end
end)
player:GetAttributeChangedSignal("RoundParticipant"):Connect(function()
    if player:GetAttribute("RoundParticipant") ~= true then
        clearPresentation()
    end
end)
player:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    if player:GetAttribute("ReduceMotion") == true then
        cancelCardTweens()
        flash.Visible = false
        clearWorldEffects()
        if card.Visible then
            card.BackgroundTransparency = 0.08
            scale.Scale = 1
        end
    end
end)
player:GetAttributeChangedSignal("VfxQualityTier"):Connect(function()
    if quality().Name == "Low" then
        flash.Visible = false
        clearWorldEffects()
    end
end)

event.OnClientEvent:Connect(show)
