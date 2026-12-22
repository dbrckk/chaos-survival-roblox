local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local LocalizationService = game:GetService("LocalizationService")
local UserInputService = game:GetService("UserInputService")

local BallotReceipt = require(ReplicatedStorage.Shared.BallotReceipt)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local HazardGlyphs = require(ReplicatedStorage.Shared.HazardGlyphs)
local ResultPresentation = require(ReplicatedStorage.Shared.ResultPresentation)
local FirstTimeExperience = require(ReplicatedStorage.Shared.FirstTimeExperience)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local touch = UserInputService.TouchEnabled
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local feedbackEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundFeedback")
local voteEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("VoteDisaster")

local folder = Instance.new("Folder")
folder.Name = "LobbyRoundRecapLocal"
folder.Parent = workspace

local currentPhase = "waiting"
local voteOptions = nil
local voteSerial = nil
local confirmedVote = nil
local upcomingArena = nil
local selectedHazardId = nil
local resultRendered, feedbackRendered
local preparingArena = false
local intermissionSeconds = nil
local latestRecap = nil
local anchor = nil
local billboard = nil
local title = nil
local hazard = nil
local meta = nil
local accent = nil
local scale = nil
local glyphCanvas = nil
local glyphFrame = nil
local survivorFill = nil
local nextStep = nil
local upcomingLabel = nil
local entrance
local wasVisible = false
local lastGlyphHazard = nil
local lastGlyphColor = nil
local personalReceipt = nil
local personalReceiptRound = nil

local function clear()
    if entrance then entrance:Cancel(); entrance = nil end
    folder:ClearAllChildren()
    anchor = nil
    billboard = nil
    title = nil
    hazard = nil
    meta = nil
    accent = nil
    scale = nil
    glyphCanvas = nil
    glyphFrame = nil
    survivorFill = nil
    nextStep = nil
    upcomingLabel = nil
    wasVisible = false
    lastGlyphHazard = nil
    lastGlyphColor = nil
    resultRendered, feedbackRendered = nil, nil
end

local function renderGlyph(container, hazardId, color)
    if not container or (lastGlyphHazard == hazardId
        and lastGlyphColor == color) then
        return
    end
    lastGlyphHazard = hazardId
    lastGlyphColor = color

    for _, child in ipairs(container:GetChildren()) do
        child:Destroy()
    end

    local recipe = HazardGlyphs.get(hazardId)
    glyphFrame.Visible = recipe ~= nil
    if not recipe then
        return
    end

    for index, def in ipairs(recipe) do
        local segment = Instance.new("Frame")
        segment.Name = "GlyphStroke" .. tostring(index)
        segment.AnchorPoint = Vector2.new(0.5, 0.5)
        segment.Position = UDim2.fromScale(def.X, def.Y)
        segment.Size = UDim2.fromScale(def.Width, def.Height)
        segment.Rotation = def.Rotation or 0
        segment.BackgroundColor3 = color
        segment.BackgroundTransparency = 0.08
        segment.BorderSizePixel = 0
        segment.Parent = container

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = segment
    end
end

local function lobbyFloor()
    local generated = workspace:FindFirstChild("GeneratedMap")
    local lobby = generated and generated:FindFirstChild("Lobby")
    local floor = lobby and lobby:FindFirstChild("Floor")
    return floor and floor:IsA("BasePart") and floor or nil
end

