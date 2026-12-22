local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")
local GuiService = game:GetService("GuiService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local UIResponsive = require(ReplicatedStorage.Shared.UIResponsive)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local WarningRules = require(ReplicatedStorage.Shared.HazardWarningSignatureRules)
local TornadoVisualBindRules = require(ReplicatedStorage.Shared.TornadoVisualBindRules)
local TornadoWindRules = require(ReplicatedStorage.Shared.TornadoWindRules)
local LavaGuidanceRules = require(ReplicatedStorage.Shared.LavaGuidanceRules)
local HarborSweepGuidance = require(ReplicatedStorage.Shared.HarborSweepGuidance)
local HazardAudioFocus = require(ReplicatedStorage.Shared.HazardAudioFocus)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)
local EmergencyEscapeRules = require(ReplicatedStorage.Shared.EmergencyEscapeRules)
local JumpRouteCueRules = require(ReplicatedStorage.Shared.JumpRouteCueRules)
local JumpRouteHazards = require(ReplicatedStorage.Shared.JumpRouteHazards)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local folder = Instance.new("Folder")
folder.Name = "HazardRouteReadabilityLocal"
folder.Parent = workspace

local cueGui = Instance.new("ScreenGui")
cueGui.Name = "HazardReadabilityCue"
cueGui.ResetOnSpawn = false
cueGui.IgnoreGuiInset = true
cueGui.DisplayOrder = 19
cueGui.Parent = player:WaitForChild("PlayerGui")

local cue = Instance.new("Frame")
cue.Name = "NearestHazardCue"
cue.AnchorPoint = Vector2.new(0.5, 0)
cue.Position = UDim2.fromScale(0.5, 0.20)
cue.Size = UDim2.fromOffset(230, 42)
cue.BackgroundColor3 = UITheme.Colors.Panel
cue.BackgroundTransparency = 0.05
cue.BorderSizePixel = 0
cue.Visible = false
cue.Parent = cueGui
UITheme.addCorner(cue, UITheme.Corners.Small)
UITheme.addGradient(cue, UITheme.Colors.PanelRaised, UITheme.Colors.Panel, 90)

-- The client's real danger instruction must preempt optional cash/route
-- toasts *as soon as the warning is selected*, not 250 ms later when
-- the district compass polls the other ScreenGui. Reuse the existing
-- one-notification lane; the phase timer and touch controls are separate.
-- A real nearby hazard now owns the lane even during the optional intro.
local hazardNoticeClaimed = false
local hazardNoticeMode
local clockFits = true
local renderedTenths = nil
local function showUrgentCue(mode)
    cue.Visible = mode ~= nil
    if not UserInputService.TouchEnabled then return end
    if mode and (not hazardNoticeClaimed or hazardNoticeMode ~= mode) then
        hazardNoticeMode = mode
        hazardNoticeClaimed = MobileHudNotices.claim(
            "imminent-hazard", MobileHudNotices.ImminentHazardPriority, mode
        )
    elseif not mode and hazardNoticeClaimed then
        MobileHudNotices.release("imminent-hazard")
        hazardNoticeClaimed, hazardNoticeMode = false, nil
    end
end

local cueStroke = UITheme.addStroke(cue, UITheme.Colors.Red, 2, 0.12)

local cueBadge = Instance.new("TextLabel")
cueBadge.Size = UDim2.fromOffset(38, 34)
cueBadge.Position = UDim2.fromOffset(4, 4)
cueBadge.BackgroundColor3 = UITheme.Colors.Red
cueBadge.BackgroundTransparency = 0.02
cueBadge.BorderSizePixel = 0
cueBadge.Font = Enum.Font.GothamBlack
cueBadge.TextColor3 = UITheme.Colors.Panel
cueBadge.TextScaled = true
cueBadge.Text = "!"
cueBadge.Parent = cue
UITheme.addCorner(cueBadge, UITheme.Corners.Small)
UITheme.addTextConstraint(cueBadge, 15, 23)

local cueText = Instance.new("TextLabel")
cueText.Position = UDim2.fromOffset(48, 4)
cueText.Size = UDim2.new(1, -54, 1, -8)
cueText.BackgroundTransparency = 1
cueText.Font = Enum.Font.GothamBlack
cueText.TextColor3 = UITheme.Colors.Text
cueText.TextScaled = true
cueText.TextXAlignment = Enum.TextXAlignment.Left
cueText.Text = CoreLocalization.text(localeId, "DANGER")
cueText.Parent = cue
UITheme.addTextConstraint(cueText, 14, 21)

-- The verb owns the main line. Source and clock have independent lanes
-- so a change from "GET READY" to "JUMP!" never resizes the countdown.
local cueSource = Instance.new("TextLabel")
cueSource.Name = "WarningSource"
cueSource.BackgroundTransparency = 1
cueSource.Font = Enum.Font.GothamBold
cueSource.TextColor3 = UITheme.Colors.Muted
cueSource.TextSize = 11
cueSource.TextXAlignment = Enum.TextXAlignment.Left
cueSource.Text = ""
cueSource.Parent = cue

