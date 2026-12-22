-- PHASE DASH: one-tap/touch movement ability with a client-only visual signature.
-- Server validates all requests; no client-supplied direction, power or cooldown.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")
local SoundService = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")

local UITheme = require(ReplicatedStorage.Shared.UITheme)
local AudioMixRules = require(ReplicatedStorage.Shared.AudioMixRules)
local UIResponsive = require(ReplicatedStorage.Shared.UIResponsive)
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local PhaseDashRules = require(ReplicatedStorage.Shared.PhaseDashRules)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)
local ObserverRegistry = require(script.Parent.PhaseDashObserverRegistry)
local DashVisualRules = require(script.Parent.PhaseDashVisualRules)

local player = Players.LocalPlayer
local touchDevice = UserInputService.TouchEnabled
local keyboardDash = Enum.KeyCode.Q
local gamepadDash = Enum.KeyCode.ButtonR1
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local stateEvent = remotes:WaitForChild("RoundState")
local dashEvent = remotes:WaitForChild("PhaseDash")
local phase = "waiting"
local roundNumber
local pendingLanding
local nextSendAt = -math.huge
local introduced = false
local introUntil = 0
local french = string.sub(string.lower(LocalizationService.RobloxLocaleId), 1, 2) == "fr"


-- Track all temporary dash geometry in the audited local visual budget.
local fxFolder = Instance.new("Folder")
fxFolder.Name = "PhaseDashVfxLocal"
fxFolder.Parent = workspace

local gui = Instance.new("ScreenGui")
gui.Name = "ChaosPhaseDash"
gui.ResetOnSpawn = false
gui.DisplayOrder = 32
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.Name = "PhaseDash"
button.AnchorPoint = Vector2.new(1, 1)
button.Position = UDim2.new(1, -18, 1, -208)
button.Size = UDim2.fromOffset(106, 57)
button.Font = Enum.Font.GothamBlack
button.TextScaled = true
button.Text = ""
button.BackgroundColor3 = Color3.fromRGB(19, 45, 61)
button.TextColor3 = Color3.fromRGB(117, 251, 233)
button.AutoButtonColor = false
button.BorderSizePixel = 0
button.Visible = false
button.Parent = gui
UITheme.addCorner(button, UITheme.Corners.Medium)
local buttonStroke = UITheme.addStroke(button, Color3.fromRGB(97, 226, 239), 1.7, 0.15)
if not touchDevice then UITheme.addPressFeedback(button, 0.94) end
UITheme.addTextConstraint(button, 12, 20)

-- Keep the action name and the countdown visible together on every
-- platform. The shortcut badge is passive and does not reduce hit size.
local function actionLine(name, top, height, face, minSize, maxSize)
    local text = Instance.new("TextLabel")
    text.Name = name
    text.Position = UDim2.fromOffset(4, top)
    text.Size = UDim2.new(1, -8, 0, height)
    text.BackgroundTransparency = 1
    text.Active = false
    text.Font = face
    text.TextScaled = true
    text.Text = ""
    text.Parent = button
    UITheme.addTextConstraint(text, minSize, maxSize)
    return text
end

local actionTitle = actionLine("DashActionName", 3, 19, Enum.Font.GothamBlack, 12, 17)
local actionStatus = actionLine("DashActionState", 23, 14, Enum.Font.GothamBold, 9, 12)
local shortcut = Instance.new("Frame")
shortcut.Name = "DashShortcut"
shortcut.AnchorPoint = Vector2.new(0, 0.5)
shortcut.Position = UDim2.new(0, 6, 0.42, 0)
shortcut.Size = UDim2.fromOffset(24, 21)
shortcut.BackgroundColor3 = Color3.fromRGB(9, 18, 30)
shortcut.BackgroundTransparency = 0.10
shortcut.BorderSizePixel = 0
shortcut.Active = false
shortcut.Visible = false
shortcut.Parent = button
UITheme.addCorner(shortcut, UITheme.Corners.Small)
local shortcutStroke = UITheme.addStroke(shortcut, Color3.fromRGB(117, 251, 233), 1.0, 0.48)