local function build(floor)
    clear()
    if not floor then return end
    anchor = floor

    billboard = Instance.new("BillboardGui")
    billboard.Name = "RoundRecapBoard"
    billboard.Adornee = floor
    billboard.StudsOffsetWorldSpace = floor.CFrame:VectorToWorldSpace(Vector3.new(27, 8.2, -13))
    billboard.Size = touch and UDim2.fromOffset(320, 155) or UDim2.fromOffset(420, 180)
    billboard.AlwaysOnTop = false
    billboard.LightInfluence = 0
    billboard.MaxDistance = touch and 65 or 82
    billboard.Enabled = false
    billboard.Parent = folder

    local panel = Instance.new("Frame")
    panel.Size = UDim2.fromScale(1, 1)
    panel.BackgroundColor3 = UITheme.Colors.Panel
    panel.BackgroundTransparency = 0.09
    panel.BorderSizePixel = 0
    panel.Parent = billboard
    UITheme.addCorner(panel, UITheme.Corners.Large)
    UITheme.addStroke(panel, UITheme.Colors.Cyan, 1.4, 0.34)
    UITheme.addGradient(panel, UITheme.Colors.PanelRaised, UITheme.Colors.Panel, 90)

    scale = Instance.new("UIScale")
    scale.Scale = 1
    scale.Parent = panel

    accent = Instance.new("Frame")
    accent.Name = "HazardAccent"
    accent.Position = UDim2.fromScale(0.05, 0.06)
    accent.Size = UDim2.fromScale(0.90, 0.045)
    accent.BackgroundColor3 = UITheme.Colors.Cyan
    accent.BorderSizePixel = 0
    accent.Parent = panel
    UITheme.addCorner(accent, UITheme.Corners.Pill)

    title = Instance.new("TextLabel")
    title.Position = UDim2.fromScale(0.05, 0.15)
    title.Size = UDim2.fromScale(0.90, 0.14)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.Text = CoreLocalization.text(localeId, "LAST_CHAOS")
    title.TextColor3 = UITheme.Colors.Muted
    title.TextScaled = true
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = panel
    UITheme.addTextConstraint(title, 10, 15)

    hazard = Instance.new("TextLabel")
    hazard.Position = UDim2.fromScale(0.05, 0.31)
    hazard.Size = UDim2.fromScale(0.69, 0.22)
    hazard.BackgroundTransparency = 1
    hazard.Font = Enum.Font.GothamBlack
    hazard.Text = "CHAOS"
    hazard.TextColor3 = UITheme.Colors.Text
    hazard.TextScaled = true
    hazard.TextWrapped = true
    hazard.TextXAlignment = Enum.TextXAlignment.Left
    hazard.Parent = panel
    UITheme.addTextConstraint(hazard, 15, 24)

    meta = Instance.new("TextLabel")
    meta.Position = UDim2.fromScale(0.05, 0.53)
    meta.Size = UDim2.fromScale(0.72, 0.14)
    meta.BackgroundTransparency = 1
    meta.Font = Enum.Font.GothamBold
    meta.Text = ""
    meta.TextColor3 = UITheme.Colors.Cyan
    meta.TextScaled = true
    meta.TextWrapped = true
    meta.TextXAlignment = Enum.TextXAlignment.Left
    meta.Parent = panel
    UITheme.addTextConstraint(meta, 10, 15)

    glyphFrame = Instance.new("Frame")
    glyphFrame.Name = "RecapHazardGlyph"
    glyphFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    glyphFrame.Position = UDim2.fromScale(0.855, 0.45)
    glyphFrame.Size = UDim2.fromScale(0.18, 0.34)
    glyphFrame.BackgroundColor3 = UITheme.Colors.PanelSoft
    glyphFrame.BackgroundTransparency = 0.16
    glyphFrame.BorderSizePixel = 0
    glyphFrame.Visible = false
    glyphFrame.Parent = panel
    UITheme.addCorner(glyphFrame, UITheme.Corners.Medium)
    UITheme.addStroke(glyphFrame, UITheme.Colors.Cyan, 1.0, 0.42)

    glyphCanvas = Instance.new("Frame")
    glyphCanvas.AnchorPoint = Vector2.new(0.5, 0.5)
    glyphCanvas.Position = UDim2.fromScale(0.5, 0.5)
    glyphCanvas.Size = UDim2.fromScale(0.72, 0.72)
    glyphCanvas.BackgroundTransparency = 1
    glyphCanvas.Parent = glyphFrame

    -- Keep the next action visible at a glance, even on small mobile
    -- screens where the central round HUD may be outside the camera.
    local nextPanel = Instance.new("Frame")
    nextPanel.Name = "NextRoundStrip"
    nextPanel.Position = UDim2.fromScale(0.05, 0.70)
    nextPanel.Size = UDim2.fromScale(0.90, 0.23)
    nextPanel.BackgroundColor3 = UITheme.Colors.PanelSoft
    nextPanel.BackgroundTransparency = 0.07
    nextPanel.BorderSizePixel = 0
    nextPanel.Parent = panel
    UITheme.addCorner(nextPanel, UITheme.Corners.Small)

    local function stripLabel(name, y, color)
        local label = Instance.new("TextLabel")
        label.Name = name
        label.Position = UDim2.fromScale(0.04, y)
        label.Size = UDim2.fromScale(0.92, 0.46)
        label.BackgroundTransparency = 1
        label.Font = Enum.Font.GothamBold
        label.TextColor3 = color
        label.TextScaled = true
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Text = ""
        label.Parent = nextPanel
        UITheme.addTextConstraint(label, 9, touch and 13 or 15)
        return label
    end
    upcomingLabel = stripLabel("UpcomingArena", 0.02, UITheme.Colors.Muted)
    nextStep = stripLabel("NextVoteCue", 0.50, UITheme.Colors.Text)

    local survivorTrack = Instance.new("Frame")
    survivorTrack.Name = "SurvivorRatioTrack"
    survivorTrack.Position = UDim2.fromScale(0.05, 0.952)
    survivorTrack.Size = UDim2.fromScale(0.90, 0.025)
    survivorTrack.BackgroundColor3 = UITheme.Colors.PanelSoft
    survivorTrack.BackgroundTransparency = 0.10
    survivorTrack.BorderSizePixel = 0
    survivorTrack.Parent = panel
    UITheme.addCorner(survivorTrack, UITheme.Corners.Pill)

    survivorFill = Instance.new("Frame")
    survivorFill.Name = "SurvivorRatioFill"
    survivorFill.Size = UDim2.fromScale(0, 1)
    survivorFill.BackgroundColor3 = UITheme.Colors.Cyan
    survivorFill.BorderSizePixel = 0
    survivorFill.Parent = survivorTrack
    UITheme.addCorner(survivorFill, UITheme.Corners.Pill)
