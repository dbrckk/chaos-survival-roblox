local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")

local UITheme = require(ReplicatedStorage.Shared.UITheme)
local UIResponsive = require(ReplicatedStorage.Shared.UIResponsive)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local HazardGlyphs = require(ReplicatedStorage.Shared.HazardGlyphs)
local SpectatorTargetRules = require(ReplicatedStorage.Shared.SpectatorTargetRules)
local ResultPresentation = require(ReplicatedStorage.Shared.ResultPresentation)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local gui = Instance.new("ScreenGui")
gui.Name = "ChaosSpectator"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 45
gui.Parent = player:WaitForChild("PlayerGui")

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 1)
card.Position = UDim2.fromScale(0.5, 0.88)
card.Size = UDim2.fromScale(0.58, 0.105)
card.BackgroundColor3 = UITheme.Colors.Panel
card.BackgroundTransparency = 0.05
card.BorderSizePixel = 0
card.Visible = false
card.Parent = gui

local cardConstraint = Instance.new("UISizeConstraint")
cardConstraint.MinSize = Vector2.new(280, 62)
cardConstraint.MaxSize = Vector2.new(620, 108)
cardConstraint.Parent = card

UITheme.addCorner(card, UITheme.Corners.Large)
local cardStroke = UITheme.addStroke(card, UITheme.Colors.Blue, 1.3, 0.28)
UITheme.addGradient(card, UITheme.Colors.PanelRaised, UITheme.Colors.Panel, 90)

local accentRail = Instance.new("Frame")
accentRail.Size = UDim2.new(0.90, 0, 0, 4)
accentRail.Position = UDim2.fromScale(0.05, 0.06)
accentRail.BackgroundColor3 = UITheme.Colors.Blue
accentRail.BorderSizePixel = 0
accentRail.Parent = card
UITheme.addCorner(accentRail, UITheme.Corners.Pill)

local accentGradient = Instance.new("UIGradient")
accentGradient.Color = ColorSequence.new(UITheme.Colors.Blue, UITheme.Colors.Cyan)
accentGradient.Parent = accentRail

local hazardGlyph = Instance.new("Frame")
hazardGlyph.Name = "SpectatorHazardGlyph"
hazardGlyph.AnchorPoint = Vector2.new(0.5, 0.5)
hazardGlyph.Position = UDim2.fromScale(0.12, 0.48)
hazardGlyph.Size = UDim2.fromScale(0.15, 0.58)
hazardGlyph.BackgroundTransparency = 1
hazardGlyph.Visible = false
hazardGlyph.ZIndex = 1
hazardGlyph.Parent = card

local hazardGlyphSecondary = Instance.new("Frame")
hazardGlyphSecondary.Name = "SpectatorHazardGlyphSecondary"
hazardGlyphSecondary.AnchorPoint = Vector2.new(0.5, 0.5)
hazardGlyphSecondary.Position = UDim2.fromScale(0.24, 0.48)
hazardGlyphSecondary.Size = UDim2.fromScale(0.13, 0.50)
hazardGlyphSecondary.BackgroundTransparency = 1
hazardGlyphSecondary.Visible = false
hazardGlyphSecondary.ZIndex = 1
hazardGlyphSecondary.Parent = card

local scale = Instance.new("UIScale")
scale.Scale = 1
scale.Parent = card

local label = Instance.new("TextLabel")
label.Size = UDim2.new(0.68, -14, 0.64, -4)
label.Position = UDim2.fromOffset(12, 7)
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamBold
label.TextColor3 = UITheme.Colors.Text
label.TextScaled = true
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.Text = "SPECTATING"
label.ZIndex = 2
label.Parent = card

local nextButton = Instance.new("TextButton")
nextButton.Name = "NextSpectator"
nextButton.AnchorPoint = Vector2.new(1, 0.5)
nextButton.Position = UDim2.new(1, -8, 0.5, 0)
nextButton.Size = UDim2.new(0.28, 0, 0.72, 0)
nextButton.BackgroundColor3 = UITheme.Colors.Blue
nextButton.Font = Enum.Font.GothamBlack
nextButton.TextColor3 = UITheme.Colors.Text
nextButton.TextScaled = true
nextButton.Text = CoreLocalization.text(localeId, "NEXT")
nextButton.ZIndex = 2
nextButton.Parent = card
UITheme.addCorner(nextButton, UITheme.Corners.Medium)
UITheme.addStroke(nextButton, UITheme.Colors.Cyan, 1.1, 0.35)
UITheme.addGradient(nextButton, UITheme.Colors.Blue, UITheme.Colors.Violet, 25)
UITheme.addPressFeedback(nextButton, 0.94)

