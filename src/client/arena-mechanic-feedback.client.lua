local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local LocalizationService = game:GetService("LocalizationService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)
local UIResponsive = require(ReplicatedStorage.Shared.UIResponsive)
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local feedbackEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ArenaMechanicFeedback")

local gui = Instance.new("ScreenGui")
gui.Name = "ArenaMechanicFeedback"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 60
gui.Parent = player:WaitForChild("PlayerGui")

local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.fromRGB(110, 210, 255)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.ZIndex = 1
flash.Parent = gui

local ACCENTS = {
    Classic = Color3.fromRGB(90, 180, 255),
    Towers = Color3.fromRGB(65, 220, 255),
    Crossroads = Color3.fromRGB(235, 105, 220),
    Orbital = Color3.fromRGB(65, 255, 205),
    Harbor = Color3.fromRGB(91, 223, 197),
}

local overdriveLabel = Instance.new("TextLabel")
overdriveLabel.AnchorPoint = Vector2.new(0.5, 0.5)
overdriveLabel.Position = UDim2.fromScale(0.5, 0.61)
overdriveLabel.Size = UDim2.fromOffset(290, 52)
overdriveLabel.BackgroundColor3 = Color3.fromRGB(35, 28, 14)
overdriveLabel.BackgroundTransparency = 1
overdriveLabel.BorderSizePixel = 0
overdriveLabel.Font = Enum.Font.GothamBlack
overdriveLabel.Text = "OVERDRIVE BOOST"
overdriveLabel.TextColor3 = Color3.fromRGB(255, 225, 115)
overdriveLabel.TextScaled = true
overdriveLabel.TextTransparency = 1
overdriveLabel.Visible = false
overdriveLabel.ZIndex = 4
overdriveLabel.Parent = gui

local overdriveCorner = Instance.new("UICorner")
overdriveCorner.CornerRadius = UDim.new(0, 14)
overdriveCorner.Parent = overdriveLabel

local overdriveStroke = Instance.new("UIStroke")
overdriveStroke.Color = Color3.fromRGB(255, 210, 90)
overdriveStroke.Thickness = 1.5
overdriveStroke.Transparency = 0.25
overdriveStroke.Parent = overdriveLabel

local lastTrigger = 0
local titleToken = 0
local flashTween = nil
local titleTweens = {}
local touchDevice = UserInputService.TouchEnabled

local function layoutTitle()
    if not touchDevice then
        overdriveLabel.Position = UDim2.fromScale(0.5, 0.61)
        overdriveLabel.Size = UDim2.fromOffset(290, 52)
        return
    end
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local layout = UIResponsive.mobileEscalationToast(viewport)
    overdriveLabel.Position = UDim2.fromScale(layout.centerXScale, layout.centerYScale)
    overdriveLabel.Size = UDim2.fromOffset(
        math.min(320, math.max(180, viewport.X * layout.widthScale)),
        layout.height
    )
end

local viewportConnection
local function bindViewport()
    if viewportConnection then viewportConnection:Disconnect() end
    local camera = workspace.CurrentCamera
    viewportConnection = camera and camera:GetPropertyChangedSignal("ViewportSize")
        :Connect(layoutTitle) or nil
    layoutTitle()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindViewport)
bindViewport()

-- Mechanic rewards are optional; hazard introductions and escalations win.
MobileHudNotices.Changed:Connect(function(owner)
    if not touchDevice or not overdriveLabel.Visible or owner == "mechanic" then return end
    titleToken += 1
    for _, tween in ipairs(titleTweens) do tween:Cancel() end
    table.clear(titleTweens)
    overdriveLabel.Visible = false
end)

-- Rapidly chained pads must never allow an old fade to hide a new reward.
local function stopTitleTweens()
    for _, tween in ipairs(titleTweens) do
        tween:Cancel()
    end
    table.clear(titleTweens)
end

local function titleTween(seconds, goals)
    local tween = TweenService:Create(
        overdriveLabel,
        TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        goals
    )
    table.insert(titleTweens, tween)
    tween:Play()
end

local function currentVfxTier()
    return VfxQuality.get(player:GetAttribute("VfxQualityTier"))
end

