local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local LocalizationService = game:GetService("LocalizationService")
local Stats = game:GetService("Stats")

local DisasterVisuals = require(ReplicatedStorage.Shared.DisasterVisuals)
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local ArenaLightingReadabilityRules = require(ReplicatedStorage.Shared.ArenaLightingReadabilityRules)
local ArenaRoundArtRules = require(ReplicatedStorage.Shared.ArenaRoundArtRules)
local ArenaRenderBudget = require(ReplicatedStorage.Shared.ArenaRenderBudget)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)
local VisualBudgetRules = require(ReplicatedStorage.Shared.VisualBudgetRules)
local PerformancePulseRules = require(ReplicatedStorage.Shared.PerformancePulseRules)
local FramePacingRules = require(ReplicatedStorage.Shared.FramePacingRules)
local CloudLayer = require(script.Parent.CloudLayer)
local ArenaPostProcessLayer = require(script.Parent.ArenaPostProcessLayer)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local UIResponsive = require(ReplicatedStorage.Shared.UIResponsive)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local RoundEventPresentation = require(ReplicatedStorage.Shared.RoundEventPresentation)
local CameraFeelBus = require(script.Parent.CameraFeelBus)
local fovOwner = require(script.Parent.CameraFovOwner).new(function(camera, value)
    camera.FieldOfView = value
end)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local stateEvent = remotes:WaitForChild("RoundState")
local feedbackEvent = remotes:WaitForChild("RoundFeedback")
local performancePulseEvent = remotes:WaitForChild("PerformancePulse")

local terrain = workspace.Terrain

local baseFovValue = Instance.new("NumberValue")
baseFovValue.Name = "ChaosBaseFovDriver"
baseFovValue.Value = 70
local baseFovTween = nil
local lastCameraFovTarget = nil
local damageFovKick = 0
local damageFadeTween = nil
local damageHitSerial = 0
local resultPulseSerial = 0

local clouds = CloudLayer.getOrCreate()
local post = ArenaPostProcessLayer.get()
local bloom = post.Bloom
local color = post.Color
local rays = post.SunRays
local atmosphere = post.Atmosphere

-- One owner for the hazard's exposure curve. Blackout transitions are
-- deliberately slow enough for mobile players to read the route, with no
-- screen flash and no additional post-processing instances. Reset at
-- result/lobby so an old blackout never darkens a victory or next round.
local brightnessTween = nil
local brightnessTarget = nil
local function setHazardBrightness(target, fade)
    if brightnessTarget ~= nil and math.abs(brightnessTarget - target) < 0.001 then
        return
    end
    brightnessTarget = target
    if brightnessTween then
        brightnessTween:Cancel()
        brightnessTween = nil
    end
    if fade then
        brightnessTween = TweenService:Create(
            color,
            TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
            {Brightness = target}
        )
        brightnessTween:Play()
    else
        color.Brightness = target
    end
end

-- Arena identity owns baseline post-processing. This controller only overrides
-- the shared layer while a disaster is preparing or active.

local gui = Instance.new("ScreenGui")
gui.Name = "ChaosJuice"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 50
gui.Parent = player:WaitForChild("PlayerGui")

local vignette = Instance.new("Frame")
vignette.Size = UDim2.fromScale(1, 1)
vignette.BackgroundColor3 = Color3.fromRGB(110, 0, 155)
vignette.BackgroundTransparency = 1
vignette.BorderSizePixel = 0
vignette.ZIndex = 1
vignette.Parent = gui

local damageFlash = Instance.new("Frame")
damageFlash.Name = "DamageFlash"
damageFlash.Size = UDim2.fromScale(1, 1)
damageFlash.BackgroundColor3 = Color3.fromRGB(210, 35, 35)
damageFlash.BackgroundTransparency = 1
damageFlash.BorderSizePixel = 0
damageFlash.ZIndex = 24
damageFlash.Parent = gui

local damageGradient = Instance.new("UIGradient")
damageGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.34),
    NumberSequenceKeypoint.new(0.22, 0.78),
    NumberSequenceKeypoint.new(0.50, 0.94),
    NumberSequenceKeypoint.new(0.78, 0.78),
    NumberSequenceKeypoint.new(1, 0.34),
})
damageGradient.Rotation = 90
damageGradient.Parent = damageFlash

local damageEdges = Instance.new("Frame")
damageEdges.Name = "DamageEdgeMarks"
damageEdges.BackgroundTransparency = 1
damageEdges.Size = UDim2.fromScale(1, 1)
damageEdges.Visible = false
damageEdges.ZIndex = damageFlash.ZIndex
damageEdges.Parent = gui
local damageEdgeBars = {}
for _, left in ipairs({true, false}) do
    local bar = Instance.new("Frame")
    bar.AnchorPoint = Vector2.new(left and 0 or 1, 0.5)
    bar.Position = UDim2.new(left and 0 or 1, left and 3 or -3, 0.49, 0)
    bar.Size = UDim2.new(0, 3, 0.20, 0)
    bar.BorderSizePixel = 0
    bar.ZIndex = damageEdges.ZIndex + 1
    bar.Parent = damageEdges
    UITheme.addCorner(bar, UITheme.Corners.Pill)
    table.insert(damageEdgeBars, bar)
end

local function clearDamageVisuals()
    damageHitSerial += 1
    if damageFadeTween then
        damageFadeTween:Cancel()
        damageFadeTween = nil
    end
    damageEdges.Visible = false
    damageFlash.BackgroundTransparency = 1
    damageFovKick = 0
end

local criticalFrame = Instance.new("Frame")
criticalFrame.Name = "CriticalHealthEdge"
criticalFrame.Size = UDim2.fromScale(1, 1)
criticalFrame.BackgroundTransparency = 1
criticalFrame.BorderSizePixel = 0
criticalFrame.ZIndex = 23
criticalFrame.Parent = gui

local criticalStroke = Instance.new("UIStroke")
criticalStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
criticalStroke.Color = UITheme.Colors.Red
criticalStroke.Thickness = 5
criticalStroke.Transparency = 1
criticalStroke.Parent = criticalFrame

local banner = Instance.new("Frame")
banner.Name = "RoundIntroBanner"
banner.AnchorPoint = Vector2.new(0.5, 0.5)
banner.Position = UDim2.fromScale(0.5, 0.42)
banner.Size = UDim2.fromScale(0.86, 0.18)
banner.BackgroundColor3 = UITheme.Colors.Panel
banner.BackgroundTransparency = 1
banner.Visible = false
banner.ZIndex = 5
banner.Parent = gui
Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 22)
local bannerStroke = UITheme.addStroke(banner, UITheme.Colors.Blue, 1.4, 0.30)
local bannerGradient = UITheme.addGradient(banner, UITheme.Colors.PanelRaised, UITheme.Colors.Panel, 90)

local bannerScale = Instance.new("UIScale")
bannerScale.Scale = 0.72
bannerScale.Parent = banner

