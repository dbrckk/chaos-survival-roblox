local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")

local UITheme = require(ReplicatedStorage.Shared.UITheme)
local UIResponsive = require(ReplicatedStorage.Shared.UIResponsive)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local FirstTimeExperience = require(ReplicatedStorage.Shared.FirstTimeExperience)
local SpeedSurgeFeedback = require(ReplicatedStorage.Shared.SpeedSurgeFeedback)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)
local RoundCircuit = require(ReplicatedStorage.Shared.RoundCircuit)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)
local SkyNetworkPresentation = require(ReplicatedStorage.Shared.SkyNetworkPresentation)
local ShieldCoverageNotice = require(ReplicatedStorage.Shared.ShieldCoverageNotice)

local player = Players.LocalPlayer
local touchDevice = UserInputService.TouchEnabled
local localeId = LocalizationService.RobloxLocaleId
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local gui = Instance.new("ScreenGui")
gui.Name = "ChaosRoundFocus"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 18
gui.Parent = player:WaitForChild("PlayerGui")

local root = Instance.new("Frame")
root.Name = "FocusBar"
root.AnchorPoint = Vector2.new(0.5, touchDevice and 0.5 or 1)
root.Position = touchDevice
    and UDim2.fromScale(0.5, 0.77)
    or UDim2.new(0.5, 0, 1, -18)
root.Size = touchDevice
    and UDim2.new(0.62, 0, 0, 48)
    or UDim2.new(0.82, 0, 0, 54)
root.BackgroundColor3 = UITheme.Colors.Panel
root.BackgroundTransparency = 0.05
root.BorderSizePixel = 0
root.Visible = false
root.Parent = gui

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MinSize = Vector2.new(250, 48)
sizeConstraint.MaxSize = Vector2.new(620, 58)
sizeConstraint.Parent = root

UITheme.addCorner(root, UITheme.Corners.Large)
local stroke = UITheme.addStroke(root, UITheme.Colors.Blue, 1.2, 0.30)
UITheme.addGradient(root, UITheme.Colors.PanelRaised, UITheme.Colors.Panel, 90)

local accentRail = Instance.new("Frame")
accentRail.Name = "DisasterAccent"
accentRail.AnchorPoint = Vector2.new(0.5, 0)
accentRail.Position = UDim2.fromScale(0.5, 0)
accentRail.Size = UDim2.new(0.90, 0, 0, 4)
accentRail.BackgroundColor3 = UITheme.Colors.Cyan
accentRail.BorderSizePixel = 0
accentRail.Parent = root
UITheme.addCorner(accentRail, UITheme.Corners.Pill)

local accentGradient = Instance.new("UIGradient")
accentGradient.Color = ColorSequence.new(UITheme.Colors.Cyan)
accentGradient.Parent = accentRail

local scale = Instance.new("UIScale")
scale.Scale = 0.96
scale.Parent = root

local shard = Instance.new("TextLabel")
shard.Name = "ShardCount"
shard.Position = UDim2.fromScale(0.025, 0.12)
shard.Size = UDim2.fromScale(0.27, 0.43)
shard.BackgroundColor3 = UITheme.Colors.PanelSoft
shard.BackgroundTransparency = 0.16
shard.BorderSizePixel = 0
shard.Font = Enum.Font.GothamBlack
shard.Text = CoreLocalization.text(localeId, "SHARDS_COUNT", 0)
shard.TextColor3 = UITheme.Colors.Cyan
shard.TextScaled = true
shard.TextXAlignment = Enum.TextXAlignment.Left
shard.Parent = root
local shardTextConstraint = UITheme.addTextConstraint(shard, 12, 19)
UITheme.addCorner(shard, UITheme.Corners.Pill)

local challenge = Instance.new("TextLabel")
challenge.Name = "RoundChallenge"
challenge.Position = UDim2.fromScale(0.31, 0.12)
challenge.Size = UDim2.fromScale(0.32, 0.43)
challenge.BackgroundColor3 = UITheme.Colors.PanelSoft
challenge.BackgroundTransparency = 0.18
challenge.BorderSizePixel = 0
challenge.Font = Enum.Font.GothamBold
challenge.Text = CoreLocalization.text(localeId, "ROUND_CHALLENGE")
challenge.TextColor3 = UITheme.Colors.Muted
challenge.TextScaled = true
challenge.TextWrapped = true
challenge.Parent = root
local challengeTextConstraint = UITheme.addTextConstraint(challenge, 12, 18)
UITheme.addCorner(challenge, UITheme.Corners.Pill)

