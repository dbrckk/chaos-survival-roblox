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
local LobbyArrivalGuide = require(script.Parent.LobbyArrivalGuide)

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
label.TextTruncate = Enum.TextTruncate.AtEnd
label.TextXAlignment = Enum.TextXAlignment.Left
label.Text = "SPECTATING"
label.ZIndex = 2
label.Parent = card
UITheme.addTextConstraint(label, 12, 19)

local details = Instance.new("TextLabel")
details.Name = "SpectatorDetails"
details.BackgroundTransparency = 1
details.Font = Enum.Font.GothamMedium
details.TextColor3 = UITheme.Colors.Muted
details.TextScaled = true
details.TextTruncate = Enum.TextTruncate.AtEnd
details.TextXAlignment = Enum.TextXAlignment.Left
details.Text = ""
details.ZIndex = 2
details.Parent = card
UITheme.addTextConstraint(details, 10, 14)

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
nextButton.TextWrapped = true
UITheme.addTextConstraint(nextButton, 10, 16)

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

local healthValue = Instance.new("TextLabel")
healthValue.Name = "TargetHealthPercent"
healthValue.BackgroundTransparency = 1
healthValue.Font = Enum.Font.GothamBold
healthValue.TextScaled = true
healthValue.TextColor3 = UITheme.Colors.Text
healthValue.Text = ""
healthValue.ZIndex = 2
healthValue.Parent = card
UITheme.addTextConstraint(healthValue, 9, 12)

local function showHealth(visible)
    healthTrack.Visible = visible
    healthValue.Visible = visible
end

local roundActive = false
local lastRoundNumber = nil
local practiceMode = false
local practiceGuide = LobbyArrivalGuide.new(workspace)
local refreshPracticeGuide
local refreshPracticePresentation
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
local selectedTarget = nil
local targetConnections = {}
local recoveryPendingFor = nil
local observedHumanoid = nil
local shownPrimaryId = nil
local shownSecondaryId = nil
local targetHealthTween = nil
local refreshTargetHealth = nil
local cardEntranceTween = nil
local spectateIndex
local viewportConnection = nil
local cameraModeConnection = nil
local cameraSubjectConnection = nil
local scheduledCamera = nil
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

    local showGlyph = not UserInputService.TouchEnabled or viewport.X >= 320
    hazardGlyph.Visible = showGlyph and shownPrimaryId ~= nil
        and HazardGlyphs.get(shownPrimaryId) ~= nil
    cardConstraint.MinSize = Vector2.new(math.clamp(viewport.X - 16, 1, 280), 62)

    if UserInputService.TouchEnabled then
        local profile = UIResponsive.mobileProfile(viewport)
        local twoActions = practiceButton.Visible and nextButton.Visible and not practiceMode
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

        local rightReserve = (practiceButton.Visible or nextButton.Visible)
            and layout.actionWidth + 18 or 12
        label.Position = UDim2.fromOffset(leftInset, 9)
        label.Size = UDim2.new(1, -(leftInset + rightReserve), 0, 20)
        details.Position = UDim2.fromOffset(leftInset, 30)
        details.Size = UDim2.new(1, -(leftInset + rightReserve), 0, 16)
        healthTrack.Position = UDim2.fromOffset(leftInset, 52)
        healthTrack.Size = UDim2.new(1, -(leftInset + rightReserve + 44), 0, 5)
        healthValue.Position = UDim2.new(1, -(rightReserve + 39), 0, 46)
        healthValue.Size = UDim2.fromOffset(35, 16)
    else
        hazardGlyphSecondary.Visible = shownSecondaryId ~= nil
            and HazardGlyphs.get(shownSecondaryId) ~= nil
        local twoActions = practiceButton.Visible and nextButton.Visible
        card.Position = UDim2.fromScale(0.5, 0.88)
        card.Size = UDim2.fromScale(0.58, twoActions and 0.14 or 0.105)
        nextButton.Size = UDim2.new(0.28, 0, twoActions and 0.36 or 0.72, 0)
        nextButton.Position = UDim2.new(1, -8, twoActions and 0.74 or 0.5, 0)
        practiceButton.Size = UDim2.new(0.28, 0, twoActions and 0.36 or 0.72, 0)
        practiceButton.Position = UDim2.new(1, -8, twoActions and 0.29 or 0.5, 0)

        hazardGlyph.Size = UDim2.fromScale(0.15, 0.58)
        hazardGlyph.Position = UDim2.fromScale(
            hazardGlyphSecondary.Visible and 0.10 or 0.13, 0.48)
        hazardGlyphSecondary.Size = UDim2.fromScale(0.13, 0.50)
        hazardGlyphSecondary.Position = UDim2.fromScale(0.23, 0.48)

        local leftScale = hazardGlyphSecondary.Visible and 0.31
            or (hazardGlyph.Visible and 0.20 or 0)
        local leftGap = leftScale > 0 and 4 or 12
        local rightScale = (practiceButton.Visible or nextButton.Visible) and 0.68 or 1
        label.Position = UDim2.new(leftScale, leftGap, 0, 8)
        label.Size = UDim2.new(rightScale - leftScale, -(leftGap + 12), 0.32, 0)
        details.Position = UDim2.new(leftScale, leftGap, 0.43, 0)
        details.Size = UDim2.new(rightScale - leftScale, -(leftGap + 12), 0.26, 0)
        healthTrack.Position = UDim2.new(leftScale, leftGap, 0.78, 0)
        healthTrack.Size = UDim2.new(rightScale - leftScale, -(leftGap + 55), 0, 5)
        healthValue.Position = UDim2.new(rightScale, -48, 0.78, -5)
        healthValue.Size = UDim2.fromOffset(35, 16)
    end
