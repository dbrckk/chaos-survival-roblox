local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UITheme = require(ReplicatedStorage.Shared.UITheme)
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local ResultPresentation = require(ReplicatedStorage.Shared.ResultPresentation)
local RoundEventPresentation = require(ReplicatedStorage.Shared.RoundEventPresentation)
local CinematicPulseRingKit = require(script.Parent.CinematicPulseRingKit)

local player = Players.LocalPlayer
local touchDevice = UserInputService.TouchEnabled
local feedbackEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundFeedback")
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local lastCelebrationAt = 0
local lastCelebratedRound = nil
local lastCelebratedAsPreview = false
local currentPhase = "waiting"
local celebrationEpoch = 0
local observedRound = nil
local resolvedRound = nil
local folder = Instance.new("Folder")
folder.Name = "RoundCelebrationPulsesLocal"
folder.Parent = workspace
-- Emission attachments must live on the humanoid root. Track them
-- separately so result/round transitions remove the bursts immediately
-- rather than leaving old winner particles on the next playable round.
-- Weak keys allow Debris-owned expired attachments to be collected.
local activeBursts = setmetatable({}, {__mode = "k"})

local function clearVisuals()
    folder:ClearAllChildren()
    for attachment in pairs(activeBursts) do
        activeBursts[attachment] = nil
        if attachment.Parent then
            attachment:Destroy()
        end
    end
end

local function profile()
    return VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touchDevice)
end

local function rootPart()
    local character = player.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end

-- Share the same translucent, hollow outline language as the round-start
-- pulse; unlike the old solid cylinder, it never covers the full floor.
local function makeRing(root, color, diameter, duration, height)
    local quality = profile()
    local reduced = player:GetAttribute("ReduceMotion") == true
    local center = CFrame.new(root.Position + Vector3.new(0, height or -2.35, 0))
    return CinematicPulseRingKit.emit(
        folder, "LocalRoundCelebrationRing", center, color,
        reduced and diameter or 1, diameter, duration,
        quality.Name, reduced, reduced and 0.70 or 0.42
    )
end

-- Optional double rings and FIRST CHAOS flourishes run one scheduler tick
-- later. They must never paint a new round, a replaced character, or a
-- freshly lowered graphics tier using an older victory receipt.
local function scheduleAccent(root, round, tierName, seconds, callback)
    local issuedEpoch = celebrationEpoch
    task.delay(seconds, function()
        local currentRoot = rootPart()
        if player:GetAttribute("ReduceMotion") == true
            or profile().Name ~= tierName
            or not RoundEventPresentation.celebrationStillCurrent(
                issuedEpoch, celebrationEpoch, root, currentRoot,
                currentPhase, round, observedRound
            ) then
            return
        end
        callback(currentRoot)
    end)
end

local function makeBurst(root, color, count, speed)
    local attachment = Instance.new("Attachment")
    attachment.Name = "LocalRoundCelebration"
    attachment.Position = Vector3.new(0, 0.2, 0)
    attachment.Parent = root
    activeBursts[attachment] = true

    local emitter = Instance.new("ParticleEmitter")
    emitter.Name = "CelebrationBurst"
    emitter.Rate = 0
    emitter.Lifetime = NumberRange.new(0.32, 0.70)
    emitter.Speed = NumberRange.new(speed * 0.65, speed)
    emitter.Acceleration = Vector3.new(0, 2.8, 0)
    emitter.SpreadAngle = Vector2.new(180, 180)
    emitter.LightEmission = 0.92
    emitter.Color = ColorSequence.new(color, color:Lerp(Color3.new(1, 1, 1), 0.58))
    emitter.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.30),
        NumberSequenceKeypoint.new(0.60, 0.18),
        NumberSequenceKeypoint.new(1, 0),
    })
    emitter.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.06),
        NumberSequenceKeypoint.new(1, 1),
    })
    emitter.Parent = attachment
    emitter:Emit(count)

    Debris:AddItem(attachment, 1.0)
end