local cueClock = Instance.new("TextLabel")
cueClock.Name = "ImpactCountdown"
cueClock.AnchorPoint = Vector2.new(1, 0.5)
cueClock.Position = UDim2.new(1, -6, 0.5, 0)
cueClock.Size = UDim2.fromOffset(48, 23)
cueClock.BackgroundColor3 = UITheme.Colors.Panel
cueClock.BackgroundTransparency = 0.05
cueClock.BorderSizePixel = 0
cueClock.Font = Enum.Font.GothamBlack
cueClock.TextColor3 = UITheme.Colors.Text
cueClock.TextSize = 13
cueClock.Text = ""
cueClock.Visible = false
cueClock.Parent = cue
UITheme.addCorner(cueClock, UITheme.Corners.Small)

local clockRail = Instance.new("Frame")
clockRail.Name = "ImpactTimeRail"
clockRail.Size = UDim2.new(1, -8, 0, 2)
clockRail.Position = UDim2.new(0, 4, 1, -3)
clockRail.BackgroundColor3 = UITheme.Colors.PanelSoft
clockRail.BorderSizePixel = 0
clockRail.Visible = false
clockRail.Parent = cueClock
UITheme.addCorner(clockRail, UITheme.Corners.Pill)

local clockFill = Instance.new("Frame")
clockFill.Name = "Remaining"
clockFill.BorderSizePixel = 0
clockFill.BackgroundColor3 = UITheme.Colors.Red
clockFill.Parent = clockRail
UITheme.addCorner(clockFill, UITheme.Corners.Pill)
local renderedClockProgress = nil

local offscreenArrow = Instance.new("TextLabel")
offscreenArrow.Name = "OffscreenHazardArrow"
offscreenArrow.AnchorPoint = Vector2.new(0.5, 0.5)
offscreenArrow.Size = UDim2.fromOffset(42, 42)
offscreenArrow.BackgroundColor3 = UITheme.Colors.Panel
offscreenArrow.BackgroundTransparency = 0.14
offscreenArrow.BorderSizePixel = 0
offscreenArrow.Font = Enum.Font.GothamBlack
offscreenArrow.Text = "!"
offscreenArrow.TextColor3 = UITheme.Colors.Red
offscreenArrow.TextScaled = true
offscreenArrow.Visible = false
offscreenArrow.ZIndex = 4
offscreenArrow.Parent = cueGui
UITheme.addCorner(offscreenArrow, UITheme.Corners.Pill)
local offscreenStroke = UITheme.addStroke(offscreenArrow, UITheme.Colors.Red, 1.4, 0.24)
UITheme.addTextConstraint(offscreenArrow, 18, 28)

local cameraConnection = nil
local mobileLayout = nil

local function applyCueLayout()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local profile = UIResponsive.mobileProfile(viewport)
    local cueHeight = profile.tinyHeight and 34 or (profile.compactHeight and 38 or 42)
    local cueWidth = profile.veryNarrow and 210 or 230
    local cueTop = profile.topHeight + (profile.tinyHeight and 8 or 10)
    if UserInputService.TouchEnabled then
        local inset = GuiService:GetGuiInset()
        mobileLayout = UIResponsive.mobileHazardCue(viewport, inset.Y)
        cueHeight, cueWidth, cueTop = mobileLayout.height, mobileLayout.width, mobileLayout.top
    end
    local actionOnly = mobileLayout ~= nil and mobileLayout.actionOnly
    clockFits = mobileLayout == nil or mobileLayout.showClock
    cue.Position = UDim2.new(0.5, 0, 0, cueTop)
    cue.Size = UDim2.fromOffset(cueWidth, cueHeight)

    local badgeSize = math.min(32, cueHeight - 8)
    local textLeft = badgeSize + 11
    local textRight = clockFits and 60 or 6
    cueBadge.Size = UDim2.fromOffset(badgeSize, badgeSize)
    cueBadge.Position = UDim2.fromOffset(4, math.floor((cueHeight - badgeSize) * 0.5))
    cueSource.Visible = not actionOnly
    cueSource.Position = UDim2.fromOffset(textLeft, 4)
    cueSource.Size = UDim2.new(1, -(textLeft + textRight), 0, 13)
    cueText.Position = UDim2.fromOffset(textLeft, actionOnly and 3 or 16)
    cueText.Size = UDim2.new(1, -(textLeft + textRight), 1,
        actionOnly and -6 or -19)
    cueClock.Visible = clockFits and renderedTenths ~= nil
end

local function bindCamera()
    if cameraConnection then
        cameraConnection:Disconnect()
        cameraConnection = nil
    end

    local camera = workspace.CurrentCamera
    if camera then
        cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyCueLayout)
    end
    applyCueLayout()
end

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()

