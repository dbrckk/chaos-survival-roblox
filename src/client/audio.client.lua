local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local AudioConfig = require(ReplicatedStorage.Shared.AudioConfig)
local AudioMixRules = require(ReplicatedStorage.Shared.AudioMixRules)
local HazardAudioFocus = require(ReplicatedStorage.Shared.HazardAudioFocus)
local GroundContactRules = require(ReplicatedStorage.Shared.GroundContactRules)
local ImpactAudioRules = require(ReplicatedStorage.Shared.ImpactAudioRules)
local ImpactSetpieceRules = require(ReplicatedStorage.Shared.ImpactSetpieceRules)
local NearMissVisualRules = require(ReplicatedStorage.Shared.NearMissVisualRules)
local FirstTimeExperience = require(ReplicatedStorage.Shared.FirstTimeExperience)
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local stateEvent = remotes:WaitForChild("RoundState")
local feedbackEvent = remotes:WaitForChild("RoundFeedback")
local dailyRewardEvent = remotes:WaitForChild("DailyReward")
local questEvent = remotes:WaitForChild("QuestUpdate")
local achievementEvent = remotes:WaitForChild("AchievementState")
local cosmeticStateEvent = remotes:WaitForChild("CosmeticState")
local chaosShardCollectedEvent = remotes:WaitForChild("ChaosShardCollected")
local hazardNearMissEvent = remotes:WaitForChild("HazardNearMiss")
local hazardImpactFeedbackEvent = remotes:WaitForChild("HazardImpactFeedback")
local ArenaMechanicReceipt = require(ReplicatedStorage.Shared.ArenaMechanicReceipt)
local mechanicFeedbackEvent = remotes:WaitForChild("ArenaMechanicFeedback")

local playerGui = player:WaitForChild("PlayerGui")
local boundButtons = setmetatable({}, {__mode = "k"})

local musicGroup = SoundService:FindFirstChild("ChaosMusic") or Instance.new("SoundGroup")
musicGroup.Name = "ChaosMusic"
musicGroup.Volume = 1
musicGroup.Parent = SoundService

local sfxGroup = SoundService:FindFirstChild("ChaosSFX") or Instance.new("SoundGroup")
sfxGroup.Name = "ChaosSFX"
sfxGroup.Volume = 1
sfxGroup.Parent = SoundService

local uiGroup = SoundService:FindFirstChild("ChaosUI") or Instance.new("SoundGroup")
uiGroup.Name = "ChaosUI"
uiGroup.Volume = 1
uiGroup.Parent = SoundService

local hazardGroup = SoundService:FindFirstChild("ChaosHazard") or Instance.new("SoundGroup")
hazardGroup.Name = "ChaosHazard"
hazardGroup.Volume = 1
hazardGroup.Parent = SoundService

local hazardBedGroup = SoundService:FindFirstChild("ChaosHazardBed") or Instance.new("SoundGroup")
hazardBedGroup.Name = "ChaosHazardBed"
hazardBedGroup.Volume = 1
hazardBedGroup.Parent = SoundService

local rewardGroup = SoundService:FindFirstChild("ChaosReward") or Instance.new("SoundGroup")
rewardGroup.Name = "ChaosReward"
rewardGroup.Volume = 1
rewardGroup.Parent = SoundService

local musicEq = musicGroup:FindFirstChild("ChaosMusicEQ") or Instance.new("EqualizerSoundEffect")
musicEq.Name = "ChaosMusicEQ"
musicEq.LowGain = 0
musicEq.MidGain = 0
musicEq.HighGain = 0
musicEq.Parent = musicGroup

local sfxEq = sfxGroup:FindFirstChild("ChaosSFXEQ") or Instance.new("EqualizerSoundEffect")
sfxEq.Name = "ChaosSFXEQ"
sfxEq.LowGain = 0
sfxEq.MidGain = 0
sfxEq.HighGain = 0
sfxEq.Parent = sfxGroup

local function applySoundTreatment(sound, name)
    local treatment = AudioConfig.Treatment and AudioConfig.Treatment[name]
    if type(treatment) ~= "table" then
        return
    end

    local eq = treatment.EQ
    if type(eq) == "table" then
        local effect = Instance.new("EqualizerSoundEffect")
        effect.Name = "CueEQ"
        effect.LowGain = math.clamp(tonumber(eq.Low) or 0, -20, 10)
        effect.MidGain = math.clamp(tonumber(eq.Mid) or 0, -20, 10)
        effect.HighGain = math.clamp(tonumber(eq.High) or 0, -20, 10)
        effect.Parent = sound
    end

    local reverb = treatment.Reverb
    if type(reverb) == "table" then
        local effect = Instance.new("ReverbSoundEffect")
        effect.Name = "CueReverb"
        effect.WetLevel = math.clamp(tonumber(reverb.Wet) or -24, -80, 10)
        effect.DryLevel = math.clamp(tonumber(reverb.Dry) or 0, -80, 10)
        effect.DecayTime = math.clamp(tonumber(reverb.Decay) or 0.5, 0.1, 20)
        effect.Density = math.clamp(tonumber(reverb.Density) or 0.7, 0, 1)
        effect.Diffusion = math.clamp(tonumber(reverb.Diffusion) or 0.8, 0, 1)
        effect.Parent = sound
    end
end

local function makeSound(name, definition, group)
    local sound = Instance.new("Sound")
    sound.Name = name
    sound.SoundId = definition.SoundId
    sound.Volume = definition.Volume or 0.3
    sound.PlaybackSpeed = definition.PlaybackSpeed or 1
    sound.Looped = definition.Looped == true
    sound.SoundGroup = group
    applySoundTreatment(sound, name)
    sound.Parent = SoundService
    return sound