local function celebrate(feedback)
    if type(feedback) ~= "table" then return end
    local round = tonumber(feedback.roundNumber)
    if not round or round < 1 or round ~= math.floor(round)
        or round == math.huge or round ~= round
    then
        return
    end
    -- Preview gives immediate green victory feedback. If the later verified
    -- receipt upgrades the win to MASTER/CLUTCH or FIRST CHAOS, preserve
    -- the existing premium celebration rather than losing it to dedup.
    local firstChaosReceipt = false
    if type(feedback.medals) == "table" then
        for _, medal in ipairs(feedback.medals) do
            if medal == "FIRST CHAOS" then
                firstChaosReceipt = true
                break
            end
        end
    end
    local specialReceipt = feedback.pendingRewards ~= true
        and (ResultPresentation.kind(feedback) == "master"
            or ResultPresentation.kind(feedback) == "clutch"
            or firstChaosReceipt)
    local upgrading = round == lastCelebratedRound
        and lastCelebratedAsPreview and specialReceipt
    if round == lastCelebratedRound and not upgrading then return end

    local root = rootPart()
    if not root then return end
    local now = os.clock()
    if not upgrading and now - lastCelebrationAt < 0.7 then return end

    lastCelebratedRound = round
    lastCelebratedAsPreview = feedback.pendingRewards == true
    lastCelebrationAt = now

    local tier = profile()
    local reduced = player:GetAttribute("ReduceMotion") == true
    local survived = feedback.survived == true
    local resultKind = ResultPresentation.kind(feedback)
    local intensity = ResultPresentation.intensity(feedback)
    local masterRound = resultKind == "master"
    local clutch = resultKind == "clutch"
    local soleSurvivor = survived and feedback.soleSurvivor == true

    -- Touch keeps one concise victory beat. A late mastery receipt
    -- still updates the result card, but doesn't fire a second burst.
    if touchDevice and (upgrading or not survived) then return end

    if survived then
        local color = masterRound
            and UITheme.Colors.Gold
            or (clutch and UITheme.Colors.Cyan
                or (soleSurvivor and UITheme.Colors.Gold or UITheme.Colors.Green))
        local ringRadius = reduced
            and 12
            or (masterRound and 22 or (clutch and 19 or (soleSurvivor and 20 or 16)))
        makeRing(
            root,
            color,
            touchDevice and math.min(ringRadius, 13) or ringRadius,
            reduced and 0.30 or (masterRound and 0.62 or (clutch and 0.54 or (soleSurvivor and 0.57 or 0.48))),
            -2.3
        )

        if tier.Name ~= "Low" and not reduced then
            local count = VfxQuality.particleCount(
                tier.Name,
                math.floor((masterRound and 28 or (clutch and 22 or (soleSurvivor and 24 or 18))) * intensity),
                masterRound and 10 or 7
            )
            makeBurst(
                root,
                color,
                touchDevice and math.min(count, 7) or count,
                (masterRound and 8.5 or (clutch and 7.2 or (soleSurvivor and 7.8 or 6.3))) * intensity
            )
        end

        if clutch and tier.Name == "High" and not reduced and not touchDevice then
            scheduleAccent(root, round, tier.Name, 0.08, function(currentRoot)
                makeRing(currentRoot, UITheme.Colors.Blue, 23, 0.60, -2.12)
            end)
        end

        if masterRound and tier.Name == "High" and not reduced and not touchDevice then
            scheduleAccent(root, round, tier.Name, 0.10, function(currentRoot)
                makeRing(currentRoot, UITheme.Colors.Cyan, 29, 0.72, -2.15)
            end)
        end
    else
        local color = UITheme.Colors.Red
        makeRing(
            root,
            color,
            reduced and 7 or (tier.Name == "Low" and 8 or 11),
            reduced and 0.22 or 0.36,
            -2.3
        )

        if tier.Name == "High" and not reduced then
            makeBurst(
                root,
                color:Lerp(UITheme.Colors.Panel, 0.40),
                VfxQuality.particleCount("High", 10, 4),
                3.5
            )
        end
    end

    if firstChaosReceipt and not reduced and not touchDevice then
        scheduleAccent(root, round, tier.Name, 0.08, function(currentRoot)
            makeRing(
                currentRoot,
                UITheme.Colors.Cyan,
                tier.Name == "Low" and 12 or 17,
                0.52,
                -2.15
            )

            if tier.Name ~= "Low" then
                makeBurst(
                    currentRoot,
                    UITheme.Colors.Cyan,
                    VfxQuality.particleCount(tier.Name, 12, 5),
                    4.8
                )
            end
        end)
    end
end

-- A slow or lost personalized receipt must not delay a real survivor's
-- celebration. Only celebrate when the server's frozen winner list proves
-- that this specific player won; spectators never receive a false victory.
stateEvent.OnClientEvent:Connect(function(state)
    if type(state) ~= "table" then return end
    local phase = tostring(state.phase or "waiting")
    local previousPhase = currentPhase
    local previousRound = observedRound
    local number = tonumber(state.roundNumber)
    -- Numbered server snapshots define the lifetime of a celebration.
    -- In particular, a delayed reward receipt must not fire after READY
    -- for the next match and appear over its movement/onboarding cues.
    if number and number >= 1 and number < math.huge
        and number == math.floor(number) then
        observedRound = math.max(observedRound or 0, number)
    end
    if phase ~= previousPhase or observedRound ~= previousRound then
        celebrationEpoch += 1
    end
    currentPhase = phase

    if phase ~= "result" then
        if previousPhase == "result" then
            -- Neither a ground ring nor a character-root burst belongs
            -- to the next vote, READY or live match.
            clearVisuals()
        end
        return
    end
    if number and observedRound and number < observedRound then
        return
    end
    if previousPhase == "result" and observedRound ~= previousRound then
        -- A new numbered result can replace an old result without an
        -- intervening phase event. Never carry its particles forward.
        clearVisuals()
    end
    if number and number >= 1 and number < math.huge
        and number == math.floor(number) then
        resolvedRound = math.max(resolvedRound or 0, number)
    end
    local preview = ResultPresentation.fallbackFeedback(
        state, player.UserId, player:GetAttribute("RoundParticipant") == true
    )
    if preview and preview.survived then
        celebrate(preview)
    end
end)

feedbackEvent.OnClientEvent:Connect(function(feedback)
    -- The same shared acceptance rule is already used by the result HUD.
    -- Without it a late RoundFeedback can play an old victory/defeat burst
    -- during the next game despite the results card being dismissed.
    if not ResultPresentation.acceptReceipt(
        feedback, currentPhase, observedRound, resolvedRound
    ) then
        return
    end
    celebrate(feedback)
end)
