local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local LocalizationService = game:GetService("LocalizationService")

local UITheme = require(ReplicatedStorage.Shared.UITheme)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local localeId = LocalizationService.RobloxLocaleId

-- Launch branding is temporary UI, not a gate on player data or the round.
-- A sticky local signal covers the case where ChaosHUD initialized first.
local HUD_HANDOFF = "ChaosHUDHasLiveScreen"
local function localWorldReady()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local camera = workspace.CurrentCamera
    return humanoid ~= nil and humanoid.Health > 0 and root ~= nil
        and root:IsA("BasePart") and humanoid.FloorMaterial ~= Enum.Material.Air
        and camera ~= nil
        and (camera.CameraSubject == humanoid or camera.CameraSubject == root)
end

if playerGui:GetAttribute(HUD_HANDOFF) == true or localWorldReady() then return end

local gui = Instance.new("ScreenGui")
gui.Name = "ChaosBootSplash"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1000
gui.Parent = playerGui

local backdrop = Instance.new("Frame")
backdrop.Name = "Backdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(6, 9, 16)
backdrop.BorderSizePixel = 0
backdrop.Active = false
backdrop.Parent = gui

local gradient = Instance.new("UIGradient")
gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 14, 24)),
    ColorSequenceKeypoint.new(0.55, Color3.fromRGB(14, 18, 34)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(23, 13, 34)),
})
gradient.Rotation = 18
gradient.Parent = backdrop

local glow = Instance.new("Frame")
glow.Name = "Glow"
glow.AnchorPoint = Vector2.new(0.5, 0.5)
glow.Position = UDim2.fromScale(0.5, 0.44)
glow.Size = UDim2.fromScale(0.64, 0.40)
glow.BackgroundColor3 = UITheme.Colors.Cyan
glow.BackgroundTransparency = 0.90
glow.BorderSizePixel = 0
glow.Parent = backdrop
UITheme.addCorner(glow, UDim.new(1, 0))

local glowGradient = Instance.new("UIGradient")
glowGradient.Color = ColorSequence.new(
    UITheme.Colors.Cyan,
    UITheme.Colors.Violet
)
glowGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.34),
    NumberSequenceKeypoint.new(0.5, 0.10),
    NumberSequenceKeypoint.new(1, 0.42),
})
glowGradient.Parent = glow

local card = Instance.new("Frame")
card.Name = "BrandCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.48)
card.Size = UDim2.new(0.70, 0, 0, 180)
card.BackgroundColor3 = UITheme.Colors.Panel
card.BackgroundTransparency = 0.12
card.BorderSizePixel = 0
card.Parent = backdrop
UITheme.addCorner(card, UDim.new(0, 24))
UITheme.addStroke(card, UITheme.Colors.Cyan, 1.4, 0.38)
UITheme.addGradient(card, UITheme.Colors.PanelRaised, UITheme.Colors.Panel, 90)
UITheme.addMachinedFrame(card, UITheme.Colors.Cyan, false)

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MinSize = Vector2.new(280, 154)
sizeConstraint.MaxSize = Vector2.new(680, 190)
sizeConstraint.Parent = card

local scale = Instance.new("UIScale")
scale.Scale = 1
scale.Parent = card

local brandMark = Instance.new("Frame")
brandMark.Name = "ChaosBrandSigil"
brandMark.AnchorPoint = Vector2.new(0.5, 0.5)
brandMark.Position = UDim2.fromScale(0.16, 0.40)
brandMark.Size = UDim2.fromScale(0.18, 0.44)
brandMark.BackgroundTransparency = 1
brandMark.Parent = card

local brandScale = Instance.new("UIScale")
brandScale.Scale = 1
brandScale.Parent = brandMark

local orbitRing = Instance.new("Frame")
orbitRing.Name = "ChaosBrandOrbit"
orbitRing.AnchorPoint = Vector2.new(0.5, 0.5)
orbitRing.Position = UDim2.fromScale(0.5, 0.5)
orbitRing.Size = UDim2.fromScale(0.92, 0.92)
orbitRing.BackgroundTransparency = 1
orbitRing.BorderSizePixel = 0
orbitRing.Parent = brandMark