local shortcutText = Instance.new("TextLabel")
shortcutText.Name = "ShortcutCopy"
shortcutText.Size = UDim2.fromScale(1, 1)
shortcutText.BackgroundTransparency = 1
shortcutText.TextScaled = true
shortcutText.Font = Enum.Font.GothamBold
shortcutText.TextColor3 = Color3.fromRGB(217, 238, 250)
shortcutText.Active = false
shortcutText.Parent = shortcut
UITheme.addTextConstraint(shortcutText, 7, 12)

local shortcutImage = Instance.new("ImageLabel")
shortcutImage.Name = "ControllerGlyph"
shortcutImage.Size = UDim2.fromScale(0.90, 0.90)
shortcutImage.AnchorPoint = Vector2.new(0.5, 0.5)
shortcutImage.Position = UDim2.fromScale(0.5, 0.5)
shortcutImage.BackgroundTransparency = 1
shortcutImage.ScaleType = Enum.ScaleType.Fit
shortcutImage.Visible = false
shortcutImage.Active = false
shortcutImage.Parent = shortcut

local function syncShortcutArt()
    local hasGlyph = shortcutImage.Image ~= "" and shortcutImage.IsLoaded
    shortcutImage.Visible = hasGlyph
    shortcutText.Visible = not hasGlyph
end
shortcutImage:GetPropertyChangedSignal("IsLoaded"):Connect(syncShortcutArt)

local function refreshShortcut()
    local input = UserInputService.PreferredInput
    local gamepad = input == Enum.PreferredInput.Gamepad
    local show = input ~= Enum.PreferredInput.Touch
    shortcut.Visible = show
    local left = show and 34 or 4
    local right = 4
    actionTitle.Position = UDim2.fromOffset(left, 3)
    actionTitle.Size = UDim2.new(1, -(left + right), 0, 19)
    actionStatus.Position = UDim2.fromOffset(left, 23)
    actionStatus.Size = UDim2.new(1, -(left + right), 0, 14)
    if not show then return end

    local glyph = gamepad and UserInputService:GetImageForKeyCode(gamepadDash) or ""
    shortcutImage.Image = glyph
    syncShortcutArt()
    if gamepad then
        shortcutText.Text = "RB/R1"
    else
        local key = UserInputService:GetStringForKeyCode(keyboardDash, Enum.KeyCodeStringFormat.Default)
        shortcutText.Text = key ~= "" and key or "Q"
    end
end

refreshShortcut()
UserInputService.GamepadConnected:Connect(refreshShortcut)
UserInputService.GamepadDisconnected:Connect(refreshShortcut)

local intro = Instance.new("TextLabel")
intro.Name = "PhaseDashFirstUseHint"
intro.AnchorPoint = Vector2.new(0.5, 1)
intro.Position = UDim2.new(0.5, 0, 0, -7)
intro.Size = UDim2.fromOffset(158, 34)
intro.BackgroundColor3 = Color3.fromRGB(12, 22, 37)
intro.BackgroundTransparency = 0.14
intro.Font = Enum.Font.GothamBold
intro.TextColor3 = Color3.fromRGB(190, 248, 239)
intro.TextScaled = true
intro.TextWrapped = true
intro.Text = french and "DASH POUR ESQUIVER" or "DASH TO DODGE"
intro.Visible = false
intro.Parent = button
UITheme.addCorner(intro, UITheme.Corners.Medium)
UITheme.addTextConstraint(intro, 11, 16)

-- Unlike a one-time TouchEnabled check in the cooldown loop, this responds
-- to screen rotation, camera replacement, aspect changes and HUD safe lanes
-- without rewriting identical UDim2 properties every 120 milliseconds.
local viewportConnection = nil
local function layoutDash()
    if not UserInputService.TouchEnabled then
        button.Size = UDim2.fromOffset(106, 57)
        button.Position = UDim2.new(1, -18, 1, -165)
        intro.AnchorPoint = Vector2.new(0.5, 1)
        intro.Position = UDim2.new(0.5, 0, 0, -7)
        intro.Size = UDim2.fromOffset(158, 34)
        return
    end
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local layout = UIResponsive.phaseDashLayout(viewport)
    local width = shortcut.Visible and math.max(98, layout.width) or layout.width
    button.Size = UDim2.fromOffset(width, layout.height)
    button.Position = UDim2.new(1, -layout.rightInset, 1, -layout.bottomInset)
    -- Put the one-time tip beside DASH instead of above it: on short
    -- phones the old bubble could overlap the hazard title and timer.
    intro.AnchorPoint = Vector2.new(1, 0.5)
    intro.Position = UDim2.new(0, -8, 0.5, 0)
    intro.Size = UDim2.fromOffset(math.min(layout.hintWidth,
        math.max(72, viewport.X - layout.rightInset - width - 16)), 42)
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
    refreshShortcut()
    layoutDash()