local status = Instance.new("TextLabel")
status.Name = "Status"
status.AnchorPoint = Vector2.new(1, 0)
status.Position = UDim2.fromScale(0.975, 0.12)
status.Size = UDim2.fromScale(0.36, 0.43)
status.BackgroundColor3 = UITheme.Colors.PanelSoft
status.BackgroundTransparency = 0.18
status.BorderSizePixel = 0
status.Font = Enum.Font.GothamBold
status.Text = "STABLE"
status.TextColor3 = UITheme.Colors.Muted
status.TextScaled = true
status.TextXAlignment = Enum.TextXAlignment.Right
status.Parent = root
local statusTextConstraint = UITheme.addTextConstraint(status, 12, 18)
UITheme.addCorner(status, UITheme.Corners.Pill)

local barBg = Instance.new("Frame")
barBg.Name = "IntensityBackground"
barBg.Position = UDim2.fromScale(0.025, 0.68)
barBg.Size = UDim2.fromScale(0.95, 0.14)
barBg.BackgroundColor3 = UITheme.Colors.PanelSoft
barBg.BackgroundTransparency = 0.08
barBg.BorderSizePixel = 0
barBg.Parent = root

-- Earned parkour flow is a small contextual accent above the EXISTING
-- round bar, never a second HUD or an obstruction of disaster alerts.
-- All numbers are replicated server-owned player attributes.
local parkourChip = Instance.new("TextLabel")
parkourChip.Name = "VerifiedParkourFlow"
parkourChip.AnchorPoint = Vector2.new(0.5, 1)
parkourChip.Position = UDim2.new(0.5, 0, 0, -5)
parkourChip.Size = UDim2.fromOffset(touchDevice and 134 or 158, 27)
parkourChip.BackgroundColor3 = UITheme.Colors.Panel
parkourChip.BackgroundTransparency = 0.06
parkourChip.BorderSizePixel = 0
parkourChip.Font = Enum.Font.GothamBlack
parkourChip.TextScaled = true
parkourChip.TextColor3 = UITheme.Colors.Cyan
parkourChip.Text = ""
parkourChip.Visible = false
parkourChip.Parent = root
UITheme.addCorner(parkourChip, UITheme.Corners.Pill)
UITheme.addStroke(parkourChip, UITheme.Colors.Cyan, 1.2, 0.25)
UITheme.addTextConstraint(parkourChip, 12, 18)

-- Use the same slot as the parkour chip; never add a second floating
-- objective. Three short labels show the real alternatives at once.
local circuitStrip = Instance.new("Frame")
circuitStrip.Name = "ArenaCircuitActions"
circuitStrip.AnchorPoint = parkourChip.AnchorPoint
circuitStrip.Position = parkourChip.Position
circuitStrip.Size = UDim2.new(1, -8, 0, touchDevice and 23 or 26)
circuitStrip.BackgroundTransparency = 1
circuitStrip.Visible = false
circuitStrip.Parent = root

local circuitLabels = {}
local circuitKeys = {"CIRCUIT_ACTION_SHARD", "CIRCUIT_ACTION_BOOST", "CIRCUIT_ACTION_JUMPS"}
for index, key in ipairs(circuitKeys) do
    local chip = Instance.new("TextLabel")
    chip.Name = key
    chip.Position = UDim2.new((index - 1) / 3, 2, 0, 0)
    chip.Size = UDim2.new(1 / 3, -4, 1, 0)
    chip.BackgroundColor3 = UITheme.Colors.PanelRaised
    chip.BackgroundTransparency = 0.06
    chip.BorderSizePixel = 0
    chip.Font = Enum.Font.GothamBold
    chip.TextScaled = true
    chip.TextColor3 = UITheme.Colors.Text
    chip.Parent = circuitStrip
    UITheme.addCorner(chip, UITheme.Corners.Pill)
    UITheme.addTextConstraint(chip, 10, touchDevice and 14 or 17)
    circuitLabels[index] = chip
end

local function refreshCircuitStrip(visible)
    circuitStrip.Visible = visible
    if not visible then return end
    local best = tonumber(player:GetAttribute("RoundParkourBest")) or 0
    local shardDone, padDone, jumpDone = RoundCircuit.actionStates(
        player:GetAttribute("RoundChaosShards"), player:GetAttribute("RoundMechanicUses"), best)
    local completed = {shardDone, padDone, jumpDone}
    for i, chip in ipairs(circuitLabels) do
        local done = completed[i]
        local caption = CoreLocalization.text(localeId, circuitKeys[i])
        if done then
            caption = "✓ " .. caption
        elseif i == 3 and best > 0 then
            caption = CoreLocalization.text(localeId, "CIRCUIT_ACTION_JUMP_PROGRESS",
                math.clamp(math.floor(best), 0, RoundCircuit.ParkourTarget), RoundCircuit.ParkourTarget)
        end
        chip.Text = caption
        chip.TextColor3 = done and UITheme.Colors.Green or UITheme.Colors.Text
        chip.BackgroundColor3 = done and UITheme.Colors.Green:Lerp(UITheme.Colors.Panel, 0.86)
            or UITheme.Colors.PanelRaised
    end