for index = 1, 8 do
    local angle = (index - 1) * 45
    local radians = math.rad(angle)
    local radius = 0.43
    local tick = Instance.new("Frame")
    tick.Name = "OrbitTick" .. tostring(index)
    tick.AnchorPoint = Vector2.new(0.5, 0.5)
    tick.Position = UDim2.fromScale(
        0.5 + math.cos(radians) * radius,
        0.5 + math.sin(radians) * radius
    )
    tick.Size = UDim2.fromScale(
        index % 2 == 0 and 0.17 or 0.11,
        index % 2 == 0 and 0.032 or 0.024
    )
    tick.Rotation = angle
    tick.BackgroundColor3 = index % 3 == 0
        and UITheme.Colors.Orange
        or (index % 2 == 0 and UITheme.Colors.Violet or UITheme.Colors.Cyan)
    tick.BackgroundTransparency = index % 2 == 0 and 0.22 or 0.38
    tick.BorderSizePixel = 0
    tick.Parent = orbitRing
    UITheme.addCorner(tick, UITheme.Corners.Pill)
end

local coreGlow = Instance.new("Frame")
coreGlow.Name = "CrystalCoreGlow"
coreGlow.AnchorPoint = Vector2.new(0.5, 0.5)
coreGlow.Position = UDim2.fromScale(0.5, 0.5)
coreGlow.Size = UDim2.fromScale(0.34, 0.56)
coreGlow.Rotation = 45
coreGlow.BackgroundColor3 = UITheme.Colors.Cyan
coreGlow.BackgroundTransparency = 0.82
coreGlow.BorderSizePixel = 0
coreGlow.Parent = brandMark
UITheme.addCorner(coreGlow, UDim.new(0, 8))

local coreGlowGradient = Instance.new("UIGradient")
coreGlowGradient.Color = ColorSequence.new(
    UITheme.Colors.Cyan,
    UITheme.Colors.Violet
)
coreGlowGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.28),
    NumberSequenceKeypoint.new(0.5, 0.06),
    NumberSequenceKeypoint.new(1, 0.34),
})
coreGlowGradient.Parent = coreGlow

local outer = Instance.new("Frame")
outer.Name = "OuterDiamond"
outer.AnchorPoint = Vector2.new(0.5, 0.5)
outer.Position = UDim2.fromScale(0.5, 0.5)
outer.Size = UDim2.fromScale(0.68, 0.68)
outer.Rotation = 45
outer.BackgroundColor3 = UITheme.Colors.Cyan
outer.BackgroundTransparency = 0.78
outer.BorderSizePixel = 0
outer.Parent = brandMark
UITheme.addCorner(outer, UDim.new(0, 8))
UITheme.addStroke(outer, UITheme.Colors.Cyan, 1.5, 0.20)

local middle = Instance.new("Frame")
middle.Name = "MiddleDiamond"
middle.AnchorPoint = Vector2.new(0.5, 0.5)
middle.Position = UDim2.fromScale(0.5, 0.5)
middle.Size = UDim2.fromScale(0.48, 0.48)
middle.Rotation = 45
middle.BackgroundColor3 = UITheme.Colors.Violet
middle.BackgroundTransparency = 0.24
middle.BorderSizePixel = 0
middle.Parent = brandMark
UITheme.addCorner(middle, UDim.new(0, 7))

local core = Instance.new("Frame")
core.Name = "CrystalCore"
core.AnchorPoint = Vector2.new(0.5, 0.5)
core.Position = UDim2.fromScale(0.5, 0.5)
core.Size = UDim2.fromScale(0.23, 0.46)
core.Rotation = 45
core.BackgroundColor3 = UITheme.Colors.Cyan:Lerp(Color3.new(1, 1, 1), 0.30)
core.BorderSizePixel = 0
core.Parent = brandMark
UITheme.addCorner(core, UDim.new(0, 6))

