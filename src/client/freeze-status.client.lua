local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local FrozenArmorKit = require(script.Parent.FrozenArmorKit)

local player = Players.LocalPlayer

local tint = Lighting:FindFirstChild("FreezeStatusTint")
if tint and not tint:IsA("ColorCorrectionEffect") then
    tint:Destroy()
    tint = nil
end
if not tint then
    tint = Instance.new("ColorCorrectionEffect")
end
tint.Name = "FreezeStatusTint"
tint.Enabled = false
tint.Brightness = 0
tint.Contrast = 0
tint.Saturation = 0
tint.TintColor = Color3.new(1, 1, 1)
tint.Parent = Lighting

local activeHighlight = nil
local humanoidConnection = nil
local deathConnection = nil
local frozenCharacter = nil
local characterToken = 0
local boundCharacter = nil
local tintTween = nil
local activeArmor = {}

local function clearArmor()
    FrozenArmorKit.clear(activeArmor)
    activeArmor = {}
end

local function clearHighlight()
    if activeHighlight and activeHighlight.Parent then
        activeHighlight:Destroy()
    end
    activeHighlight = nil
end

local function applyFrozenVisual(character, frozen)
    clearHighlight()
    clearArmor()

    if frozen and character and character.Parent then
        local highlight = Instance.new("Highlight")
        highlight.Name = "LocalFreezeStatusHighlight"
        highlight.Adornee = character
        highlight.DepthMode = Enum.HighlightDepthMode.Occluded
        highlight.FillColor = Color3.fromRGB(145, 220, 255)
        highlight.OutlineColor = Color3.fromRGB(205, 245, 255)
        highlight.FillTransparency = 0.84
        highlight.OutlineTransparency = 0.22
        highlight.Parent = character
        activeHighlight = highlight
        -- Never allocate crystal pieces outside a frozen local avatar.
        -- R6 and R15 use the same torso-relative non-colliding recipe.
        local tier = VfxQuality.get(player:GetAttribute("VfxQualityTier"))
        activeArmor = FrozenArmorKit.build(
            character, tier.Name, player:GetAttribute("ReduceMotion") == true
        )
    end

    if tintTween then
        local previous = tintTween
        tintTween = nil
        previous:Cancel()
    end

    local reduced = player:GetAttribute("ReduceMotion") == true
    if reduced or (not frozen and not tint.Enabled) then
        -- Keep the armor and status card, with no full-screen pass.
        tint.Enabled = false
        tint.TintColor = Color3.new(1, 1, 1)
        tint.Saturation, tint.Contrast, tint.Brightness = 0, 0, 0
    else
        local properties = if frozen then {
            TintColor = Color3.fromRGB(232, 246, 255),
            Saturation = -0.045,
            Contrast = 0.015,
            Brightness = 0,
        } else {
            TintColor = Color3.new(1, 1, 1),
            Saturation = 0,
            Contrast = 0,
            Brightness = 0,
        }
        local tween = TweenService:Create(tint,
            TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
        tintTween = tween
        tween.Completed:Once(function(playbackState)
            if tintTween ~= tween then return end
            tintTween = nil
            if not frozen and playbackState == Enum.PlaybackState.Completed then
                tint.Enabled = false
            end
        end)
        tint.Enabled = true
        tween:Play()
    end
    frozenCharacter = frozen and character or nil
end

local function disconnectHumanoid()
    if humanoidConnection then humanoidConnection:Disconnect() end
    if deathConnection then deathConnection:Disconnect() end
    humanoidConnection, deathConnection = nil, nil
end

local function bindCharacter(character)
    if character ~= player.Character then return end
    characterToken += 1
    local token = characterToken
    boundCharacter = character

    disconnectHumanoid()
    applyFrozenVisual(nil, false)

    local humanoid = character:FindFirstChildOfClass("Humanoid")
        or character:WaitForChild("Humanoid", 5)
    if token ~= characterToken or character ~= player.Character
        or not humanoid or not humanoid:IsA("Humanoid") then
        return
    end

    local function refresh()
        if token ~= characterToken then
            return
        end
        local frozen = humanoid.Health > 0 and humanoid:GetAttribute("ChaosFrozen") == true
        if frozen ~= (frozenCharacter == character) then
            applyFrozenVisual(character, frozen)
        end
    end

    deathConnection = humanoid.Died:Connect(refresh)
    humanoidConnection = humanoid:GetAttributeChangedSignal("ChaosFrozen"):Connect(refresh)
    refresh()
end

local function refreshArmorQuality()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if character == frozenCharacter and humanoid and humanoid.Health > 0
        and humanoid:GetAttribute("ChaosFrozen") == true then
        -- Retain the current tint/highlight and rebuild only the tiered
        -- crystal geometry, rather than restarting the freeze feedback tween.
        clearArmor()
        local tier = VfxQuality.get(player:GetAttribute("VfxQualityTier"))
        activeArmor = FrozenArmorKit.build(
            character, tier.Name, player:GetAttribute("ReduceMotion") == true
        )
    end
end

player:GetAttributeChangedSignal("VfxQualityTier"):Connect(refreshArmorQuality)
player:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    if frozenCharacter then
        applyFrozenVisual(frozenCharacter, true)
    elseif player:GetAttribute("ReduceMotion") == true then
        applyFrozenVisual(nil, false)
    end
end)

player.CharacterAdded:Connect(bindCharacter)
player.CharacterRemoving:Connect(function(character)
    if character == boundCharacter then
        boundCharacter = nil
        characterToken += 1
        disconnectHumanoid()
        applyFrozenVisual(nil, false)
    end
end)

if player.Character then
    task.defer(bindCharacter, player.Character)
end