-- A late joiner can actively try the lobby's existing boost pads while
-- the round plays out. This toggles only their camera; it never changes
-- the authoritative ready roster or grants an in-round respawn.
local practiceButton = Instance.new("TextButton")
practiceButton.Name = "LobbyPracticeSwitch"
practiceButton.AnchorPoint = Vector2.new(1, 0.5)
practiceButton.Position = UDim2.new(1, -8, 0.28, 0)
practiceButton.Size = UDim2.new(0.28, 0, 0.38, 0)
practiceButton.BackgroundColor3 = UITheme.Colors.PanelRaised
practiceButton.Font = Enum.Font.GothamBlack
practiceButton.TextColor3 = UITheme.Colors.Cyan
practiceButton.TextScaled = true
practiceButton.Text = CoreLocalization.text(localeId, "SPECTATOR_PRACTICE")
practiceButton.Visible = false
practiceButton.AutoButtonColor = true
practiceButton.ZIndex = 2
practiceButton.Parent = card
UITheme.addCorner(practiceButton, UITheme.Corners.Medium)
UITheme.addStroke(practiceButton, UITheme.Colors.Cyan, 1.1, 0.25)
UITheme.addPressFeedback(practiceButton, 0.94)
UITheme.addTextConstraint(practiceButton, 10, 14)

local healthTrack = Instance.new("Frame")
healthTrack.Name = "TargetHealthTrack"
healthTrack.Position = UDim2.fromScale(0.04, 0.79)
healthTrack.Size = UDim2.fromScale(0.62, 0.10)
healthTrack.BackgroundColor3 = UITheme.Colors.PanelSoft
healthTrack.BackgroundTransparency = 0.05
healthTrack.BorderSizePixel = 0
healthTrack.ZIndex = 2
healthTrack.Parent = card
UITheme.addCorner(healthTrack, UITheme.Corners.Pill)

local healthFill = Instance.new("Frame")
healthFill.Name = "TargetHealthFill"
healthFill.Size = UDim2.fromScale(1, 1)
healthFill.BackgroundColor3 = UITheme.Colors.Green
healthFill.BorderSizePixel = 0
healthFill.ZIndex = 2
healthFill.Parent = healthTrack
UITheme.addCorner(healthFill, UITheme.Corners.Pill)

local roundActive = false
local lastRoundNumber = nil
local practiceMode = false
local selectedArrivalMode = false
local practiceLayout = false
-- Track exactly which native camera/subject we took over. Once another
-- director (cinematic, respawn, or gameplay) owns the camera, never force
-- CameraType/CameraSubject back from a periodic RoundState heartbeat.
local ownedCamera = nil
local ownedSubject = nil
local restoreCamera
local latestState = nil
local targets = {}
local targetIndex = 0
local selectedCharacter = nil
local targetHealthConnection = nil
local observedHumanoid = nil
local shownPrimaryId = nil
local shownSecondaryId = nil
local targetDiedConnection = nil
local targetHealthTween = nil
local refreshTargetHealth = nil
local cardEntranceTween = nil
local spectateIndex
local viewportConnection = nil
local applyResponsive

local function renderSpectatorGlyph(container, hazardId, color, transparency)
    for _, child in ipairs(container:GetChildren()) do
        if child:GetAttribute("HazardGlyphSegment") == true then
            child:Destroy()
        end
    end

    local recipe = HazardGlyphs.get(hazardId)
    container.Visible = recipe ~= nil
    if not recipe then
        return
    end

    for _, def in ipairs(recipe) do
        local segment = Instance.new("Frame")
        segment.AnchorPoint = Vector2.new(0.5, 0.5)
        segment.Position = UDim2.fromScale(def.X, def.Y)
        segment.Size = UDim2.fromScale(def.Width, def.Height)
        segment.Rotation = def.Rotation or 0
        segment.BackgroundColor3 = color
        segment.BackgroundTransparency = transparency or 0.82
        segment.BorderSizePixel = 0
        segment.ZIndex = container.ZIndex
        segment:SetAttribute("HazardGlyphSegment", true)
        segment.Parent = container

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = segment
    end