end

local function shouldShow()
    return ResultPresentation.showLobbyRecap(currentPhase, latestRecap)
        or (currentPhase == "intermission"
            and (upcomingArena ~= nil or voteOptions ~= nil or preparingArena))
end

local function refreshNextStep()
    if not nextStep then return end
    local admittedProfile = player:GetAttribute("DataLoaded") == true
    upcomingLabel.Text = upcomingArena
        and CoreLocalization.text(localeId, "RECAP_NEXT_ARENA", upcomingArena)
        or CoreLocalization.text(localeId, "RECAP_NEXT_ROUND_LABEL")

    local action, detail, selected = "RECAP_NEXT_UP", intermissionSeconds or 0, false
    if not admittedProfile then
        if player:GetAttribute("DataLoadFailed") == true then
            action = "RECAP_PREPARING_TEMP_PROFILE"
        else
            action = "RECAP_LOADING_PROFILE"
        end
    elseif preparingArena then
        action = "PREPARING_NEXT_ARENA"
    elseif voteOptions then
        if confirmedVote then
            action = intermissionSeconds and "RECAP_YOUR_VOTE_SECONDS" or "RECAP_YOUR_VOTE"
            detail = CoreLocalization.hazardName(localeId, confirmedVote.id) or confirmedVote.id
            selected = true
        else
            action = intermissionSeconds and "RECAP_VOTE_SECONDS" or "RECAP_VOTE_DISASTER"
        end
    elseif intermissionSeconds then
        action = "RECAP_INTERMISSION_SECONDS"
    end
    nextStep.Text = CoreLocalization.text(localeId, action, detail or "", intermissionSeconds or 0)
    nextStep.TextColor3 = selected and UITheme.Colors.Green or UITheme.Colors.Text
end

