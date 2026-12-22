local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")
local UserInputService = game:GetService("UserInputService")

local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local FirstTimeExperience = require(ReplicatedStorage.Shared.FirstTimeExperience)
local UIResponsive = require(ReplicatedStorage.Shared.UIResponsive)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local touchDevice = UserInputService.TouchEnabled
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

-- The detailed, replayable instructions open only on an explicit tap.
-- First-time players already get a contextual survival coach in ChaosHUD;
-- a full-screen automatic modal instead blocked their first movement in
-- the short 8-second lobby. Highlight the existing help button nonmodally.
-- No DataStore writes, polling, remotes or added UI surfaces.
local gui = Instance.new("ScreenGui")
gui.Name = "ChaosHowToPlay"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 46
gui.Parent = player:WaitForChild("PlayerGui")

local help = Instance.new("TextButton")
help.Name = "HowToPlayButton"
help.AnchorPoint = Vector2.new(0, 0)
help.Size = UDim2.fromOffset(48, 48)
help.BackgroundColor3 = UITheme.Colors.Panel
help.BackgroundTransparency = 0.08
help.Text = "?"
help.Font = Enum.Font.GothamBlack
help.TextSize = 27
help.TextColor3 = UITheme.Colors.Cyan
help.BorderSizePixel = 0
help.AutoButtonColor = true
help.ZIndex = 30
help.Parent = gui
UITheme.addCorner(help, UITheme.Corners.Medium)
UITheme.addStroke(help, UITheme.Colors.Cyan, 1.25, 0.20)

local backdrop = Instance.new("Frame")
backdrop.Name = "HowToPlayOverlay"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(3, 8, 15)
backdrop.BackgroundTransparency = 0.30
backdrop.BorderSizePixel = 0
backdrop.Active = true
backdrop.Visible = false
backdrop.ZIndex = 40
backdrop.Parent = gui

local card = Instance.new("Frame")
card.Name = "ThreeStepGuide"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.BackgroundColor3 = UITheme.Colors.Panel
card.BorderSizePixel = 0
card.ZIndex = 41
card.Parent = backdrop
UITheme.addCorner(card, UITheme.Corners.Large)
UITheme.addStroke(card, UITheme.Colors.Cyan, 1.5, 0.17)
UITheme.addGradient(card, UITheme.Colors.PanelRaised, UITheme.Colors.Panel, 90)

local header = Instance.new("TextLabel")
header.Name = "Title"
header.Position = UDim2.new(0, 16, 0, 13)
header.Size = UDim2.new(1, -32, 0, 30)
header.BackgroundTransparency = 1
header.Text = CoreLocalization.text(localeId, "HELP_TITLE")
header.TextColor3 = UITheme.Colors.Text
header.TextXAlignment = Enum.TextXAlignment.Center
header.TextScaled = true
header.Font = Enum.Font.GothamBlack
header.ZIndex = 42
header.Parent = card
UITheme.addTextConstraint(header, 18, 28)

local contentFrame = Instance.new("Frame")
contentFrame.Name = "Instructions"
contentFrame.Position = UDim2.new(0, 18, 0, 51)
contentFrame.Size = UDim2.new(1, -36, 1, -112)
contentFrame.BackgroundTransparency = 1
contentFrame.ZIndex = 42
contentFrame.Parent = card

local accentColors = {
    UITheme.Colors.Cyan,
    UITheme.Colors.Green,
    UITheme.Colors.Orange,
    UITheme.Colors.Muted,
}
local movementRow
local rowFractions = {0, 0.21, 0.56, 0.78, 1}
for index, key in ipairs({
    "HELP_STEP_ONE", "HELP_STEP_TWO", "HELP_STEP_THREE", "HELP_STEP_FOUR"
}) do
    local row = Instance.new("TextLabel")
    row.Name = "Step" .. tostring(index)
    row.Position = UDim2.new(0, 0, rowFractions[index], 0)
    row.Size = UDim2.new(1, 0, rowFractions[index + 1] - rowFractions[index], -2)
    row.BackgroundTransparency = 1
    if index == 2 then movementRow = row end
    row.Text = CoreLocalization.text(localeId, key)
    row.TextXAlignment = Enum.TextXAlignment.Left
    row.TextYAlignment = Enum.TextYAlignment.Center
    row.TextWrapped = true
    row.TextScaled = true
    row.Font = index == 4 and Enum.Font.GothamMedium or Enum.Font.GothamBold
    row.TextColor3 = accentColors[index]
    row.ZIndex = 42
    row.Parent = contentFrame
    UITheme.addTextConstraint(row, 11, index == 4 and 15 or 17)
end

local close = Instance.new("TextButton")
close.Name = "UnderstoodButton"
close.AnchorPoint = Vector2.new(0.5, 1)
close.Position = UDim2.new(0.5, 0, 1, -12)
close.Size = UDim2.new(0.66, 0, 0, 46)
close.BackgroundColor3 = UITheme.Colors.Cyan
close.TextColor3 = Color3.fromRGB(6, 16, 25)
close.Text = CoreLocalization.text(localeId, "HELP_OK")
close.Font = Enum.Font.GothamBlack
close.TextScaled = true
close.AutoButtonColor = true
close.BorderSizePixel = 0
close.ZIndex = 43
close.Parent = card
UITheme.addTextConstraint(close, 14, 20)
UITheme.addCorner(close, UITheme.Corners.Medium)