local bannerTitle = Instance.new("TextLabel")
bannerTitle.Size = UDim2.new(1, -32, 0.58, 0)
bannerTitle.Position = UDim2.fromOffset(16, 8)
bannerTitle.BackgroundTransparency = 1
bannerTitle.Font = Enum.Font.GothamBlack
bannerTitle.TextColor3 = UITheme.Colors.Text
bannerTitle.TextScaled = true
bannerTitle.TextStrokeTransparency = 0.72
bannerTitle.ZIndex = 6
bannerTitle.Text = ""
bannerTitle.Parent = banner

local bannerSub = Instance.new("TextLabel")
bannerSub.Size = UDim2.new(1, -32, 0.28, 0)
bannerSub.Position = UDim2.new(0, 16, 0.66, 0)
bannerSub.BackgroundTransparency = 1
bannerSub.Font = Enum.Font.GothamBold
bannerSub.TextColor3 = UITheme.Colors.Muted
bannerSub.TextScaled = true
bannerSub.ZIndex = 6
bannerSub.Text = ""
bannerSub.Parent = banner

local bannerTitleLimit = Instance.new("UITextSizeConstraint")
bannerTitleLimit.MinTextSize = 11
bannerTitleLimit.MaxTextSize = 48
bannerTitleLimit.Parent = bannerTitle
local bannerSubLimit = Instance.new("UITextSizeConstraint")
bannerSubLimit.MinTextSize = 10
bannerSubLimit.MaxTextSize = 28
bannerSubLimit.Parent = bannerSub

-- One viewport listener (never another RenderStepped owner) keeps the
-- disaster introduction clear of Android's central avatar/parkour lane.
local bannerViewportConnection = nil
local bannerToken = 0
local bannerFadingOut = false
local bannerFits = true
local function updateBannerViewport()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    if UserInputService.TouchEnabled then
        local inset = GuiService:GetGuiInset()
        local layout = UIResponsive.mobileRoundBanner(viewport, inset.Y)
        bannerFits = layout.fits
        if not bannerFits and banner.Visible then
            -- Resize/rotate to an extremely short split screen: discard
            -- the duplicate intro immediately and free the notice lane.
            -- The authoritative hazard name/timer remain on ChaosHUD.
            bannerToken += 1
            banner.Visible = false
            MobileHudNotices.release("intro")
        end
        banner.Position = UDim2.fromScale(0.5, layout.centerYScale)
        banner.Size = UDim2.new(layout.widthScale, 0, 0, layout.height)
        bannerTitleLimit.MaxTextSize = layout.titleMaxTextSize
        bannerSubLimit.MaxTextSize = layout.subtitleMaxTextSize
    else
        bannerFits = true
        banner.Position = UDim2.fromScale(0.5, 0.42)
        banner.Size = UDim2.fromScale(0.86, 0.18)
        bannerTitleLimit.MaxTextSize = 48
        bannerSubLimit.MaxTextSize = 28
    end
end
local function bindBannerCamera()
    if bannerViewportConnection then
        bannerViewportConnection:Disconnect()
        bannerViewportConnection = nil
    end
    local camera = workspace.CurrentCamera
    if camera then
        bannerViewportConnection = camera:GetPropertyChangedSignal("ViewportSize")
            :Connect(updateBannerViewport)
    end
    updateBannerViewport()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindBannerCamera)
bindBannerCamera()

local streak = Instance.new("TextLabel")
streak.AnchorPoint = Vector2.new(1, 0)
streak.Position = UDim2.fromScale(0.98, 0.18)
streak.Size = UDim2.fromScale(0.23, 0.055)
streak.BackgroundColor3 = Color3.fromRGB(31, 35, 48)
streak.BackgroundTransparency = 0.12
streak.Font = Enum.Font.GothamBlack
streak.TextColor3 = Color3.fromRGB(255, 225, 100)
streak.TextScaled = true
streak.Visible = false
streak.ZIndex = 5
streak.Parent = gui
Instance.new("UICorner", streak).CornerRadius = UDim.new(1, 0)

local bannerTweens = {}
local lastPhase = nil
local lastMoodRound = nil
local pulseClock = 0
local roundDanger = false
local activeAccent = Color3.fromRGB(115, 15, 160)
local secondaryAccent = nil
local activeBeacon = nil
local activeBeaconLight = nil
local activeBeaconDefaults = nil
local activeDoubleChaos = false
local currentIntensity = 1
local lastSurvivorAnnounced = false
local vfxTierName = VfxQuality.initialTier(UserInputService.TouchEnabled)
local vfxTier = VfxQuality.get(vfxTierName)
local frameTimeAccumulator = 0
local sampleWorstFrameDt = 0
local qualityPacing = FramePacingRules.new()
local performancePacing = FramePacingRules.new()
local frameSampleCount = 0
local qualitySampleClock = 0
local qualityCandidate = nil
local qualityCandidateSamples = 0
local visualUpdateClock = 0
local performancePulseClock = 0
-- The public session's first 12 active seconds reveal first-join
-- original 3D replication; later pulses keep the old 45s interval.
local firstPerformanceWindow = true
local performanceFrameCount = 0
-- Keep 45-second PBR comparisons statistically honest. Any AUTO/OFF
-- change within a measurement window marks that window MIXED even if
-- the user switches back before the next analytics pulse.
local pbrWindowMode = PerformancePulseRules.currentPbrMode(
    UserInputService.TouchEnabled, player:GetAttribute("PbrMaterialsDisabled")
)
local pbrWindowMixed = false
player:GetAttributeChangedSignal("PbrMaterialsDisabled"):Connect(function()
    if PerformancePulseRules.currentPbrMode(
        UserInputService.TouchEnabled, player:GetAttribute("PbrMaterialsDisabled")
    ) ~= pbrWindowMode then
        pbrWindowMixed = true
    end
end)
local vfxTierTransitions = 0
local healthRatio = 1
player:SetAttribute("VfxQualityTier", vfxTierName)

local function setActiveBeacon(beacon, light)
    if activeBeacon ~= beacon then
        activeBeacon = beacon
        activeBeaconLight = light
        activeBeaconDefaults = beacon and {
            color = beacon.Color,
            transparency = beacon.Transparency,
            lightColor = light and light.Color or nil,
            lightBrightness = light and light.Brightness or nil,
            lightRange = light and light.Range or nil,
        } or nil
    else
        activeBeaconLight = light
    end
end

local function resetActiveBeacon()
    if activeBeacon and activeBeacon.Parent and activeBeaconDefaults then
        activeBeacon.Color = activeBeaconDefaults.color
        activeBeacon.Transparency = activeBeaconDefaults.transparency
    end
    if activeBeaconLight and activeBeaconLight.Parent and activeBeaconDefaults then
        if activeBeaconDefaults.lightColor then
            activeBeaconLight.Color = activeBeaconDefaults.lightColor
        end
        if activeBeaconDefaults.lightBrightness then
            activeBeaconLight.Brightness = activeBeaconDefaults.lightBrightness
        end
        if activeBeaconDefaults.lightRange then
            activeBeaconLight.Range = activeBeaconDefaults.lightRange
        end
    end
    activeBeacon = nil
    activeBeaconLight = nil
    activeBeaconDefaults = nil
end