end

-- React to native camera handoffs, including a Custom director replacing
-- its subject without changing CameraType. Deferral coalesces our own
-- CameraSubject write and reads the actual state after both properties settle.
local function reconcileCamera(camera)
    if not camera or scheduledCamera == camera then return end
    scheduledCamera = camera
    task.defer(function()
        if scheduledCamera ~= camera then return end
        scheduledCamera = nil
        if workspace.CurrentCamera ~= camera then return end
        if roundActive and card.Visible and not practiceMode and spectateIndex then
            spectateIndex(false)
        elseif restoreCamera then
            restoreCamera()
        end
        if refreshPracticePresentation then refreshPracticePresentation(camera) end
    end)
end

local function bindCamera()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end

    if cameraModeConnection then
        cameraModeConnection:Disconnect()
        cameraModeConnection = nil
    end
    if cameraSubjectConnection then
        cameraSubjectConnection:Disconnect()
        cameraSubjectConnection = nil
    end
    local camera = workspace.CurrentCamera
    if camera then
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyResponsive)
        cameraModeConnection = camera:GetPropertyChangedSignal("CameraType"):Connect(function()
            reconcileCamera(camera)
        end)
        cameraSubjectConnection = camera:GetPropertyChangedSignal("CameraSubject"):Connect(function()
            reconcileCamera(camera)
        end)
    elseif roundActive and card.Visible and not practiceMode and spectateIndex then
        spectateIndex(false)
    end
    applyResponsive()
    if camera then
        reconcileCamera(camera)
    elseif refreshPracticePresentation then
        refreshPracticePresentation(nil)
    end
end

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()

local function clearTargetHealth()
    for _, connection in ipairs(targetConnections) do connection:Disconnect() end
    table.clear(targetConnections)
    recoveryPendingFor = nil
    observedHumanoid = nil
    refreshTargetHealth = nil
    healthValue.Text = ""
    showHealth(false)
    if targetHealthTween then
        targetHealthTween:Cancel()
        targetHealthTween = nil
    end
    healthFill.Size = UDim2.fromScale(0, 1)
end

