local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")

local Shared = ReplicatedStorage.Shared
local UITheme = require(Shared.UITheme)
local UIResponsive = require(Shared.UIResponsive)
local CoreLocalization = require(Shared.CoreLocalization)
local RoundSnapshotOrder = require(Shared.RoundSnapshotOrder)
local MobileHudNotices = require(Shared.MobileHudNotices)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local touch = UserInputService.TouchEnabled
local OWNER = "survivor-feed"
local accent = Color3.fromRGB(255, 219, 151)

local gui = Instance.new("ScreenGui")
gui.Name = "ChaosSurvivorFeed"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local card = Instance.new("Frame")
card.Name = "SurvivorCountChange"
card.AnchorPoint = Vector2.new(0, 0.5)
card.Position = UDim2.fromScale(0.026, 0.19)
card.Size = UDim2.fromOffset(192, 34)
card.BackgroundColor3 = UITheme.Colors.Panel
card.BackgroundTransparency = 0.10
card.BorderSizePixel = 0
card.Visible = false
card.Parent = gui
UITheme.addCorner(card, UITheme.Corners.Small)
UITheme.addStroke(card, accent, 1, 0.52)

local count = Instance.new("TextLabel")
count.Size = UDim2.fromOffset(58, 24)
count.Position = UDim2.new(0, 6, 0.5, -12)
count.BackgroundColor3 = accent
count.TextColor3 = Color3.fromRGB(37, 27, 16)
count.BorderSizePixel = 0
count.TextScaled = true
count.Font = Enum.Font.GothamBlack
count.Parent = card
UITheme.addCorner(count, UITheme.Corners.Small)
UITheme.addTextConstraint(count, 11, 16)

local label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -78, 1, -6)
label.Position = UDim2.fromOffset(72, 3)
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamBold
label.TextColor3 = UITheme.Colors.Text
label.TextScaled = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.Text = CoreLocalization.text(localeId, "FIELD_REMAINING")
label.Parent = card
UITheme.addTextConstraint(label, 9, 14)

local token = 0
local roundNumber, lowWater, fromCount
local fits, viewportConnection = not touch, nil

local function isPlaying()
    return player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
end

local function hide()
    token += 1
    fromCount = nil
    card.Visible = false
    if touch then MobileHudNotices.release(OWNER) end
end

-- Elimination can replicate before the next count snapshot. Retire
-- the banner immediately, so it never competes with the KO/spectator UI.
local function onParticipationChanged()
    if not isPlaying() then hide() end
end
player:GetAttributeChangedSignal("RoundParticipant"):Connect(onParticipationChanged)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(onParticipationChanged)

if touch then
    local function layout()
        local camera = workspace.CurrentCamera
        local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
        local lane = UIResponsive.mobileEscalationToast(viewport)
        fits = camera ~= nil and UIResponsive.mobileOptionalNoticeFits(viewport)
        card.AnchorPoint = Vector2.new(0.5, 0.5)
        card.Position = UDim2.fromScale(lane.centerXScale, lane.centerYScale)
        card.Size = UDim2.fromOffset(math.min(192, math.floor(viewport.X * lane.widthScale)), 32)
        if not fits then hide() end
    end
    local function bindCamera()
        if viewportConnection then viewportConnection:Disconnect() end
        local camera = workspace.CurrentCamera
        viewportConnection = camera and camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
        layout()
    end
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
    bindCamera()
    MobileHudNotices.Changed:Connect(function()
        -- The event may be deferred. A queued notification about an
        -- old owner must not hide a card that now owns the lane.
        if card.Visible and MobileHudNotices.current() ~= OWNER then hide() end
    end)
end

local function integer(value, minimum)
    return type(value) == "number" and value >= minimum
        and value < math.huge and value % 1 == 0
end

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local round = state.roundNumber
    if integer(round, 1) and roundNumber and round < roundNumber then return end
    if state.phase ~= "round" or not integer(round, 1) then
        hide()
        lowWater = nil
        return
    end

    local alive = state.survivorsAlive
    if not integer(alive, 0) or not integer(state.contestantCount, 1)
        or alive > state.contestantCount then return end

    if round ~= roundNumber or lowWater == nil then
        hide()
        roundNumber, lowWater = round, alive
        return
    end

    local previous = lowWater
    lowWater = math.min(lowWater, alive)
    -- The finalist badge and bot finale already own these moments.
    -- Do not carry a peripheral update into an emergency or a result.
    if not isPlaying() or alive <= 1 or state.botShowdown == true or state.finalRush == true then
        hide()
        return
    end
    if alive >= previous or not fits then return end
    -- On touch, announce a group departure or the final three, not
    -- each routine change that is already visible in the header.
    if touch and not card.Visible and previous - alive < 2 and alive > 3 then return end
    if touch and not MobileHudNotices.claim(OWNER, 25) then return end

    fromCount = fromCount or previous
    count.Text = string.format("%d → %d", fromCount, alive)
    -- Take the same space as the ordinary update; use explicit text
    -- rather than relying on tint to communicate the final three.
    local enteringFinalThree = state.contestantCount > 3 and alive == 3 and fromCount > 3
    label.Text = CoreLocalization.text(localeId, enteringFinalThree and "FIELD_FINAL_THREE" or "FIELD_REMAINING")
    card.Visible = true
    token += 1
    local ticket = token
    task.delay(1.7, function()
        if token == ticket then hide() end
    end)
end))
