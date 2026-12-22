local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local PracticeVisualKit = require(script.Parent.LobbyPracticeVisualKit)
local PracticePadRegistry = require(script.Parent.LobbyPracticePadRegistry)
local PracticeGlyphKit = require(script.Parent.LobbyPracticeGlyphKit)
local Config = require(ReplicatedStorage.Shared.Config)
local PracticeReceipt = require(ReplicatedStorage.Shared.LobbyPracticeReceipt)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local practiceSignText = CoreLocalization.text(localeId, "PRACTICE_BOOST")
local tracked = {}
local touch = UserInputService.TouchEnabled
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local gui = Instance.new("ScreenGui")
gui.Name = "LobbyPracticeFeedback"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0.5)
label.Position = UDim2.fromScale(0.5, 0.72)
label.Size = UDim2.fromOffset(250, 44)
label.BackgroundColor3 = UITheme.Colors.Panel
label.BackgroundTransparency = 1
label.BorderSizePixel = 0
label.Font = Enum.Font.GothamBlack
label.Text = CoreLocalization.text(localeId, "PRACTICE_BOOST_APPLIED")
label.TextColor3 = UITheme.Colors.Cyan
label.TextScaled = true
label.TextTransparency = 1
label.Visible = false
label.Parent = gui
UITheme.addCorner(label, UITheme.Corners.Pill)
local labelStroke = UITheme.addStroke(label, UITheme.Colors.Cyan, 1.3, 1)

local scale = Instance.new("UIScale")
scale.Scale = 0.82
scale.Parent = label

local token = 0
local activeTweens = {}

local function cancelTweens()
    for _, tween in ipairs(activeTweens) do
        tween:Cancel()
    end
    table.clear(activeTweens)
end

local function playTween(target, info, values)
    local tween = TweenService:Create(target, info, values)
    activeTweens[#activeTweens + 1] = tween
    tween:Play()
end

local function tier()
    return VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touch)
end