end

local UI_SOUNDS = {
    UISelect = true,
    Vote = true,
    Countdown = true,
    Ready = true,
}
local REWARD_SOUNDS = {
    Reward = true,
    ShardCollect = true,
    GoldenShard = true,
    LevelUp = true,
    Survived = true,
    MasterRound = true,
    FlowCombo = true,
    LastSurvivor = true,
}
local HAZARD_SOUNDS = {
    DoubleChaos = true,
    Eliminated = true,
    Hit = true,
    JumpShock = true,
    JumpSignal = true,
    BombSignal = true,
    MeteorSignal = true,
    SweepSignal = true,
    FreezeSignal = true,
    Meteor = true,
    Bombs = true,
    Wind = true,
    LowGravity = true,
    Lava = true,
    PlatformWarning = true,
    Tornado = true,
    Freeze = true,
    Speed = true,
    MobilityPad = true,
    Overdrive = true,
    FinalRush = true,
    Darkness = true,
    Shrink = true,
    RoundStart = true,
}

local function soundGroupFor(name)
    if UI_SOUNDS[name] then
        return uiGroup
    elseif REWARD_SOUNDS[name] then
        return rewardGroup
    elseif HAZARD_SOUNDS[name] then
        return hazardGroup
    end
    return sfxGroup
end

local sfx = {}
local basePlaybackSpeeds = {}
local baseVolumes = {}
for name, definition in pairs(AudioConfig.Sfx) do
    sfx[name] = makeSound(name, definition, definition.Looped and hazardBedGroup or soundGroupFor(name))
    basePlaybackSpeeds[name] = definition.PlaybackSpeed or 1
    baseVolumes[name] = definition.Volume or 0.3
end

local lobbyMusic = makeSound("LobbyMusic", AudioConfig.Music.Lobby, musicGroup)
musicGroup.Volume = AudioMixRules.gains(player:GetAttribute("AudioMuted"),
    player:GetAttribute("MusicVolume"), player:GetAttribute("EffectsVolume"))
lobbyMusic:Play()

local activeLoopName = nil
local loopVolumeTweens = {}
local lastPhase = nil
local lastCountdown = nil
local lastReadyCountdown = nil
local lastLevel = player:GetAttribute("Level") or 1
local lastSurvivorCuePlayed = false
local currentIntensity = 1
local lastOverdrive = false
local lastFinalRush = false
-- Invalidate delayed round-only cues on a new phase or round. The sound
-- assets and their normal one-shot lifetimes are unchanged.
local roundCueEpoch = 0
local lastRoundCueNumber = nil

local ARENA_AUDIO = {
    Classic = {Pitch = 1.000, Low = 0.0, Mid = 0.2, High = 0.4},
    Towers = {Pitch = 0.988, Low = 0.8, Mid = -0.4, High = 1.0},
    Crossroads = {Pitch = 1.012, Low = -0.8, Mid = 1.1, High = 0.6},
    Orbital = {Pitch = 0.976, Low = 1.2, Mid = -0.7, High = -0.2},
    -- Storm Harbor's moving freight and maritime disaster lanes need a
    -- separate muted, weighty spectral profile (no extra music asset).
    Harbor = {Pitch = 0.962, Low = 1.6, Mid = -0.9, High = -1.1},
}

local function arenaAudioProfile()
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    local id = arena and arena:GetAttribute("VariantId")
    return ARENA_AUDIO[tostring(id or "Classic")] or ARENA_AUDIO.Classic
end

local activeVoices = {}

local function playRaw(name, pitchVariance, volumeScale, pitchOffset)
    -- Do not spawn/clone short-lived voices when all local effects are
    -- muted. SoundGroup gain remains the authoritative mix for long loops.
    if player:GetAttribute("AudioMuted") == true
        or AudioMixRules.percent(player:GetAttribute("EffectsVolume")) == 0 then
        return
    end
    local baseSound = sfx[name]
    if not baseSound then return end

    local sound = baseSound
    local needsVoice = baseSound.Looped or baseSound.IsPlaying
    if needsVoice then
        local active = activeVoices[name] or 0
        if active >= 2 then
            return
        end

        sound = baseSound:Clone()
        sound.Name = name .. "Voice"
        sound.Looped = false
        sound.SoundGroup = soundGroupFor(name)
        sound.Parent = SoundService
        activeVoices[name] = active + 1

        local cleaned = false
        local function cleanup()
            if cleaned then
                return
            end
            cleaned = true
            activeVoices[name] = math.max(0, (activeVoices[name] or 1) - 1)
            if sound.Parent then
                sound:Destroy()
            end
        end

        sound.Ended:Connect(cleanup)
        task.delay(baseSound.Looped and 1.6 or 3.5, cleanup)
    end

    local baseSpeed = basePlaybackSpeeds[name] or 1
    local variance = math.max(0, tonumber(pitchVariance) or 0)
    local randomOffset = variance > 0 and ((math.random() * 2 - 1) * variance) or 0
    sound.PlaybackSpeed = math.clamp(
        baseSpeed + randomOffset + (tonumber(pitchOffset) or 0),
        0.5,
        2.5
    )
    sound.Volume = (baseVolumes[name] or sound.Volume) * math.max(0, tonumber(volumeScale) or 1)
    sound.TimePosition = 0
    sound:Play()
end