local currentPhase = "waiting"
local lastRoundNumber = nil
local finalRush = false
local warningStates = {}
local pendingWarnings = {}
local loopStarted = false
local ensureRenderLoop
local removingCharacter = nil
local threatCandidates = {}
local displayedWarning = nil
local blastArrows = nil
local sweepBands = {}
local WALK_PROBE_FRACTIONS = {1, 0.5}
local currentArenaId = nil
local trackedTornado = nil
local tornadoExposed = false

local function tornadoZone()
    local model = workspace:FindFirstChild("RoundTornado")
    local zone = TornadoVisualBindRules.zone(model)
    if not zone or lastRoundNumber == nil or model:GetAttribute("Round") ~= lastRoundNumber then
        return nil
    end
    return zone
end

local trackedLava = nil
local lavaMode = nil

local function activeLava()
    local lava = workspace:FindFirstChild("RoundLava")
    return LavaGuidanceRules.matchesRound(lava, lastRoundNumber) and lava or nil
end

local SUPPORTED = {
    Meteor = true,
    Bomb = true,
    JumpShock = true,
    Freeze = true,
}

local WARNING_NAMES = {
    MeteorWarning = true,
    BombWarning = true,
    JumpShockWarning = true,
    FreezeWarning = true,
}

local KIND_COLORS = {
    Meteor = Color3.fromRGB(255, 175, 70),
    Bomb = Color3.fromRGB(255, 75, 75),
    JumpShock = Color3.fromRGB(100, 185, 255),
    Freeze = Color3.fromRGB(164, 232, 241),
}

local KIND_DISASTER_IDS = {
    Meteor = "Meteors",
    Bomb = "Bombs",
}

local SOURCE_KEYS = {
    Meteor = "ALERT_METEOR",
    Bomb = "ALERT_BOMB",
    JumpShock = "ALERT_SHOCK",
    Freeze = "ALERT_FREEZE",
    Harbor = "ALERT_SWEEP",
    Tornado = "ALERT_TORNADO",
    Lava = "ALERT_LAVA",
}

local KIND_BADGES = {
    Meteor = "◆",
    Bomb = "▰",
    JumpShock = "↑",
    Freeze = "✳",
    Harbor = "!",
    Tornado = "»",
    Lava = "▲",
}

local function renderAction(kind, color, action, remaining, duration, passiveWave)
    local source = CoreLocalization.text(localeId, SOURCE_KEYS[kind])
    if cueSource.Text ~= source then cueSource.Text = source end
    if cueText.Text ~= action then cueText.Text = action end
    if cueStroke.Color ~= color then
        cueStroke.Color = color
        cueBadge.BackgroundColor3 = color
        clockFill.BackgroundColor3 = color
    end
    -- Do not show the actual upward arrow until it is time to jump.
    local badge = KIND_BADGES[kind]
    if kind == "JumpShock" then
        if passiveWave then badge = "≈"
        elseif not WarningRules.jumpActionWindow(remaining) then badge = "···" end
    end
    if cueBadge.Text ~= badge then cueBadge.Text = badge end

    local tenths = WarningRules.displayTenths(remaining)
    if renderedTenths ~= tenths then
        renderedTenths = tenths
        cueClock.Text = tenths and CoreLocalization.text(
            localeId, "ALERT_SECONDS", tenths / 10) or ""
        cueClock.Visible = clockFits and tenths ~= nil
    end
    local progress = WarningRules.clockProgress(tenths, duration)
    if progress ~= renderedClockProgress then
        renderedClockProgress = progress
        if progress then clockFill.Size = UDim2.fromScale(progress, 1) end
    end
    clockRail.Visible = progress ~= nil and player:GetAttribute("ReduceMotion") ~= true
end

local function quality()
    return VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"),
        UserInputService.TouchEnabled)
end

local function rootPart()
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if character ~= removingCharacter and humanoid and humanoid.Health > 0
        and root and root:IsA("BasePart") and root:IsDescendantOf(workspace) then
        return root
    end
    return nil
end

local function releasePending(warning)
    local list = pendingWarnings[warning]
    if not list then return end
    pendingWarnings[warning] = nil
    for _, connection in ipairs(list) do
        connection:Disconnect()
    end
end

local function destroyState(warning)
    releasePending(warning)
    warningStates[warning] = nil
end

local function makeArrowPart(name, color)
    local part = Instance.new("Part")
    part.Name = name
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.Material = Enum.Material.Neon
    part.Color = color
    part.Transparency = 1
    part.Size = Vector3.new(1.5, 0.06, 0.18)
    part.Parent = folder
    return part
end

-- Storm Harbor cargo and tornado retreats are mutually exclusive
-- foreground cues. Reuse the same two pieces and adaptive loop.
local walkArrows = nil

local function hideWalkArrows()
    if not walkArrows then return end
    for _, part in ipairs(walkArrows) do
        if part and part.Parent then part.Transparency = 1 end
    end
end

local ESCAPE_INK = Color3.fromRGB(255, 242, 170)