for i, def in ipairs({
    {x = 0.12, y = 0.50, rotation = -18, color = UITheme.Colors.Cyan},
    {x = 0.88, y = 0.50, rotation = 18, color = UITheme.Colors.Violet},
    {x = 0.50, y = 0.10, rotation = 90, color = UITheme.Colors.Orange},
}) do
    local slash = Instance.new("Frame")
    slash.Name = "OrbitSlash" .. i
    slash.AnchorPoint = Vector2.new(0.5, 0.5)
    slash.Position = UDim2.fromScale(def.x, def.y)
    slash.Size = UDim2.fromScale(0.28, 0.055)
    slash.Rotation = def.rotation
    slash.BackgroundColor3 = def.color
    slash.BackgroundTransparency = 0.12
    slash.BorderSizePixel = 0
    slash.Parent = brandMark
    UITheme.addCorner(slash, UITheme.Corners.Pill)
end

local kicker = Instance.new("TextLabel")
kicker.Name = "Kicker"
kicker.Position = UDim2.fromScale(0.29, 0.10)
kicker.Size = UDim2.fromScale(0.64, 0.14)
kicker.BackgroundTransparency = 1
kicker.Font = Enum.Font.GothamBold
-- The first thing a new player reads must be the actual rule, not a
-- misleading instruction to enter an arena (round entry is automatic).
kicker.Text = CoreLocalization.text(localeId, "SPLASH_GOAL")
kicker.TextColor3 = UITheme.Colors.Cyan
kicker.TextScaled = true
kicker.Parent = card
UITheme.addTextConstraint(kicker, 11, 16)

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Position = UDim2.fromScale(0.28, 0.27)
title.Size = UDim2.fromScale(0.66, 0.30)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBlack
title.Text = "CHAOS SURVIVAL"
title.TextColor3 = UITheme.Colors.Text
title.TextScaled = true
title.Parent = card
UITheme.addTextConstraint(title, 26, 48)

local subtitle = Instance.new("TextLabel")
subtitle.Name = "Subtitle"
subtitle.Position = UDim2.fromScale(0.29, 0.58)
subtitle.Size = UDim2.fromScale(0.63, 0.16)
subtitle.BackgroundTransparency = 1
subtitle.Font = Enum.Font.GothamMedium
subtitle.Text = CoreLocalization.text(localeId, "SPLASH_RULE")
subtitle.TextColor3 = UITheme.Colors.Muted
subtitle.TextScaled = true
subtitle.Parent = card
UITheme.addTextConstraint(subtitle, 10, 15)

local track = Instance.new("Frame")
track.Name = "BrandRule"
track.Position = UDim2.fromScale(0.10, 0.78)
track.Size = UDim2.fromScale(0.80, 0.016)
track.BackgroundColor3 = UITheme.Colors.PanelSoft
track.BackgroundTransparency = 0.18
track.BorderSizePixel = 0
track.Parent = card
UITheme.addCorner(track, UDim.new(1, 0))

local fill = Instance.new("Frame")
fill.Name = "BrandAccent"
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = UITheme.Colors.Cyan
fill.BorderSizePixel = 0
fill.Parent = track
UITheme.addCorner(fill, UDim.new(1, 0))

local fillGradient = Instance.new("UIGradient")
fillGradient.Color = ColorSequence.new(UITheme.Colors.Cyan, UITheme.Colors.Violet)
fillGradient.Parent = fill

local status = Instance.new("TextLabel")
status.Name = "Status"
status.Position = UDim2.fromScale(0.10, 0.845)
status.Size = UDim2.fromScale(0.80, 0.09)
status.BackgroundTransparency = 1
status.Font = Enum.Font.GothamBold
status.Text = CoreLocalization.text(localeId, "SPLASH_LOADING_WORLD")
status.TextColor3 = UITheme.Colors.Muted
status.TextScaled = true
status.Parent = card
UITheme.addTextConstraint(status, 9, 13)

-- Until persisted preferences are loaded, prefer the calmer path.
-- This avoids flashing a returning reduced-motion player with an animation
-- before their saved setting reaches the client.
local reduceMotion = player:GetAttribute("DataLoaded") ~= true
    or player:GetAttribute("ReduceMotion") == true
local shownAt = os.clock()
local finished = false
local fading = false
local globalConnections = {}
local rigConnections = {}
local humanoidConnections = {}
local cameraConnections = {}
local tweens = {}

local function playTween(object, info, properties)
    local tween = TweenService:Create(object, info, properties)
    table.insert(tweens, tween)
    tween:Play()
end

local function disconnectAll(connections)
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
end