local activeBursts = {}

local function pulseCharacter(accent)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end

    local emitter = Instance.new("ParticleEmitter")
    emitter.Name = "MobilityBurst"
    emitter.Rate = 0
    emitter.Lifetime = NumberRange.new(0.18, 0.32)
    emitter.Speed = NumberRange.new(2, 5)
    emitter.SpreadAngle = Vector2.new(70, 70)
    emitter.LightEmission = 0.9
    emitter.Color = ColorSequence.new(accent, Color3.new(1, 1, 1))
    emitter.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.26),
        NumberSequenceKeypoint.new(1, 0),
    })
    emitter.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.08),
        NumberSequenceKeypoint.new(1, 1),
    })
    emitter.Parent = root
    activeBursts[emitter] = true
    local tierName = player:GetAttribute("VfxQualityTier")
    local reduced = player:GetAttribute("ReduceMotion") == true
    emitter:Emit(
        VfxQuality.particleCount(
            tierName,
            reduced and 7 or 18,
            reduced and 3 or 6
        )
    )

    task.delay(0.45, function()
        activeBursts[emitter] = nil
        if emitter.Parent then
            emitter:Destroy()
        end
    end)
end

feedbackEvent.OnClientEvent:Connect(function(payload)
    if type(payload) ~= "table" then return end
    local now = os.clock()
    local mechanic = tostring(payload.mechanicName or "")
    local gridClear = mechanic == "GRID CIRCUIT CLEAR"
    local skyrail = mechanic == "SKYRAIL SLIPSTREAM"
        or mechanic == "SKYRAIL CHAIN x2"
        or mechanic == "SKYRAIL ACE"
        or mechanic == "SKYRAIL ACE - SURGE READY"
        or mechanic == "ACE SURGE"
    local skyrailAce = mechanic == "SKYRAIL ACE"
        or mechanic == "SKYRAIL ACE - SURGE READY"
        or mechanic == "ACE SURGE"
    local fluxWeave = mechanic == "FLUX WEAVE x2"
        or mechanic == "FLUX MASTER"
        or mechanic == "MASTER JUNCTION CUT"
    local fluxMaster = mechanic == "FLUX MASTER"
        or mechanic == "MASTER JUNCTION CUT"
    local junction = mechanic == "JUNCTION CUT"
        or mechanic == "MASTER JUNCTION CUT"
    local harbor = mechanic == "SQUALL RUN 1/2"
        or mechanic == "SQUALL RUN - BOOST READY"
        or mechanic == "SQUALL RUN BOOST"
        or mechanic == "SQUALL TRANSFER"
    local harborMaster = mechanic == "SQUALL RUN - BOOST READY"
        or mechanic == "SQUALL RUN BOOST"
    local orbitMaster = mechanic == "ORBIT MASTER"
        or mechanic == "ORBIT MASTER - PULSE READY"
        or mechanic == "MASTER ORBIT PULSE"
    local helixFlow = mechanic == "HELIX FLOW"
        or mechanic == "HELIX CHAIN x2" or orbitMaster
        or mechanic == "ORBIT PULSE"
    -- Mastery awards are real movement options and must never be
    -- swallowed by an unrelated pad's short visual cooldown.
    local teamDash = mechanic == "DASH RECHARGED"
        or mechanic == "DASH RESERVE"
        or mechanic == "TEAM DASH SHARED"
        or mechanic == "ALLY DASH SHARED"
        or mechanic == "ALLY DASH RESERVE"
    local priority = gridClear or fluxMaster or skyrailAce
        or orbitMaster or harborMaster
    if now - lastTrigger < 0.18 and not priority then
        return
    end
    lastTrigger = now

    local overdrive = payload.overdrive == true
    local fluxRelay = mechanic == "FLUX RELAY" or fluxWeave or junction
    local accent = overdrive
        and Color3.fromRGB(255, 210, 90)
        or (fluxRelay and Color3.fromRGB(88, 250, 229)
            or (helixFlow and Color3.fromRGB(106, 245, 176)
                or (ACCENTS[payload.variantId] or Color3.fromRGB(110, 210, 255))))
    if gridClear and not overdrive then
        accent = Color3.fromRGB(120, 245, 179)
    elseif skyrail and not overdrive then
        accent = skyrailAce and Color3.fromRGB(255, 214, 117)
            or Color3.fromRGB(100, 230, 250)
    elseif (fluxMaster or harborMaster or orbitMaster) and not overdrive then
        accent = Color3.fromRGB(255, 206, 106)
    end
    local tier = currentVfxTier()
    local reduced = player:GetAttribute("ReduceMotion") == true
    if flashTween then
        flashTween:Cancel()
        flashTween = nil
    end
    flash.BackgroundColor3 = accent
    if not VfxQuality.optionalFullScreenFlashAllowed(touchDevice, reduced) then
        -- Preserve hazard visibility and OLED contrast on mobile: the
        -- localized reward text/character particles still acknowledge pads.
        flash.BackgroundTransparency = 1
    else
        flash.BackgroundTransparency = 0.91 + ((1 - tier.Scale) * 0.04)
        flashTween = TweenService:Create(
            flash, TweenInfo.new(0.22), {BackgroundTransparency = 1}
        )
        flashTween:Play()
    end

    if not reduced and tier.Name ~= "Low" then
        pulseCharacter(accent)
    end

    if overdrive or fluxRelay or helixFlow or gridClear
        or skyrail or harbor or teamDash then
        if touchDevice and not MobileHudNotices.claim("mechanic", 20) then
            return
        end
        titleToken += 1
        local token = titleToken
        stopTitleTweens()
        local serverCue = overdrive and "OVERDRIVE BOOST"
            or (gridClear and "GRID CIRCUIT CLEAR" or mechanic)
        overdriveLabel.Text = CoreLocalization.mechanicFeedback(localeId, serverCue)
        overdriveLabel.TextColor3 = (overdrive or orbitMaster or skyrailAce
            or fluxMaster or harborMaster)
            and Color3.fromRGB(255, 225, 115)
            or (gridClear and Color3.fromRGB(197, 255, 218)
                or (helixFlow and Color3.fromRGB(184, 255, 216)
                    or Color3.fromRGB(147, 255, 232)))
        overdriveStroke.Color = (overdrive or orbitMaster or skyrailAce
            or fluxMaster or harborMaster)
            and Color3.fromRGB(255, 210, 90)
            or (gridClear and Color3.fromRGB(120, 245, 179)
                or (helixFlow and Color3.fromRGB(106, 245, 176)
                    or Color3.fromRGB(88, 250, 229)))
        overdriveLabel.Visible = true
        overdriveLabel.TextTransparency = 1
        overdriveLabel.BackgroundTransparency = 1
        if reduced then
            overdriveLabel.TextTransparency = 0
            overdriveLabel.BackgroundTransparency = 0.10
        else
            titleTween(0.12, {
                TextTransparency = 0,
                BackgroundTransparency = 0.10,
            })
        end
        task.delay(0.55, function()
            if token ~= titleToken then return end
            stopTitleTweens()
            if player:GetAttribute("ReduceMotion") == true then
                overdriveLabel.Visible = false
                if touchDevice then MobileHudNotices.release("mechanic") end
                overdriveLabel.TextTransparency = 1
                overdriveLabel.BackgroundTransparency = 1
                return
            end
            titleTween(0.18, {
                TextTransparency = 1,
                BackgroundTransparency = 1,
            })
            task.delay(0.20, function()
                if token == titleToken then
                    overdriveLabel.Visible = false
                    if touchDevice then MobileHudNotices.release("mechanic") end
                end
            end)
        end)
    end
end)

-- Accessibility can be toggled while a tween is running.
player:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    if player:GetAttribute("ReduceMotion") ~= true then return end
    if flashTween then
        flashTween:Cancel()
        flashTween = nil
    end
    flash.BackgroundTransparency = 1
    for emitter in pairs(activeBursts) do
        activeBursts[emitter] = nil
        if emitter.Parent then
            emitter:Destroy()
        end
    end
    stopTitleTweens()
    if overdriveLabel.Visible then
        overdriveLabel.TextTransparency = 0
        overdriveLabel.BackgroundTransparency = 0.10
    end
end)