local function showFeedback(color)
    token += 1
    local current = token

    -- A second boost can arrive while the previous entry/exit animations
    -- are still running. Cancel old owners before writing fresh UI state.
    cancelTweens()
    label.TextColor3 = color
    labelStroke.Color = color
    label.Visible = true
    label.TextTransparency = 1
    label.BackgroundTransparency = 1
    labelStroke.Transparency = 1
    scale.Scale = 0.82

    -- ReduceMotion keeps the success message readable without any pop,
    -- scaling, slide or opacity tween (the only timer hides a static label).
    if player:GetAttribute("ReduceMotion") == true then
        scale.Scale = 1
        label.TextTransparency = 0
        label.BackgroundTransparency = 0.12
        labelStroke.Transparency = 0.24
        task.delay(0.65, function()
            if current == token then label.Visible = false end
        end)
        return
    end

    playTween(label, TweenInfo.new(0.12), {
        TextTransparency = 0,
        BackgroundTransparency = 0.12,
    })
    playTween(labelStroke, TweenInfo.new(0.12), {Transparency = 0.24})
    playTween(
        scale,
        TweenInfo.new(0.20, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        {Scale = 1}
    )

    task.delay(0.65, function()
        if current ~= token then
            return
        end

        playTween(label, TweenInfo.new(0.16), {
            TextTransparency = 1,
            BackgroundTransparency = 1,
        })
        playTween(labelStroke, TweenInfo.new(0.16), {Transparency = 1})
        playTween(scale, TweenInfo.new(0.16), {Scale = 0.92})

        task.wait(0.18)
        if current == token then
            label.Visible = false
        end
    end)
end

local function remove(pad)
    local bundle = tracked[pad]
    if not bundle then
        return
    end
    tracked[pad] = nil

    PracticeVisualKit.destroy(bundle)
end

local function refreshBundle(pad, bundle)
    local quality = tier()
    bundle.emitter.Rate = 0 -- contact only; the fixed chevron already marks each idle pad
    bundle.highlight.FillTransparency = quality.Name == "Low" and 1 or 0.90
    bundle.highlight.OutlineTransparency = quality.Name == "Low" and 0.45 or 0.18

    -- Rebuild only when the graphics tier changes. Static, cosmetic
    -- chevrons live under the audited and LOD-managed local pad folder.
    if bundle.glyphTier ~= quality.Name then
        if bundle.glyphConnection then
            bundle.glyphConnection:Disconnect()
            bundle.glyphConnection = nil
        end
        if bundle.glyph then bundle.glyph:Destroy() end
        bundle.glyph = PracticeGlyphKit.build(
            bundle.folder, pad, quality.Name, Config.LobbyCenter
        )
        if bundle.glyph then
            bundle.glyphConnection = PracticeGlyphKit.follow(bundle.glyph, pad)
        end
        bundle.glyphTier = quality.Name
    end

    local light = pad:FindFirstChild("PracticePadLight")
    if light and light:IsA("PointLight") then
        light.Enabled = quality.Name ~= "Low"
        light.Brightness = 0.50 + 0.18 * quality.Scale
    end
end

local function attach(pad)
    if tracked[pad]
        or not pad:IsA("BasePart")
        or pad:GetAttribute("LobbyPracticePad") ~= true
    then
        return
    end

    local bundle = PracticeVisualKit.create(pad)
    if not bundle then return end
    tracked[pad] = bundle
    refreshBundle(pad, bundle)
    -- A streamed-in pad's BillboardGui or TextLabel can replicate later
    -- than its LobbyPracticePad attribute. Keep its label localized.
    bundle.labelConnection = pad.DescendantAdded:Connect(function(descendant)
        if descendant.Name == "PracticeLabel"
            or descendant:IsA("TextLabel") then
            PracticeVisualKit.localizePadLabel(pad, practiceSignText)
        end
    end)
    PracticeVisualKit.localizePadLabel(pad, practiceSignText)
end

-- A pad can arrive via StreamingEnabled before its attributes. Observe
-- the marker independently of arrival order and release the subscription
-- when the pad streams out or the lobby is regenerated.
local padObservers = PracticePadRegistry.new(attach, remove)
PracticePadRegistry.observeLobby(workspace, padObservers)

local function refreshAll()
    for pad, bundle in pairs(tracked) do
        if pad.Parent then
            refreshBundle(pad, bundle)
        else
            remove(pad)
        end
    end
end

player:GetAttributeChangedSignal("VfxQualityTier"):Connect(refreshAll)
player:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    refreshAll()
    -- If accessibility is enabled mid-animation, stop every current
    -- tween immediately and replace it with a stationary confirmation.
    if player:GetAttribute("ReduceMotion") == true and label.Visible then
        showFeedback(label.TextColor3)
    end
end)

-- Refreshing no longer recreates particle attachments or effects.
-- Existing tracked pads stay stable across graphics/accessibility changes.

local accept = PracticeReceipt.observer()
local earliest = workspace:GetServerTimeNow()
local function hideFeedback()
    token += 1
    cancelTweens()
    label.Visible = false
end

player.CharacterRemoving:Connect(function()
    earliest = math.huge
    hideFeedback()
end)
player.CharacterAdded:Connect(function()
    earliest = workspace:GetServerTimeNow()
    hideFeedback()
end)
stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    if state.phase == "ready" or state.phase == "result"
        or (label.Visible and not PracticeReceipt.liveLobby(player, workspace)) then
        hideFeedback()
    end
end))

player:GetAttributeChangedSignal("LobbyPracticeReceipt"):Connect(function()
    local slot = accept(player:GetAttribute("LobbyPracticeReceipt"),
        workspace:GetServerTimeNow(), earliest)
    local lobby = slot and PracticeReceipt.liveLobby(player, workspace)
    if not lobby then return end
    local activities = lobby:FindFirstChild("Activities")
    local pad = activities and activities:FindFirstChild("PracticeBoostPad" .. slot)
    local bundle = pad and tracked[pad]
    local color = bundle and pad.Color:Lerp(Color3.new(1, 1, 1), 0.22) or UITheme.Colors.Cyan
    showFeedback(color)
    if bundle and player:GetAttribute("ReduceMotion") ~= true then
        bundle.emitter:Emit(VfxQuality.particleCount(tier().Name, touch and 8 or 16, 3))
    end
end)