local function cancelAnimations()
    for _, tween in ipairs(tweens) do tween:Cancel() end
    table.clear(tweens)
end

local function close()
    if finished then return end
    finished = true
    disconnectAll(globalConnections)
    disconnectAll(rigConnections)
    disconnectAll(humanoidConnections)
    disconnectAll(cameraConnections)
    cancelAnimations()
    gui:Destroy()
end

if not reduceMotion then
    brandScale.Scale = 0.84
    orbitRing.Rotation = -14
    coreGlow.BackgroundTransparency = 0.96
    playTween(
        brandScale,
        TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        {Scale = 1}
    )

    playTween(
        scale,
        TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        {Scale = 1}
    )

    playTween(
        orbitRing,
        TweenInfo.new(0.82, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        {Rotation = 10}
    )

    playTween(
        coreGlow,
        TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {BackgroundTransparency = 0.82}
    )
end

local function fadeOut()
    if finished or fading then return end
    if reduceMotion or player:GetAttribute("ReduceMotion") == true then close() return end
    fading = true
    cancelAnimations()

    local fade = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    playTween(backdrop, fade, {BackgroundTransparency = 1})
    for _, descendant in ipairs(backdrop:GetDescendants()) do
        if descendant:IsA("TextLabel") then
            playTween(descendant, fade, {TextTransparency = 1, BackgroundTransparency = 1})
        elseif descendant:IsA("Frame") then
            playTween(descendant, fade, {BackgroundTransparency = 1})
        elseif descendant:IsA("UIStroke") then
            playTween(descendant, fade, {Transparency = 1})
        end
    end
    task.delay(0.16, close)
end

local holdScheduled = false
local function checkReadiness()
    if finished then return end
    -- No minimum hold or fade during a vote or an active round.
    if playerGui:GetAttribute(HUD_HANDOFF) == true then close() return end
    if fading or not localWorldReady() then return end
    if reduceMotion then close() return end
    local remaining = 0.24 - (os.clock() - shownAt)
    if remaining <= 0 then
        fadeOut()
    elseif not holdScheduled then
        holdScheduled = true
        task.delay(remaining, function()
            holdScheduled = false
            checkReadiness()
        end)
    end
end

local boundCharacter
local function watchRig(character)
    if finished or (character and character ~= player.Character) then return end
    boundCharacter = character
    disconnectAll(rigConnections)
    disconnectAll(humanoidConnections)
    if not character then return end

    local function watchHumanoid()
        if finished or boundCharacter ~= character then return end
        disconnectAll(humanoidConnections)
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            table.insert(humanoidConnections,
                humanoid:GetPropertyChangedSignal("FloorMaterial"):Connect(checkReadiness))
            table.insert(humanoidConnections,
                humanoid:GetPropertyChangedSignal("Health"):Connect(checkReadiness))
        end
        checkReadiness()
    end
    table.insert(rigConnections, character.ChildAdded:Connect(function(child)
        if child:IsA("Humanoid") then watchHumanoid()
        elseif child.Name == "HumanoidRootPart" then checkReadiness() end
    end))
    watchHumanoid()
end

local function watchCamera()
    if finished then return end
    disconnectAll(cameraConnections)
    local camera = workspace.CurrentCamera
    if camera then
        table.insert(cameraConnections,
            camera:GetPropertyChangedSignal("CameraSubject"):Connect(checkReadiness))
    end
    checkReadiness()
end

table.insert(globalConnections, playerGui:GetAttributeChangedSignal(HUD_HANDOFF):Connect(checkReadiness))
table.insert(globalConnections, player.CharacterAdded:Connect(watchRig))
table.insert(globalConnections, player.CharacterRemoving:Connect(function(character)
    if character == boundCharacter then watchRig(nil) end
end))
table.insert(globalConnections, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera))
table.insert(globalConnections, player:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    if player:GetAttribute("ReduceMotion") == true then
        reduceMotion = true
        cancelAnimations()
        brandScale.Scale, scale.Scale = 1, 1
        orbitRing.Rotation = 0
        coreGlow.BackgroundTransparency = 0.82
        if fading then close() else checkReadiness() end
    end
end))
task.delay(1.65, close)
watchCamera()
watchRig(player.Character)
checkReadiness()