local function tweenCamera(targetFov, duration)
    local target = math.clamp(tonumber(targetFov) or 70, 60, 90)
    if not RoundEventPresentation.cameraTargetChanged(lastCameraFovTarget, target) then
        return
    end
    lastCameraFovTarget = target
    if baseFovTween then
        baseFovTween:Cancel()
        baseFovTween = nil
    end
    if player:GetAttribute("ReduceMotion") == true then
        baseFovValue.Value = target
        return
    end
    baseFovTween = TweenService:Create(
        baseFovValue,
        TweenInfo.new(duration or 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {Value = target}
    )
    baseFovTween:Play()
end

local function cancelBannerTweens()
    for item, tween in pairs(bannerTweens) do
        tween:Cancel()
        bannerTweens[item] = nil
    end
end

-- Cancel the optional intro rather than queueing it behind danger.
-- The main HUD still shows the disaster name and round timer.
MobileHudNotices.Changed:Connect(function(owner)
    if owner ~= "imminent-hazard" or MobileHudNotices.current() ~= owner
        or not UserInputService.TouchEnabled or not banner.Visible then
        return
    end
    bannerToken += 1
    bannerFadingOut = false
    cancelBannerTweens()
    banner.Visible = false
end)

local function animateBanner(item, info, properties)
    if bannerTweens[item] then
        bannerTweens[item]:Cancel()
        bannerTweens[item] = nil
    end
    if player:GetAttribute("ReduceMotion") == true then
        for property, value in pairs(properties) do
            item[property] = value
        end
        return
    end
    local tween = TweenService:Create(item, info, properties)
    bannerTweens[item] = tween
    tween:Play()
end

local function showBanner(mainText, subText, accent, duration)
    if UserInputService.TouchEnabled and (not bannerFits
        or not MobileHudNotices.claim("intro", MobileHudNotices.IntroPriority)) then
        -- Do not draw the duplicate intro if the urgent cue owns the lane
        -- or if the viewport cannot display the intro without overlap.
        bannerToken += 1
        bannerFadingOut = false
        cancelBannerTweens()
        banner.Visible = false
        MobileHudNotices.release("intro")
        return
    end
    bannerToken += 1
    local token = bannerToken
    bannerFadingOut = false
    cancelBannerTweens()

    local resolvedAccent = accent or UITheme.Colors.Blue
    banner.BackgroundColor3 = UITheme.Colors.Panel
    bannerStroke.Color = resolvedAccent
    bannerGradient.Color = ColorSequence.new(
        resolvedAccent:Lerp(UITheme.Colors.PanelRaised, 0.62),
        UITheme.Colors.Panel
    )
    bannerTitle.Text = mainText or ""
    bannerSub.Text = subText or ""
    banner.Visible = true
    local reduced = player:GetAttribute("ReduceMotion") == true
    banner.BackgroundTransparency = reduced and 0.08 or 1
    bannerScale.Scale = reduced and 1 or 0.72

    if not reduced then
        animateBanner(
            banner,
            TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {BackgroundTransparency = 0.08}
        )
        animateBanner(
            bannerScale,
            TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            {Scale = 1}
        )
    end

    task.delay(duration or 1.8, function()
        if token ~= bannerToken then return end
        bannerFadingOut = true
        if player:GetAttribute("ReduceMotion") == true then
            cancelBannerTweens()
            banner.BackgroundTransparency = 1
            bannerScale.Scale = 1
            banner.Visible = false
            if UserInputService.TouchEnabled then
                MobileHudNotices.release("intro")
            end
            return
        end
        animateBanner(banner, TweenInfo.new(0.22), {BackgroundTransparency = 1})
        animateBanner(bannerScale, TweenInfo.new(0.22), {Scale = 0.88})
        task.wait(0.24)
        if token == bannerToken then
            banner.Visible = false
            if UserInputService.TouchEnabled then
                MobileHudNotices.release("intro")
            end
        end
    end)
end

player:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    if player:GetAttribute("ReduceMotion") ~= true then
        return
    end
    if baseFovTween then
        baseFovTween:Cancel()
        baseFovTween = nil
    end
    if lastCameraFovTarget then
        baseFovValue.Value = lastCameraFovTarget
    end
    clearDamageVisuals()
    vignette.BackgroundTransparency = 1
    cancelBannerTweens()
    if banner.Visible then
        if bannerFadingOut then
            banner.Visible = false
            banner.BackgroundTransparency = 1
            if UserInputService.TouchEnabled then
                MobileHudNotices.release("intro")
            end
        else
            banner.BackgroundTransparency = 0.08
        end
        bannerScale.Scale = 1
    end
end)

-- Never infer the PBR finish from a player-controlled field. Read only
-- the currently generated server arena; a missing/streamed map retains
-- the previous neutral material curve in shared lighting rules.
local function activeRoundArenaVariant(expectedVariant)
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    if not generated or generated.Parent ~= workspace
        or not arena or not arena:IsA("Folder")
        or arena.Name ~= "Arena" or arena.Parent ~= generated then
        return nil
    end
    local replicated = arena:GetAttribute("VariantId")
    if type(expectedVariant) == "string" and expectedVariant ~= replicated then return nil end
    return replicated
end

-- Countdown snapshots may repeat the same authored grade. Avoid
-- invalidating native effect properties for unchanged (float32) values.
local function setOptic(target, property, goal)
    local current = target[property]
    if current == goal then return end
    if type(current) == "number" and type(goal) == "number"
        and math.abs(current - goal) < 0.0001 then return end
    target[property] = goal
end

