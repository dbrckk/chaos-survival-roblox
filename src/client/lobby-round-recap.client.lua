local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local LocalizationService = game:GetService("LocalizationService")

local Config = require(ReplicatedStorage.Shared.Config)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local HazardGlyphs = require(ReplicatedStorage.Shared.HazardGlyphs)
local ResultPresentation = require(ReplicatedStorage.Shared.ResultPresentation)
local FirstTimeExperience = require(ReplicatedStorage.Shared.FirstTimeExperience)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local feedbackEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundFeedback")

local folder = Instance.new("Folder")
folder.Name = "LobbyRoundRecapLocal"
folder.Parent = workspace

local currentPhase = "waiting"
local hasBallot = false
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
local survivorFill = nil
local nextStep = nil
local wasVisible = false
local lastGlyphHazard = nil
local lastGlyphColor = nil
local personalReceipt = nil
local personalReceiptRound = nil

local function clear()
    folder:ClearAllChildren()
    anchor = nil
    billboard = nil
    title = nil
    hazard = nil
    meta = nil
    accent = nil
    scale = nil
    glyphCanvas = nil
    survivorFill = nil
    nextStep = nil
    wasVisible = false
    lastGlyphHazard = nil
    lastGlyphColor = nil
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

local function build()
    clear()

    local generated = workspace:FindFirstChild("GeneratedMap")
    local lobby = generated and generated:FindFirstChild("Lobby")
    if not lobby then
        return
    end

    anchor = Instance.new("Part")
    anchor.Name = "RoundRecapAnchor"
    anchor.Size = Vector3.new(0.2, 0.2, 0.2)
    anchor.Position = Config.LobbyCenter + Vector3.new(27, 8.2, -13)
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanTouch = false
    anchor.CanQuery = false
    anchor.CastShadow = false
    anchor.Transparency = 1
    anchor.Parent = folder

    billboard = Instance.new("BillboardGui")
    billboard.Name = "RoundRecapBoard"
    billboard.Adornee = anchor
    -- Taller billboard gives mobile-sized captions clear separation from
    -- the hazard name and the genuine survival tally.
    billboard.Size = UDim2.fromOffset(420, 166)
    billboard.AlwaysOnTop = false
    billboard.LightInfluence = 0
    billboard.MaxDistance = 82
    billboard.Enabled = false
    billboard.Parent = anchor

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
    title.Size = UDim2.fromScale(0.90, 0.17)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.Text = CoreLocalization.text(localeId, "LAST_CHAOS")
    title.TextColor3 = UITheme.Colors.Muted
    title.TextScaled = true
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = panel
    UITheme.addTextConstraint(title, 10, 15)

    hazard = Instance.new("TextLabel")
    hazard.Position = UDim2.fromScale(0.05, 0.34)
    hazard.Size = UDim2.fromScale(0.69, 0.26)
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
    meta.Position = UDim2.fromScale(0.05, 0.63)
    meta.Size = UDim2.fromScale(0.90, 0.16)
    meta.BackgroundTransparency = 1
    meta.Font = Enum.Font.GothamBold
    meta.Text = ""
    meta.TextColor3 = UITheme.Colors.Cyan
    meta.TextScaled = true
    meta.TextXAlignment = Enum.TextXAlignment.Left
    meta.Parent = panel
    UITheme.addTextConstraint(meta, 10, 15)

    local glyphFrame = Instance.new("Frame")
    glyphFrame.Name = "RecapHazardGlyph"
    glyphFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    glyphFrame.Position = UDim2.fromScale(0.855, 0.52)
    glyphFrame.Size = UDim2.fromScale(0.18, 0.47)
    glyphFrame.BackgroundColor3 = UITheme.Colors.PanelSoft
    glyphFrame.BackgroundTransparency = 0.16
    glyphFrame.BorderSizePixel = 0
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
    nextStep = Instance.new("TextLabel")
    nextStep.Name = "NextVoteCue"
    nextStep.Position = UDim2.fromScale(0.05, 0.79)
    nextStep.Size = UDim2.fromScale(0.90, 0.10)
    nextStep.BackgroundTransparency = 1
    nextStep.Font = Enum.Font.GothamBold
    nextStep.TextColor3 = UITheme.Colors.Muted
    nextStep.TextScaled = true
    nextStep.TextXAlignment = Enum.TextXAlignment.Left
    nextStep.Text = ""
    nextStep.Parent = panel
    UITheme.addTextConstraint(nextStep, 9, 12)

    local survivorTrack = Instance.new("Frame")
    survivorTrack.Name = "SurvivorRatioTrack"
    survivorTrack.Position = UDim2.fromScale(0.05, 0.925)
    survivorTrack.Size = UDim2.fromScale(0.90, 0.038)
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
end