local function play(name, pitchVariance)
    local composite = AudioConfig.Composite and AudioConfig.Composite[name]
    if type(composite) ~= "table" then
        playRaw(name, pitchVariance, 1, 0)
        return
    end

    for _, layer in ipairs(composite) do
        local soundName = layer.Sound
        local delaySeconds = math.max(0, tonumber(layer.Delay) or 0)
        local volumeScale = math.max(0, tonumber(layer.VolumeScale) or 1)
        local pitchOffset = tonumber(layer.PitchOffset) or 0

        if delaySeconds > 0 then
            task.delay(delaySeconds, function()
                playRaw(soundName, pitchVariance, volumeScale, pitchOffset)
            end)
        else
            playRaw(soundName, pitchVariance, volumeScale, pitchOffset)
        end
    end
end

local function bindButton(instance)
    if not instance:IsA("GuiButton") or boundButtons[instance]
        or instance:GetAttribute("ServerConfirmedSound") == true then
        return
    end

    boundButtons[instance] = true
    instance.Activated:Connect(function()
        play("UISelect", 0.035)
    end)
end

for _, descendant in ipairs(playerGui:GetDescendants()) do
    bindButton(descendant)
end

playerGui.DescendantAdded:Connect(bindButton)

local function tweenLoopVolume(name, sound, targetVolume, duration)
    local previousTween = loopVolumeTweens[name]
    if previousTween then
        previousTween:Cancel()
    end

    local tween = TweenService:Create(
        sound,
        TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {Volume = targetVolume}
    )
    loopVolumeTweens[name] = tween
    tween:Play()

    task.delay(duration + 0.03, function()
        if loopVolumeTweens[name] == tween then
            loopVolumeTweens[name] = nil
        end
    end)
end

local function stopDisasterLoop()
    if not activeLoopName then
        return
    end

    local previousName = activeLoopName
    local sound = sfx[previousName]
    activeLoopName = nil

    if sound and sound.Looped then
        local duration = math.clamp(
            tonumber(AudioConfig.LoopCrossfadeSeconds) or 0.18,
            0.05,
            0.40
        )
        tweenLoopVolume(previousName, sound, 0, duration)
        task.delay(duration + 0.02, function()
            if activeLoopName ~= previousName and sound.Parent then
                sound:Stop()
                sound.Volume = baseVolumes[previousName] or sound.Volume
            end
        end)
    end
end

local function setDisasterLoop(disasterIds)
    local targetName = nil
    local bestPriority = -math.huge

    for _, id in ipairs(disasterIds or {}) do
        local candidate = AudioConfig.DisasterLoop[id]
        local priority = tonumber(
            AudioConfig.DisasterLoopPriority
                and AudioConfig.DisasterLoopPriority[id]
        ) or 0

        if candidate and priority > bestPriority then
            targetName = candidate
            bestPriority = priority
        end
    end

    if targetName == activeLoopName then return end

    stopDisasterLoop()
    if targetName and sfx[targetName] then
        activeLoopName = targetName
        local sound = sfx[targetName]
        local duration = math.clamp(
            tonumber(AudioConfig.LoopCrossfadeSeconds) or 0.18,
            0.05,
            0.40
        )

        sound.PlaybackSpeed = math.clamp(
            (basePlaybackSpeeds[targetName] or 1) * (0.96 + (currentIntensity * 0.04)),
            0.6,
            1.5
        )
        sound.Volume = 0
        if not sound.IsPlaying then
            sound:Play()
        end
        tweenLoopVolume(
            targetName,
            sound,
            baseVolumes[targetName] or 0.2,
            duration
        )
    end
end

local lastMusicTarget = nil
local activeMusicTween = nil
local function musicVolume(target, duration)
    -- RoundState arrives repeatedly. Don't allocate a new Tween each
    -- second for an already-owned, unchanged background music target.
    if target == lastMusicTarget then return end
    lastMusicTarget = target
    if activeMusicTween then activeMusicTween:Cancel() end
    activeMusicTween = TweenService:Create(
        lobbyMusic,
        TweenInfo.new(duration or 0.25),
        {Volume = target}
    )
    activeMusicTween:Play()
end

local lastMixTargets = {}
local groupMixTweens = {}
local activeEqTween
local heardCueTokens = {}
local lastPersonalCueAt = -math.huge

local function personalFocusKind()
    local kind, _, stamp = HazardAudioFocus.current()
    if stamp ~= nil and stamp == lastRoundCueNumber
        and player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true then return kind end
    return nil
end

local function setGroupGain(group, gain, attack)
    if lastMixTargets[group] == gain then return end
    lastMixTargets[group] = gain
    if groupMixTweens[group] then groupMixTweens[group]:Cancel() end
    groupMixTweens[group] = nil
    if gain <= 0 then
        group.Volume = 0
    else
        local tween = TweenService:Create(group, TweenInfo.new(attack and 0.075 or 0.20),
            {Volume = gain})
        groupMixTweens[group] = tween
        tween:Play()
    end