local function setMood(state)
    local phase = state.phase
    local doubleChaos = state.doubleChaos == true
    local ids = state.disasterIds or {}
    local primaryId = ids[1]

    local variant = activeRoundArenaVariant(state.arenaId)
    local ownsRoundLook = phase == "round" or phase == "ready"
    local profile = ownsRoundLook and DisasterVisuals.combine(ids) or nil
    local darknessMode = ArenaLightingReadabilityRules.hasDarkness(ids)
    local grade = ArenaRoundArtRules.grade(
        variant, profile, vfxTier.Name, doubleChaos,
        player:GetAttribute("ReduceMotion") == true, darknessMode, phase
    )
    local budget = ArenaRenderBudget.resolve(vfxTier.Name, UserInputService.TouchEnabled,
        player:GetAttribute("OptionalVfxPressure"), phase, player:GetAttribute("ReduceMotion") == true,
        darknessMode)
    if ownsRoundLook then
        setOptic(clouds, "Enabled", budget.Clouds)
        local cover, density, cloudColor
        local weather = ArenaRoundArtRules.skyWeather(ids, darknessMode)
        if weather == "Tornado" then
            cover, density, cloudColor = 0.72, 0.58, Color3.fromRGB(145, 175, 185)
        elseif weather == "Darkness" then
            cover, density, cloudColor = 0.82, 0.66, Color3.fromRGB(78, 88, 118)
        elseif weather == "RisingLava" then
            cover, density, cloudColor = 0.42, 0.38, Color3.fromRGB(225, 165, 125)
        elseif weather == "Freeze" then
            cover, density, cloudColor = 0.50, 0.42, Color3.fromRGB(190, 220, 238)
        elseif weather == "Meteors" or weather == "Bombs" then
            cover, density, cloudColor = 0.46, 0.44, Color3.fromRGB(195, 150, 140)
        elseif doubleChaos then
            cover, density, cloudColor = 0.58, 0.50, Color3.fromRGB(165, 145, 205)
        else
            cover, density, cloudColor = 0.32, 0.34, Color3.fromRGB(205, 215, 235)
        end
        cover, density, cloudColor = ArenaRoundArtRules.cloudWeather(
            grade, cover, density, cloudColor, weather == "Tornado")
        setOptic(clouds, "Cover", cover)
        setOptic(clouds, "Density", density)
        setOptic(clouds, "Color", cloudColor)
    end

    -- The disaster controller OWNS exposure/diffuse/specular during
    -- active rounds. Use tier-aware neutral material bounce instead of
    -- crushing genuine 3D floor and skyline geometry at 0.34 diffuse.
    -- Darkness (even as a secondary disaster) stays genuinely dark;
    -- its negative hazard ColorCorrection brightness is NOT modified.
    local exposure, diffuse, specular, darkness =
        ArenaLightingReadabilityRules.disasterLighting(
            phase, vfxTier.Name, doubleChaos, ids, variant)
    if exposure then
        if math.abs(Lighting.ExposureCompensation - exposure) >= 0.0001 then
            Lighting.ExposureCompensation = exposure
        end
        if math.abs(Lighting.EnvironmentDiffuseScale - diffuse) >= 0.0001 then
            Lighting.EnvironmentDiffuseScale = diffuse
        end
        if math.abs(Lighting.EnvironmentSpecularScale - specular) >= 0.0001 then
            Lighting.EnvironmentSpecularScale = specular
        end
        -- Values describe the authored target, not a screenshot/measurement.
        if player:GetAttribute("LocalRoundDiffuseTarget") ~= diffuse then
            player:SetAttribute("LocalRoundDiffuseTarget", diffuse)
        end
        -- Authored target for visual QA; not a measured luminance/FPS.
        if player:GetAttribute("LocalRoundSpecularTarget") ~= specular then
            player:SetAttribute("LocalRoundSpecularTarget", specular)
        end
        if player:GetAttribute("LocalDarknessLightGuard") ~= darkness then
            player:SetAttribute("LocalDarknessLightGuard", darkness)
        end
    end

    if ownsRoundLook then
        setOptic(rays, "Enabled", budget.Rays)
        setOptic(rays, "Intensity", budget.Rays and (0.018 * vfxTier.Scale) or 0)
        setOptic(rays, "Spread", 0.78)

        setOptic(bloom, "Enabled", budget.Bloom)
        setOptic(bloom, "Size", math.min(budget.BloomSize, grade and grade.BloomSize or budget.BloomSize))
        setOptic(bloom, "Threshold", math.max(budget.BloomThreshold, grade and grade.Threshold or budget.BloomThreshold))

        setOptic(atmosphere, "Glare", 0)
        setOptic(atmosphere, "Offset", 0.08)
        -- Always write the current arena's distance palette. Otherwise
        -- an early round or streamed map inherits the previous map's
        -- lobby Decay even after its active weather grade arrives.
        setOptic(atmosphere, "Decay", ArenaRoundArtRules.atmosphereDecay(grade, darknessMode))

        roundDanger = phase == "round" and (tonumber(state.seconds) or 99) <= 5

        local primaryProfile = ids[1] and DisasterVisuals.get(ids[1])
        local secondaryProfile = ids[2] and DisasterVisuals.get(ids[2])

        if profile then
            activeAccent = profile.Accent
            secondaryAccent = secondaryProfile and secondaryProfile.Accent or nil
            activeDoubleChaos = doubleChaos
            setOptic(atmosphere, "Density", grade and grade.Density or profile.Density)
            setOptic(atmosphere, "Haze", grade and grade.Haze or profile.Haze)
            setOptic(atmosphere, "Color", grade and grade.Atmosphere or profile.Atmosphere)
            setOptic(bloom, "Intensity", math.min(budget.BloomCap, grade and grade.Bloom or profile.Bloom * vfxTier.Scale))
            local roundParticipant = player:GetAttribute("RoundParticipant") == true
            local roundEliminated = player:GetAttribute("RoundEliminated") == true
            local targetBrightness = (roundParticipant and not roundEliminated)
                and (profile.Brightness or 0) or 0
            local blackoutWindow = phase == "round"
                and primaryId == "Darkness" and not doubleChaos
                and (state.blackoutStage == "PowerReturn"
                    or state.blackoutStage == "Dark")
            if blackoutWindow and roundParticipant and not roundEliminated
                and state.blackoutStage == "PowerReturn" then
                -- Still darker than the arena's normal ambient state:
                -- just enough light to scan a safe route for three seconds.
                targetBrightness = player:GetAttribute("ReduceMotion") == true
                    and -0.14 or -0.08
            end
            setHazardBrightness(targetBrightness, blackoutWindow)
            setOptic(color, "Contrast", grade and grade.Contrast or profile.Contrast)
            setOptic(color, "Saturation", grade and grade.Saturation or profile.Saturation)
            setOptic(color, "TintColor", grade and grade.Tint or profile.Tint)
            vignette.BackgroundColor3 = profile.Accent
            local targetFov = profile.Fov
            if phase == "ready" then
                targetFov = math.max(72, profile.Fov - 3)
            elseif roundDanger then
                targetFov = profile.Fov + 3
            end
            tweenCamera(targetFov, 0.24)
        elseif doubleChaos then
            setOptic(atmosphere, "Density", 0.23)
            setOptic(atmosphere, "Haze", 1.15)
            setOptic(bloom, "Intensity", budget.BloomCap)
            setHazardBrightness(0, false)
            setOptic(color, "Contrast", 0.16)
            setOptic(color, "Saturation", 0.22)
            setOptic(color, "TintColor", Color3.fromRGB(245, 225, 255))
            vignette.BackgroundColor3 = Color3.fromRGB(115, 15, 160)
            tweenCamera(roundDanger and 82 or 78, 0.24)
        else
            setOptic(atmosphere, "Density", 0.18)
            setOptic(atmosphere, "Haze", 0.82)
            setOptic(bloom, "Intensity", budget.BloomCap)
            setHazardBrightness(0, false)
            setOptic(color, "Contrast", 0.10)
            setOptic(color, "Saturation", 0.14)
            setOptic(color, "TintColor", Color3.new(1, 1, 1))
            vignette.BackgroundColor3 = Color3.fromRGB(255, 70, 35)
            tweenCamera(roundDanger and 79 or 75, 0.24)
        end

        local generatedMap = workspace:FindFirstChild("GeneratedMap")
        local arena = generatedMap and generatedMap:FindFirstChild("Arena")
        local decor = arena and arena:FindFirstChild("Decor")
        local beacon = decor and decor:FindFirstChild("CenterBeacon")
        local light = beacon and beacon:FindFirstChild("ArenaGlow")

        setActiveBeacon(
            beacon and beacon:IsA("BasePart") and beacon or nil,
            light and light:IsA("PointLight") and light or nil
        )

        if profile and activeBeacon then
            activeBeacon.Color = profile.Accent
            if activeBeaconLight then
                activeBeaconLight.Color = profile.Accent
                activeBeaconLight.Brightness = doubleChaos and 2.2 or 1.5
            end
        end

        if phase ~= lastPhase or (state.roundNumber ~= nil
            and state.roundNumber ~= lastMoodRound) then
            local localizedTitle = CoreLocalization.hazardTitle(
                localeId,
                state.disasterIds,
                state.title or "CHAOS!"
            )
            local localizedSub = phase == "ready"
                and CoreLocalization.text(localeId, "POSITION_YOURSELF")
                or CoreLocalization.arenaName(
                    localeId,
                    state.arenaId or state.arenaName,
                    state.arenaName or ""
                )
            showBanner(
                localizedTitle,
                localizedSub,
                doubleChaos
                    and UITheme.Colors.Violet
                    or (profile and profile.Accent or UITheme.Colors.Blue),
                phase == "ready" and 1.15 or 1.6
            )
            lastMoodRound = state.roundNumber
        end
    elseif phase == "result" then
        setHazardBrightness(0, false)
        resetActiveBeacon()
        roundDanger = false
        activeDoubleChaos = false
        secondaryAccent = nil
        tweenCamera(72, 0.35)
    else
        setHazardBrightness(0, false)
        resetActiveBeacon()
        roundDanger = false
        activeDoubleChaos = false
        secondaryAccent = nil
        tweenCamera(70, 0.4)
    end
    lastPhase = phase