local function refresh()
    if not billboard or not billboard.Parent then
        build()
    end
    if not billboard then
        return
    end

    local visible = shouldShow()
    billboard.Enabled = visible

    if latestRecap and hazard and meta and accent then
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
        local feedback = latestRecap.personalFeedback
        if personalReceiptRound == latestRecap.roundNumber then
            feedback = personalReceipt
        end
        title.Text = ResultPresentation.lobbyReplayCue(feedback, localeId)
            or CoreLocalization.text(localeId, "LAST_CHAOS")

        local recapHazard = feedback and ResultPresentation.visualHazardOrder(feedback) or ids[1]
        accent.BackgroundColor3 = UITheme.disasterAccent(recapHazard, UITheme.Colors.Cyan)
        meta.TextColor3 = accent.BackgroundColor3
        if nextStep then
            -- The server selects the arena independently. Only offer a
            -- vote when this snapshot includes an actionable disaster ballot.
            local action = "RECAP_NEXT_UP"
            if player:GetAttribute("DataLoaded") ~= true then
                action = "RECAP_LOADING_PROFILE"
            elseif preparingArena then
                action = "PREPARING_NEXT_ARENA"
            elseif hasBallot then
                action = intermissionSeconds and "RECAP_VOTE_SECONDS" or "RECAP_VOTE_DISASTER"
            elseif intermissionSeconds then
                action = "RECAP_INTERMISSION_SECONDS"
            end
            nextStep.Text = CoreLocalization.text(localeId, action, intermissionSeconds or 0)
        end

        renderGlyph(glyphCanvas, recapHazard, accent.BackgroundColor3)
        local ratio = contestants > 0 and math.clamp(survivors / contestants, 0, 1) or 0
        if survivorFill then
            survivorFill.Size = UDim2.fromScale(ratio, 1)
            survivorFill.BackgroundColor3 = ratio >= 0.75
                and UITheme.Colors.Green
                or (ratio >= 0.40 and UITheme.Colors.Cyan or UITheme.Colors.Orange)
        end
    end

    if visible and not wasVisible and scale then
        if player:GetAttribute("ReduceMotion") == true then
            scale.Scale = 1
        else
            scale.Scale = 0.92
            TweenService:Create(
                scale,
                TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                {Scale = 1}
            ):Play()
        end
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
    hasBallot = phase == "intermission" and FirstTimeExperience.hasVoteOptions(state)
    local seconds = tonumber(state.seconds)
    intermissionSeconds = phase == "intermission" and seconds
        and seconds > 0 and seconds < math.huge
        and seconds == math.floor(seconds) and seconds or nil

    refresh()
end))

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

for _, attribute in ipairs({"Games", "DataLoaded", "ReduceMotion"}) do
    local attributeName = attribute
    player:GetAttributeChangedSignal(attributeName):Connect(refresh)
end

workspace.ChildAdded:Connect(function(child)
    if child.Name == "GeneratedMap" then
        task.defer(function()
            build()
            refresh()
        end)
    end
end)

workspace.ChildRemoved:Connect(function(child)
    if child.Name == "GeneratedMap" then
        clear()
    end
end)

build()
refresh()
