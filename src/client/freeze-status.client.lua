local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local FrozenArmorKit = require(script.Parent.FrozenArmorKit)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)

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

local phase = "waiting"
local character, humanoid, torso
local characterConnections, humanoidConnections = {}, {}
local torsoConnection, subjectConnection
local highlight, tintTween
local tintWanted = false
local armorTorso, armorCount
local pieces = {}

local function disconnectAll(connections)
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
end

local function clearArmor()
    FrozenArmorKit.clear(pieces)
    pieces = {}
    armorTorso, armorCount = nil, nil
end

local function setTint(wanted, immediate)
    if tintWanted == wanted and not immediate then return end
    tintWanted = wanted
    if tintTween then
        local previous = tintTween
        tintTween = nil
        previous:Cancel()
    end
    local properties = if wanted then {
        TintColor = Color3.fromRGB(232, 246, 255),
        Saturation = -0.045,
        Contrast = 0.015,
    } else {
        TintColor = Color3.new(1, 1, 1),
        Saturation = 0,
        Contrast = 0,
    }
    if immediate then
        tint.Enabled = false
        tint.TintColor = properties.TintColor
        tint.Saturation, tint.Contrast = properties.Saturation, properties.Contrast
        return
    end
    local tween = TweenService:Create(tint,
        TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
    tintTween = tween
    tween.Completed:Once(function(playbackState)
        if tintTween ~= tween then return end
        tintTween = nil
        if not wanted and playbackState == Enum.PlaybackState.Completed then tint.Enabled = false end
    end)
    tint.Enabled = true
    tween:Play()
end

local function refresh()
    local live = phase == "round" and character and character == player.Character
        and character:IsDescendantOf(workspace) and humanoid and humanoid.Parent == character
        and humanoid.Health > 0 and player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
    local frozen = live and humanoid:GetAttribute("ChaosFrozen") == true
    if frozen and not highlight then
        highlight = Instance.new("Highlight")
        highlight.Name = "LocalFreezeStatusHighlight"
        highlight.Adornee = character
        highlight.DepthMode = Enum.HighlightDepthMode.Occluded
        highlight.FillColor = Color3.fromRGB(145, 220, 255)
        highlight.OutlineColor = Color3.fromRGB(205, 245, 255)
        highlight.FillTransparency = 0.86
        highlight.OutlineTransparency = 0.22
        highlight.Parent = character
    elseif not frozen and highlight then
        highlight:Destroy()
        highlight = nil
    end

    local reduced = player:GetAttribute("ReduceMotion") == true
    local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled)
    local constrained = (tonumber(player:GetAttribute("OptionalVfxPressure")) or 0) >= 1
    if frozen and torso and torso.Parent == character then
        local simplified = reduced or constrained
        local count = FrozenArmorKit.count(tier.Name, simplified)
        if armorTorso ~= torso or armorCount ~= count then
            clearArmor()
            armorTorso, armorCount = torso, count
            pieces = FrozenArmorKit.build(character, tier.Name, simplified)
        end
    elseif armorTorso then
        clearArmor()
    end

    local camera = workspace.CurrentCamera
    local subject = camera and camera.CameraSubject
    local ownView = live and subject
        and (subject == humanoid or subject:IsDescendantOf(character))
    -- Normal thaw can fade. A camera switch, elimination, mode change or
    -- performance downgrade clears the tint immediately, not 140 ms later.
    local allowTint = ownView and not reduced and not constrained and tier.Name ~= "Low"
    setTint(frozen == true and allowTint == true, not allowTint and (tint.Enabled or tintWanted))
end

local function bindRig()
    local nextHuman = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid ~= nextHuman then
        disconnectAll(humanoidConnections)
        humanoid = nextHuman
        if humanoid then
            table.insert(humanoidConnections, humanoid.Died:Connect(refresh))
            table.insert(humanoidConnections,
                humanoid:GetAttributeChangedSignal("ChaosFrozen"):Connect(refresh))
        end
    end
    local nextTorso = FrozenArmorKit.torso(character)
    if torso ~= nextTorso then
        if torsoConnection then torsoConnection:Disconnect() end
        torso, torsoConnection = nextTorso, nil
        if torso then
            torsoConnection = torso:GetPropertyChangedSignal("Size"):Connect(function()
                clearArmor()
                refresh()
            end)
        end
    end
    refresh()
end

local function bindCharacter(nextCharacter)
    if character == nextCharacter then return end
    disconnectAll(characterConnections)
    character = nil
    bindRig() -- release the old armor/tint and listeners before owning a new rig
    character = nextCharacter
    if character then
        local function rigChildChanged(child)
            if child:IsA("Humanoid") or child.Name == "UpperTorso" or child.Name == "Torso" then
                bindRig()
            end
        end
        table.insert(characterConnections, character.ChildAdded:Connect(rigChildChanged))
        table.insert(characterConnections, character.ChildRemoved:Connect(rigChildChanged))
        table.insert(characterConnections, character.AncestryChanged:Connect(refresh))
    end
    bindRig()
end

local function bindCamera()
    if subjectConnection then subjectConnection:Disconnect() end
    local camera = workspace.CurrentCamera
    subjectConnection = camera and camera:GetPropertyChangedSignal("CameraSubject"):Connect(refresh)
    refresh()
end

for _, key in ipairs({"RoundParticipant", "RoundEliminated", "VfxQualityTier",
    "ReduceMotion", "OptionalVfxPressure"}) do
    player:GetAttributeChangedSignal(key):Connect(refresh)
end

local roundState = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
roundState.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    phase = state.phase
    refresh()
end))
player.CharacterAdded:Connect(bindCharacter)
player.CharacterRemoving:Connect(function(removed)
    if removed == character then bindCharacter(nil) end
end)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCharacter(player.Character)
bindCamera()