end

local currentState = nil

local function refreshParticipantMood()
    if currentState then
        setMood(currentState)
    end
end

player:GetAttributeChangedSignal("RoundParticipant"):Connect(refreshParticipantMood)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(refreshParticipantMood)
player:GetAttributeChangedSignal("ReduceMotion"):Connect(refreshParticipantMood)
player:GetAttributeChangedSignal("OptionalVfxPressure"):Connect(function()
    if UserInputService.TouchEnabled then refreshParticipantMood() end
end)

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    if type(state) ~= "table" then return end
    local previousNumber = currentState and tonumber(currentState.roundNumber)
    local incomingNumber = tonumber(state.roundNumber)
    if previousNumber and incomingNumber and incomingNumber < previousNumber then return end
    if not currentState or currentState.phase ~= state.phase
        or (currentState.roundNumber ~= nil
            and state.roundNumber ~= nil
            and currentState.roundNumber ~= state.roundNumber) then
        resultPulseSerial += 1
    end
    local newNumber = previousNumber and incomingNumber and previousNumber ~= incomingNumber
    local enteredBlackout = ArenaLightingReadabilityRules.hasDarkness(state.disasterIds)
        and not ArenaLightingReadabilityRules.hasDarkness(currentState and currentState.disasterIds)
    currentState = state
    if state.phase ~= "round" or newNumber or enteredBlackout then
        -- Never carry an in-flight hit between rounds or into Blackout.
        clearDamageVisuals()
    end
    currentIntensity = math.clamp(tonumber(state.intensity) or 1, 0.85, 1.25)
    setMood(state)

    local alive = tonumber(state.survivorsAlive)
    local total = tonumber(state.contestantCount)

    -- The bot-only coda owns its spectator label; don't stack an old
    -- human last-survivor banner over the new finale HUD.
    local humanSurvivor = tonumber(state.lastSurvivorUserId)
    if state.phase == "round" and total and total > 1 and alive == 1
        and humanSurvivor and humanSurvivor > 0 and state.botShowdown ~= true then
        if not lastSurvivorAnnounced then
            lastSurvivorAnnounced = true
            showBanner(
                CoreLocalization.text(localeId, "RESULT_SOLE_SURVIVOR"),
                CoreLocalization.text(localeId, "ONE_PLAYER_REMAINS"),
                Color3.fromRGB(115, 38, 38),
                1.6
            )
        end
    elseif state.phase ~= "round" or (alive and alive > 1) then
        lastSurvivorAnnounced = false
    end
end))

local function celebrateCharacter(masterRound)
    local character = player.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    if not rootPart then return end

    local tier = VfxQuality.get(player:GetAttribute("VfxQualityTier"))
    local sparkles = nil
    if tier.Name ~= "Low" then
        sparkles = Instance.new("Sparkles")
        sparkles.Name = "VictorySparkles"
        sparkles.SparkleColor = masterRound
            and Color3.fromRGB(110, 230, 255)
            or Color3.fromRGB(255, 225, 95)
        sparkles.Parent = rootPart
    end

    local glow = Instance.new("PointLight")
    glow.Name = "VictoryGlow"
    glow.Color = masterRound
        and Color3.fromRGB(100, 220, 255)
        or Color3.fromRGB(255, 220, 110)
    glow.Brightness = (masterRound and 3 or 2) * tier.Scale
    glow.Range = (masterRound and 16 or 10) + (4 * tier.Scale)
    glow.Shadows = false
    glow.Parent = rootPart

    task.delay(1.8, function()
        if sparkles and sparkles.Parent then sparkles:Destroy() end
        if glow.Parent then glow:Destroy() end
    end)
end

feedbackEvent.OnClientEvent:Connect(function(feedback)
    if type(feedback) ~= "table" then return end
    resultPulseSerial += 1
    local pulseSerial = resultPulseSerial
    local pulseCharacter = player.Character
    local survivalStreak = tonumber(feedback.streak) or 0

    if survivalStreak >= 2 then
        streak.Text = CoreLocalization.text(localeId, "RESULT_STREAK_TAG", survivalStreak)
        streak.Visible = true
        streak.TextTransparency = 1
        streak.BackgroundTransparency = 1
        TweenService:Create(streak, TweenInfo.new(0.2), {
            TextTransparency = 0,
            BackgroundTransparency = 0.12,
        }):Play()
    else
        streak.Visible = false
    end

    if feedback.survived then
        local momentumBest = math.max(0, math.floor(tonumber(feedback.momentumBest) or 0))
        local masterRound = feedback.challengeCompleted == true and momentumBest >= 4
        celebrateCharacter(masterRound)

        if masterRound then
            showBanner(
                CoreLocalization.text(localeId, "JUICE_MASTER_TITLE"),
                CoreLocalization.text(localeId, "JUICE_MASTER_SUB", momentumBest),
                Color3.fromRGB(80, 205, 235),
                2.2
            )
        elseif feedback.criticalSurvival then
            showBanner(
                CoreLocalization.text(localeId, "JUICE_LAST_BREATH_TITLE"),
                CoreLocalization.text(localeId, "JUICE_LAST_BREATH_SUB"),
                Color3.fromRGB(125, 42, 38),
                1.9
            )
        elseif survivalStreak >= 5 then
            showBanner(
                CoreLocalization.text(localeId, "JUICE_UNSTOPPABLE", survivalStreak),
                CoreLocalization.text(
                    localeId,
                    "JUICE_STREAK_BONUS",
                    tonumber(feedback.streakBonusCoins) or 0
                ),
                Color3.fromRGB(115, 72, 18),
                2.0
            )
        elseif survivalStreak >= 3 then
            showBanner(
                CoreLocalization.text(localeId, "JUICE_HOT_STREAK", survivalStreak),
                CoreLocalization.text(localeId, "JUICE_KEEP_RUN"),
                Color3.fromRGB(82, 48, 18),
                1.7
            )
        end

        if player:GetAttribute("ReduceMotion") ~= true then
            tweenCamera(67, 0.12)
            task.delay(0.13, function()
                -- A fresh round or respawn owns its own FOV. Never replay
                -- a delayed old victory zoom over the next disaster.
                if pulseSerial ~= resultPulseSerial
                    or player.Character ~= pulseCharacter
                    or not currentState or currentState.phase ~= "result"
                    or player:GetAttribute("ReduceMotion") == true then
                    return
                end
                tweenCamera(72, 0.28)
            end)
        end
    else
        if player:GetAttribute("ReduceMotion") ~= true then
            tweenCamera(76, 0.10)
            task.delay(0.12, function()
                if pulseSerial ~= resultPulseSerial
                    or player.Character ~= pulseCharacter
                    or not currentState or currentState.phase ~= "result"
                    or player:GetAttribute("ReduceMotion") == true then
                    return
                end
                tweenCamera(72, 0.30)
            end)
        end
    end
end)