end
local function setMix(phase, overdrive, finalRush)
    local musicTarget = 1
    local sfxTarget = 1
    local uiTarget = 1
    local hazardTarget = 1
    local rewardTarget = 1
    local lowGain = 0
    local midGain = 0
    local highGain = 0
    local arenaProfile = arenaAudioProfile()

    if phase == "round" then
        musicTarget = finalRush and 0.72 or (overdrive and 0.82 or 0.90)
        sfxTarget = 0.96
        uiTarget = finalRush and 0.64 or 0.78
        hazardTarget = 1
        rewardTarget = finalRush and 0.70 or 0.86
        lowGain = finalRush and -2.5 or -1.2
        highGain = finalRush and -1.8 or -0.5
    elseif phase == "ready" then
        musicTarget = 0.88
        sfxTarget = 0.94
        uiTarget = 0.92
        hazardTarget = 0.96
        rewardTarget = 0.90
        lowGain = -0.8
    elseif phase == "result" then
        musicTarget = 1
        sfxTarget = 0.96
        uiTarget = 0.94
        hazardTarget = 0.88
        rewardTarget = 1
    end

    -- Music and effects are independent, with global mute still authoritative.
    -- AudioMixRules preserves 100% for legacy saves and sanitizes bad values.
    local musicGain, effectsGain = AudioMixRules.gains(
        player:GetAttribute("AudioMuted"),
        player:GetAttribute("MusicVolume"),
        player:GetAttribute("EffectsVolume")
    )
    local focus = personalFocusKind() ~= nil
    local musicDuck, bedDuck, secondaryDuck = AudioMixRules.hazardFocus(
        phase, focus, effectsGain)
    setGroupGain(musicGroup, musicTarget * musicGain * musicDuck, focus)
    setGroupGain(sfxGroup, sfxTarget * effectsGain, false)
    setGroupGain(uiGroup, uiTarget * effectsGain * secondaryDuck, focus)
    setGroupGain(hazardGroup, hazardTarget * effectsGain, false)
    setGroupGain(hazardBedGroup, hazardTarget * effectsGain * bedDuck, focus)
    setGroupGain(rewardGroup, rewardTarget * effectsGain * secondaryDuck, focus)

    local eqLow = lowGain + arenaProfile.Low
    local eqMid = midGain + arenaProfile.Mid
    local eqHigh = highGain + arenaProfile.High
    local previous = lastMixTargets.eq
    if not previous or previous[1] ~= eqLow or previous[2] ~= eqMid or previous[3] ~= eqHigh then
        lastMixTargets.eq = {eqLow, eqMid, eqHigh}
        if activeEqTween then activeEqTween:Cancel() end
        activeEqTween = TweenService:Create(musicEq, TweenInfo.new(0.18), {
            LowGain = eqLow, MidGain = eqMid, HighGain = eqHigh,
        })
        activeEqTween:Play()
    end
end

setMix(lastPhase or "waiting", lastOverdrive, lastFinalRush)

-- A separate gate per blast family prevents simultaneous Double Chaos
-- meteor/bomb impacts from erasing each other's sound signatures.
local lastSpatialImpactByKind = {}
local spatialHolders = {}

local function effectsMuted()
    return player:GetAttribute("AudioMuted") == true
        or AudioMixRules.percent(player:GetAttribute("EffectsVolume")) == 0
end

local function playPersonalCue(cue, token)
    if lastPhase ~= "round" or not cue or not token or heardCueTokens[token] then return end
    heardCueTokens[token] = true
    local now = os.clock()
    -- No queue: a sound suppressed by a collision or mute must never
    -- play late and falsely tell the listener to act after the impact.
    if effectsMuted() or now - lastPersonalCueAt < 0.20 then return end
    lastPersonalCueAt = now
    playRaw(cue, 0, 1, 0)
end

HazardAudioFocus.Changed:Connect(function()
    setMix(lastPhase or "waiting", lastOverdrive, lastFinalRush)
    local cue = personalFocusKind()
    local _, token = HazardAudioFocus.current()
    playPersonalCue(cue, token)
end)

local function clearSpatialImpacts()
    for _, holder in ipairs(spatialHolders) do holder:Destroy() end
    table.clear(spatialHolders)
    table.clear(lastSpatialImpactByKind)
end