local function bindTargetHealth(humanoid, target)
    if observedHumanoid == humanoid then
        return
    end
    clearTargetHealth()
    if not humanoid then
        return
    end
    observedHumanoid = humanoid
    showHealth(true)

    local function update()
        if observedHumanoid ~= humanoid then return end
        local ratio = humanoid.MaxHealth > 0
            and math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
            or 0
        local percent = ratio > 0 and math.max(1, math.floor(ratio * 100 + 0.5)) or 0
        healthValue.Text = tostring(percent) .. "%"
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
    local function recover()
        if recoveryPendingFor == humanoid or observedHumanoid ~= humanoid then return end
        recoveryPendingFor = humanoid
        task.defer(function()
            if recoveryPendingFor ~= humanoid then return end
            recoveryPendingFor = nil
            if roundActive and card.Visible and not practiceMode
                and observedHumanoid == humanoid and spectateIndex then
                -- Reconcile the current survivor list rather than advance.
                -- Death and streamed rig removal often fire together.
                spectateIndex(false)
            end
        end)
    end
    local function watch(signal, callback)
        table.insert(targetConnections, signal:Connect(callback))
    end
    watch(humanoid.HealthChanged, update)
    watch(humanoid:GetPropertyChangedSignal("MaxHealth"), update)
    watch(humanoid.Died, recover)
    watch(target.Character.AncestryChanged, recover)
    watch(target.Character.ChildRemoved, function(child)
        if child == humanoid or child.Name == "HumanoidRootPart" then recover() end
    end)
    if target.Player then
        watch(target.Player:GetAttributeChangedSignal("RoundEliminated"), recover)
        watch(target.Player:GetAttributeChangedSignal("RoundParticipant"), recover)
        watch(target.Player.CharacterRemoving, recover)
        watch(target.Player.AncestryChanged, recover)
    else
        watch(target.Character:GetAttributeChangedSignal("AISurvivorInRound"), recover)
    end
end

local function localHumanoid()
    local character = player.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function loadedHumanoid(character)
    if not character or not character:IsDescendantOf(workspace) then return nil end
    local hum = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if hum and hum.Health > 0 and root and root:IsA("BasePart") then return hum end
    return nil
end

local function rebuildTargets()
    table.clear(targets)
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player and other.Parent == Players
            and other:GetAttribute("RoundParticipant") == true
            and other:GetAttribute("RoundEliminated") ~= true then
            local character = other.Character
            local hum = loadedHumanoid(character)
            if hum then
                targets[#targets + 1] = {
                    Character = character, Humanoid = hum, Player = other,
                    DisplayName = other.DisplayName, IsBot = false, SortKey = other.UserId,
                }
            end
        end
    end

    local folder = workspace:FindFirstChild("AISurvivors")
    if folder then
        for _, model in ipairs(folder:GetChildren()) do
            if model:IsA("Model") and model:GetAttribute("AISurvivor") == true then
                local hum = loadedHumanoid(model)
                if hum and SpectatorTargetRules.isEligibleBot(
                    model:GetAttribute("AISurvivorInRound"), hum.Health) then
                    targets[#targets + 1] = {
                        Character = model, Humanoid = hum,
                        DisplayName = hum.DisplayName ~= "" and hum.DisplayName or model.Name,
                        IsBot = true,
                        SortKey = math.max(0, math.floor(tonumber(model:GetAttribute("AISurvivorSlot")) or 0)),
                    }
                end
            end
        end
    end
    table.sort(targets, SpectatorTargetRules.orderedBefore)
end

restoreCamera = function()
    local camera = workspace.CurrentCamera
    if not camera or camera ~= ownedCamera or camera.CameraSubject ~= ownedSubject then
        ownedCamera, ownedSubject = nil, nil
        return
    end
    -- A cinematic may temporarily own CameraType while keeping the same
    -- subject. Wait for native mode instead of overriding its transition.
    if camera.CameraType ~= Enum.CameraType.Custom then return end
    local hum = localHumanoid()
    if hum and hum.Health > 0 and hum.Parent == player.Character then
        -- Release only our assignment. If the rig has not respawned yet,
        -- retain ownership until CharacterAdded supplies a live subject.
        camera.CameraSubject = hum
        ownedCamera, ownedSubject = nil, nil
    end
end

local function confirmedLobbyAvatar()
    local character = player.Character
    local hum = loadedHumanoid(character)
    if not hum then return false end
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root or root.Anchored or hum.PlatformStand then return false end
    local map = workspace:FindFirstChild("GeneratedMap")
    local lobby = map and map:FindFirstChild("Lobby")
    local floor = lobby and lobby:FindFirstChild("Floor")
    if not floor or not floor:IsA("BasePart") or not floor.CanCollide then return false end
    local point = floor.CFrame:PointToObjectSpace(root.Position)
    local inside = SpectatorTargetRules.inLobbyFootprint(point.X, point.Y, point.Z,
        floor.Size.X, floor.Size.Y, floor.Size.Z)
    return inside, lobby, floor, root
end

local function practiceSeconds()
    local state = latestState
    return state and (state.botShowdown == true and tonumber(state.botShowdownSeconds)
        or tonumber(state.seconds))
end