-- The first 12s / then 45s diagnostics used to enumerate thousands of visual
-- Instances *inside RenderStepped*, creating the very hitch we want to
-- measure. Snapshot numeric pacing there; count objects in a yielding task.
-- Do not add a second frame/render owner or change gameplay VFX priorities.
local performancePulsePending = false
local function queuePerformancePulse(snapshot)
    if performancePulsePending then return end
    performancePulsePending = true
    task.spawn(function()
        local ok, err = pcall(function()
            -- Stats availability varies across Android client builds and
            -- permissions. This optional 45-second pulse must never crash
            -- the primary RenderStepped owner that drives adaptive VFX,
            -- lighting and feedback for the rest of the player's session.
            local function optionalStat(read)
                local ok, value = pcall(read)
                return ok and value or 0
            end
            local okVisual, visualMetrics = pcall(VisualBudgetRules.collect,
                workspace, function()
                    -- Yield only in this 45-second, non-authoritative census.
                    -- Other callers retain the synchronous snapshot API.
                    task.wait()
                end)
            if not okVisual or type(visualMetrics) ~= "table" then
                visualMetrics = {Parts = 0, Lights = 0, Effects = 0}
            end
            local sample = PerformancePulseRules.sanitize({
                averageFps = math.floor(snapshot.averageFps + 0.5),
                p95FrameMs = snapshot.p95FrameMs,
                slowFramePercent = snapshot.slowFramePercent,
                vfxTier = snapshot.tier,
                deviceClass = snapshot.deviceClass,
                pbrMode = snapshot.pbrMode,
                tierTransitions = snapshot.tierTransitions,
                visualParts = visualMetrics.Parts,
                visualLights = visualMetrics.Lights,
                visualEffects = visualMetrics.Effects,
                -- PBR controller already maintains these three attributes.
                -- Read them at the existing 45-second pulse boundary.
                pbrActive = player:GetAttribute("PbrActiveSurfaceCount"),
                pbrBudget = player:GetAttribute("PbrActiveSurfaceBudget"),
                pbrCandidates = player:GetAttribute("PbrVisibleCandidateCount"),
                -- Observe REAL already-mounted source models, never the
                -- theoretical 55 horizons / 20 traffic / 14 halo slots.
                -- This uses only numeric local counters emitted by their
                -- approved visual owner on the existing 0.65/0.90s tick.
                -- Snapshot once per 45s pulse, never in RenderStepped.
                originalGround = player:GetAttribute("LocalOriginalGroundMeshCount"),
                originalRoutes = player:GetAttribute("LocalOriginalRouteMeshCount"),
                originalHorizon = player:GetAttribute("LocalOriginalCinematicHorizon3DCount"),
                originalTraffic = player:GetAttribute("LocalOriginalCinematicTraffic3DCount"),
                originalHalo = player:GetAttribute("LocalOriginalOrbitalHalo3DCount"),
                originalHorizonMasked = player:GetAttribute("LocalNativeCinematicHorizonPartsReplaced"),
                originalHaloMasked = player:GetAttribute("LocalOriginalOrbitalHaloNativeReplaced"),
                -- Six P4 premium landmark families: ACTUALLY mounted
                -- groups and their genuine hidden native fallback Parts.
                -- Use only the existing periodic rate-limited pulse.
                premiumTowers = player:GetAttribute("LocalTowersLandmarkMeshCount"),
                premiumTowersMasked = player:GetAttribute("LocalTowersLandmarkPrimitivesReplaced"),
                premiumGantry = player:GetAttribute("LocalCrossroadsGantryMeshCount"),
                premiumGantryMasked = player:GetAttribute("LocalCrossroadsGantryPrimitivesReplaced"),
                premiumClassicFin = player:GetAttribute("LocalClassicFinMeshCount"),
                premiumClassicFinMasked = player:GetAttribute("LocalClassicFinPrimitivesReplaced"),
                premiumOrbitalPair = player:GetAttribute("LocalOrbitalReactorSculptPairCount"),
                premiumOrbitalPairMasked = player:GetAttribute("LocalOrbitalReactorNativePartsReplaced"),
                premiumEntrance = player:GetAttribute("LocalCrossroadsEntrance3DCount"),
                premiumEntranceMasked = player:GetAttribute("LocalCrossroadsEntranceNativePartsReplaced"),
                premiumIdentity = player:GetAttribute("LocalIdentitySpineMeshCount"),
                premiumIdentityMasked = player:GetAttribute("LocalIdentitySpineNativePartsReplaced"),
                optionalPressure = player:GetAttribute("OptionalVfxPressure"),
                arenaVariant = (function()
                    local generated = workspace:FindFirstChild("GeneratedMap")
                    local arena = generated and generated:FindFirstChild("Arena")
                    return arena and arena:GetAttribute("VariantId")
                end)(),
                totalMemoryMb = optionalStat(function()
                    return Stats:GetTotalMemoryUsageMb()
                end),
                instanceCount = optionalStat(function()
                    return Stats.InstanceCount
                end),
                frameTimeMs = optionalStat(function()
                    return Stats.FrameTime * 1000
                end),
                renderCpuMs = optionalStat(function()
                    return Stats.RenderCPUFrameTime * 1000
                end),
                renderGpuMs = optionalStat(function()
                    return Stats.RenderGPUFrameTime * 1000
                end),
            })

            performancePulseEvent:FireServer(sample)
        end)
        performancePulsePending = false
        if not ok then
            warn("Chaos performance diagnostics unavailable: ", tostring(err))
        end
    end)
end