end

local function refreshHazardIdentity(state)
    local ids = state and type(state.disasterIds) == "table" and state.disasterIds or {}
    local primaryId = ids[1]
    local secondaryId = ids[2]

    -- RoundState ticks every second; do not reconstruct unchanged glyph parts.
    if primaryId == shownPrimaryId and secondaryId == shownSecondaryId then
        return
    end
    shownPrimaryId = primaryId
    shownSecondaryId = secondaryId

    if not primaryId then
        hazardGlyph.Visible = false
        hazardGlyphSecondary.Visible = false
        cardStroke.Color = UITheme.Colors.Blue
        accentGradient.Color = ColorSequence.new(UITheme.Colors.Blue, UITheme.Colors.Cyan)
        return
    end

    local primary = UITheme.disasterAccent(primaryId, UITheme.Colors.Cyan)
    local secondary = secondaryId
        and UITheme.disasterAccent(secondaryId, UITheme.Colors.Violet)
        or primary:Lerp(UITheme.Colors.Blue, 0.35)

    cardStroke.Color = primary
    accentGradient.Color = ColorSequence.new(primary, secondary)
    renderSpectatorGlyph(hazardGlyph, primaryId, primary, 0.84)
    renderSpectatorGlyph(hazardGlyphSecondary, secondaryId, secondary, 0.86)

    if applyResponsive then
        applyResponsive()
    end
end

applyResponsive = function()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)

    if UserInputService.TouchEnabled then
        local profile = UIResponsive.mobileProfile(viewport)
        local twoActions = practiceButton.Visible and not practiceMode
        local layout = UIResponsive.mobileSpectatorActions(viewport, twoActions)
        card.Position = UDim2.fromScale(0.5, layout.bottomScale)
        card.Size = UDim2.new(layout.widthScale, 0, 0, layout.cardHeight)

        nextButton.Size = UDim2.fromOffset(layout.actionWidth, layout.actionHeight)
        nextButton.Position = UDim2.new(1, -8, 0, layout.lowerCenter)
        practiceButton.Size = UDim2.fromOffset(layout.actionWidth, layout.actionHeight)
        practiceButton.Position = UDim2.new(1, -8, 0, layout.upperCenter)

        local glyphSize = profile.tinyHeight and 30 or 36
        hazardGlyph.Size = UDim2.fromOffset(glyphSize, glyphSize)
        hazardGlyph.Position = UDim2.new(0, 10 + glyphSize * 0.5, 0.48, 0)

        if profile.veryNarrow then
            hazardGlyphSecondary.Visible = false
        else
            -- On viewport widening, bring back the Double Chaos symbol.
            hazardGlyphSecondary.Visible = shownSecondaryId ~= nil
                and HazardGlyphs.get(shownSecondaryId) ~= nil
            local secondarySize = profile.tinyHeight and 26 or 30
            hazardGlyphSecondary.Size = UDim2.fromOffset(secondarySize, secondarySize)
            hazardGlyphSecondary.Position = UDim2.new(
                0,
                16 + glyphSize + secondarySize * 0.5,
                0.48,
                0
            )
        end

        local leftInset = 12
        if hazardGlyphSecondary.Visible then
            leftInset = 24 + glyphSize + (profile.tinyHeight and 26 or 30)
        elseif hazardGlyph.Visible then
            leftInset = 18 + glyphSize
        end

        local rightReserve = profile.tinyHeight and 112 or 122
        label.Position = UDim2.new(0, leftInset, 0, 7)
        label.Size = UDim2.new(1, -(leftInset + rightReserve), 0.64, -4)
        healthTrack.Size = UDim2.new(1, -(profile.tinyHeight and 124 or 136), 0.10, 0)
    else
        hazardGlyphSecondary.Visible = shownSecondaryId ~= nil
            and HazardGlyphs.get(shownSecondaryId) ~= nil
        local twoActions = practiceButton.Visible
        card.Position = UDim2.fromScale(0.5, 0.88)
        card.Size = UDim2.fromScale(0.58, twoActions and 0.14 or 0.105)
        nextButton.Size = UDim2.new(0.28, 0, twoActions and 0.36 or 0.72, 0)
        nextButton.Position = UDim2.new(1, -8, twoActions and 0.74 or 0.5, 0)
        practiceButton.Size = UDim2.new(0.28, 0, 0.36, 0)
        practiceButton.Position = UDim2.new(1, -8, 0.29, 0)

        hazardGlyph.Size = UDim2.fromScale(0.15, 0.58)
        hazardGlyph.Position = UDim2.fromScale(
            hazardGlyphSecondary.Visible and 0.10 or 0.13,
            0.48
        )
        hazardGlyphSecondary.Size = UDim2.fromScale(0.13, 0.50)
        hazardGlyphSecondary.Position = UDim2.fromScale(0.23, 0.48)

        local leftScale = hazardGlyphSecondary.Visible
            and 0.31
            or (hazardGlyph.Visible and 0.20 or 0)
        label.Position = leftScale > 0
            and UDim2.new(leftScale, 0, 0, 7)
            or UDim2.fromOffset(12, 7)
        label.Size = UDim2.new(
            0.68 - leftScale,
            leftScale > 0 and -6 or -14,
            0.64,
            -4
        )
        healthTrack.Size = UDim2.fromScale(0.62, 0.10)
    end