local function drawWalkExit(direction, characterRoot, tier, now, surfaceY)
    if not walkArrows or not walkArrows[1].Parent
        or not walkArrows[2].Parent then
        walkArrows = {
            makeArrowPart("LocalWalkExitLeft", ESCAPE_INK),
            makeArrowPart("LocalWalkExitRight", ESCAPE_INK),
        }
    end
    local lateral = Vector3.new(direction.Z, 0, -direction.X)
    local rootPosition = characterRoot.Position
    local origin = Vector3.new(rootPosition.X, surfaceY + 0.08, rootPosition.Z)
        + direction * 3.0
    local yaw = math.atan2(-direction.X, -direction.Z)
    local fixed = UserInputService.TouchEnabled or player:GetAttribute("ReduceMotion") == true
    local pulse = fixed and 0 or (math.sin(now * 5) + 1) * 0.5
    local transparency = (tier.Name == "Low" and 0.35 or 0.22)
        + pulse * 0.16
    for index, part in ipairs(walkArrows) do
        local side = index == 1 and -1 or 1
        part.CFrame = CFrame.new(origin + lateral * side * 0.52)
            * CFrame.Angles(0, yaw - side * math.rad(43), 0)
        part.Size = Vector3.new(
            tier.Name == "High" and 2.1 or 1.75, 0.065, 0.25
        )
        part.Transparency = math.clamp(transparency, 0, 0.9)
    end
end

local function currentArena()
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    if arena and (not currentArenaId or arena:GetAttribute("VariantId") == currentArenaId) then
        return arena
    end
    return nil
end

local function harborSweepFolder()
    local arena = currentArena()
    if not arena or arena:GetAttribute("VariantId") ~= "Harbor" then
        return nil, nil
    end
    local mechanics = arena:FindFirstChild("Mechanics")
    local sweep = mechanics and mechanics:FindFirstChild("HarborCargoSweep")
    local base = arena:FindFirstChild("Base")
    if not sweep or not base or not base:IsA("BasePart") then
        return nil, nil
    end
    return sweep, base
end

local function harborWaveActive()
    local sweep = harborSweepFolder()
    if not sweep then return false end
    for _, band in ipairs(sweep:GetChildren()) do
        if band:IsA("BasePart") then
            local phase = band:GetAttribute("HarborSweepPhase")
            if phase == "Warning" or phase == "Pulse" then
                return true
            end
        end
    end
    return false
end

local function createState(warning, snapshot)
    if warningStates[warning] or not warning:IsA("BasePart") then
        return
    end
    local kind = snapshot.Kind
    warningStates[warning] = {
        kind = kind,
        candidate = {warning = warning,
            key = kind .. ":" .. tostring(warning.Position)},
        roundNumber = snapshot.RoundNumber,
        startedAt = snapshot.StartedAt,
        duration = snapshot.Duration,
        endSize = snapshot.EndSize,
    }

    if ensureRenderLoop then
        ensureRenderLoop()
    end
end

local function maybeBind(instance)
    if not instance:IsA("BasePart") or not WARNING_NAMES[instance.Name]
        or instance.Parent ~= workspace or warningStates[instance] then
        return
    end

    -- A late WarningKind without WarningEndSize cannot yield a truthful
    -- escape direction. Wait for the same complete server snapshot as the
    -- companion world-label controller; release watchers on removal.
    local snapshot = WarningRules.snapshot(instance, workspace:GetServerTimeNow())
    if snapshot and snapshot.RoundNumber and SUPPORTED[snapshot.Kind] then
        releasePending(instance)
        createState(instance, snapshot)
        return
    end
    if pendingWarnings[instance] then return end

    local watchers = {}
    pendingWarnings[instance] = watchers
    for _, attribute in ipairs({
        "WarningKind", "WarningStartedAt", "WarningDuration",
        "WarningStartSize", "WarningEndSize", "WarningRound",
    }) do
        table.insert(watchers,
            instance:GetAttributeChangedSignal(attribute):Connect(function()
                if instance.Parent == workspace then
                    maybeBind(instance)
                else
                    releasePending(instance)
                end
            end))
    end
    maybeBind(instance)
end

local function hideBlastArrows()
    if not blastArrows then return end
    for _, part in ipairs(blastArrows) do
        if part and part.Parent then part.Transparency = 1 end
    end
end

local function clearLocalGuidance()
    trackedTornado, tornadoExposed = nil, false
    trackedLava, lavaMode = nil, nil
    displayedWarning = nil
    showUrgentCue(nil)
    HazardAudioFocus.set(nil, nil, nil)
    offscreenArrow.Visible = false
    hideBlastArrows()
    hideWalkArrows()
end

local function isParticipant()
    return currentPhase == "round"
        and player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
end