local function refreshControls()
    local input = UserInputService.PreferredInput
    local gamepad = input == Enum.PreferredInput.Gamepad
    local touch = input == Enum.PreferredInput.Touch
    local move = gamepad and "HELP_STEP_TWO_GAMEPAD"
        or (touch and "HELP_STEP_TWO" or "HELP_STEP_TWO_DESKTOP")
    local dash
    if gamepad or touch then
        dash = CoreLocalization.text(localeId, gamepad and "HELP_DASH_GAMEPAD" or "HELP_DASH_TOUCH")
    else
        local key = UserInputService:GetStringForKeyCode(Enum.KeyCode.Q, Enum.KeyCodeStringFormat.Default)
        dash = CoreLocalization.text(localeId, "HELP_DASH_KEYBOARD", key ~= "" and key or "Q")
    end
    movementRow.Text = CoreLocalization.text(localeId, move) .. "\n" .. dash
    if backdrop.Visible and gamepad
        and (GuiService.SelectedObject == nil or GuiService.SelectedObject == help) then
        GuiService.SelectedObject = close
    elseif not gamepad and GuiService.SelectedObject == close then
        GuiService.SelectedObject = nil
    end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshControls)
refreshControls()

local currentState = nil
local introduced = false
local firstRunHintVisible = false

-- Enlarge only the existing 48px help affordance during the first quiet
-- lobby. The player can walk/jump while this nonblocking hint is shown;
-- the already-localized rookie HUD communicates the actual objective.
local function setFirstRunHint(visible)
    if firstRunHintVisible == visible then return end
    firstRunHintVisible = visible
    help.Text = visible and (localeId:sub(1, 2) == "fr" and "AIDE" or "HELP")
        or "?"
    help.Size = visible and UDim2.fromOffset(68, 48)
        or UDim2.fromOffset(48, 48)
    help.TextSize = visible and 18 or 27
end

local function showGuide()
    backdrop.Visible = true
    if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
        GuiService.SelectedObject = close
    end
end

local function hideGuide(restoreHelpFocus)
    if not backdrop.Visible then return end
    if GuiService.SelectedObject == close then
        GuiService.SelectedObject = restoreHelpFocus == true
            and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad and help or nil
    end
    backdrop.Visible = false
end

help.Activated:Connect(function()
    setFirstRunHint(false)
    if backdrop.Visible then hideGuide(true) else showGuide() end
end)
close.Activated:Connect(function() hideGuide(true) end)
UserInputService.InputBegan:Connect(function(input, processed)
    if processed or not backdrop.Visible or GuiService.MenuIsOpen
        or UserInputService:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape then
        hideGuide(true)
    end
end)
GuiService.MenuOpened:Connect(function() hideGuide(false) end)

local function applyResponsive()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local topMargin
    if touchDevice then
        topMargin = UIResponsive.mobileProfile(viewport).topHeight + 10
    else
        topMargin = math.floor(viewport.Y * 0.19)
    end
    help.Position = UDim2.new(0, 6, 0, topMargin)
    local cardWidth = math.min(560, math.max(230, viewport.X - 32))
    local cardHeight = math.min(294, math.max(190, viewport.Y - 32))
    card.Size = UDim2.fromOffset(cardWidth, cardHeight)
end

local viewportConnection = nil
local function bindCamera()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end
    local camera = workspace.CurrentCamera
    if camera then
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(
            applyResponsive
        )
    end
    applyResponsive()
end

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()

local function tryInitialGuide()
    if introduced or not currentState then return end
    local saved = player:GetAttribute("Games")
    local inSession = player:GetAttribute("SessionRoundsPlayed")
    if FirstTimeExperience.effectiveGames(saved, inSession) > 0 then
        introduced = true
        setFirstRunHint(false)
        return
    end
    if FirstTimeExperience.shouldOfferIntro(
        player:GetAttribute("DataLoaded"),
        player:GetAttribute("DataLoadFailed"),
        saved, inSession, currentState
    ) then
        introduced = true
        -- No modal at join: do not intercept the first touch or obstruct
        -- lobby movement. Keep the full instructions one explicit tap away.
        setFirstRunHint(true)
    end
end

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local previous = currentState
    currentState = state
    local phase = state.phase
    local hasVote = FirstTimeExperience.hasVoteOptions(state) and state.preparingArena ~= true
    local hadVote = FirstTimeExperience.hasVoteOptions(previous) and previous.preparingArena ~= true
    local playing = phase == "ready" or phase == "round" or phase == "result"
    local ballot = (phase == "intermission" or phase == "waiting") and hasVote
    local preparing = state.preparingArena == true
    local newRound = not previous or previous.phase ~= phase
        or previous.roundNumber ~= state.roundNumber
    local newBallot = ballot and (not hadVote or previous.ballotSerial ~= state.ballotSerial)
    if playing or ballot or preparing then
        setFirstRunHint(false)
    end
    -- Close only at an actual transition. A ticking scoreboard mustn't
    -- kick a player out of instructions they intentionally reopened.
    if (playing and newRound) or newBallot
        or (preparing and (not previous or previous.preparingArena ~= true)) then
        hideGuide(false)
    end
    tryInitialGuide()
end))

player:GetAttributeChangedSignal("DataLoaded"):Connect(tryInitialGuide)
player:GetAttributeChangedSignal("DataLoadFailed"):Connect(tryInitialGuide)
player:GetAttributeChangedSignal("Games"):Connect(tryInitialGuide)
player:GetAttributeChangedSignal("SessionRoundsPlayed"):Connect(tryInitialGuide)