end

local function bindCamera()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end

    local camera = workspace.CurrentCamera
    if camera then
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyResponsive)
    end
    applyResponsive()
    -- Roblox may replace CurrentCamera during streaming or a respawn.
    -- Restore the selected spectator target immediately instead of waiting
    -- for the next one-second RoundState update.
    if roundActive and card.Visible then
        task.defer(function()
            if workspace.CurrentCamera == camera
                and roundActive and card.Visible then
                if practiceMode then
                    if restoreCamera then restoreCamera() end
                elseif spectateIndex then
                    spectateIndex(false)
                end
            end
        end)
    end
end

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()

local function clearTargetHealth()
    if targetHealthConnection then
        targetHealthConnection:Disconnect()
        targetHealthConnection = nil
    end
    if targetDiedConnection then
        targetDiedConnection:Disconnect()
        targetDiedConnection = nil
    end
    observedHumanoid = nil
    refreshTargetHealth = nil
    if targetHealthTween then
        targetHealthTween:Cancel()
        targetHealthTween = nil
    end
    healthFill.Size = UDim2.fromScale(0, 1)
end

local function bindTargetHealth(humanoid)
    if observedHumanoid == humanoid then
        return
    end
    clearTargetHealth()
    if not humanoid then
        return
    end
    observedHumanoid = humanoid

    local function update()
        if observedHumanoid ~= humanoid then return end
        local ratio = humanoid.MaxHealth > 0
            and math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
            or 0
        healthFill.BackgroundColor3 = ratio > 0.55
            and UITheme.Colors.Green
            or (ratio > 0.25 and UITheme.Colors.Gold or UITheme.Colors.Red)
        if targetHealthTween then
            targetHealthTween:Cancel()
            targetHealthTween = nil
        end
        local fillSize = UDim2.fromScale(ratio, 1)
        if player:GetAttribute("ReduceMotion") == true then
            healthFill.Size = fillSize
        else
            targetHealthTween = TweenService:Create(
                healthFill,
                TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                {Size = fillSize}
            )
            targetHealthTween:Play()
        end
    end

    refreshTargetHealth = update
    update()
    targetHealthConnection = humanoid.HealthChanged:Connect(update)
    targetDiedConnection = humanoid.Died:Connect(function()
        task.delay(0.08, function()
            -- An intervening RoundState may already have selected the successor.
            -- Never advance twice because a stale death callback ran afterward.
            if roundActive
                and card.Visible
                and observedHumanoid == humanoid
                and spectateIndex
            then
                spectateIndex(true)
            end
        end)
    end)
end