end)

local function bindDashViewport()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end
    local camera = workspace.CurrentCamera
    if camera then
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize")
            :Connect(layoutDash)
    end
    layoutDash()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindDashViewport)
bindDashViewport()

local timerRail = Instance.new("Frame")
timerRail.Name = "ChargeRail"
timerRail.Size = UDim2.new(1, -14, 0, 4)
timerRail.Position = UDim2.new(0, 7, 1, -7)
timerRail.BackgroundColor3 = Color3.fromRGB(12, 19, 38)
timerRail.BorderSizePixel = 0
timerRail.Parent = button
UITheme.addCorner(timerRail, UITheme.Corners.Pill)

local charge = Instance.new("Frame")
charge.Name = "Charge"
charge.Size = UDim2.fromScale(1, 1)
charge.BackgroundColor3 = Color3.fromRGB(91, 245, 222)
charge.BorderSizePixel = 0
charge.Parent = timerRail
UITheme.addCorner(charge, UITheme.Corners.Pill)

local dashPalettes = {
    Ready = {Color3.fromRGB(19, 45, 61), Color3.fromRGB(117, 251, 233), 0.16},
    Recovery = {Color3.fromRGB(16, 29, 46), Color3.fromRGB(170, 190, 210), 0.50},
    Pending = {Color3.fromRGB(23, 37, 58), Color3.fromRGB(198, 226, 255), 0.30},
    Air = {Color3.fromRGB(18, 30, 45), Color3.fromRGB(160, 178, 200), 0.50},
    Queued = {Color3.fromRGB(45, 34, 24), Color3.fromRGB(255, 221, 145), 0.18},
    Relay = {Color3.fromRGB(35, 29, 62), Color3.fromRGB(216, 184, 255), 0.18},
}

local lastPalette
local function setDashPalette(name)
    if name == lastPalette then return end
    lastPalette = name
    local colors = dashPalettes[name]
    button.BackgroundColor3 = colors[1]
    button.TextColor3 = colors[2]
    actionTitle.TextColor3 = colors[2]
    actionStatus.TextColor3 = colors[2]
    shortcutStroke.Color = colors[2]
    buttonStroke.Color = colors[2]
    buttonStroke.Transparency = colors[3]
    charge.BackgroundColor3 = colors[2]
end

local function quality()
    return VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touchDevice).Name
end