RunService.RenderStepped:Connect(function(dt)
    if type(dt) ~= "number" or dt ~= dt or dt < 0 then return end
    local camera = workspace.CurrentCamera
    local character = player.Character
    local subject = camera and camera.CameraSubject
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local ownsView = subject ~= nil and humanoid ~= nil and humanoid.Health > 0
        and player:GetAttribute("RoundEliminated") ~= true
        and camera.CameraType ~= Enum.CameraType.Scriptable
        and subject:IsDescendantOf(character)
    damageFovKick *= math.exp(-math.max(0, dt) * 11.5)
    if not ownsView then damageFovKick = 0 end
    fovOwner.update(camera, ownsView, player:GetAttribute("ReduceMotion") == true,
        baseFovValue.Value, CameraFeelBus.getMovementFovOffset(), damageFovKick)

    -- A multi-second frame after switching Android apps is not an FPS
    -- sample; discard the interrupted window rather than punishing the
    -- phone with a false transition to Low graphics. Real 2-5 FPS frames
    -- are still counted and drive appropriate performance reductions.
    local activeDt = VfxQuality.activeFrameSeconds(dt)
    pulseClock += math.min(dt, 1 / 10)
    if activeDt > 0 then
        frameTimeAccumulator += activeDt
        sampleWorstFrameDt = math.max(sampleWorstFrameDt, activeDt)
        FramePacingRules.add(qualityPacing, activeDt)
        FramePacingRules.add(performancePacing, activeDt)
        frameSampleCount += 1
        qualitySampleClock += activeDt
    elseif dt > 0.60 then
        -- After Android background suspension, the previously published
        -- FPS/p95 sample is stale. Keep the display values for diagnostics
        -- but revoke their freshness until new frames are measured.
        player:SetAttribute("ClientObservedSampleClock", nil)
        frameTimeAccumulator = 0
        sampleWorstFrameDt = 0
        FramePacingRules.reset(qualityPacing)
        FramePacingRules.reset(performancePacing)
        frameSampleCount = 0
        qualitySampleClock = 0
        qualityCandidate = nil
        qualityCandidateSamples = 0
        performancePulseClock = 0
        performanceFrameCount = 0
        pbrWindowMode = PerformancePulseRules.currentPbrMode(
            UserInputService.TouchEnabled, player:GetAttribute("PbrMaterialsDisabled")
        )
        pbrWindowMixed = false
    end

    if activeDt > 0 then
        performancePulseClock += activeDt
        performanceFrameCount += 1

        if performancePulseClock >= PerformancePulseRules.pulseInterval(
            firstPerformanceWindow) and performanceFrameCount > 0 then
            local averageFps = math.clamp(
                performanceFrameCount / performancePulseClock,
                0,
                240
            )
            local deviceClass = UserInputService.TouchEnabled and "Touch" or "Desktop"
            local p95FrameMs, slowFramePercent =
                FramePacingRules.summary(performancePacing)

            -- Only snapshot O(1) pacing data on the render callback.
            -- The optional Workspace census runs separately with yields.
            queuePerformancePulse({
                averageFps = averageFps,
                p95FrameMs = p95FrameMs,
                slowFramePercent = slowFramePercent,
                tier = vfxTierName,
                tierTransitions = vfxTierTransitions,
                deviceClass = deviceClass,
                pbrMode = pbrWindowMixed and "MIXED" or pbrWindowMode,
            })

            firstPerformanceWindow = false
            performancePulseClock = 0
            performanceFrameCount = 0
            FramePacingRules.reset(performancePacing)
            pbrWindowMode = PerformancePulseRules.currentPbrMode(
                UserInputService.TouchEnabled, player:GetAttribute("PbrMaterialsDisabled")
            )
            pbrWindowMixed = false
        end
    end

    if qualitySampleClock >= 2.5 and frameSampleCount > 0 then
        local averageDt = frameTimeAccumulator / frameSampleCount
        local averageFps = averageDt > 0 and (1 / averageDt) or 60
        -- Reuse this authoritative existing frame sampler for staging QA.
        -- Avoid a second RenderStepped owner on weaker Android devices.
        player:SetAttribute("ClientObservedFps", math.floor(math.clamp(averageFps, 0, 240) + 0.5))
        player:SetAttribute("ClientObservedWorstFrameMs",
            math.floor(math.clamp(sampleWorstFrameDt * 1000, 0, 2000) + 0.5))
        -- A single worst frame cannot distinguish sustained stutter from
        -- an isolated OS scheduling spike. Expose robust 2.5-second pacing.
        local observedP95Ms, observedSlowPercent =
            FramePacingRules.summary(qualityPacing)
        player:SetAttribute("ClientObservedP95FrameMs", observedP95Ms)
        player:SetAttribute("ClientObservedSlowFramePercent", observedSlowPercent)
        -- Publish LAST: optional Android backpressure sees a complete
        -- matching FPS/p95 pair, not one old and one new value. os.clock()
        -- is local to this client and is never sent to the server.
        player:SetAttribute("ClientObservedSampleClock", os.clock())
        local nextTierName = VfxQuality.nextTier(
            vfxTierName, averageFps, UserInputService.TouchEnabled,
            observedP95Ms, observedSlowPercent
        )

        if nextTierName == vfxTierName then
            qualityCandidate = nil
            qualityCandidateSamples = 0
        else
            if qualityCandidate == nextTierName then
                qualityCandidateSamples += 1
            else
                qualityCandidate = nextTierName
                qualityCandidateSamples = 1
            end

            local requiredSamples = VfxQuality.requiredStableSamples(
                vfxTierName,
                nextTierName,
                UserInputService.TouchEnabled
            )

            if qualityCandidateSamples >= requiredSamples then
                vfxTierName = nextTierName
                vfxTierTransitions += 1
                vfxTier = VfxQuality.get(vfxTierName)
                player:SetAttribute("VfxQualityTier", vfxTierName)
                if currentState and (
                    currentState.phase == "ready"
                    or currentState.phase == "round"
                ) then
                    setMood(currentState)
                end
                qualityCandidate = nil
                qualityCandidateSamples = 0
            end
        end

        frameTimeAccumulator = 0
        sampleWorstFrameDt = 0
        FramePacingRules.reset(qualityPacing)
        frameSampleCount = 0
        qualitySampleClock = 0
    end

    visualUpdateClock += math.min(dt, 1 / 15)
    if visualUpdateClock < vfxTier.UpdateInterval then
        return
    end
    visualUpdateClock = 0

    local reducedMotion = player:GetAttribute("ReduceMotion") == true
    local pulseSpeed = (activeDoubleChaos and 5.2 or 3.6) * currentIntensity
    local wave = reducedMotion and 0.5 or (math.sin(pulseClock * pulseSpeed) + 1) * 0.5
    local accent = activeAccent

    if activeDoubleChaos and secondaryAccent then
        accent = activeAccent:Lerp(secondaryAccent, wave)
        vignette.BackgroundColor3 = accent
    end

    if activeBeacon and activeBeacon.Parent then
        activeBeacon.Color = accent
        activeBeacon.Transparency = 0.22 + (wave * 0.20)

        if activeBeaconLight and activeBeaconLight.Parent then
            activeBeaconLight.Color = accent
            activeBeaconLight.Brightness = ((activeDoubleChaos and 1.8 or 1.15) + wave * (activeDoubleChaos and 1.4 or 0.75)) * currentIntensity * vfxTier.Scale
            activeBeaconLight.Range = (24 + wave * (10 + (currentIntensity * 3))) * (0.82 + (vfxTier.Scale * 0.18))
        end
    end

    local targetTransparency = 1
    local finalRushActive = currentState
        and currentState.phase == "round"
        and currentState.finalRush == true
        and player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true

    if finalRushActive then
        local finalWave = reducedMotion
            and 0.5
            or ((math.sin(pulseClock * 6.6) + 1) * 0.5)
        targetTransparency = 0.865 + finalWave * 0.055
        criticalStroke.Color = activeAccent:Lerp(UITheme.Colors.Red, 0.46)
        criticalStroke.Thickness = 5 + finalWave * 2.5
        criticalStroke.Transparency = 0.44 + finalWave * 0.22
    elseif roundDanger then
        targetTransparency = reducedMotion
            and 0.91
            or (0.91 + math.sin(pulseClock * 8) * 0.035)
    end

    local criticalHealth = currentState
        and currentState.phase == "round"
        and player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
        and healthRatio > 0
        and healthRatio <= 0.30

    if criticalHealth then
        criticalStroke.Color = UITheme.Colors.Red
        criticalStroke.Transparency = reducedMotion and 0.60 or (0.54 + wave * 0.24)
        criticalStroke.Thickness = reducedMotion and 5 or (4 + wave * 2)
    elseif not finalRushActive then
        criticalStroke.Transparency += (1 - criticalStroke.Transparency) * math.min(1, dt * 10)
    end

    if reducedMotion then targetTransparency = 1 end
    vignette.BackgroundTransparency += (targetTransparency - vignette.BackgroundTransparency) * math.min(1, dt * 10)
end)