local function localHumanoid()
    local character = player.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function validPlayerTarget(other)
    if other == player then return false end
    if other:GetAttribute("RoundParticipant") ~= true then return false end
    if other:GetAttribute("RoundEliminated") == true then return false end

    local character = other.Character
    local hum = character and character:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.Health > 0
end

local function addBotTargets()
    local folder = workspace:FindFirstChild("AISurvivors")
    if not folder then
        return
    end

    for _, model in ipairs(folder:GetChildren()) do
        if model:IsA("Model") and model:GetAttribute("AISurvivor") == true then
            local hum = model:FindFirstChildOfClass("Humanoid")
            if hum and SpectatorTargetRules.isEligibleBot(
                model:GetAttribute("AISurvivorInRound"),
                hum.Health
            ) then
                table.insert(targets, {
                    Character = model,
                    DisplayName = hum.DisplayName ~= "" and hum.DisplayName or model.Name,
                    IsBot = true,
                    SortKey = math.max(
                        0,
                        math.floor(tonumber(model:GetAttribute("AISurvivorSlot")) or 0)
                    ),
                })
            end
        end
    end
end

local function rebuildTargets()
    targets = {}
    for _, other in ipairs(Players:GetPlayers()) do
        if validPlayerTarget(other) then
            table.insert(targets, {
                Character = other.Character,
                DisplayName = other.DisplayName,
                IsBot = false,
                SortKey = other.UserId,
            })
        end
    end

    addBotTargets()

    table.sort(targets, function(a, b)
        if a.IsBot ~= b.IsBot then
            return a.IsBot ~= true
        end
        return (a.SortKey or 0) < (b.SortKey or 0)
    end)
end

restoreCamera = function()
    local camera = workspace.CurrentCamera
    local controlled = camera ~= nil and camera == ownedCamera
        and camera.CameraType == Enum.CameraType.Custom
        and camera.CameraSubject == ownedSubject
    ownedCamera, ownedSubject = nil, nil
    if not controlled then return end
    local hum = localHumanoid()
    if hum and hum.Parent == player.Character then
        -- Release ONLY our own spectator camera assignment. Native
        -- Roblox controls the transition to the player's new character.
        camera.CameraSubject = hum
    end
end

-- Keep the first late-join explanation inside the existing spectator card.
-- No new overlay, no per-second UI allocations, and no change to the server roster.
local function lateJoinHint()
    local key = SpectatorTargetRules.lateJoinHintKey(
        player:GetAttribute("RoundParticipant"),
        practiceButton.Visible,
        practiceMode
    )
    return key and CoreLocalization.text(localeId, key) or ""
end

local function roundSummary()
    local state = latestState
    if not state then
        return ""
    end

    local alive = tonumber(state.survivorsAlive)
    local seconds = state.botShowdown == true
        and tonumber(state.botShowdownSeconds)
        or tonumber(state.seconds)
    if player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") == true then
        local tip = ResultPresentation.spectatorReplayTip(
            player:GetAttribute("RoundEliminationHint"),
            tonumber(state.roundNumber),
            localeId
        )
        if tip then
            -- The top HUD retains the survivor count. Use this scarce
            -- line for the next action and keep the real clock alongside it.
            return seconds and (tip .. "  •  " .. tostring(math.max(0, math.floor(seconds))) .. "s")
                or tip
        end
    end
    -- The always-visible top HUD already announces BOT SHOWDOWN.
    -- Keep this narrow Android spectator card to two readable lines:
    -- target name, then surviving contestants and the correct clock.
    -- Repeating the long finale title here shrinks TextScaled to noise.
    local pieces = {}

    if alive then
        table.insert(
            pieces,
            CoreLocalization.text(
                localeId,
                "ALIVE_SHORT",
                math.max(0, math.floor(alive))
            )
        )
    end
    if seconds then
        table.insert(pieces, tostring(math.max(0, math.floor(seconds))) .. "s")
    end

    local summary = table.concat(pieces, "  •  ")
    local hint = lateJoinHint()
    if hint ~= "" then
        -- The title already announces NEXT ROUND. A concise second line
        -- keeps the alive counter, clock and action readable on narrow phones.
        return summary ~= "" and (summary .. "  •  " .. hint) or hint
    end
    return summary
