local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")

local Shared = ReplicatedStorage.Shared
local UITheme = require(Shared.UITheme)
local UIResponsive = require(Shared.UIResponsive)
local CoreLocalization = require(Shared.CoreLocalization)
local FirstTimeExperience = require(Shared.FirstTimeExperience)
local RoundSnapshotOrder = require(Shared.RoundSnapshotOrder)

local player = Players.LocalPlayer
local locale = LocalizationService.RobloxLocaleId
local touch = UserInputService.TouchEnabled
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local folder = Instance.new("Folder")
folder.Name = "LobbyTimeTrialLocal"
folder.Parent = workspace

local gui = Instance.new("ScreenGui")
gui.Name = "LobbyTimeTrialUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 17
gui.Parent = player:WaitForChild("PlayerGui")

local card = Instance.new("TextLabel")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.35)
card.Size = UDim2.fromOffset(254, 36)
card.BackgroundColor3 = UITheme.Colors.Panel
card.BackgroundTransparency = 0.08
card.BorderSizePixel = 0
card.Font = Enum.Font.GothamBold
card.TextColor3 = UITheme.Colors.Text
card.TextScaled = true
card.Visible = false
card.Parent = gui
UITheme.addCorner(card, UITheme.Corners.Small)
UITheme.addStroke(card, UITheme.Colors.Gold, 1, 0.40)
UITheme.addTextConstraint(card, 11, 16)

-- One live marker for the four physical route locations. Reducing the
-- visuals never changes the distance used to accept a checkpoint.
local marker = Instance.new("Part")
marker.Name = "ActivePracticeCheckpoint"
marker.Shape = Enum.PartType.Cylinder
marker.Size = Vector3.new(0.10, 8.5, 8.5)
marker.Anchored = true
marker.CanCollide = false
marker.CanTouch = false
marker.CanQuery = false
marker.CastShadow = false
marker.Material = Enum.Material.Neon
marker.Transparency = 1
marker.Parent = folder

local sign = Instance.new("BillboardGui")
sign.Name = "CheckpointLabel"
sign.Adornee = marker
sign.AlwaysOnTop = false
sign.LightInfluence = 0.12
sign.Size = UDim2.fromOffset(touch and 144 or 165, 29)
sign.StudsOffsetWorldSpace = Vector3.new(0, 3.25, 0)
sign.MaxDistance = touch and 62 or 85
sign.Enabled = false
sign.Parent = folder

local title = Instance.new("TextLabel")
title.Size = UDim2.fromScale(1, 1)
title.BackgroundColor3 = UITheme.Colors.Panel
title.BackgroundTransparency = 0.10
title.BorderSizePixel = 0
title.Font = Enum.Font.GothamBlack
title.TextScaled = true
title.Parent = sign
UITheme.addCorner(title, UITheme.Corners.Small)
UITheme.addTextConstraint(title, 10, 15)

local offsets = {
    Vector3.new(-27, 0, -19), Vector3.new(27, 0, -19),
    Vector3.new(27, 0, 19), Vector3.new(-27, 0, 19),
}
local active, pending = false, false
local checkpoint, startedAt, finish, bestTime = 1, nil, nil, nil
local trackedCharacter, trackedFloor

local function resetCourse()
    checkpoint, startedAt, finish = 1, nil, nil
    trackedCharacter, trackedFloor = nil, nil
    sign.Enabled, marker.Transparency, card.Visible = false, 1, false
end

local function liveDeckPosition()
    local generated = workspace:FindFirstChild("GeneratedMap")
    local lobby = generated and generated:FindFirstChild("Lobby")
    local floor = lobby and lobby:FindFirstChild("Floor")
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not floor or not floor:IsA("BasePart") or not floor.CanCollide
        or not root or not root:IsA("BasePart") or not root:IsDescendantOf(workspace)
        or not humanoid or humanoid.Health <= 0 then return nil end
    local localPos = floor.CFrame:PointToObjectSpace(root.Position)
    local rise = localPos.Y - floor.Size.Y * 0.5
    if math.abs(localPos.X) > floor.Size.X * 0.5
        or math.abs(localPos.Z) > floor.Size.Z * 0.5 or rise < 0 or rise > 18 then return nil end
    return floor, character, localPos, rise