-- An actual hollow ring of short bevel-like facets, never a solid
-- neon cylinder. Each facet is noncolliding, and Tween/Debris own its
-- complete lifetime. Budget: High 10 facets/ring, Medium 7, Low 5.
local function cosmeticRing(position, color, growth, age, forward, secondary, reducedMotion, distant)
    local tier = quality()
    local count = DashVisualRules.count(tier, reducedMotion, distant)
    local fromRadius = 1.45
    local toRadius = growth * 0.5
    -- Orient the shockwave to the actual avatar heading, never world X/Z.
    local horizontal = Vector3.new(forward.X, 0, forward.Z)
    local heading = horizontal.Magnitude > 0.1 and horizontal.Unit
        or Vector3.new(0, 0, -1)
    local side = Vector3.new(-heading.Z, 0, heading.X)
    if count == 0 then return end
    -- Reuse immutable tween timing and chord step for all facets in one ring.
    local timing = TweenInfo.new(age, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
    local chordStep = 2 * math.sin(math.pi / count)
    for index = 1, count do
        local design = DashVisualRules.facet(tier, index, secondary, reducedMotion, distant)
        local angle = design.Angle
        local sinus = math.sin(angle)
        local cosinus = math.cos(angle)
        local radial = side * sinus + heading * cosinus
        local tangent = side * cosinus - heading * sinus
        local startRadius = fromRadius * design.StartScale
        local endRadius = toRadius * design.EndScale
        local rotation = CFrame.Angles(design.Pitch, 0, design.Bank)
        local chord = fromRadius * chordStep * design.ChordScale
        local facet = Instance.new("Part")
        facet.Name = "PhaseDashRingFacet"
        facet.Size = Vector3.new(design.Thickness, design.Height, chord)
        facet.CFrame = CFrame.lookAt(position + radial * startRadius,
            position + radial * startRadius + tangent) * rotation
        facet.Material = Enum.Material.Neon
        facet.Color = color
        facet.Transparency = design.Alpha
        facet.Anchored = true
        facet.CastShadow = false
        facet.CanCollide = false
        facet.CanTouch = false
        facet.CanQuery = false
        facet.Parent = fxFolder
        local tipPosition = position + radial * endRadius
            + Vector3.new(0, design.Rise, 0)
        local goals = {Transparency = 1}
        if not reducedMotion then
            goals.Size = Vector3.new(design.Thickness * 0.70, 0.05,
                endRadius * chordStep * design.ChordScale)
            goals.CFrame = CFrame.lookAt(tipPosition, tipPosition + tangent) * rotation
        end
        TweenService:Create(facet, timing, goals):Play()
        Debris:AddItem(facet, age + 0.12)
    end
end

local function dashTrail(root, secondary)
    local a = Instance.new("Attachment")
    a.Name = "PhaseDashTrailLeft"
    a.Position = Vector3.new(-0.70, -1.1, 0)
    a.Parent = root
    local b = Instance.new("Attachment")
    b.Name = "PhaseDashTrailRight"
    b.Position = Vector3.new(0.70, -1.1, 0)
    b.Parent = root

    local trail = Instance.new("Trail")
    trail.Name = "PhaseDashRibbon"
    trail.Attachment0 = a
    trail.Attachment1 = b
    trail.Lifetime = 0.22
    trail.MinLength = 0.10
    trail.FaceCamera = true
    trail.LightEmission = 1
    trail.Color = ColorSequence.new(
        secondary and Color3.fromRGB(189, 106, 255) or Color3.fromRGB(91, 245, 222),
        Color3.fromRGB(61, 130, 255)
    )
    trail.WidthScale = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.98),
        NumberSequenceKeypoint.new(1, 0),
    })
    trail.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.16),
        NumberSequenceKeypoint.new(1, 1),
    })
    trail.Parent = root
    task.delay(0.24, function()
        if trail.Parent then
            trail.Enabled = false
        end
    end)
    Debris:AddItem(trail, 0.50)
    Debris:AddItem(a, 0.50)
    Debris:AddItem(b, 0.50)
end

local function playDashEffect(character)
    if not character or not character.Parent then return end
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then return end
    local camera = workspace.CurrentCamera
    local viewer = camera and camera.CFrame.Position
    local viewerDistance = viewer and (root.Position - viewer).Magnitude or 0
    if viewerDistance > 110 then return end
    -- Preserve full gamefeel for the local avatar and nearby survivors.
    -- Far remote avatars keep one low-cost directional ring, not ribbons.
    local distant = viewer ~= nil and DashVisualRules.isDistantRemote(
        character == player.Character, viewerDistance
    )
    local reduced = player:GetAttribute("ReduceMotion") == true
    local tier = quality()
    local position = root.Position - Vector3.new(0, 2.45, 0)
    -- Server-computed movement heading also handles strafing correctly.
    -- Fall back to avatar facing for older servers or missing replication.
    local heading = PhaseDashRules.direction(
        character:GetAttribute("PhaseDashHeading"), root.CFrame.LookVector
    )
    cosmeticRing(position, Color3.fromRGB(85, 233, 235),
        reduced and 4.4 or 9.5, reduced and 0.16 or 0.42,
        heading, false, reduced, distant)
    if not reduced and not distant and tier == "High" then
        cosmeticRing(position + Vector3.new(0, 0.08, 0),
            Color3.fromRGB(178, 101, 253), 6.7, 0.34,
            heading, true, reduced, distant)
    end
    if not reduced and tier ~= "Low" and not distant then
        dashTrail(root, tier == "High")
    end
    if character == player.Character and player:GetAttribute("AudioMuted") ~= true
        and AudioMixRules.percent(player:GetAttribute("EffectsVolume")) > 0 then
        local sound = Instance.new("Sound")
        sound.Name = "PhaseDashWhoosh"
        sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
        sound.PlaybackSpeed = 0.73
        sound.Volume = 0.16
        sound.RollOffMaxDistance = 40
        sound.SoundGroup = SoundService:FindFirstChild("ChaosSFX")
        sound.Parent = root
        sound:Play()
        Debris:AddItem(sound, 2)
    end