local function makeWalkProbe(root, humanoid, sourceSweep)
    local arena = currentArena()
    if not arena or humanoid.FloorMaterial == Enum.Material.Air then return nil end
    local origin = root.Position
    local lava = workspace:FindFirstChild("RoundLava")
    if JumpRouteCueRules.lavaAtRoot(origin, lava) then return nil end
    -- An incomplete nearby warning is not a clean bill of health.
    for warning in pairs(pendingWarnings) do
        local stampedRound = WarningRules.roundId(warning:GetAttribute("WarningRound"))
        if warning.Parent == workspace and (not stampedRound or stampedRound == lastRoundNumber)
            and warning.Name ~= "JumpShockWarning"
            and warning.Name ~= "FreezeWarning"
            and (warning.Position - origin).Magnitude <= 32 then return nil end
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = {arena}
    params.RespectCanCollide = true
    params.IgnoreWater = true
    params.CollisionGroup = root.CollisionGroup

    local down = Vector3.new(0, -math.clamp(
        humanoid.HipHeight + root.Size.Y * 0.5 + 2, 4, 6), 0)
    local foot = workspace:Raycast(origin, down, params)
    if not foot or foot.Normal.Y < 0.6
        or not JumpRouteCueRules.safeLandingSurface(foot.Instance) then return nil end
    table.clear(sweepBands)
    JumpRouteHazards.readSweeps(arena, sweepBands)
    return function(direction, distance)
        local travel = direction * distance
        local finish = origin + travel
        if JumpRouteCueRules.lavaAtRoot(finish, lava) then return false end
        for _, band in ipairs(sweepBands) do
            if band ~= sourceSweep and JumpRouteCueRules.activeSweepOnPath(
                origin, finish, band
            ) then return false end
        end
        local bodySize = Vector3.new(
            math.max(1.6, root.Size.X * 0.8), 2.8,
            math.max(1.0, root.Size.Z * 0.8))
        if workspace:Blockcast(CFrame.new(origin), bodySize, travel, params) then return false end
        -- A walking suggestion stays on one continuous support, never
        -- across a gap between individually reachable jump platforms.
        for _, fraction in ipairs(WALK_PROBE_FRACTIONS) do
            local hit = workspace:Raycast(origin + travel * fraction, down, params)
            if not hit or hit.Instance ~= foot.Instance or hit.Normal.Y < 0.6
                or math.abs(hit.Position.Y - foot.Position.Y) > 0.8 then return false end
        end
        return true
    end, foot.Position.Y
end

local function drawBlastExit(state, root, direction, tier, now, surfaceY)
    if not blastArrows or not blastArrows[1].Parent or not blastArrows[2].Parent then
        blastArrows = {
            makeArrowPart("HazardEscapeLeft", ESCAPE_INK),
            makeArrowPart("HazardEscapeRight", ESCAPE_INK),
        }
    end
    local lateral = Vector3.new(direction.Z, 0, -direction.X)
    local rootPosition = root.Position
    local origin = Vector3.new(rootPosition.X, surfaceY + 0.08, rootPosition.Z)
        + direction * 3.1
    local yaw = math.atan2(-direction.X, -direction.Z)
    local fixed = UserInputService.TouchEnabled or player:GetAttribute("ReduceMotion") == true
    local pulse = fixed and 0 or (math.sin(now * 5) + 1) * 0.5
    local transparency = (tier.Name == "Low" and 0.42 or 0.28) + pulse * 0.20
        + (finalRush and 0.10 or 0)
    local isBomb = state.kind == "Bomb"
    local spread = isBomb and 0.60 or 0.48
    local arrowAngle = isBomb and 56 or 38
    for index, part in ipairs(blastArrows) do
        local side = index == 1 and -1 or 1
        part.Size = Vector3.new(tier.Name == "High" and 1.9 or 1.6,
            0.06, isBomb and 0.26 or 0.18)
        part.CFrame = CFrame.new(origin + lateral * side * spread)
            * CFrame.Angles(0, yaw - side * math.rad(arrowAngle), 0)
        part.Transparency = math.clamp(transparency, 0, 0.9)
    end
end

workspace.ChildAdded:Connect(maybeBind)
workspace.ChildRemoved:Connect(function(instance)
    destroyState(instance)
    if instance == displayedWarning then
        clearLocalGuidance()
    end
end)

for _, child in ipairs(workspace:GetChildren()) do
    maybeBind(child)
end

stateEvent.OnClientEvent:Connect(require(ReplicatedStorage.Shared.RoundSnapshotOrder).observer(function(state)
    if type(state) ~= "table" or type(state.phase) ~= "string" then
        return
    end
    local candidate = tonumber(state.roundNumber)
    local roundNumber = candidate and candidate == candidate
        and candidate >= 1 and candidate < math.huge
        and candidate == math.floor(candidate) and candidate or nil
    if roundNumber and lastRoundNumber and roundNumber < lastRoundNumber then
        -- Do not resurrect offscreen arrows or obsolete "JUMP!" prompts
        -- when a delayed previous-round packet arrives during results.
        return
    end
    local newRound = roundNumber ~= nil and lastRoundNumber ~= nil
        and roundNumber ~= lastRoundNumber
    if roundNumber then lastRoundNumber = roundNumber end
    local nextPhase = state.phase
    if nextPhase ~= currentPhase or newRound then
        clearLocalGuidance()
    end
    currentPhase = nextPhase
    finalRush = currentPhase == "round" and state.finalRush == true
    currentArenaId = type(state.arenaId) == "string" and state.arenaId or nil

    if ensureRenderLoop then ensureRenderLoop() end
end))