refreshPracticeGuide = function(camera)
    local hum = localHumanoid()
    local seconds = practiceSeconds()
    if not practiceMode or not roundActive or not seconds or seconds <= 5
        or player:GetAttribute("RoundParticipant") ~= false
        or player:GetAttribute("RoundEliminated") ~= false
        or (tonumber(player:GetAttribute("LobbyPracticeUses")) or 0) > 0
        or not camera or camera.CameraType ~= Enum.CameraType.Custom
        or not hum then
        practiceGuide:clear()
        return false
    end

    local inside, lobby, floor, root = confirmedLobbyAvatar()
    if not inside or hum.FloorMaterial == Enum.Material.Air
        or (camera.CameraSubject ~= hum and camera.CameraSubject ~= root) then
        practiceGuide:clear()
        return false
    end
    return practiceGuide:show(lobby, floor, root)
end

local function allowedLobbyMode(hum)
    local participant = player:GetAttribute("RoundParticipant")
    local eliminated = player:GetAttribute("RoundEliminated")
    if not hum or hum.Health <= 0 then return false, false end
    if SpectatorTargetRules.canPractice(roundActive, participant, eliminated) then
        return true, false
    end
    if not roundActive or participant ~= true or eliminated ~= true then return false, false end
    local cause = ResultPresentation.eliminationStamp(
        player:GetAttribute("RoundEliminationHint"), lastRoundNumber)
    local canUseLobby = SpectatorTargetRules.canWatchFromLobby(
        roundActive, participant, eliminated, cause ~= nil, confirmedLobbyAvatar())
    return canUseLobby, canUseLobby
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
            localeId,
            state.arenaId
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

local function showLines(title, summary)
    label.Text = title
    details.Text = summary
end

-- Keep the instruction and its world marker in sync even when a landing
-- or the native camera handoff occurs between server countdown packets.
refreshPracticePresentation = function(camera)
    if not practiceMode or not roundActive or not card.Visible then
        practiceGuide:clear()
        return
    end
    local marked = refreshPracticeGuide(camera)
    local uses = tonumber(player:GetAttribute("LobbyPracticeUses")) or 0
    local seconds = practiceSeconds()
    local key = player:GetAttribute("RoundEliminated") == true and "SPECTATOR_LOBBY_STATUS"
        or ((uses > 0 or (seconds and seconds <= 5)) and "SPECTATOR_PRACTICED")
        or (marked and "SPECTATOR_TRAINING_MARKED" or "SPECTATOR_TRAINING")
    showLines(CoreLocalization.text(localeId, key), roundSummary())
end