end

spectateIndex = function(advance)
    rebuildTargets()

    if #targets == 0 then
        targetIndex = 0
        selectedCharacter = nil
        local summary = roundSummary()
        if player:GetAttribute("RoundParticipant") == true then
            label.Text = CoreLocalization.text(localeId, "ELIMINATED_WAITING")
        else
            label.Text = CoreLocalization.text(localeId, "JOINING_WAITING")
        end
        if summary ~= "" then
            label.Text ..= "\n" .. summary
        end
        nextButton.Visible = false
        clearTargetHealth()
        restoreCamera()
        return
    end

    -- Preserve the observed human/bot across list reordering and timer ticks.
    targetIndex = SpectatorTargetRules.resolveIndex(
        targets,
        selectedCharacter,
        targetIndex,
        advance == true
    )
    local target = targets[targetIndex]
    local character = target.Character
    local hum = character and character:FindFirstChildOfClass("Humanoid")
    if not hum then
        return
    end
    selectedCharacter = character

    local camera = workspace.CurrentCamera
    -- Scriptable belongs to cutscenes/replays. Do not steal it once per
    -- RoundState packet, even if the spectator card remains visible.
    if camera and camera.CameraType ~= Enum.CameraType.Scriptable then
        if camera.CameraType ~= Enum.CameraType.Custom
            or camera.CameraSubject ~= hum then
            camera.CameraType = Enum.CameraType.Custom
            camera.CameraSubject = hum
        end
        ownedCamera, ownedSubject = camera, hum
    end

    local summary = roundSummary()
    local displayName = tostring(
        target.DisplayName or CoreLocalization.text(localeId, "SURVIVOR_LABEL")
    )
    if player:GetAttribute("RoundParticipant") == true then
        label.Text = CoreLocalization.text(localeId, "SPECTATING", displayName)
    else
        label.Text = CoreLocalization.text(localeId, "JOINING_NEXT", displayName)
    end
    if summary ~= "" then
        label.Text ..= "\n" .. summary
    end
    nextButton.Visible = #targets > 1
    bindTargetHealth(hum)
end

local function refresh()
    local eliminated = player:GetAttribute("RoundEliminated") == true
    local participant = player:GetAttribute("RoundParticipant") == true
    local shouldSpectate = SpectatorTargetRules.isSpectating(
        roundActive, participant, eliminated
    )
    local hum = localHumanoid()
    local canPractice = SpectatorTargetRules.canPractice(
        roundActive,
        player:GetAttribute("RoundParticipant"),
        player:GetAttribute("RoundEliminated")
    ) and hum ~= nil and hum.Health > 0

    if not canPractice then
        practiceMode = false
    elseif not selectedArrivalMode and SpectatorTargetRules.preferArrivalPractice(
        UserInputService.TouchEnabled, UserInputService.KeyboardEnabled,
        player:GetAttribute("DataLoaded"), player:GetAttribute("DataLoadFailed"),
        player:GetAttribute("Games"), player:GetAttribute("SessionRoundsPlayed")
    ) then
        -- Start with real movement in the lobby, not a stolen camera.
        -- Never re-enter automatically after the player selects Watch.
        practiceMode = true
        selectedArrivalMode = true
    end
    local changedPracticeVisibility = practiceButton.Visible ~= canPractice
    practiceButton.Visible = canPractice
    practiceButton.Text = CoreLocalization.text(localeId,
        practiceMode and "SPECTATOR_WATCH" or "SPECTATOR_PRACTICE")

    if shouldSpectate then
        if not card.Visible then
            card.Visible = true
            if cardEntranceTween then cardEntranceTween:Cancel() end
            cardEntranceTween = nil
            if UserInputService.TouchEnabled or player:GetAttribute("ReduceMotion") == true then
                -- Scaling the card also shrinks the 44px touch targets.
                scale.Scale = 1
            else
                scale.Scale = 0.88
                cardEntranceTween = TweenService:Create(
                    scale,
                    TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                    {Scale = 1}
                )
                cardEntranceTween:Play()
            end
        end
        if practiceMode then
            nextButton.Visible = false
            healthTrack.Visible = false
            clearTargetHealth()
            restoreCamera()
            local uses = tonumber(player:GetAttribute("LobbyPracticeUses")) or 0
            label.Text = CoreLocalization.text(localeId,
                uses > 0 and "SPECTATOR_PRACTICED" or "SPECTATOR_TRAINING")
            local summary = roundSummary()
            if summary ~= "" then
                label.Text ..= "\n" .. summary
            end
        else
            healthTrack.Visible = true
            spectateIndex(false)
        end
    else
        practiceMode = false
        practiceButton.Visible = false
        card.Visible = false
        targetIndex = 0
        selectedCharacter = nil
        clearTargetHealth()
        restoreCamera()
    end

    -- Switching between watching and practice changes the action layout.
    if changedPracticeVisibility or practiceMode ~= practiceLayout then
        practiceLayout = practiceMode
        applyResponsive()
    end