local function playSpatialImpact(payload)
    if not ImpactSetpieceRules.isForRound(payload, lastPhase, lastRoundCueNumber)
        or effectsMuted() then return end
    local position = payload.position

    local camera = workspace.CurrentCamera
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local observer = camera and camera.CFrame.Position
        or (root and root:IsA("BasePart") and root.Position)
    if not observer then return end

    local kind = tostring(payload.kind or "")
    local definition = kind == "Meteor" and AudioConfig.Sfx.Meteor
        or (kind == "Bomb" and AudioConfig.Sfx.Bombs or nil)
    if not definition then return end

    local touch = UserInputService.TouchEnabled
    local tierName = VfxQuality.deviceTier(
        player:GetAttribute("VfxQualityTier"), touch).Name
    local distance = (position - observer).Magnitude
    local plan = ImpactAudioRules.plan(kind, distance, tierName, false)
    if not plan then return end

    local now = os.clock()
    local permitted, overlapScale = ImpactAudioRules.gate(
        kind, now, lastSpatialImpactByKind, tierName
    )
    if not permitted then return end

    for i = #spatialHolders, 1, -1 do
        if not spatialHolders[i].Parent then table.remove(spatialHolders, i) end
    end
    local distances = {}
    for i, holder in ipairs(spatialHolders) do
        distances[i] = (holder.Position - observer).Magnitude
    end
    local hasSlot, evict = ImpactAudioRules.clusterSlot(tierName, touch, distance, distances)
    if not hasSlot then return end
    if evict then
        local previous = table.remove(spatialHolders, evict)
        previous:Destroy()
    end
    lastSpatialImpactByKind[kind] = now

    local holder = Instance.new("Part")
    holder.Name = "LocalSpatialImpactAudio"
    holder.Size = Vector3.new(0.2, 0.2, 0.2)
    holder.Position = position
    holder.Anchored = true
    holder.CanCollide = false
    holder.CanTouch = false
    holder.CanQuery = false
    holder.CastShadow = false
    holder.Transparency = 1
    holder.Parent = workspace
    table.insert(spatialHolders, holder)

    local function addLayer(name, layerDefinition, volumeScale, pitchOffset, delaySeconds)
        if not layerDefinition then
            return
        end

        local sound = Instance.new("Sound")
        sound.Name = name
        sound.SoundId = layerDefinition.SoundId
        sound.Volume = math.clamp(
            (layerDefinition.Volume or 0.3)
                * math.max(0, volumeScale or 1)
                * plan.VolumeScale * overlapScale,
            0, 0.7
        )
        sound.PlaybackSpeed = math.clamp(
            (layerDefinition.PlaybackSpeed or 1)
                + ((math.random() - 0.5) * 0.08)
                + (pitchOffset or 0),
            0.50,
            2.3
        )
        sound.RollOffMode = Enum.RollOffMode.InverseTapered
        sound.RollOffMinDistance = plan.MinDistance
        sound.RollOffMaxDistance = plan.MaxDistance
        sound.EmitterSize = 6
        sound.SoundGroup = hazardGroup
        sound.Parent = holder

        local delayValue = math.max(0, delaySeconds or 0)
        if delayValue > 0 then
            task.delay(delayValue, function()
                if holder.Parent and sound.Parent == holder and not effectsMuted() then
                    sound:Play()
                end
            end)
        else
            sound:Play()
        end
    end

    addLayer(
        kind .. "Spatial",
        definition,
        0.88,
        kind == "Bomb" and -0.04 or 0.02,
        0
    )

    if plan.LayerCount >= 2 and kind == "Meteor" then
        addLayer(
            "MeteorAirTail",
            AudioConfig.Sfx.Wind,
            0.18,
            0.24,
            0.015
        )
        if plan.LayerCount >= 3 then
            addLayer(
                "MeteorBody",
                AudioConfig.Sfx.Hit,
                0.15,
                -0.34,
                0.045
            )
        end
    elseif plan.LayerCount >= 2 and kind == "Bomb" then
        addLayer(
            "BombBody",
            AudioConfig.Sfx.Hit,
            0.24,
            -0.46,
            0.018
        )
        if plan.LayerCount >= 3 then
            addLayer(
                "BombTail",
                AudioConfig.Sfx.Darkness,
                0.12,
                -0.26,
                0.070
            )
        end
    end

    task.delay(plan.Lifetime, function()
        local index = table.find(spatialHolders, holder)
        if index then table.remove(spatialHolders, index) end
        if holder.Parent then holder:Destroy() end
    end)
end

-- Storm Harbor's amber crane lane is visible in-world, but the view
-- may be behind an Android runner. Reuse the regular RoundState heartbeat
-- (roughly once a second) for ONE short local warning per real lane-wave.
-- No new polling thread, RemoteEvent, audio asset or permanent emitter.
local function alertNearbyHarborSweep()
    -- The edge-of-lane cue shares the exact event key with the personal
    -- HUD alert, so entering the stripe cannot replay the same sound.
    if lastPhase ~= "round" or personalFocusKind() ~= nil then return end
    if player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true then return end
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    if not arena or arena:GetAttribute("VariantId") ~= "Harbor" then return end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart")
        or not humanoid or humanoid.Health <= 0 then return end

    local mechanics = arena:FindFirstChild("Mechanics")
    local folder = mechanics and mechanics:FindFirstChild("HarborCargoSweep")
    if not folder then return end

    for _, band in ipairs(folder:GetChildren()) do
        if band:IsA("BasePart")
            and band:GetAttribute("HarborSweepPhase") == "Warning" then
            local startedAt = band:GetAttribute("HarborSweepWarningAt")
            local point = band.CFrame:PointToObjectSpace(root.Position)
            -- Alert runners within one short step of the real lane,
            -- not people across the harbor, and exempt high-ground
            -- players already above the physical sweep's reach.
            local near = math.abs(point.X) <= band.Size.X * 0.5 + 5
                and math.abs(point.Z) <= band.Size.Z * 0.5 + 5
                and point.Y >= 0.5 and point.Y <= 5.1
            local index = band:GetAttribute("HarborSweepIndex")
            if near and type(startedAt) == "number" and type(index) == "number" then
                local token = "sweep:" .. tostring(index) .. ":" .. tostring(startedAt)
                if not heardCueTokens[token] then
                    playPersonalCue("SweepSignal", token)
                    break
                end
            end
        end
    end
end

-- Tower Run's rising metal sill uses exactly the same already
-- licensed local warning asset and RoundState cadence as Harbor. Only
-- runners near the REAL currently warning gate hear a short cue, once per
-- unique server warning timestamp; no extra threads or replication.
local shutterHeard = setmetatable({}, {__mode = "k"})
local function alertNearbySkybridgeShutter()
    if player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true then return end
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    if not arena or arena:GetAttribute("VariantId") ~= "Towers" then return end
    local mechanics = arena:FindFirstChild("Mechanics")
    local folder = mechanics and mechanics:FindFirstChild("SkybridgeShutters")
    if not folder then return end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local hum = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart")
        or not hum or hum.Health <= 0 then return end

    for _, gate in ipairs(folder:GetChildren()) do
        if gate:IsA("BasePart")
            and gate:GetAttribute("BridgeShutter") == true
            and gate:GetAttribute("ShutterPhase") == "Warning" then
            local startedAt = gate:GetAttribute("ShutterWarningAt")
            local point = gate.CFrame:PointToObjectSpace(root.Position)
            local near = math.abs(point.X) <= gate.Size.X * 0.5 + 10
                and math.abs(point.Z) <= gate.Size.Z * 0.5 + 5
                and point.Y >= -2 and point.Y <= 7.5
            if near and type(startedAt) == "number"
                and shutterHeard[gate] ~= startedAt then
                shutterHeard[gate] = startedAt
                playRaw("PlatformWarning", 0, 0.33, -0.08)
                break
            end
        end
    end