local function syncParticipation()
    if not isParticipant() then
        clearLocalGuidance()
    elseif ensureRenderLoop then
        ensureRenderLoop()
    end
end

player:GetAttributeChangedSignal("RoundParticipant"):Connect(syncParticipation)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(syncParticipation)
player.CharacterRemoving:Connect(function(character)
    if not player.Character or character == player.Character then
        removingCharacter = character
        clearLocalGuidance()
    end
end)
player.CharacterAdded:Connect(function(character)
    if character == player.Character then
        removingCharacter = nil
        syncParticipation()
    end
end)

local function frozenHumanoid()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0
        and humanoid:GetAttribute("ChaosFrozen") == true then return humanoid end
    return nil
end

ensureRenderLoop = function()
    if loopStarted or not isParticipant() then
        return
    end
    loopStarted = true

    task.spawn(function()
        while isParticipant() do
            if next(warningStates) == nil and not frozenHumanoid() and not harborWaveActive()
                and not tornadoZone() and not activeLava() then
                clearLocalGuidance()
                task.wait(0.18)
                continue
            end

            local tier = quality()
            local cadence = tier.Name == "Low" and 0.12 or 0.075
            task.wait(cadence)

            -- A round may finish, the map may change or warnings may be
            -- removed during the wait. Never revive stale escape arrows
            -- over the result screen or the next arena's onboarding.
            if not isParticipant() then break end
            local windZone, flood = tornadoZone(), activeLava()
            if next(warningStates) == nil and not frozenHumanoid() and not harborWaveActive()
                and not windZone and not flood then
                clearLocalGuidance()
                continue
            end

            local root = rootPart()
            if not root then
                clearLocalGuidance()
                continue
            end

            local now = os.clock()
            local serverNow = workspace:GetServerTimeNow()
            local shockRemaining = math.huge
            local shockWarning = nil
            local freezeRemaining = math.huge
            local freezeWarning = nil
            table.clear(threatCandidates)
            local sweepFolder, harborFloor = harborSweepFolder()
            local harborGuide = sweepFolder and harborFloor
                and HarborSweepGuidance.select(
                    sweepFolder, root.Position, harborFloor.Position, serverNow
                ) or nil

            -- Select threats before drawing ANY escape arrows. The
            -- previous order drew every overlapping warning, then hid
            -- nearly all of them on Low Android/final rush, wasting
            -- geometry writes and prioritizing deepest exposure even
            -- when another already-dangerous bomb was about to land.
            for warning, state in pairs(warningStates) do
                if not warning.Parent then
                    destroyState(warning)
                elseif WarningRules.matchesRound(state.roundNumber, currentPhase, lastRoundNumber) then
                    local remaining = WarningRules.window(
                        state.startedAt, state.duration, serverNow
                    )
                    if remaining and remaining > 0.02 then
                        if state.kind == "JumpShock" then
                            if remaining < shockRemaining then
                                shockRemaining = remaining
                                shockWarning = warning
                            end
                        elseif state.kind == "Freeze" then
                            if remaining < freezeRemaining then
                                freezeRemaining, freezeWarning = remaining, warning
                            end
                        else
                            local center = warning.Position + Vector3.new(0, 1, 0)
                            local clearance = WarningRules.escapeClearance(
                                root.Position, center, state.endSize
                            )
                            if clearance then
                                local candidate = state.candidate
                                candidate.clearance = clearance
                                candidate.remaining = remaining
                                candidate.center = center
                                candidate.radius = math.max(1, state.endSize * 0.5)
                                table.insert(threatCandidates, candidate)
                            end
                        end
                    end
                end
            end

            local threat, earliest = WarningRules.selectEscapeThreat(threatCandidates)
            local nearestWarning = threat and threat.warning
            local nearestState = nearestWarning and warningStates[nearestWarning]
            local nearestClearance = threat and threat.clearance or math.huge
            local nearestRemaining = threat and math.min(threat.remaining, earliest) or math.huge

            local humanoid = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
            local windStrength = windZone and TornadoWindRules.zoneStrength(root.Position, windZone.Position) or 0
            tornadoExposed = TornadoWindRules.showExitCue(windStrength,
                windZone ~= nil and windZone == trackedTornado and tornadoExposed)
            trackedTornado = windZone
            lavaMode = flood and LavaGuidanceRules.climbMode(flood, root.Position,
                flood == trackedLava and lavaMode or nil) or nil
            trackedLava = flood
            -- Same emergency precedence on PC and mobile; the world-arrow
            -- and viewport budgets below remain device specific.
            local airborne = not humanoid or humanoid.FloorMaterial == Enum.Material.Air
            local cueMode = WarningRules.foregroundCue(
                nearestClearance, nearestRemaining, shockRemaining, harborGuide ~= nil,
                freezeRemaining, humanoid and humanoid:GetAttribute("ChaosFrozen") == true,
                lavaMode, tornadoExposed, airborne
            )
            local touch = UserInputService.TouchEnabled
            local showCue = cueMode == "escape"
            local showShock = cueMode == "shock"
            local showHarbor = cueMode == "harbor"
            local escapeDirection, escapeSurfaceY
            if showCue and humanoid then
                local direct = WarningRules.escapeDirection(
                    root.Position, nearestWarning.Position, root.CFrame.LookVector
                )
                if direct then
                    local probe, surfaceY = makeWalkProbe(root, humanoid)
                    if probe then
                        escapeDirection = EmergencyEscapeRules.choose(
                            root.Position, direct, humanoid.WalkSpeed,
                            threatCandidates, probe, finalRush and tier.Name == "Low" and 2 or 3
                        )
                        escapeSurfaceY = surfaceY
                    end
                end
            end
            if escapeDirection then
                drawBlastExit(nearestState, root, escapeDirection, tier, now, escapeSurfaceY)
            else
                hideBlastArrows()
            end

            local walkDirection, walkSurfaceY
            if showHarbor and humanoid then
                local probe, surfaceY = makeWalkProbe(root, humanoid, harborGuide.band)
                if probe then
                    walkDirection = HarborSweepGuidance.findWalkExit(
                        harborGuide, humanoid.WalkSpeed,
                        function(direction, distance)
                            return EmergencyEscapeRules.canFollow(root.Position, direction,
                                humanoid.WalkSpeed, threatCandidates, distance)
                        end,
                        probe, tier.Name == "Low" and 2 or 3
                    )
                    walkSurfaceY = surfaceY
                end
            end
            if cueMode == "tornado" and humanoid and windZone and not airborne then
                local probe, surfaceY
                local floorSampled = false
                local dx, dz = TornadoWindRules.walkRetreat(root.Position, windZone.Position,
                    humanoid.WalkSpeed, tier.Name == "Low" and 2 or 3,
                    function(x, z, distance)
                        local direction = Vector3.new(x, 0, z)
                        if not EmergencyEscapeRules.canFollow(root.Position, direction,
                            humanoid.WalkSpeed, threatCandidates, distance) then return false end
                        -- Don't raycast if the wind geometry cannot offer
                        -- a short escape or the path enters another impact.
                        if not floorSampled then
                            floorSampled = true
                            probe, surfaceY = makeWalkProbe(root, humanoid)
                        end
                        return probe ~= nil and probe(direction, distance)
                    end)
                if dx then
                    walkDirection, walkSurfaceY = Vector3.new(dx, 0, dz), surfaceY
                end
            end
            if walkDirection then
                drawWalkExit(walkDirection, root, tier, now, walkSurfaceY)
            else
                hideWalkArrows()
            end
            if showCue then
                local kind = nearestState.kind
                renderAction(kind, KIND_COLORS[kind],
                    CoreLocalization.hazardAction(localeId, KIND_DISASTER_IDS[kind]),
                    threat.remaining, nearestState.duration)
            elseif showHarbor then
                local pulse = harborGuide.phase == "Pulse"
                local color = pulse and UITheme.Colors.Red or Color3.fromRGB(255, 186, 76)
                renderAction("Harbor", color,
                    CoreLocalization.text(localeId, "ALERT_SWEEP_MOVE"),
                    not pulse and harborGuide.remaining or nil,
                    not pulse and harborGuide.band:GetAttribute("HarborSweepWarningSeconds") or nil)
            elseif showShock then
                local shockState = shockWarning and warningStates[shockWarning]
                local color = not airborne and WarningRules.jumpActionWindow(shockRemaining)
                    and KIND_COLORS.JumpShock or Color3.fromRGB(116, 153, 183)
                renderAction("JumpShock", color,
                    WarningRules.waveInstruction(shockRemaining, airborne, localeId, CoreLocalization),
                    shockRemaining, shockState and shockState.duration, airborne)
            elseif cueMode == "lava" then
                local urgent = lavaMode == "urgent"
                renderAction("Lava", urgent and UITheme.Colors.Red or Color3.fromRGB(255, 164, 75),
                    CoreLocalization.text(localeId, urgent and "ALERT_LAVA_URGENT" or "ALERT_LAVA_CLIMB"), nil)
            elseif cueMode == "tornado" then
                renderAction("Tornado", Color3.fromRGB(255, 186, 76),
                    CoreLocalization.text(localeId, "ALERT_TORNADO_EXIT"), nil)
            elseif cueMode == "freeze" or cueMode == "frozen" then
                local active = cueMode == "frozen"
                local freezeState = freezeWarning and warningStates[freezeWarning]
                local remaining = freezeRemaining
                local action = airborne and "ALERT_FREEZE_LAND" or "ALERT_FREEZE_INCOMING"
                if active then
                    action = "ALERT_FREEZE_ACTIVE"
                    remaining = humanoid and WarningRules.freezeRecoveryRemaining(
                        humanoid:GetAttribute("ChaosFreezePulseEndsAt"), serverNow)
                end
                renderAction("Freeze", KIND_COLORS.Freeze, CoreLocalization.text(localeId, action),
                    remaining, not active and freezeState and freezeState.duration or nil)
            end

            displayedWarning = showShock and shockWarning
                or (showCue and nearestWarning or nil)
                or (cueMode == "freeze" and freezeWarning or nil)
            showUrgentCue(cueMode)

            -- Audio follows the action actually selected by the HUD.
            -- Peripheral spots, an already airborne wave, and ongoing
            -- frozen status do not generate repeated chirps.
            local audioKind, audioToken
            if showShock and not airborne and WarningRules.jumpActionWindow(shockRemaining) then
                audioKind, audioToken = "JumpSignal", shockWarning
            elseif showCue and nearestClearance <= 0.75 and threat.remaining <= 0.9 then
                audioKind = nearestState.kind == "Bomb" and "BombSignal" or "MeteorSignal"
                audioToken = nearestWarning
            elseif showHarbor and harborGuide.phase == "Warning" then
                local sweepStart = harborGuide.band:GetAttribute("HarborSweepWarningAt")
                local sweepIndex = harborGuide.band:GetAttribute("HarborSweepIndex")
                if type(sweepStart) == "number" and type(sweepIndex) == "number" then
                    audioKind = "SweepSignal"
                    audioToken = "sweep:" .. tostring(sweepIndex) .. ":" .. tostring(sweepStart)
                end
            elseif cueMode == "freeze" then
                audioKind, audioToken = "FreezeSignal", freezeWarning
            end
            HazardAudioFocus.set(audioKind, audioToken, audioKind and lastRoundNumber or nil)

            offscreenArrow.Visible = false
            local camera = workspace.CurrentCamera
            if camera
                and nearestWarning
                and nearestState
                and nearestClearance <= 14
                and (cueMode == "escape" or cueMode == nil or cueMode == "tornado" or cueMode == "lava")
                and (not touch or (mobileLayout and mobileLayout.arrowFits))
            then
                local viewportPoint, onScreen =
                    camera:WorldToViewportPoint(nearestWarning.Position)
                if not onScreen or viewportPoint.Z <= 0 then
                    local viewport = camera.ViewportSize
                    local center = viewport * 0.5
                    local point = Vector2.new(viewportPoint.X, viewportPoint.Y)
                    local direction = point - center

                    if viewportPoint.Z <= 0 then
                        direction = -direction
                    end
                    if direction.Magnitude < 0.01 then
                        direction = Vector2.new(0, -1)
                    else
                        direction = direction.Unit
                    end

                    local sideMargin = 54
                    local minX = sideMargin
                    local minY = touch and mobileLayout.arrowTop or 78
                    local maxX = math.max(minX, viewport.X - sideMargin)
                    local maxY = touch and mobileLayout.arrowBottom
                        or math.max(minY, viewport.Y - 62)
                    -- The viewport midpoint can sit above the safe strip
                    -- on short phones; start the boundary ray inside it.
                    center = Vector2.new(math.clamp(center.X, minX, maxX),
                        math.clamp(center.Y, minY, maxY))

                    local tx = math.huge
                    if math.abs(direction.X) > 0.001 then
                        tx = direction.X > 0
                            and ((maxX - center.X) / direction.X)
                            or ((minX - center.X) / direction.X)
                    end

                    local ty = math.huge
                    if math.abs(direction.Y) > 0.001 then
                        ty = direction.Y > 0
                            and ((maxY - center.Y) / direction.Y)
                            or ((minY - center.Y) / direction.Y)
                    end

                    local edgeDistance = math.max(0, math.min(tx, ty))
                    local candidate = center + direction * edgeDistance
                    local x = math.clamp(candidate.X, minX, maxX)
                    local y = math.clamp(candidate.Y, minY, maxY)

                    local kind = nearestState.kind
                    local color = KIND_COLORS[kind] or UITheme.Colors.Red
                    offscreenArrow.Position = UDim2.fromOffset(x, y)
                    -- This is the location of danger, NOT a direction
                    -- to follow. Use an exclamation rather than an arrow.
                    offscreenArrow.Rotation = 0
                    offscreenArrow.TextColor3 = color
                    offscreenStroke.Color = color
                    offscreenArrow.Visible = true
                    displayedWarning = displayedWarning or nearestWarning
                end
            end
        end
        clearLocalGuidance()
        loopStarted = false
    end)
end

ensureRenderLoop()
