local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local AudioMixRules = require(ReplicatedStorage.Shared.AudioMixRules)
local SurfaceAudioRules = require(ReplicatedStorage.Shared.SurfaceAudioRules)

local HazardAudioFocus = require(ReplicatedStorage.Shared.HazardAudioFocus)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)

local player = Players.LocalPlayer
local rigSignals = {}
local rootSignals = {}
local floorConnection
local boundSounds = {}
local activeCharacter, activeRoot, activeHumanoid
local currentProfile = SurfaceAudioRules.profile(nil)

-- Preserve Roblox's timing and per-sound impact strength. Footsteps and
-- landings alone yield to a personal warning; other avatar cues do not.
local characterBus = Instance.new("SoundGroup")
characterBus.Name = "ChaosLocalCharacter"
local surfaceBus = Instance.new("SoundGroup")
surfaceBus.Name = "ChaosLocalSurface"
local phase, roundNumber = "waiting", nil
local lastSurfaceGain, surfaceTween
local function updateGain(immediate)
    local _, effectsGain = AudioMixRules.gains(
        player:GetAttribute("AudioMuted"), nil, player:GetAttribute("EffectsVolume"))
    if characterBus.Volume ~= effectsGain then characterBus.Volume = effectsGain end
    local kind, _, stamp = HazardAudioFocus.current()
    local focus = kind ~= nil and roundNumber ~= nil and stamp == roundNumber
        and player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
    local _, _, duck = AudioMixRules.hazardFocus(phase, focus, effectsGain)
    local goal = effectsGain * duck
    if goal == lastSurfaceGain and not immediate then return end
    lastSurfaceGain = goal
    if surfaceTween then surfaceTween:Cancel(); surfaceTween = nil end
    if immediate or effectsGain == 0 then
        surfaceBus.Volume = goal
    else
        surfaceTween = TweenService:Create(surfaceBus, TweenInfo.new(duck < 1 and 0.075 or 0.20),
            {Volume = goal})
        surfaceTween:Play()
    end
end
updateGain(true)
characterBus.Parent, surfaceBus.Parent = SoundService, SoundService
for _, name in ipairs({"AudioMuted", "EffectsVolume"}) do
    player:GetAttributeChangedSignal(name):Connect(function() updateGain(true) end)
end
for _, name in ipairs({"RoundParticipant", "RoundEliminated"}) do
    player:GetAttributeChangedSignal(name):Connect(function() updateGain(false) end)
end
HazardAudioFocus.Changed:Connect(function() updateGain(false) end)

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

local function disconnectSignals(signals)
    for _, connection in ipairs(signals) do connection:Disconnect() end
    table.clear(signals)
end

local function releaseSound(sound, entry)
    if sound.SoundGroup == entry.bus then sound.SoundGroup = entry.previousGroup end
    if entry.eq then entry.eq:Destroy() end
    if entry.reverb then entry.reverb:Destroy() end
    boundSounds[sound] = nil
end

local function bindEffects(sound, entry)
    local eq = Instance.new("EqualizerSoundEffect")
    eq.Name = "ChaosSurfaceEQ"
    eq.Parent = sound
    local reverb = Instance.new("ReverbSoundEffect")
    reverb.Name = "ChaosSurfaceReverb"
    reverb.DryLevel = 0
    reverb.Density = 0.54
    reverb.Diffusion = 0.72
    reverb.Parent = sound
    entry.eq, entry.reverb = eq, reverb
end

local function applyProfile(sound, entry, profile)
    local eq, reverb = entry.eq, entry.reverb
    if not eq or not reverb or entry.profile == profile then return end
    -- A landing has more body and a slightly clearer tail than the
    -- running loop. Keep both grounded in the actual contact material.
    local landing = sound.Name == "Landing"
    eq.LowGain = profile.Low + (landing and 1.4 or 0)
    eq.MidGain = profile.Mid
    eq.HighGain = profile.High - (landing and 0.8 or 0)
    reverb.WetLevel = profile.Wet + (landing and 2 or 0)
    reverb.DecayTime = profile.Decay
    entry.profile = profile