end

-- Physical parkour mastery has an authoritative RoundPeakTier attribute.
-- One small reward chime on a newly validated tier (at most four per
-- round) makes the objective legible without client-side guesswork,
-- new audio assets, polling loops, networking or persistent emitters.
local masteryRoundActive = false
local lastMasteryChimeTier = 0

local function onMasteryTierConfirmed()
    local tier = math.clamp(math.floor(tonumber(
        player:GetAttribute("RoundPeakTier")) or 0), 0, 4)
    if not masteryRoundActive or tier <= lastMasteryChimeTier
        or tier <= 0
        or player:GetAttribute("RoundEliminated") == true then
        return
    end
    lastMasteryChimeTier = tier
    playRaw("Reward", 0, tier == 4 and 0.36 or 0.20, 0.06)
end

player:GetAttributeChangedSignal("RoundPeakTier"):Connect(onMasteryTierConfirmed)

stateEvent.OnClientEvent:Connect(require(ReplicatedStorage.Shared.RoundSnapshotOrder).observer(function(state)
    if type(state) ~= "table" or type(state.phase) ~= "string" then return end
    local phase = state.phase
    local roundNumber = tonumber(state.roundNumber)
    if not roundNumber or roundNumber ~= roundNumber
        or roundNumber == math.huge or roundNumber == -math.huge
        or roundNumber < 1 or roundNumber ~= math.floor(roundNumber) then
        roundNumber = nil
    end
    if roundNumber and lastRoundCueNumber and roundNumber < lastRoundCueNumber then return end
    local cueChanged = phase ~= lastPhase
        or (roundNumber ~= nil and roundNumber ~= lastRoundCueNumber)
    if cueChanged then
        roundCueEpoch += 1
        table.clear(heardCueTokens)
        lastPersonalCueAt = -math.huge
        clearSpatialImpacts()
    end
    if roundNumber ~= nil then lastRoundCueNumber = roundNumber end
    local cueEpoch = roundCueEpoch
    local isMastery = phase == "round"
        and state.challengeMetric == "highGround"
    if not isMastery then
        lastMasteryChimeTier = 0
    end
    masteryRoundActive = isMastery
    if isMastery then
        onMasteryTierConfirmed()
    end
    local seconds = tonumber(state.seconds) or 0
    currentIntensity = math.clamp(tonumber(state.intensity) or 1, 0.85, 1.25)
    local overdrive = phase == "round" and state.overdrive == true
    local finalRush = phase == "round" and state.finalRush == true

    setMix(phase, overdrive, finalRush)
    if phase == "round" then
        alertNearbyHarborSweep()
        alertNearbySkybridgeShutter()
    end

    if finalRush and not lastFinalRush then
        play("FinalRush")
    end

    if overdrive and not lastOverdrive then
        play("Overdrive")
        task.delay(0.10, function()
            if cueEpoch == roundCueEpoch and lastPhase == "round" then
                play("Speed", 0.03)
            end
        end)
    end

    local arenaProfile = arenaAudioProfile()
    lobbyMusic.PlaybackSpeed = math.clamp(
        (AudioConfig.Music.Lobby.PlaybackSpeed or 1)
            * arenaProfile.Pitch
            * (0.985 + ((currentIntensity - 0.9) * 0.05))
            * (overdrive and 1.035 or 1),
        0.94,
        1.10
    )

    if activeLoopName and sfx[activeLoopName] then
        sfx[activeLoopName].PlaybackSpeed = math.clamp(
            (basePlaybackSpeeds[activeLoopName] or 1) * (0.96 + (currentIntensity * 0.04)),
            0.6,
            1.5
        )
    end

    local admitted = FirstTimeExperience.admittedForStart(player:GetAttribute("RoundParticipant"),
        player:GetAttribute("RoundEliminated"), player:GetAttribute("ArenaSpawnClear"))
    if phase == "ready" then
        stopDisasterLoop()
        if cueChanged and admitted then
            play("Ready")
        end

        local readySecond = math.floor(seconds)
        if admitted and readySecond >= 1
            and readySecond <= 3
            and readySecond ~= lastReadyCountdown
        then
            playRaw(
                "Countdown",
                0,
                readySecond == 1 and 0.34 or 0.24,
                (3 - readySecond) * 0.10
            )
            lastReadyCountdown = readySecond
        end

        musicVolume(0.08, 0.18)
    elseif phase == "round" then
        lastReadyCountdown = nil
        setDisasterLoop(state.disasterIds)

        if cueChanged then
            if admitted then
                play(state.doubleChaos and "DoubleChaos" or "RoundStart")
            end

            for index, id in ipairs(state.disasterIds or {}) do
                local accent = AudioConfig.DisasterAccent[id]
                if accent then
                    local doublePolicy = AudioConfig.DoubleChaosAccent or {}
                    local delaySeconds = 0.10
                        + ((index - 1) * (tonumber(doublePolicy.StaggerSeconds) or 0.055))

                    task.delay(delaySeconds, function()
                        if cueEpoch ~= roundCueEpoch or lastPhase ~= "round" then
                            return
                        end
                        if state.doubleChaos == true then
                            playRaw(
                                accent,
                                tonumber(doublePolicy.PitchVariance) or 0.018,
                                tonumber(doublePolicy.VolumeScale) or 0.52,
                                index == 1 and -0.015 or 0.025
                            )
                        else
                            play(accent)
                        end
                    end)
                end
            end
        end

        if state.botShowdown ~= true and seconds <= 5 and seconds > 0 and seconds ~= lastCountdown then
            play("Countdown", 0.02)
            lastCountdown = seconds
        end

        musicVolume(overdrive and 0.075 or (state.doubleChaos and 0.045 or 0.065), 0.2)
    elseif phase == "result" then
        stopDisasterLoop()
        musicVolume(0.09, 0.35)
        lastCountdown = nil
        lastReadyCountdown = nil
    else
        stopDisasterLoop()
        musicVolume(0.11, 0.4)
        lastCountdown = nil
        lastReadyCountdown = nil
    end

    local alive = tonumber(state.survivorsAlive)
    local total = tonumber(state.contestantCount)
    if phase == "round" and total and total > 1 and alive == 1 then
        if not lastSurvivorCuePlayed then
            lastSurvivorCuePlayed = true
            play("LastSurvivor")
        end
    elseif phase ~= "round" or (alive and alive > 1) then
        lastSurvivorCuePlayed = false
    end

    lastFinalRush = finalRush
    lastOverdrive = overdrive
    lastPhase = phase
end))