end

-- Explicitly release per-player and per-character pulse listeners on leave.
-- The previous shared connection array retained CharacterAdded listeners.
local observers = ObserverRegistry.new(function(character)
    playDashEffect(character)
end)
for _, other in ipairs(Players:GetPlayers()) do observers.watch(other) end
Players.PlayerAdded:Connect(observers.watch)
Players.PlayerRemoving:Connect(observers.stop)

local function canUse()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    return phase == "round"
        and player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
        and humanoid ~= nil and humanoid.Health > 0
        and root ~= nil and root:IsA("BasePart")
        and root:IsDescendantOf(workspace)
end

-- Match the server's grounded-only rule. Keep the HUD visible in the air,
-- but never consume a dash input that the server must reject.
local function isGrounded()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    return humanoid ~= nil and humanoid.FloorMaterial ~= Enum.Material.Air
end

local function remaining()
    return PhaseDashRules.remaining(
        player:GetAttribute("PhaseDashReadyAt"), workspace:GetServerTimeNow()
    )
end

local function mayRequest(now)
    return canUse() and remaining() <= 0 and now >= nextSendAt
        and not GuiService.MenuIsOpen and not UserInputService:GetFocusedTextBox()
end

local function sendGroundedDash(now)
    pendingLanding = nil
    -- Recheck at actual ground contact; no aerial remote, replay, or
    -- client prediction. The server still validates its own ground state.
    if not isGrounded() or not mayRequest(now) then return end
    nextSendAt = now + 0.4
    dashEvent:FireServer()
end
local function refreshDash()
    if not gui.Parent then return false end
    local active = canUse()
    local remainingSeconds = active and remaining() or 0
    local grounded = active and isGrounded()
    local now = os.clock()
    local queued = active and remainingSeconds <= 0 and pendingLanding
        and PhaseDashRules.landingInputActive(pendingLanding.deadline, now)
    if not queued then pendingLanding = nil end
    local reserve = player:GetAttribute("TeamDashReserve") == 1
    local state = PhaseDashRules.controlState(
        active, remainingSeconds, grounded, queued == true, now < nextSendAt, reserve)
    local ready = state == "Ready" or state == "Relay"
    local tutorialAllowed = not touchDevice
        or MobileHudNotices.current() ~= "imminent-hazard"
    if ready and tutorialAllowed and not introduced then
        introduced = true
        introUntil = now + 3.5
    end
    button.Visible = active
    -- A disabled dash still consumes touches inside its own rectangle,
    -- so the underlying jump control cannot fire accidentally.
    button.Active = active
    button.Selectable = ready
    intro.Visible = ready and tutorialAllowed and now < introUntil
    if active then
        setDashPalette(state)
        local status
        if state == "Recovery" then
            status = string.format("%.1f s", math.ceil(remainingSeconds * 10) / 10)
        elseif state == "Pending" then
            status = french and "ENVOI…" or "SENDING…"
        elseif state == "Queued" then
            status = french and "ARMÉ" or "QUEUED"
        elseif state == "Air" then
            status = french and "ATTERRIS" or "LAND"
        else
            status = french and "PRÊT" or "READY"
        end
        local progress = PhaseDashRules.chargeProgress(
            remainingSeconds, player:GetAttribute("PhaseDashCooldownSpan"))
        charge.Size = UDim2.fromScale(state == "Pending" and 0 or progress, 1)
        actionTitle.Text = reserve and "DASH +1" or "DASH"
        actionStatus.Text = status
    else
        nextSendAt = -math.huge
    end
    return active
end