local function refresh()
    local floor = lobbyFloor()
    if floor ~= anchor or (floor and not billboard) then build(floor) end
    if not billboard then return end

    local visible = shouldShow()
    billboard.Enabled = visible
    if not visible then
        if entrance then entrance:Cancel(); entrance = nil end
        wasVisible = false
        return
    end
    refreshNextStep()

    local showRecap = ResultPresentation.showLobbyRecap(currentPhase, latestRecap)
        and not voteOptions and not preparingArena
    local feedback = showRecap and latestRecap.personalFeedback or nil
    if showRecap and personalReceiptRound == latestRecap.roundNumber then
        feedback = personalReceipt
    end

    if showRecap and (resultRendered ~= latestRecap or feedbackRendered ~= feedback) then
        resultRendered, feedbackRendered = latestRecap, feedback
        local ids = type(latestRecap.disasterIds) == "table"
            and latestRecap.disasterIds
            or {}
        hazard.Text = CoreLocalization.hazardTitle(
            localeId,
            ids,
            CoreLocalization.text(localeId, "LAST_CHAOS")
        )

        local survivors = math.max(0, math.floor(tonumber(latestRecap.survivorsAlive) or 0))
        local contestants = math.max(
            survivors,
            math.floor(tonumber(latestRecap.contestantCount) or survivors)
        )
        local arenaName = CoreLocalization.arenaName(
            localeId,
            latestRecap.arenaId or latestRecap.arenaName,
            latestRecap.arenaName or "ARENA"
        )

        meta.Text = CoreLocalization.text(
            localeId,
            "SURVIVED_COUNT",
            survivors,
            contestants
        ) .. "  •  " .. tostring(arenaName)

        -- Lobby recap keeps a concrete reason to return after a loss.
        -- Fallback uses the server's frozen participant/survivor rosters;
        -- a later same-round personal receipt adds the real death cause.
        -- Neither path claims Coins, XP or victory for a spectator.
        title.Text = ResultPresentation.lobbyReplayCue(feedback, localeId)
            or CoreLocalization.text(localeId, "LAST_CHAOS")

        local recapHazard = feedback and ResultPresentation.visualHazardOrder(feedback) or ids[1]
        accent.BackgroundColor3 = UITheme.disasterAccent(recapHazard, UITheme.Colors.Cyan)
        meta.TextColor3 = accent.BackgroundColor3
        renderGlyph(glyphCanvas, recapHazard, accent.BackgroundColor3)
        local ratio = contestants > 0 and math.clamp(survivors / contestants, 0, 1) or 0
        if survivorFill then
            survivorFill.Size = UDim2.fromScale(ratio, 1)
            survivorFill.BackgroundColor3 = ratio >= 0.75
                and UITheme.Colors.Green
                or (ratio >= 0.40 and UITheme.Colors.Cyan or UITheme.Colors.Orange)
        end
    end

    if not showRecap then
        resultRendered, feedbackRendered = nil, nil
        local chosen = preparingArena and selectedHazardId or nil
        local chosenName = chosen and CoreLocalization.hazardName(localeId, chosen)
        local newHazard = chosenName and chosen or (confirmedVote and confirmedVote.id)
        title.Text = CoreLocalization.text(localeId, "RECAP_NEXT_ROUND_LABEL")
        hazard.Text = chosenName or upcomingArena or CoreLocalization.text(localeId, "RECAP_NEXT_UP")
        local tactic = chosenName and CoreLocalization.voteTactic(localeId, chosen, true)
        meta.Text = tactic or (chosenName and upcomingArena)
            or CoreLocalization.text(localeId, "SPLASH_RULE")
        local color = UITheme.disasterAccent(newHazard, UITheme.Colors.Cyan)
        accent.BackgroundColor3 = color
        meta.TextColor3 = color
        renderGlyph(glyphCanvas, newHazard, color)
        survivorFill.Size = UDim2.fromScale(0, 1)
    end

    if player:GetAttribute("ReduceMotion") == true then
        if entrance then entrance:Cancel(); entrance = nil end
        scale.Scale = 1
    elseif not wasVisible and not touch then
        scale.Scale = 0.96
        entrance = TweenService:Create(
            scale,
            TweenInfo.new(0.19, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {Scale = 1})
        entrance:Play()
    end
    wasVisible = visible
end

stateEvent.OnClientEvent:Connect(require(ReplicatedStorage.Shared.RoundSnapshotOrder).observer(function(state)
    if type(state) ~= "table" then return end
    local phase = tostring(state.phase or "waiting")
    if phase == "result" then
        local incomingRound = tonumber(state.roundNumber)
        local previousRound = latestRecap and latestRecap.roundNumber
        -- A duplicate result is expected during its results window, but
        -- must not hide a newer intermission or its valid vote prompt.
        if not incomingRound or incomingRound ~= incomingRound
            or incomingRound <= 0 or incomingRound == math.huge
            or incomingRound ~= math.floor(incomingRound)
            or (previousRound and (incomingRound < previousRound
                or (incomingRound == previousRound and currentPhase ~= "result")))
            or type(state.disasterIds) ~= "table" or #state.disasterIds == 0 then
            return
        end
        latestRecap = {
            disasterIds = table.clone(state.disasterIds),
            arenaId = state.arenaId,
            arenaName = state.arenaName,
            survivorsAlive = state.survivorsAlive,
            contestantCount = state.contestantCount,
            roundNumber = incomingRound,
            personalFeedback = ResultPresentation.fallbackFeedback(
                state, player.UserId,
                player:GetAttribute("RoundParticipant") == true,
                player:GetAttribute("RoundEliminationHint")
            ),
        }
    end

    currentPhase = phase
    preparingArena = phase == "intermission" and state.preparingArena == true
    voteOptions = phase == "intermission" and not preparingArena
        and BallotReceipt.validId(state.ballotSerial)
        and FirstTimeExperience.hasVoteOptions(state) and state.voteOptions or nil
    local nextSerial = voteOptions and state.ballotSerial or nil
    if nextSerial ~= voteSerial then confirmedVote = nil end
    voteSerial = nextSerial
    upcomingArena = phase == "intermission" and type(state.arenaName) == "string"
        and CoreLocalization.arenaName(localeId, state.arenaName, state.arenaName) or nil
    selectedHazardId = preparingArena and type(state.selectedDisasterId) == "string"
        and state.selectedDisasterId or nil
    local seconds = tonumber(state.seconds)
    intermissionSeconds = phase == "intermission" and seconds
        and seconds > 0 and seconds < math.huge
        and seconds == math.floor(seconds) and seconds or nil

    refresh()
end))

-- Only acknowledgments from VoteDisaster can produce a personal "voted"
-- state here. A changed ballot or closed vote immediately clears it.
voteEvent.OnClientEvent:Connect(function(serial, request, optionId)
    if not voteOptions or serial ~= voteSerial or not BallotReceipt.validId(request)
        or (confirmedVote and request <= confirmedVote.request) then return end
    for _, option in ipairs(voteOptions) do
        if option.id == optionId then
            confirmedVote = {id = optionId, request = request}
            if billboard and billboard.Enabled then refresh() end
            return
        end
    end
end)

-- Only a server-sent personalized receipt may refine a recap with the
-- true elimination cause. Out-of-order receipts from older rounds cannot
-- replace more recent or already observed outcomes after reconnect.
feedbackEvent.OnClientEvent:Connect(function(feedback)
    if type(feedback) ~= "table" then return end
    local number = tonumber(feedback.roundNumber)
    if not number or number ~= number or number < 1
        or number == math.huge or number ~= math.floor(number)
        or (personalReceiptRound and number < personalReceiptRound)
        or (latestRecap and number < latestRecap.roundNumber) then
        return
    end
    personalReceiptRound = number
    personalReceipt = ResultPresentation.withEliminationStamp(
        feedback, player:GetAttribute("RoundEliminationHint"))
    if latestRecap and number == latestRecap.roundNumber then
        refresh()
    end
end)

player:GetAttributeChangedSignal("RoundEliminationHint"):Connect(function()
    if not latestRecap then return end
    local stamp = player:GetAttribute("RoundEliminationHint")
    local previous = latestRecap.personalFeedback
    latestRecap.personalFeedback = ResultPresentation.withEliminationStamp(previous, stamp)
    if personalReceiptRound == latestRecap.roundNumber then
        local previousReceipt = personalReceipt
        personalReceipt = ResultPresentation.withEliminationStamp(previousReceipt, stamp)
        if previousReceipt ~= personalReceipt then refresh() end
    elseif previous ~= latestRecap.personalFeedback then
        refresh()
    end
end)

for _, attribute in ipairs({"DataLoaded", "DataLoadFailed", "ReduceMotion"}) do
    local attributeName = attribute
    player:GetAttributeChangedSignal(attributeName):Connect(refresh)
end

local watchedMap, watchedLobby
local mapConnections, lobbyConnections = {}, {}
local function disconnectAll(connections)
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
end

local function bindLobby(lobby)
    disconnectAll(lobbyConnections)
    watchedLobby = lobby
    if lobby then
        local function floorChanged(child)
            if watchedLobby == lobby and child.Name == "Floor" then task.defer(refresh) end
        end
        table.insert(lobbyConnections, lobby.ChildAdded:Connect(floorChanged))
        table.insert(lobbyConnections, lobby.ChildRemoved:Connect(floorChanged))
    end
    refresh()
end

local function bindMap(map)
    disconnectAll(mapConnections)
    watchedMap = map
    if map then
        local function lobbyChanged(child)
            if watchedMap ~= map or child.Name ~= "Lobby" then return end
            task.defer(function()
                if watchedMap == map then bindLobby(map:FindFirstChild("Lobby")) end
            end)
        end
        table.insert(mapConnections, map.ChildAdded:Connect(lobbyChanged))
        table.insert(mapConnections, map.ChildRemoved:Connect(lobbyChanged))
    end
    bindLobby(map and map:FindFirstChild("Lobby") or nil)
end

workspace.ChildAdded:Connect(function(child)
    if child.Name == "GeneratedMap" and workspace:FindFirstChild("GeneratedMap") == child then
        bindMap(child)
    end
end)
workspace.ChildRemoved:Connect(function(child)
    if child == watchedMap then bindMap(workspace:FindFirstChild("GeneratedMap")) end
end)
bindMap(workspace:FindFirstChild("GeneratedMap"))