end

local function setProfile(profile)
    if currentProfile == profile then return end
    currentProfile = profile
    for sound, entry in pairs(boundSounds) do
        applyProfile(sound, entry, currentProfile)
    end
end

local function unbindRoot()
    disconnectSignals(rootSignals)
    for sound, entry in pairs(boundSounds) do releaseSound(sound, entry) end
    activeRoot = nil
end

local function unbindHumanoid()
    if floorConnection then floorConnection:Disconnect(); floorConnection = nil end
    activeHumanoid = nil
    setProfile(SurfaceAudioRules.profile(nil))
end

local function refreshRig(character)
    if activeCharacter ~= character or player.Character ~= character then return end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid ~= activeHumanoid then
        unbindHumanoid()
        activeHumanoid = humanoid
        if humanoid then
            local function refreshSurface()
                if activeCharacter ~= character or player.Character ~= character
                    or activeHumanoid ~= humanoid or humanoid.Parent ~= character then return end
                local material = humanoid.FloorMaterial
                -- Retain the last real surface during flight.
                if material ~= Enum.Material.Air then
                    setProfile(SurfaceAudioRules.profile(material))
                end
            end
            floorConnection = humanoid:GetPropertyChangedSignal("FloorMaterial"):Connect(refreshSurface)
            refreshSurface()
        end
    end

    local root = character:FindFirstChild("HumanoidRootPart")
    if root and not root:IsA("BasePart") then root = nil end
    if root == activeRoot then return end
    unbindRoot()
    activeRoot = root
    if not root then return end

    local function ownsRoot()
        return activeRoot == root and activeCharacter == character
            and player.Character == character and root.Parent == character
    end
    local function maybeBindSound(sound)
        if not ownsRoot() or sound.Parent ~= root or not sound:IsA("Sound")
            or not CHARACTER_SOUND_NAMES[sound.Name] or boundSounds[sound] then return end
        local surface = SURFACE_SOUND_NAMES[sound.Name] == true
        local entry = {previousGroup = sound.SoundGroup, bus = surface and surfaceBus or characterBus}
        boundSounds[sound] = entry
        sound.SoundGroup = entry.bus
        if surface then
            bindEffects(sound, entry)
            applyProfile(sound, entry, currentProfile)
        end
    end
    table.insert(rootSignals, root.ChildAdded:Connect(maybeBindSound))
    table.insert(rootSignals, root.ChildRemoved:Connect(function(sound)
        local entry = boundSounds[sound]
        if ownsRoot() and entry and sound.Parent ~= root then releaseSound(sound, entry) end
    end))
    for _, child in ipairs(root:GetChildren()) do maybeBindSound(child) end
end

local function unbindCharacter()
    activeCharacter = nil
    disconnectSignals(rigSignals)
    unbindRoot()
    unbindHumanoid()
end

local function bindCharacter(character)
    if player.Character ~= character or activeCharacter == character then return end
    unbindCharacter()
    activeCharacter = character

    -- Listen rather than waiting five seconds: late-assembled rigs and
    -- replaced roots rejoin the mix; old callbacks cannot touch them.
    local function onRigPartChanged(child)
        if child.Name == "HumanoidRootPart" or child:IsA("Humanoid") then
            refreshRig(character)
        end
    end
    table.insert(rigSignals, character.ChildAdded:Connect(onRigPartChanged))
    table.insert(rigSignals, character.ChildRemoved:Connect(onRigPartChanged))
    refreshRig(character)
end

player.CharacterAdded:Connect(bindCharacter)
player.CharacterRemoving:Connect(function(character)
    if activeCharacter == character then unbindCharacter() end
end)
if player.Character then bindCharacter(player.Character) end

ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState").OnClientEvent:Connect(
    RoundSnapshotOrder.observer(function(state)
        if phase == state.phase and roundNumber == state.roundNumber then return end
        phase, roundNumber = state.phase, state.roundNumber
        updateGain(false)
    end)
)