task.spawn(function()
    while player:GetAttribute("DataLoaded") ~= true do
        task.wait(0.1)
    end

    if (player:GetAttribute("Games") or 0) == 0 then
        task.wait(0.8)
        showBanner(
            CoreLocalization.text(localeId, "JUICE_FIRST_TITLE"),
            CoreLocalization.text(localeId, "JUICE_FIRST_SUB"),
            Color3.fromRGB(28, 42, 64),
            3.2
        )
    end
end)


-- Health feedback belongs to one LIVE local Humanoid only. Streaming may
-- add a Humanoid well after CharacterAdded, or replace it without respawn.
-- An event-driven binding avoids WaitForChild(5), stale callbacks and
-- duplicate red flashes on Android network stalls.
local healthConnection = nil
local healthChildAddedConnection = nil
local healthChildRemovedConnection = nil
local healthBoundCharacter = nil
local healthBoundHumanoid = nil
local healthBindSerial = 0

local function resetDamagePresentation()
    clearDamageVisuals()
    healthRatio = 1
end

local function detachDamageFeedback()
    healthBindSerial += 1
    if healthConnection then
        healthConnection:Disconnect()
        healthConnection = nil
    end
    if healthChildAddedConnection then
        healthChildAddedConnection:Disconnect()
        healthChildAddedConnection = nil
    end
    if healthChildRemovedConnection then
        healthChildRemovedConnection:Disconnect()
        healthChildRemovedConnection = nil
    end
    healthBoundCharacter = nil
    healthBoundHumanoid = nil
    resetDamagePresentation()
end

local function bindDamageFeedback(character)
    -- The initial task.defer may run after a newer CharacterAdded.
    if player.Character ~= character then return end
    detachDamageFeedback()
    local serial = healthBindSerial
    healthBoundCharacter = character

    local function bindLiveHumanoid()
        if serial ~= healthBindSerial
            or player.Character ~= character
            or healthBoundCharacter ~= character then
            return
        end
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Parent ~= character
            or healthBoundHumanoid == humanoid then
            return
        end
        if healthConnection then
            healthConnection:Disconnect()
            healthConnection = nil
        end
        healthBoundHumanoid = humanoid
        resetDamagePresentation()
        local previousHealth = humanoid.Health
        healthRatio = humanoid.MaxHealth > 0
            and math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1) or 1
        healthConnection = humanoid.HealthChanged:Connect(function(health)
            if not RoundEventPresentation.damageOwnerValid(
                serial, healthBindSerial, character, player.Character,
                humanoid, healthBoundHumanoid
            ) then
                return
            end
            healthRatio = humanoid.MaxHealth > 0
                and math.clamp(health / humanoid.MaxHealth, 0, 1) or 1
            local lost = previousHealth - health
            previousHealth = health
            -- Spectators, eliminated avatars and the lobby must not
            -- display combat damage after a server round transition.
            if lost <= 0 or health <= 0
                or not currentState or currentState.phase ~= "round"
                or player:GetAttribute("RoundParticipant") ~= true
                or player:GetAttribute("RoundEliminated") == true then
                return
            end
            local damageRatio = humanoid.MaxHealth > 0
                and math.clamp(lost / humanoid.MaxHealth, 0, 1) or 0
            local recipe = RoundEventPresentation.hitProfile(
                damageRatio, UserInputService.TouchEnabled, player:GetAttribute("ReduceMotion") == true,
                vfxTier.Name, ArenaLightingReadabilityRules.hasDarkness(currentState.disasterIds)
            )
            clearDamageVisuals()
            local hitColor = recipe.Critical
                and Color3.fromRGB(255, 115, 77) or Color3.fromRGB(248, 81, 87)
            if recipe.EdgeOnly then
                for _, bar in ipairs(damageEdgeBars) do
                    bar.BackgroundColor3 = hitColor
                    bar.BackgroundTransparency = recipe.Critical and 0.20 or 0.44
                end
                damageEdges.Visible = true
                local hitSerial = damageHitSerial
                task.delay(recipe.Hold, function()
                    if hitSerial == damageHitSerial then damageEdges.Visible = false end
                end)
            else
                -- No rotating gradient, added bloom, or stacking zoom.
                damageFlash.BackgroundColor3 = hitColor
                damageFlash.BackgroundTransparency = recipe.TintTransparency
                damageFadeTween = TweenService:Create(
                    damageFlash, TweenInfo.new(recipe.Hold, Enum.EasingStyle.Quad,
                        Enum.EasingDirection.Out), {BackgroundTransparency = 1})
                damageFadeTween:Play()
                damageFovKick = recipe.FovKick
            end
        end)
    end

    healthChildAddedConnection = character.ChildAdded:Connect(function(child)
        if child:IsA("Humanoid") then task.defer(bindLiveHumanoid) end
    end)
    healthChildRemovedConnection = character.ChildRemoved:Connect(function(child)
        if child ~= healthBoundHumanoid then return end
        if healthConnection then
            healthConnection:Disconnect()
            healthConnection = nil
        end
        healthBoundHumanoid = nil
        resetDamagePresentation()
        task.defer(bindLiveHumanoid)
    end)
    bindLiveHumanoid()
end

if player.Character then
    task.defer(bindDamageFeedback, player.Character)
end

player:GetAttributeChangedSignal("VfxQualityTier"):Connect(function()
    if player:GetAttribute("VfxQualityTier") == "Low" then clearDamageVisuals() end
end)

player:GetAttributeChangedSignal("RoundEliminated"):Connect(function()
    if player:GetAttribute("RoundEliminated") == true then clearDamageVisuals() end
end)
player:GetAttributeChangedSignal("RoundParticipant"):Connect(function()
    if player:GetAttribute("RoundParticipant") ~= true then clearDamageVisuals() end
end)

player.CharacterAdded:Connect(bindDamageFeedback)
player.CharacterRemoving:Connect(function(removingCharacter)
    if healthBoundCharacter == removingCharacter then
        detachDamageFeedback()
    end
end)