end

local function setCard(text)
    local visible = text ~= nil
    if touch and visible then
        local camera = workspace.CurrentCamera
        local viewport = camera and camera.ViewportSize
        visible = viewport ~= nil and UIResponsive.mobileOptionalNoticeFits(viewport)
        if visible then
            local lane = UIResponsive.mobileEscalationToast(viewport)
            card.Position = UDim2.fromScale(lane.centerXScale, lane.centerYScale)
            card.Size = UDim2.fromOffset(math.min(254, math.floor(viewport.X * lane.widthScale)), 34)
        end
    end
    if visible and card.Text ~= text then card.Text = text end
    card.Visible = visible
end

local function sample(now)
    local floor, character, localPos, rise = liveDeckPosition()
    if not floor then resetCourse(); return end
    if trackedFloor ~= floor or trackedCharacter ~= character then resetCourse() end
    trackedFloor, trackedCharacter = floor, character
    -- A completed run is latched. Standing in the finish circle during
    -- the recap cannot submit another time or extend the recap timer.
    if finish then
        if now >= finish.untilAt then
            resetCourse()
            return
        else
            setCard(finish.text)
            return
        end
    end

    local offset = offsets[checkpoint]
    local distance = (Vector3.new(localPos.X, 0, localPos.Z) - offset).Magnitude
    if distance <= 5.4 and rise <= 6.0 then
        if checkpoint == 1 then
            startedAt = now
        elseif checkpoint == #offsets then
            local elapsed = now - startedAt
            local record = bestTime == nil or elapsed < bestTime
            if record then bestTime = elapsed end
            local copy = CoreLocalization.text(locale,
                record and "TRIAL_NEW_BEST" or "TRIAL_FINISH", elapsed)
            finish = {text = copy, untilAt = now + 2.0}
            marker.Color = UITheme.Colors.Green
            title.TextColor3 = marker.Color
            title.Text = CoreLocalization.text(locale, "TRIAL_FINISH", elapsed)
            setCard(copy)
            return
        end
        checkpoint += 1
        offset = offsets[checkpoint]
    end

    local localY = floor.Size.Y * 0.5 + 0.23
    local frame = floor.CFrame * CFrame.new(offset.X, localY, offset.Z)
        * CFrame.Angles(0, 0, math.rad(90))
    if marker.CFrame ~= frame then marker.CFrame = frame end
    local color = checkpoint == 1 and UITheme.Colors.Gold or UITheme.Colors.Cyan
    if marker.Color ~= color then marker.Color = color; title.TextColor3 = color end
    local copy = checkpoint == 1 and CoreLocalization.text(locale, "TRIAL_START")
        or CoreLocalization.text(locale, "TRIAL_CHECKPOINT", checkpoint, #offsets)
    if title.Text ~= copy then title.Text = copy end
    marker.Transparency, sign.Enabled = 0.60, true

    local status
    if startedAt then
        status = CoreLocalization.text(locale, "TRIAL_TIMER", checkpoint - 1, #offsets, now - startedAt)
    elseif bestTime and distance <= 13 then
        status = CoreLocalization.text(locale, "TRIAL_BEST", bestTime)
    end
    setCard(status)
end

local schedule
schedule = function()
    if not active or pending then return end
    pending = true
    task.delay(startedAt and 0.10 or 0.15, function()
        pending = false
        if not active then return end
        sample(os.clock())
        schedule()
    end)
end

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local allowed = state.preparingArena ~= true and (state.phase == "waiting"
        or (state.phase == "intermission" and not FirstTimeExperience.hasVoteOptions(state)))
    if active == allowed then return end
    active = allowed
    if active then schedule() else resetCourse() end
end))
player.CharacterRemoving:Connect(resetCourse)