end

local bgCorner = Instance.new("UICorner")
bgCorner.CornerRadius = UDim.new(1, 0)
bgCorner.Parent = barBg

local fill = Instance.new("Frame")
fill.Name = "IntensityFill"
fill.Size = UDim2.fromScale(0.08, 1)
fill.BackgroundColor3 = UITheme.Colors.Blue
fill.BorderSizePixel = 0
fill.Parent = barBg

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = fill

local gradient = Instance.new("UIGradient")
gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 190, 255)),
    ColorSequenceKeypoint.new(0.55, Color3.fromRGB(175, 120, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 85, 70)),
})
gradient.Parent = fill


-- One layout state; camera/viewport changes must not restore a hidden
-- bonus column or put the visible objective back into its old narrow slot.
local columnMode = "standard"

local function applyColumns(tinyHeight)
    local urgent = columnMode == "urgent"
    local compact = columnMode == "compact"
    shard.Visible = not (urgent or compact)
    challenge.Visible = not urgent
    status.BackgroundTransparency = urgent and 0.04 or 0.18
    statusTextConstraint.MaxTextSize = urgent and (tinyHeight and 21 or 24) or 18
    status.TextXAlignment = urgent and Enum.TextXAlignment.Center or Enum.TextXAlignment.Right
    if urgent then
        status.Size = UDim2.fromScale(0.95, 0.48)
    elseif compact then
        challenge.Position = UDim2.fromScale(0.025, 0.12)
        challenge.Size = UDim2.fromScale(0.46, 0.43)
        status.Size = UDim2.fromScale(0.46, 0.43)
    else
        shard.Size = UDim2.fromScale(tinyHeight and 0.24 or 0.27, 0.43)
        challenge.Position = UDim2.fromScale(tinyHeight and 0.275 or 0.31, 0.12)
        challenge.Size = UDim2.fromScale(tinyHeight and 0.35 or 0.32, 0.43)
        status.Size = UDim2.fromScale(tinyHeight and 0.32 or 0.34, 0.43)
    end
end

local function applyResponsiveLayout()
    if not touchDevice then
        root.AnchorPoint = Vector2.new(0.5, 1)
        root.Position = UDim2.new(0.5, 0, 1, -18)
        root.Size = UDim2.new(0.82, 0, 0, 54)
        sizeConstraint.MinSize = Vector2.new(250, 48)
        applyColumns(false)
        return
    end

    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local profile = UIResponsive.mobileProfile(viewport)
    local criticalMin = UIResponsive.criticalTextMin(viewport)
    shardTextConstraint.MinTextSize = math.max(12, criticalMin - 1)
    challengeTextConstraint.MinTextSize = criticalMin
    statusTextConstraint.MinTextSize = criticalMin

    root.AnchorPoint = Vector2.new(0.5, 1)
    root.Position = UDim2.new(0.5, 0, 1, -profile.roundFocusBottomOffset)
    root.Size = UDim2.new(
        profile.roundFocusWidthScale,
        0,
        0,
        profile.roundFocusHeight
    )
    sizeConstraint.MinSize = Vector2.new(
        profile.veryNarrow and 220 or 250,
        profile.roundFocusHeight
    )

    applyColumns(profile.tinyHeight)
    barBg.Position = UDim2.fromScale(0.025, profile.tinyHeight and 0.70 or 0.68)
    barBg.Size = UDim2.fromScale(0.95, profile.tinyHeight and 0.12 or 0.14)
end
applyResponsiveLayout()

local responsiveCamera = nil
local viewportConnection = nil

local function bindResponsiveCamera(camera)
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end

    responsiveCamera = camera
    if responsiveCamera then
        applyResponsiveLayout()
        viewportConnection = responsiveCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyResponsiveLayout)
    end
end

bindResponsiveCamera(workspace.CurrentCamera)

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    bindResponsiveCamera(workspace.CurrentCamera)
end)

