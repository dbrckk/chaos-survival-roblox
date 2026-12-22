local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local AudioMixRules = require(ReplicatedStorage.Shared.AudioMixRules)
local SurfaceAudioRules = require(ReplicatedStorage.Shared.SurfaceAudioRules)

local player = Players.LocalPlayer
local floorConnection = nil
local childAddedConnection = nil
local childRemovedConnection = nil
local boundSounds = {}
local activeCharacter = nil
local bindingSerial = 0

-- Roblox owns individual volumes (for example landing impact strength).
-- Apply preferences after those volumes, without overwriting the native mix.
local characterBus = Instance.new("SoundGroup")
characterBus.Name = "ChaosLocalCharacter"
local function updateGain()
    local _, effectsGain = AudioMixRules.gains(
        player:GetAttribute("AudioMuted"), nil, player:GetAttribute("EffectsVolume"))
    characterBus.Volume = effectsGain
end
updateGain()
characterBus.Parent = SoundService
player:GetAttributeChangedSignal("AudioMuted"):Connect(updateGain)
player:GetAttributeChangedSignal("EffectsVolume"):Connect(updateGain)

local SURFACE_SOUND_NAMES = {
    Running = true,
    Landing = true,
}

local CHARACTER_SOUND_NAMES = {
    Running = true,
    Landing = true,
    Jumping = true,
    FreeFalling = true,
    Climbing = true,
    Swimming = true,
    Splash = true,
    Died = true,
    GettingUp = true,
}

local function disconnect()
    if floorConnection then
        floorConnection:Disconnect()
        floorConnection = nil
    end
    if childAddedConnection then
        childAddedConnection:Disconnect()
        childAddedConnection = nil
    end
    if childRemovedConnection then
        childRemovedConnection:Disconnect()
        childRemovedConnection = nil
    end
    for sound, entry in pairs(boundSounds) do
        if sound.Parent and sound.SoundGroup == characterBus then
            sound.SoundGroup = entry.previousGroup
        end
    end
    table.clear(boundSounds)
end

local function ensureEffects(sound)
    local eq = sound:FindFirstChild("ChaosSurfaceEQ")
    if not eq then
        eq = Instance.new("EqualizerSoundEffect")
        eq.Name = "ChaosSurfaceEQ"
        eq.Parent = sound
    end

    local reverb = sound:FindFirstChild("ChaosSurfaceReverb")
    if not reverb then
        reverb = Instance.new("ReverbSoundEffect")
        reverb.Name = "ChaosSurfaceReverb"
        reverb.DryLevel = 0
        reverb.Density = 0.54
        reverb.Diffusion = 0.72
        reverb.Parent = sound
    end

    return eq, reverb
end

local function applyProfile(sound, entry, profile)
    if not SURFACE_SOUND_NAMES[sound.Name] or entry.profile == profile then return end
    local eq, reverb = ensureEffects(sound)
    eq.LowGain = profile.Low
    eq.MidGain = profile.Mid
    eq.HighGain = profile.High
    reverb.WetLevel = profile.Wet
    reverb.DecayTime = profile.Decay
    entry.profile = profile
end

local function bindCharacter(character)
    if player.Character ~= character or activeCharacter == character then return end
    bindingSerial += 1
    local serial = bindingSerial
    activeCharacter = character
    disconnect()

    local humanoid = character:WaitForChild("Humanoid", 5)
    local root = character:WaitForChild("HumanoidRootPart", 5)
    if serial ~= bindingSerial or player.Character ~= character then return end
    if not humanoid or not root then return end

    local profile = SurfaceAudioRules.profile(humanoid.FloorMaterial)
    local function refreshSurface()
        local material = humanoid.FloorMaterial
        -- FloorMaterial becomes Air between contacts. Don't retune the
        -- tail of the preceding landing or running sound during the jump.
        if material == Enum.Material.Air then return end
        local nextProfile = SurfaceAudioRules.profile(material)
        if profile == nextProfile then return end
        profile = nextProfile
        for sound, entry in pairs(boundSounds) do
            applyProfile(sound, entry, profile)
        end
    end

    local function maybeBindSound(child)
        if not child:IsA("Sound") or not CHARACTER_SOUND_NAMES[child.Name]
            or boundSounds[child] then return end
        local entry = {previousGroup = child.SoundGroup}
        boundSounds[child] = entry
        child.SoundGroup = characterBus
        applyProfile(child, entry, profile)
    end

    childAddedConnection = root.ChildAdded:Connect(maybeBindSound)
    childRemovedConnection = root.ChildRemoved:Connect(function(child)
        local entry = boundSounds[child]
        if entry then
            if child.SoundGroup == characterBus then
                child.SoundGroup = entry.previousGroup
            end
            boundSounds[child] = nil
        end
    end)
    floorConnection = humanoid:GetPropertyChangedSignal("FloorMaterial"):Connect(refreshSurface)
    for _, child in ipairs(root:GetChildren()) do
        maybeBindSound(child)
    end
end

player.CharacterAdded:Connect(bindCharacter)
player.CharacterRemoving:Connect(function(character)
    if activeCharacter ~= character then return end
    bindingSerial += 1
    activeCharacter = nil
    disconnect()
end)

if player.Character then
    task.spawn(bindCharacter, player.Character)
end