end

practiceButton.Activated:Connect(function()
    if not SpectatorTargetRules.canPractice(
        roundActive,
        player:GetAttribute("RoundParticipant"),
        player:GetAttribute("RoundEliminated")
    ) then return end
    local hum = localHumanoid()
    if not hum or hum.Health <= 0 then return end
    selectedArrivalMode = true
    practiceMode = not practiceMode
    refresh()
end)

nextButton.Activated:Connect(function()
    if practiceMode then return end
    spectateIndex(true)
end)

player:GetAttributeChangedSignal("RoundEliminated"):Connect(refresh)
-- Properties and attributes may arrive a frame apart on mobile.
player:GetAttributeChangedSignal("RoundEliminationHint"):Connect(function()
    if player:GetAttribute("RoundEliminated") == true then refresh() end
end)
player:GetAttributeChangedSignal("RoundParticipant"):Connect(refresh)
player:GetAttributeChangedSignal("DataLoaded"):Connect(refresh)
player:GetAttributeChangedSignal("LobbyPracticeUses"):Connect(function()
    if practiceMode then refresh() end
end)
player:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    if player:GetAttribute("ReduceMotion") == true then
        if cardEntranceTween then
            cardEntranceTween:Cancel()
            cardEntranceTween = nil
        end
        scale.Scale = 1
        if refreshTargetHealth then refreshTargetHealth() end
    end
end)

-- A streamed Humanoid may arrive after an arbitrarily slow respawn.
-- Only observe the current rig and refresh as soon as its Humanoid arrives.
local observedLocalCharacter = nil
local localCharacterConnections = {}
local function releaseLocalCharacter()
    observedLocalCharacter = nil
    for _, connection in ipairs(localCharacterConnections) do
        connection:Disconnect()
    end
    table.clear(localCharacterConnections)
end

local function watchLocalCharacter(character)
    if character ~= player.Character then return end
    releaseLocalCharacter()
    if not character then return end
    observedLocalCharacter = character
    local function onHumanoidChanged(child)
        if observedLocalCharacter == character and player.Character == character
            and child:IsA("Humanoid") then
            refresh()
        end
    end
    -- Reconcile both arrival and removal; old rigs own neither listener.
    table.insert(localCharacterConnections, character.ChildAdded:Connect(onHumanoidChanged))
    table.insert(localCharacterConnections, character.ChildRemoved:Connect(onHumanoidChanged))
    if localHumanoid() then refresh() end
end

player.CharacterAdded:Connect(watchLocalCharacter)
player.CharacterRemoving:Connect(function(character)
    if observedLocalCharacter == character then
        releaseLocalCharacter()
    end
end)
watchLocalCharacter(player.Character)

stateEvent.OnClientEvent:Connect(function(state)
    -- Invalid or older numbered packets must not restore a past camera
    -- target after the player already entered the next round.
    local nextActive = SpectatorTargetRules.roundActive(state)
    if nextActive == nil then return end
    local candidate = tonumber(state.roundNumber)
    local number = candidate and candidate == candidate
        and candidate >= 1 and candidate < math.huge
        and candidate == math.floor(candidate) and candidate or nil
    if number and lastRoundNumber and number < lastRoundNumber then
        return
    end
    if number then lastRoundNumber = number end

    latestState = state
    roundActive = nextActive
    refreshHazardIdentity(state)
    refresh()
end)