local function requestDash()
    local now = os.clock()
    if not mayRequest(now) then return end
    if isGrounded() then
        sendGroundedDash(now)
    elseif not pendingLanding
        or not PhaseDashRules.landingInputActive(pendingLanding.deadline, now) then
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if humanoid and root and root:IsA("BasePart") then
            local deadline = PhaseDashRules.landingInput(
                humanoid:GetState() == Enum.HumanoidStateType.Freefall,
                root.AssemblyLinearVelocity.Y, now)
            if deadline then
                pendingLanding = {humanoid = humanoid, deadline = deadline}
            end
        end
    end
    refreshDash()
end
button.InputBegan:Connect(function(input)
    if PhaseDashRules.usesButtonSignal(input.UserInputType == Enum.UserInputType.Touch, true)
        and button.Visible and button.Active then requestDash() end
end)
button.Activated:Connect(function(input)
    if PhaseDashRules.usesButtonSignal(input ~= nil and input.UserInputType == Enum.UserInputType.Touch, false)
        and button.Visible and button.Active then requestDash() end
end)
GuiService.MenuOpened:Connect(function()
    pendingLanding = nil
    refreshDash()
end)
UserInputService.TextBoxFocused:Connect(function()
    pendingLanding = nil
    refreshDash()
end)
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    local inputType = input.UserInputType
    local keyboard = inputType == Enum.UserInputType.Keyboard and input.KeyCode == keyboardDash
    local gamepad = inputType.Name:match("^Gamepad[1-8]$") ~= nil and input.KeyCode == gamepadDash
    if keyboard or gamepad then requestDash() end
end)

local floorConnection, childConnection
local function bindDashCharacter(character)
    pendingLanding = nil
    nextSendAt = -math.huge
    if floorConnection then
        floorConnection:Disconnect()
        floorConnection = nil
    end
    if childConnection then
        childConnection:Disconnect()
        childConnection = nil
    end
    if not character then
        refreshDash()
        return
    end
    local function bindHumanoid(humanoid)
        if not humanoid:IsA("Humanoid") or character ~= player.Character then return end
        if floorConnection then floorConnection:Disconnect() end
        floorConnection = humanoid:GetPropertyChangedSignal("FloorMaterial"):Connect(function()
            local now = os.clock()
            local pending = pendingLanding
            if humanoid.FloorMaterial ~= Enum.Material.Air and pending
                and pending.humanoid == humanoid and character == player.Character
                and PhaseDashRules.landingInputActive(pending.deadline, now) then
                sendGroundedDash(now)
            end
            refreshDash()
        end)
        refreshDash()
    end
    childConnection = character.ChildAdded:Connect(bindHumanoid)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid then bindHumanoid(humanoid) end
end
player.CharacterAdded:Connect(bindDashCharacter)
player.CharacterRemoving:Connect(function() bindDashCharacter(nil) end)
if player.Character then bindDashCharacter(player.Character) end

stateEvent.OnClientEvent:Connect(require(ReplicatedStorage.Shared.RoundSnapshotOrder).observer(function(state)
    if type(state) ~= "table" or type(state.phase) ~= "string" then return end
    local incoming = tonumber(state.roundNumber)
    if incoming and (incoming < 1 or incoming >= math.huge
        or incoming ~= math.floor(incoming)) then incoming = nil end
    if incoming and roundNumber and incoming < roundNumber then return end
    if state.phase ~= phase or (incoming and incoming ~= roundNumber) then
        pendingLanding = nil
        nextSendAt = -math.huge
    end
    if incoming then roundNumber = incoming end
    phase = state.phase
    refreshDash()
end))

-- A server charge, elimination or reserve update changes the display
-- now, not at the next countdown frame. The actual request gate above
-- still checks the current server timestamp, phase and ground contact.
for _, attribute in ipairs({
    "RoundParticipant", "RoundEliminated", "PhaseDashReadyAt",
    "PhaseDashCooldownSpan", "TeamDashReserve",
}) do
    player:GetAttributeChangedSignal(attribute):Connect(refreshDash)
end

if touchDevice then
    local lastHazardOwner = MobileHudNotices.current() == "imminent-hazard"
    MobileHudNotices.Changed:Connect(function()
        local hazardOwner = MobileHudNotices.current() == "imminent-hazard"
        if hazardOwner == lastHazardOwner then return end
        lastHazardOwner = hazardOwner
        refreshDash()
    end)
end

task.spawn(function()
    while gui.Parent do
        local active = refreshDash()
        task.wait(active and 0.12 or 0.35)
    end
end)