local currentState = nil
local visibleToken = 0
local completedChallengeId = nil
local lastNotifiedPeakTier = 0
local isHiding = false
local lastIntensityScale = nil
-- One cancellable Tween per visual target. Prevents fade/re-entry races and
-- avoids spawning new tweens during repeated server countdown snapshots.
local activeTweens = {}

local function transition(target, duration, properties, easing)
    local previous = activeTweens[target]
    if previous then
        previous:Cancel()
        activeTweens[target] = nil
    end
    if player:GetAttribute("ReduceMotion") == true then
        for key, value in pairs(properties) do
            target[key] = value
        end
        return
    end
    local tween = TweenService:Create(
        target,
        TweenInfo.new(
            duration,
            easing or Enum.EasingStyle.Quad,
            Enum.EasingDirection.Out
        ),
        properties
    )
    activeTweens[target] = tween
    tween:Play()
end


local function shardCount()
    return math.max(0, math.floor(tonumber(player:GetAttribute("RoundChaosShards")) or 0))
end

local function setColumnMode(mode)
    if columnMode == mode then return end
    columnMode = mode
    applyResponsiveLayout()
    if mode == "urgent" then
        local previous = activeTweens[scale]
        if previous then
            previous:Cancel()
            activeTweens[scale] = nil
        end
        scale.Scale = 1
    end
end

local function challengeProgress(state)
    local metric = state and state.challengeMetric
    if metric == "shards" then
        return math.max(0, math.floor(tonumber(player:GetAttribute("RoundChaosShards")) or 0))
    elseif metric == "pads" then
        return math.max(0, math.floor(tonumber(player:GetAttribute("RoundMechanicUses")) or 0))
    elseif metric == "nearMisses" then
        return math.max(0, math.floor(tonumber(player:GetAttribute("RoundNearMisses")) or 0))
    elseif metric == "momentum" then
        return math.max(0, math.floor(tonumber(player:GetAttribute("RoundMomentumBest")) or 0))
    elseif metric == "flow" then
        return (tonumber(player:GetAttribute("RoundFlowCoins")) or 0) > 0 and 1 or 0
    elseif metric == "highGround" then
        -- Live progress mirrors a server-confirmed, stable physical
        -- landing. The local client cannot award mastery or currency.
        return math.clamp(math.floor(tonumber(
            player:GetAttribute("RoundPeakTier")) or 0), 0, 4)
    elseif metric == "parkour" then
        return math.clamp(math.floor(tonumber(player:GetAttribute("RoundParkourBest")) or 0), 0, 7)
    elseif metric == "circuit" then
        return RoundCircuit.progress(player:GetAttribute("RoundChaosShards"),
            player:GetAttribute("RoundMechanicUses"), player:GetAttribute("RoundParkourBest"))
    end
    return 0
end

local function dangerStatusLabel(disasterId, value, seconds)
    if seconds <= 5 then
        return CoreLocalization.text(localeId, "SURVIVE")
            .. "  "
            .. tostring(math.max(0, math.floor(seconds)))
            .. "s",
            Color3.fromRGB(255, 105, 92)
    end

    local base = CoreLocalization.hazardName(localeId, disasterId)
        or CoreLocalization.text(localeId, "STAY_ALERT")

    if value >= 1.18 then
        return base .. "  •  " .. CoreLocalization.text(localeId, "INTENSE"),
            Color3.fromRGB(245, 115, 190)
    elseif value >= 1.08 then
        return base .. "  •  " .. CoreLocalization.text(localeId, "FASTER"),
            Color3.fromRGB(235, 175, 105)
    end
    return base, Color3.fromRGB(205, 220, 240)
end

local function imminentHazardOwnsNotice()
    return touchDevice and MobileHudNotices.current() == "imminent-hazard"
end