for _, setting in ipairs({"AudioMuted", "MusicVolume", "EffectsVolume"}) do
    player:GetAttributeChangedSignal(setting):Connect(function()
        setMix(lastPhase or "waiting", lastOverdrive, lastFinalRush)
        if effectsMuted() then clearSpatialImpacts() end
    end)
end

player:GetAttributeChangedSignal("VfxQualityTier"):Connect(clearSpatialImpacts)
workspace.ChildRemoved:Connect(function(child)
    if child.Name == "GeneratedMap" then clearSpatialImpacts() end
end)

feedbackEvent.OnClientEvent:Connect(function(feedback)
    local momentumBest = math.max(0, math.floor(tonumber(feedback.momentumBest) or 0))
    local masterRound = feedback.survived == true
        and feedback.challengeCompleted == true
        and momentumBest >= 4

    play(feedback.survived and "Survived" or "Eliminated", 0.025)
    if masterRound then
        task.delay(0.08, function()
            play("MasterRound", 0.02)
        end)
    end

    if feedback.criticalSurvival then
        task.delay(0.12, function()
            play("LastSurvivor", 0.03)
        end)
    end

    if feedback.challengeCompleted then
        task.delay(0.10, function()
            play("LevelUp", 0.03)
        end)
    elseif type(feedback.medals) == "table" and #feedback.medals > 0 then
        task.delay(0.12, function()
            play("Reward", 0.04)
        end)
    end

    if (tonumber(feedback.streakBonusCoins) or 0) > 0 then
        task.delay(0.16, function()
            play("Reward", 0.045)
        end)
    end
end)

dailyRewardEvent.OnClientEvent:Connect(function()
    play("Reward")
end)

questEvent.OnClientEvent:Connect(function(payload)
    if #(payload.completed or {}) > 0 then
        play("Reward")
    end
end)

achievementEvent.OnClientEvent:Connect(function(payload)
    if #(payload.unlockedNow or {}) > 0 then
        play("LevelUp")
    end
end)

cosmeticStateEvent.OnClientEvent:Connect(function(payload)
    if #(payload.unlocked or {}) > 0 then
        play("Reward")
    end
end)

chaosShardCollectedEvent.OnClientEvent:Connect(function(payload)
    if type(payload) ~= "table" then return end
    local total = math.max(1, math.floor(tonumber(payload.total) or 1))
    local variance = math.min(0.08, total * 0.008)
    -- Ordinary crystals, rare physical caches and time-limited missions
    -- must have distinct sonic identity; all use existing reward sound
    -- sources, with no new SFX instances or separate audio update loop.
    if payload.source == "DistrictSignal" then
        play("DistrictSignal", 0.015)
    elseif payload.source == "DistrictCache" then
        play(payload.golden == true and "DistrictSupplyElite"
            or "DistrictSupply", 0.015)
    elseif payload.golden == true then
        play("GoldenShard", 0.025)
    else
        play("ShardCollect", variance)
    end

    if (tonumber(payload.flowBonus) or 0) > 0 then
        task.delay(0.06, function()
            play("FlowCombo", 0.03)
        end)
    end
end)

local acceptNearMiss = NearMissVisualRules.receiptObserver()
hazardNearMissEvent.OnClientEvent:Connect(function(payload)
    if not acceptNearMiss(payload, lastPhase, lastRoundCueNumber,
        player:GetAttribute("RoundParticipant"), player:GetAttribute("RoundEliminated"),
        workspace:GetServerTimeNow()) then return end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end
    local strength = NearMissVisualRules.feedbackStrength(payload)
    if payload.kind == "JumpShock" then
        playRaw("Reward", 0, 0.38, 0.17)
    else
        -- A single breath-like cue, not another hit or delayed impact.
        playRaw("Wind", 0.012, 0.32 + 0.24 * strength, 0.24 + 0.08 * strength)
    end
end)

hazardImpactFeedbackEvent.OnClientEvent:Connect(playSpatialImpact)