local function updateNextControl(visible)
    if visible then
        nextButton.Text = CoreLocalization.text(localeId, "SPECTATOR_NEXT_INDEX", targetIndex, #targets)
    end
    if nextButton.Visible ~= visible then
        nextButton.Visible = visible
        applyResponsive()
    end
end

spectateIndex = function(advance)
    rebuildTargets()

    if #targets == 0 then
        targetIndex = 0
        -- Keep the previous seat in memory if a rig is briefly unloaded.
        local alive = latestState and latestState.survivorsAlive
        local waitingKey = type(alive) == "number" and alive > 0 and "SPECTATOR_LOADING_ARENA"
            or (player:GetAttribute("RoundParticipant") == true and "ELIMINATED_WAITING" or "JOINING_WAITING")
        showLines(CoreLocalization.text(localeId, waitingKey), roundSummary())
        updateNextControl(false)
        clearTargetHealth()
        restoreCamera()
        return
    end

    targetIndex = SpectatorTargetRules.resolveIndex(
        targets, selectedCharacter, targetIndex, advance == true, selectedTarget)
    local target = targets[targetIndex]
    local hum = target.Humanoid
    selectedCharacter, selectedTarget = target.Character, target

    local camera = workspace.CurrentCamera
    -- The cutscene or any non-native camera owns its own subject. Also
    -- leave a foreign Custom subject alone instead of fighting it at 1 Hz.
    if camera and camera.CameraType == Enum.CameraType.Custom then
        local subject = camera.CameraSubject
        if subject ~= hum and SpectatorTargetRules.mayAssignSubject(subject, hum, localHumanoid(),
            camera == ownedCamera and ownedSubject or nil) then
            camera.CameraSubject = hum
            ownedCamera, ownedSubject = camera, hum
        end
    end

    -- A selected seat is not necessarily the actual camera feed. Don't
    -- label a cutscene, local spawn or another director's view as this
    -- survivor, and don't expose their health until the subject is live.
    if not camera or camera.CameraType ~= Enum.CameraType.Custom or camera.CameraSubject ~= hum then
        showLines(CoreLocalization.text(localeId, "SPECTATOR_CAMERA_PAUSED"), roundSummary())
        updateNextControl(false)
        clearTargetHealth()
        return
    end

    local displayName = tostring(target.DisplayName or CoreLocalization.text(localeId, "SURVIVOR_LABEL"))
    showLines(displayName, roundSummary())
    updateNextControl(#targets > 1)
    bindTargetHealth(hum, target)
end

local function refresh()
    local eliminated = player:GetAttribute("RoundEliminated") == true
    local participant = player:GetAttribute("RoundParticipant") == true
    local shouldSpectate = SpectatorTargetRules.isSpectating(
        roundActive, participant, eliminated
    )
    local hum = localHumanoid()
    local canPractice, eliminatedInLobby = allowedLobbyMode(hum)

    if not canPractice then
        practiceMode = false
    elseif not eliminatedInLobby and not selectedArrivalMode
        and SpectatorTargetRules.preferArrivalPractice(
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
        practiceMode and "SPECTATOR_WATCH"
            or (eliminatedInLobby and "SPECTATOR_LOBBY_ACTION" or "SPECTATOR_PRACTICE"))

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
            updateNextControl(false)
            clearTargetHealth()
            restoreCamera()
            refreshPracticePresentation(workspace.CurrentCamera)
        else
            practiceGuide:clear()
            spectateIndex(false)
        end
    else
        practiceGuide:clear()
        practiceMode = false
        practiceButton.Visible = false
        card.Visible = false
        targetIndex = 0
        selectedCharacter, selectedTarget = nil, nil
        updateNextControl(false)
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
    if not allowedLobbyMode(localHumanoid()) then return end
    selectedArrivalMode = true
    practiceMode = not practiceMode
    refresh()
end)

nextButton.Activated:Connect(function()
    if practiceMode or not roundActive or not card.Visible or not nextButton.Visible then return end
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
local practiceFloorConnection
local practiceDeathConnection

local function stopPracticeRigSignals()
    if practiceFloorConnection then practiceFloorConnection:Disconnect() end
    if practiceDeathConnection then practiceDeathConnection:Disconnect() end
    practiceFloorConnection, practiceDeathConnection = nil, nil
end
local function releaseLocalCharacter()
    stopPracticeRigSignals()
    practiceGuide:clear()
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
    local function bindPracticeHumanoid()
        stopPracticeRigSignals()
        local hum = localHumanoid()
        if not hum then return end
        local grounded = hum.FloorMaterial ~= Enum.Material.Air
        local function updatePractice()
            if practiceMode and observedLocalCharacter == character
                and player.Character == character and localHumanoid() == hum then
                refreshPracticePresentation(workspace.CurrentCamera)
            end
        end
        practiceFloorConnection = hum:GetPropertyChangedSignal("FloorMaterial"):Connect(function()
            local nextGrounded = hum.FloorMaterial ~= Enum.Material.Air
            if grounded ~= nextGrounded then
                grounded = nextGrounded
                updatePractice()
            end
        end)
        practiceDeathConnection = hum.Died:Connect(function()
            if practiceMode and observedLocalCharacter == character and player.Character == character then
                refreshPracticePresentation(workspace.CurrentCamera)
            end
        end)
    end
    local function onHumanoidChanged(child)
        if observedLocalCharacter == character and player.Character == character
            and (child:IsA("Humanoid") or child.Name == "HumanoidRootPart") then
            if child:IsA("Humanoid") then bindPracticeHumanoid() end
            refresh()
        end
    end
    -- Reconcile both arrival and removal; old rigs own neither listener.
    table.insert(localCharacterConnections, character.ChildAdded:Connect(onHumanoidChanged))
    table.insert(localCharacterConnections, character.ChildRemoved:Connect(onHumanoidChanged))
    bindPracticeHumanoid()
    if localHumanoid() then refresh() end
end

player.CharacterAdded:Connect(watchLocalCharacter)
player.CharacterRemoving:Connect(function(character)
    if observedLocalCharacter == character then
        releaseLocalCharacter()
    end
end)
watchLocalCharacter(player.Character)

stateEvent.OnClientEvent:Connect(require(ReplicatedStorage.Shared.RoundSnapshotOrder).observer(function(state)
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
end))