local function refresh()
    local state = currentState
    local isParticipant = player:GetAttribute("RoundParticipant") == true
    local isEliminated = player:GetAttribute("RoundEliminated") == true

    if not state or state.phase ~= "round" or not isParticipant or isEliminated then
        parkourChip.Visible = false
        refreshCircuitStrip(false)
        setColumnMode("standard")
        if root.Visible and (isEliminated or not isParticipant or player:GetAttribute("ReduceMotion") == true) then
            visibleToken += 1
            isHiding = false
            root.Visible = false
            for _, target in ipairs({root, scale}) do
                local previous = activeTweens[target]
                if previous then
                    previous:Cancel()
                    activeTweens[target] = nil
                end
            end
            root.BackgroundTransparency = 0.12
            scale.Scale = 1
        elseif root.Visible and not isHiding then
            visibleToken += 1
            local token = visibleToken
            isHiding = true
            transition(root, 0.18, {BackgroundTransparency = 1})
            transition(scale, 0.18, {Scale = 0.9})
            task.delay(0.20, function()
                if token == visibleToken and isHiding then
                    root.Visible = false
                    root.BackgroundTransparency = 0.12
                    scale.Scale = 1
                    isHiding = false
                end
            end)
        end
        return
    end

    if not root.Visible or isHiding then
        local wasHidden = not root.Visible
        visibleToken += 1
        isHiding = false
        if wasHidden then
            root.BackgroundTransparency = 1
            scale.Scale = 0.9
        end
        root.Visible = true
        transition(root, 0.20, {BackgroundTransparency = 0.12})
        transition(scale, 0.22, {Scale = 1}, Enum.EasingStyle.Back)
    end

    local localAlert = imminentHazardOwnsNotice()
    local urgent = touchDevice and (localAlert or state.finalRush == true or state.overdrive == true)
    -- A bounded skill badge, never a permanent fourth objective.
    -- Yield to urgent mobile status and to final rush on every device.
    local parkour = math.clamp(
        math.floor(tonumber(player:GetAttribute("RoundParkourChain")) or 0),
        0, 7
    )
    parkourChip.Visible = parkour >= 2
        and not urgent
        and state.challengeMetric ~= "circuit"
        and state.finalRush ~= true
        and state.challengeMetric ~= "highGround"
        and state.challengeMetric ~= "parkour"
        and (not touchDevice or player:GetAttribute("VfxQualityTier") ~= "Low")
    if parkourChip.Visible then
        parkourChip.Text = (localeId:sub(1, 2) == "fr"
            and "ENCHAÎNEMENT ×" or "JUMP CHAIN ×") .. tostring(parkour)
        parkourChip.TextColor3 = parkour >= 6
            and UITheme.Colors.Gold or UITheme.Colors.Cyan
    end

    local count = shardCount()
    shard.Text = count == 1
        and CoreLocalization.text(localeId, "SHARD_ONE")
        or CoreLocalization.text(localeId, "SHARDS_COUNT", count)

    -- Keep the survival-only HUD throughout the same three guided rounds,
    -- including when DataStore has not yet loaded or is temporarily offline.
    local played = FirstTimeExperience.effectiveGames(
        player:GetAttribute("Games"), player:GetAttribute("SessionRoundsPlayed")
    )
    local rookieRound = FirstTimeExperience.isGuidedPhase(played, state.phase)
    -- On Android a shards challenge already includes the shard count
    -- (e.g. "ÉCLATS 0/2"). Avoid displaying the same value twice.
    local compact = (rookieRound and count <= 0)
        or (touchDevice and (state.challengeMetric == "shards" or state.challengeMetric == "circuit"))
    setColumnMode(if urgent then "urgent" elseif compact then "compact" else "standard")
    local challengeId = state.challengeId
    local challengeTarget = math.max(1, math.floor(tonumber(state.challengeTarget) or 1))
    local progress = math.min(challengeTarget, challengeProgress(state))
    refreshCircuitStrip(challengeId ~= nil and state.challengeMetric == "circuit"
        and not rookieRound and not urgent and not state.finalRush and not state.overdrive
        and progress < challengeTarget)
    if state.finalRush then
        challenge.Text = CoreLocalization.text(localeId, "SURVIVE")
        challenge.TextColor3 = UITheme.Colors.Orange
        challenge.BackgroundColor3 = UITheme.Colors.Red:Lerp(UITheme.Colors.PanelSoft, 0.82)
        completedChallengeId = nil
    elseif rookieRound then
        challenge.Text = CoreLocalization.text(localeId, "STAY_ALIVE")
        challenge.TextColor3 = UITheme.Colors.Text
        challenge.BackgroundColor3 = UITheme.Colors.PanelSoft
        completedChallengeId = nil
    elseif challengeId then
        local completed = progress >= challengeTarget
        local challengeShort = CoreLocalization.challengeShort(
            localeId,
            state.challengeId,
            tostring(state.challengeShort or CoreLocalization.text(localeId, "ROUND_CHALLENGE"))
        )
        challenge.Text = completed
            and (CoreLocalization.text(localeId, "DONE") .. "  " .. challengeShort)
            or string.format("%s  %d/%d", challengeShort, progress, challengeTarget)
        challenge.TextColor3 = completed and UITheme.Colors.Green or UITheme.Colors.Text

        challenge.BackgroundColor3 = completed
            and UITheme.Colors.Green:Lerp(UITheme.Colors.PanelSoft, 0.68)
            or UITheme.Colors.PanelSoft
        if completed and completedChallengeId ~= challengeId then
            completedChallengeId = challengeId
            if challenge.Visible and not urgent and not state.overdrive
                and player:GetAttribute("ReduceMotion") ~= true
                and (tonumber(player:GetAttribute("OptionalVfxPressure")) or 0) < 1 then
                scale.Scale = 1.05
                transition(scale, 0.20, {Scale = 1}, Enum.EasingStyle.Back)
            end
        end
    else
        challenge.Text = CoreLocalization.text(localeId, "ROUND_CHALLENGE")
        challenge.TextColor3 = UITheme.Colors.Muted
        challenge.BackgroundColor3 = UITheme.Colors.PanelSoft
        completedChallengeId = nil
    end

    local intensity = math.clamp(tonumber(state.intensity) or 1, 0.85, 1.25)
    local normalized = math.clamp((intensity - 0.85) / 0.40, 0.08, 1)
    if normalized ~= lastIntensityScale then
        lastIntensityScale = normalized
        transition(fill, 0.28, {Size = UDim2.fromScale(normalized, 1)})
    end

    local primaryId = state.disasterIds and state.disasterIds[1]
    local text, color = dangerStatusLabel(
        primaryId,
        intensity,
        tonumber(state.seconds) or 0
    )
    -- The top HUD remains the permanent hazard authority. Reuse only
    -- this existing status pill for a brief, server-confirmed action
    -- at round entry; don't teach a player a disabled arena mechanic.
    local introAction = state.arenaMechanicIntro == true
        and CoreLocalization.arenaMechanicAction(
            localeId, state.arenaName, state.arenaMechanicMode
        ) or nil
    local speedStatus = not rookieRound and state.doubleChaos ~= true
        and SpeedSurgeFeedback.statusKey(primaryId, state.speedTempoPhase, tonumber(state.seconds))
        or nil
    local now = workspace:GetServerTimeNow()
    local networkCue = state.skyNetworkCue and SkyNetworkPresentation.cueKey(
        state.skyNetworkCue, state.roundNumber, player.UserId, now)
    local shieldSeconds = (tonumber(state.seconds) or 0) > 5
        and ShieldCoverageNotice.seconds(state.roundNumber, now)
    if state.finalRush then
        text = CoreLocalization.text(
            localeId,
            "FINAL_RUSH_SECONDS",
            math.max(0, math.floor(tonumber(state.seconds) or 0))
        )
        color = UITheme.Colors.Red
    elseif state.overdrive then
        text = CoreLocalization.text(
            localeId,
            "OVERDRIVE_SECONDS",
            math.max(1, math.floor(tonumber(state.overdriveSeconds) or 1))
        )
        color = UITheme.Colors.Gold
    elseif localAlert then
        -- Only the upper card gives the local action. The lower bar
        -- keeps the round clock instead of a competing tactical verb.
        text = CoreLocalization.text(
            localeId, "SURVIVE_SECONDS",
            math.max(0, math.floor(tonumber(state.seconds) or 0)))
        color = UITheme.Colors.Text
    elseif not rookieRound and state.impactWaveMode == "Sweep" then
        -- During a moving front, the tactical cue is more useful than
        -- repeating INTENSE/FASTER. Keep the actual hazard and timer in
        -- the permanent top HUD, and avoid creating another overlay.
        text = CoreLocalization.text(localeId, "IMPACT_WAVE_SWEEP")
        color = UITheme.Colors.Orange
    elseif not rookieRound and state.impactWaveMode == "Flanks" then
        text = CoreLocalization.text(localeId, "IMPACT_WAVE_FLANKS")
        color = UITheme.Colors.Red
    elseif not rookieRound and state.doubleCollapseUnlocked == true then
        text = CoreLocalization.text(localeId, "DOUBLE_COLLAPSE")
        color = UITheme.Colors.Orange
    elseif networkCue then
        text = CoreLocalization.text(localeId, networkCue)
        color = UITheme.Colors.Green
    elseif not state.doubleChaos and introAction then
        -- First-time players also need one concrete, enabled map action:
        -- climb, move or activate a real arena mechanism. The server
        -- advertises this only during the first six seconds, and only
        -- when that mechanic is active. The permanent top HUD still
        -- owns the danger and countdown; final rush/overdrive remain
        -- higher priority. Reuse the existing pill, never add an overlay.
        text = introAction
        color = UITheme.Colors.Cyan
    elseif speedStatus then
        text = CoreLocalization.text(localeId, speedStatus)
        color = state.speedTempoPhase == "Recover" and UITheme.Colors.Cyan or UITheme.Colors.Violet
    elseif shieldSeconds then
        -- A personal blast-cover cue, never a promise of immunity.
        -- Do not overwrite imminent motion, traversal or time cues.
        text = CoreLocalization.text(localeId, "BLAST_COVER_SECONDS", shieldSeconds)
        color = UITheme.Colors.Green
    elseif state.doubleChaos then
        text = tostring(state.fusionName or CoreLocalization.text(localeId, "CHAOS_FUSION"))
        color = UITheme.Colors.Violet
    elseif rookieRound then
        text = CoreLocalization.text(
            localeId,
            "SURVIVE_SECONDS",
            math.max(0, math.floor(tonumber(state.seconds) or 0))
        )
        color = UITheme.Colors.Text
    end
    -- The top HUD names the disaster; use the phone's stable lower
    -- status for the actual survival goal rather than repeating the name.
    local name = touchDevice and primaryId and CoreLocalization.hazardName(localeId, primaryId)
    if type(name) == "string" and text == name and not urgent and state.doubleChaos ~= true then
        text = CoreLocalization.text(
            localeId, "SURVIVE_SECONDS",
            math.max(0, math.floor(tonumber(state.seconds) or 0)))
        color = UITheme.Colors.Text
    end
    status.Text = text
    status.TextColor3 = color
    status.BackgroundColor3 = urgent and color:Lerp(UITheme.Colors.Panel, 0.86) or UITheme.Colors.PanelSoft

    local secondaryId = state.disasterIds and state.disasterIds[2]
    local disasterAccent = UITheme.disasterAccent(primaryId, UITheme.Colors.Cyan)
    local secondaryAccent = UITheme.disasterAccent(secondaryId, UITheme.Colors.Violet)
    accentRail.BackgroundColor3 = disasterAccent
    fill.BackgroundColor3 = disasterAccent
    accentGradient.Color = state.doubleChaos and secondaryId
        and ColorSequence.new(disasterAccent, secondaryAccent)
        or ColorSequence.new(disasterAccent)
    gradient.Color = state.doubleChaos and secondaryId
        and ColorSequence.new({
            ColorSequenceKeypoint.new(0, disasterAccent),
            ColorSequenceKeypoint.new(0.58, secondaryAccent),
            ColorSequenceKeypoint.new(1, UITheme.Colors.Red),
        })
        or ColorSequence.new({
            ColorSequenceKeypoint.new(0, disasterAccent),
            ColorSequenceKeypoint.new(0.55, disasterAccent:Lerp(UITheme.Colors.Violet, 0.45)),
            ColorSequenceKeypoint.new(1, UITheme.Colors.Red),
        })

    if state.finalRush then
        stroke.Color = UITheme.Colors.Red
        accentRail.BackgroundColor3 = UITheme.Colors.Orange
        accentGradient.Color = ColorSequence.new(UITheme.Colors.Orange)
        shard.TextColor3 = UITheme.Colors.Orange
        gradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, UITheme.Colors.Orange),
            ColorSequenceKeypoint.new(0.5, UITheme.Colors.Red),
            ColorSequenceKeypoint.new(1, UITheme.Colors.Magenta),
        })
    elseif state.overdrive then
        stroke.Color = UITheme.Colors.Gold
        accentRail.BackgroundColor3 = UITheme.Colors.Gold
        accentGradient.Color = ColorSequence.new(UITheme.Colors.Gold)
        shard.TextColor3 = UITheme.Colors.Gold
        gradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, UITheme.Colors.Gold),
            ColorSequenceKeypoint.new(0.55, UITheme.Colors.Cyan),
            ColorSequenceKeypoint.new(1, UITheme.Colors.Violet),
        })
    elseif state.doubleChaos then
        stroke.Color = UITheme.Colors.Violet
        shard.TextColor3 = Color3.fromRGB(215, 165, 255)
    else
        stroke.Color = disasterAccent
        shard.TextColor3 = disasterAccent
    end