mechanicFeedbackEvent.OnClientEvent:Connect(function(payload)
    local function stillCurrent()
        return ArenaMechanicReceipt.isCurrent(payload, lastPhase, lastRoundCueNumber,
            player, workspace:GetServerTimeNow()) and personalFocusKind() == nil
    end
    if not stillCurrent() then return end
    if payload.relay == true then
        -- A reserve is a small positive receipt, not a launch sound.
        playRaw("Reward", 0.01, 0.24, 0.21)
        return
    end
    playRaw("MobilityPad", 0.025, 0.88, -0.02)
    task.delay(0.020, function()
        if stillCurrent() then playRaw("Speed", 0.025, 0.22, 0.18) end
    end)
    if payload.overdrive == true then
        task.delay(0.045, function()
            if stillCurrent() then playRaw("Overdrive", 0.02, 0.24, 0.10) end
        end)
    end
end)

-- Use the same physical-pad confirmation as the visual controller,
-- not the progress counter (which is also consumed by onboarding).
do
    local receipt = require(ReplicatedStorage.Shared.LobbyPracticeReceipt)
    local accept = receipt.observer()
    local earliest = workspace:GetServerTimeNow()
    player.CharacterRemoving:Connect(function() earliest = math.huge end)
    player.CharacterAdded:Connect(function() earliest = workspace:GetServerTimeNow() end)
    player:GetAttributeChangedSignal("LobbyPracticeReceipt"):Connect(function()
        local slot = accept(player:GetAttribute("LobbyPracticeReceipt"),
            workspace:GetServerTimeNow(), earliest)
        if slot and receipt.liveLobby(player, workspace) then play("MobilityPad", 0.02) end
    end)
end

player:GetAttributeChangedSignal("Level"):Connect(function()
    local level = player:GetAttribute("Level") or 1
    if level > lastLevel then
        play("LevelUp")
    end
    lastLevel = level
end)


local healthConnection = nil
local stateConnection = nil
local healthBindEpoch = 0
local boundHealthCharacter = nil

local function unbindHealthAudio()
    -- A pending WaitForChild from an earlier CharacterAdded must not be
    -- allowed to rebind the old humanoid after a later respawn.
    healthBindEpoch += 1
    if healthConnection then
        healthConnection:Disconnect()
        healthConnection = nil
    end
    if stateConnection then
        stateConnection:Disconnect()
        stateConnection = nil
    end
    boundHealthCharacter = nil
end

local function bindHealthAudio(character)
    -- An initial deferred spawn may start after the next CharacterAdded:
    -- reject old avatars BEFORE invalidating the new avatar's listener.
    if not character or player.Character ~= character then return end
    unbindHealthAudio()
    boundHealthCharacter = character
    local issuedEpoch = healthBindEpoch
    local humanoid = character:WaitForChild("Humanoid", 5)
    if not humanoid or healthBindEpoch ~= issuedEpoch
        or boundHealthCharacter ~= character
        or player.Character ~= character or humanoid.Parent ~= character then
        return
    end

    local previousHealth = humanoid.Health
    local airborneAt = nil
    local lastTakeoffAt = -math.huge
    local lastLandingAt = -math.huge

    stateConnection = humanoid.StateChanged:Connect(function(_, state)
        -- Bind once per real avatar. Streaming/respawn listeners from an
        -- older humanoid must not play effects on the current character.
        if player.Character ~= character or humanoid.Parent ~= character
            or humanoid.Health <= 0 then
            return
        end
        if state == Enum.HumanoidStateType.Jumping then
            airborneAt = nil
            if GroundContactRules.eligible(
                lastPhase, true,
                player:GetAttribute("RoundParticipant"),
                player:GetAttribute("RoundEliminated"), false)
            then
                local now = os.clock()
                local plan = GroundContactRules.takeoffAudio(
                    now, lastTakeoffAt,
                    VfxQuality.get(player:GetAttribute("VfxQualityTier")).Name,
                    player:GetAttribute("ReduceMotion") == true
                )
                if plan then
                    lastTakeoffAt = now
                    playRaw("ParkourTakeoff", 0, plan.VolumeScale,
                        plan.PitchOffset)
                end
            end
        elseif state == Enum.HumanoidStateType.Freefall then
            airborneAt = airborneAt or os.clock()
        elseif airborneAt and (
            state == Enum.HumanoidStateType.Landed
            or state == Enum.HumanoidStateType.Running
            or state == Enum.HumanoidStateType.RunningNoPhysics
        ) then
            local now = os.clock()
            local airtime = now - airborneAt
            airborneAt = nil

            if GroundContactRules.eligible(
                lastPhase, true,
                player:GetAttribute("RoundParticipant"),
                player:GetAttribute("RoundEliminated"), false)
                and now - lastLandingAt >= 0.30 then
                local plan = GroundContactRules.landingAudio(
                    humanoid.FloorMaterial, airtime,
                    VfxQuality.get(player:GetAttribute("VfxQualityTier")).Name,
                    player:GetAttribute("ReduceMotion") == true)
                if plan then
                    lastLandingAt = now
                    playRaw("ParkourLanding", 0, plan.VolumeScale,
                        plan.PitchOffset)
                end
            end
        end
    end)

    healthConnection = humanoid.HealthChanged:Connect(function(health)
        -- StateChanged already guards respawn ownership; HealthChanged must
        -- do the same so the previous avatar cannot play stale damage cues.
        if healthBindEpoch ~= issuedEpoch
            or boundHealthCharacter ~= character
            or player.Character ~= character or humanoid.Parent ~= character then
            return
        end
        if health < previousHealth and health > 0 then
            play("Hit")
        end
        previousHealth = health
    end)
end

player.CharacterAdded:Connect(bindHealthAudio)
player.CharacterRemoving:Connect(function(character)
    if boundHealthCharacter == character then
        unbindHealthAudio()
    end
end)
if player.Character then
    task.spawn(bindHealthAudio, player.Character)
end