end

if touchDevice then
    local lastImminentHazard = imminentHazardOwnsNotice()
    MobileHudNotices.Changed:Connect(function()
        -- With deferred signals, the argument might describe an old
        -- owner. Read the current owner and refresh only on a real edge.
        local imminentHazard = imminentHazardOwnsNotice()
        if imminentHazard == lastImminentHazard then return end
        lastImminentHazard = imminentHazard
        if currentState and currentState.phase == "round" then
            refresh()
        end
    end)
end

ShieldCoverageNotice.Changed:Connect(refresh)
player:GetAttributeChangedSignal("RoundParticipant"):Connect(refresh)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(refresh)
player:GetAttributeChangedSignal("Games"):Connect(refresh)
player:GetAttributeChangedSignal("SessionRoundsPlayed"):Connect(refresh)

player:GetAttributeChangedSignal("RoundNearMisses"):Connect(refresh)
player:GetAttributeChangedSignal("RoundMechanicUses"):Connect(refresh)
player:GetAttributeChangedSignal("RoundMomentumBest"):Connect(refresh)
player:GetAttributeChangedSignal("RoundParkourChain"):Connect(refresh)
player:GetAttributeChangedSignal("RoundParkourBest"):Connect(refresh)
player:GetAttributeChangedSignal("VfxQualityTier"):Connect(refresh)
player:GetAttributeChangedSignal("RoundPeakTier"):Connect(function()
    -- Each increase is confirmed by the server after two grounded
    -- observations of a real deck. Give the player a restrained cue
    -- for intermediate tiers using the already-visible challenge pill.
    -- No extra BillboardGui, timer, animation loop or RemoteEvent.
    local previous = lastNotifiedPeakTier
    local peak = math.clamp(math.floor(tonumber(
        player:GetAttribute("RoundPeakTier")) or 0), 0, 4)
    lastNotifiedPeakTier = peak
    refresh()

    local state = currentState
    if not state or state.phase ~= "round"
        or state.challengeMetric ~= "highGround"
        or state.finalRush or state.overdrive
        or FirstTimeExperience.isGuidedPhase(FirstTimeExperience.effectiveGames(
            player:GetAttribute("Games"), player:GetAttribute("SessionRoundsPlayed")), state.phase)
        or player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true
        or peak <= previous or peak <= 0
        or peak >= (tonumber(state.challengeTarget) or 3)
        or not root.Visible or isHiding or not challenge.Visible then
        return
    end

    challenge.BackgroundColor3 = UITheme.Colors.Green:Lerp(
        UITheme.Colors.PanelSoft, 0.62
    )
    if player:GetAttribute("ReduceMotion") ~= true
        and (tonumber(player:GetAttribute("OptionalVfxPressure")) or 0) < 1 then
        scale.Scale = 1.035
        transition(scale, 0.18, {Scale = 1}, Enum.EasingStyle.Back)
    end
end)
player:GetAttributeChangedSignal("RoundFlowCoins"):Connect(refresh)

player:GetAttributeChangedSignal("RoundChaosShards"):Connect(function()
    local previous = shard.Text
    local previousCompletion = completedChallengeId
    refresh()

    if root.Visible and not isHiding and shard.Visible and shard.Text ~= previous then
        if player:GetAttribute("ReduceMotion") == true
            or (tonumber(player:GetAttribute("OptionalVfxPressure")) or 0) >= 1 then
            shard.TextTransparency = 0
            scale.Scale = 1
        else
            shard.TextTransparency = 0.1
            transition(shard, 0.16, {TextTransparency = 0})
            -- A shard can complete the objective at the same instant.
            -- In that case the longer completion cue owns the scale.
            if completedChallengeId == previousCompletion then
                scale.Scale = 1.04
                transition(scale, 0.18, {Scale = 1}, Enum.EasingStyle.Back)
            end
        end
    end
end)

player:GetAttributeChangedSignal("OptionalVfxPressure"):Connect(function()
    if (tonumber(player:GetAttribute("OptionalVfxPressure")) or 0) < 1 then return end
    for _, target in ipairs({scale, shard}) do
        local previous = activeTweens[target]
        if previous then previous:Cancel(); activeTweens[target] = nil end
    end
    scale.Scale = 1
    shard.TextTransparency = 0
end)

player:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    -- A setting change during a running transition must stop that tween
    -- immediately. This also invalidates a pending delayed hide callback.
    for target, tween in pairs(activeTweens) do
        tween:Cancel()
        activeTweens[target] = nil
    end
    if isHiding then
        visibleToken += 1
        isHiding = false
        root.Visible = false
    end
    root.BackgroundTransparency = 0.12
    scale.Scale = 1
    shard.TextTransparency = 0
    if lastIntensityScale then
        fill.Size = UDim2.fromScale(lastIntensityScale, 1)
    end
    refresh()
end)

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local number = tonumber(state.roundNumber)
    local previousNumber = currentState and tonumber(currentState.roundNumber)
    if number and previousNumber and number < previousNumber then return end
    if state.phase ~= "round" or (currentState and currentState.roundNumber ~= state.roundNumber) then
        lastNotifiedPeakTier = 0
        completedChallengeId = nil
    end
    currentState = state
    refresh()
end))
