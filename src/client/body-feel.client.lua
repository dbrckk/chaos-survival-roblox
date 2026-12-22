local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local BodyMotionRules = require(ReplicatedStorage.Shared.BodyMotionRules)
local LocomotionDynamics = require(ReplicatedStorage.Shared.LocomotionDynamics)
local SpeedSurgeFeedback = require(ReplicatedStorage.Shared.SpeedSurgeFeedback)
local CharacterReactionRules = require(ReplicatedStorage.Shared.CharacterReactionRules)
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local ResultPresentation = require(ReplicatedStorage.Shared.ResultPresentation)
local GroundFx = require(script.Parent.LocomotionGroundFx)

local ArenaMechanicReceipt = require(ReplicatedStorage.Shared.ArenaMechanicReceipt)
local ImpactSetpieceRules = require(ReplicatedStorage.Shared.ImpactSetpieceRules)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local feedbackEvent = remotes:WaitForChild("RoundFeedback")
local mechanicFeedbackEvent = remotes:WaitForChild("ArenaMechanicFeedback")
local hazardImpactEvent = remotes:WaitForChild("HazardImpactFeedback")
local stateEvent = remotes:WaitForChild("RoundState")

local character = nil
local humanoid = nil
local root = nil
local waist = nil
local rootJoint = nil
local leftHip = nil
local rightHip = nil
local leftKnee = nil
local rightKnee = nil
local leftShoulder = nil
local rightShoulder = nil
local landing = 0
local landingRecoveryStrength = 0
local landingRecoveryClock = 0
local landingSide = 0
local airborneSide = 0
local celebrationKind = nil
local celebrationWeight = 0
local celebrationUntil = 0
local lastCelebrationRound = nil
local lastCelebrationKind = nil
local airborne = false
local airborneStartedAt = -math.huge
local lastAirSampleAt = -math.huge
local peakFallSpeed = 0
local previouslyGrounded = false
local hasMotionBaseline = false
local speedSurgeActive = false
local speedSurgeTempo = false
local lowGravityActive = false
local roundPhase = "waiting"
local lastRoundNumber = nil
local readyPose = 0
local launchWeight = 0
local impactWeight = 0
local impactSide = 0
local impactForward = 0
local jumpWeight = 0
local fallWeight = 0
local lastSpeed = 0
local lastMoveDirection = Vector3.zero
local brakePose = 0
local turnPose = 0
local startPose = 0
local skidPose = 0
local cutPose = 0
local ascentReachPose = 0
local descentBracePose = 0
local lastGroundCueAt = -math.huge
local baseC0 = setmetatable({}, {__mode = "k"})
local bindSerial = 0
local humanoidStateConnection = nil
local rigDescendantConnection = nil
local rigPoseScale = 0
local emoteBlend = 1
local nativeExclusive = false
local drive = 0
local H = Enum.HumanoidStateType

local function jointReferences()
    return {
        waist = waist, rootJoint = rootJoint,
        leftHip = leftHip, rightHip = rightHip,
        leftKnee = leftKnee, rightKnee = rightKnee,
        leftShoulder = leftShoulder, rightShoulder = rightShoulder,
    }
end

local function restoreMotor(joint)
    if not joint then return end
    local original = baseC0[joint]
    if original and joint.Parent then joint.C0 = original end
    baseC0[joint] = nil
end

local function resetMotors()
    -- A compact list is essential for R6: waist is intentionally nil.
    for _, joint in ipairs(BodyMotionRules.activeJoints(jointReferences())) do
        restoreMotor(joint)
    end
end

local function rememberBaseC0(joint)
    if joint and not baseC0[joint] then
        baseC0[joint] = joint.C0
    end
end

local function clearContact()
    airborne, peakFallSpeed, airborneSide, landingSide = false, 0, 0, 0
    airborneStartedAt, lastAirSampleAt = -math.huge, -math.huge
    landing, landingRecoveryStrength, landingRecoveryClock = 0, 0, 0
end

local function yieldToNative()
    if nativeExclusive then return end
    nativeExclusive = true
    clearContact()
    for _, joint in ipairs(BodyMotionRules.activeJoints(jointReferences())) do
        local original = baseC0[joint]
        if original and joint.Parent and joint.C0 ~= original then joint.C0 = original end
    end
    hasMotionBaseline = false
    lastMoveDirection = Vector3.zero
    drive, readyPose, startPose, skidPose, cutPose, turnPose, brakePose = 0, 0, 0, 0, 0, 0, 0
    jumpWeight, fallWeight, impactWeight, launchWeight = 0, 0, 0, 0
    impactSide, impactForward = 0, 0
    ascentReachPose, descentBracePose = 0, 0
end

local function exclusiveState(state)
    return state == H.Dead or state == H.Seated or state == H.Climbing
        or state == H.Swimming or state == H.Physics or state == H.Ragdoll
        or state == H.FallingDown or state == H.GettingUp
end

-- Idempotent joint repair: when an R6 or R15 joint arrives later,
-- capture its original C0 once, while never losing the previous binding.
-- A stale character's deferred callback cannot mutate the current rig.
local function attachRig(nextCharacter, serial)
    if serial ~= bindSerial or character ~= nextCharacter
        or player.Character ~= nextCharacter then
        return
    end
    local nextHumanoid = nextCharacter:FindFirstChildOfClass("Humanoid")
    local nextRoot = nextCharacter:FindFirstChild("HumanoidRootPart")
    if not nextHumanoid or not nextRoot or not nextRoot:IsA("BasePart") then
        return
    end
    local joints = BodyMotionRules.joints(nextCharacter, nextHumanoid.RigType)
    if not joints then return end

    if humanoid ~= nextHumanoid then
        if humanoidStateConnection then
            humanoidStateConnection:Disconnect()
            humanoidStateConnection = nil
        end
        humanoid = nextHumanoid
        previouslyGrounded = humanoid.FloorMaterial ~= Enum.Material.Air
        hasMotionBaseline = false
        humanoidStateConnection = humanoid.StateChanged:Connect(function(_, state)
            if serial ~= bindSerial then return end
            if exclusiveState(state) then yieldToNative() return end
            if state == Enum.HumanoidStateType.Jumping then
                -- A new takeoff cannot inherit the preceding landing.
                clearContact()
                jumpWeight = math.max(jumpWeight, 1)
            elseif state == Enum.HumanoidStateType.Freefall then
                if not airborne then
                    airborne = true
                    airborneStartedAt = os.clock()
                    peakFallSpeed = 0
                end
                -- RootPart may stream out and be replaced without a new
                -- Humanoid. Always sample the live rig, not a captured old
                -- RootPart from the original StateChanged subscription.
                local currentRoot = root
                if currentRoot and currentRoot.Parent == nextCharacter then
                    peakFallSpeed = math.max(
                        peakFallSpeed,
                        math.max(0, -currentRoot.AssemblyLinearVelocity.Y)
                    )
                    lastAirSampleAt = os.clock()
                end
                landingRecoveryStrength = 0
                landingRecoveryClock = 0
            elseif airborne and (
                state == Enum.HumanoidStateType.Landed
                or state == Enum.HumanoidStateType.Running
                or state == Enum.HumanoidStateType.RunningNoPhysics
            ) then
                local now = os.clock()
                local fallSpeed = LocomotionDynamics.verifiedLandingSpeed(
                    peakFallSpeed, now - airborneStartedAt, now - lastAirSampleAt
                )
                local lateral = airborneSide
                clearContact()
                if fallSpeed > 20 then
                    landingSide = lateral
                    landing = math.max(landing,
                        math.clamp((fallSpeed - 20) / 60, 0.08, 0.65))
                    -- One impulse captured from the *real* fall speed.
                    -- The additive crouch / counterbalance plays entirely
                    -- locally and never influences the server's landing.
                    landingRecoveryStrength = math.clamp(
                        (fallSpeed - 16) / 58, 0, 0.85)
                    landingRecoveryClock = 0
                end
            end
        end)
    end

    root = nextRoot
    rigPoseScale = BodyMotionRules.rigPoseScale(nextHumanoid.RigType)
    local function refresh(oldJoint, newJoint)
        if oldJoint ~= newJoint then
            restoreMotor(oldJoint)
            rememberBaseC0(newJoint)
        end
        return newJoint
    end
    waist = refresh(waist, joints.waist)
    rootJoint = refresh(rootJoint, joints.rootJoint)
    leftHip = refresh(leftHip, joints.leftHip)
    rightHip = refresh(rightHip, joints.rightHip)
    leftKnee = refresh(leftKnee, joints.leftKnee)
    rightKnee = refresh(rightKnee, joints.rightKnee)
    leftShoulder = refresh(leftShoulder, joints.leftShoulder)
    rightShoulder = refresh(rightShoulder, joints.rightShoulder)
end

local function bind(nextCharacter)
    -- Initial task.spawn and CharacterAdded may arrive out of order. An
    -- obsolete character must never claim the current Motor6D owner.
    if player.Character ~= nextCharacter then return end
    bindSerial += 1
    local serial = bindSerial
    if humanoidStateConnection then
        humanoidStateConnection:Disconnect()
        humanoidStateConnection = nil
    end
    if rigDescendantConnection then
        rigDescendantConnection:Disconnect()
        rigDescendantConnection = nil
    end
    resetMotors()
    character = nextCharacter
    -- Block rendering on this rig until both body anchors are present.
    humanoid = nil
    root = nil
    waist = nil
    rootJoint = nil
    leftHip = nil
    rightHip = nil
    leftKnee = nil
    rightKnee = nil
    leftShoulder = nil
    rightShoulder = nil
    clearContact()
    nativeExclusive = false
    drive = 0
    celebrationKind = nil
    celebrationWeight = 0
    celebrationUntil = 0
    lastCelebrationRound = nil
    lastCelebrationKind = nil
    previouslyGrounded = false
    hasMotionBaseline = false
    launchWeight = 0
    impactWeight = 0
    impactSide = 0
    impactForward = 0
    jumpWeight = 0
    fallWeight = 0
    lastSpeed = 0
    lastMoveDirection = Vector3.zero
    brakePose = 0
    turnPose = 0
    startPose = 0
    skidPose = 0
    cutPose = 0
    ascentReachPose = 0
    descentBracePose = 0
    lastGroundCueAt = -math.huge
    readyPose = 0
    rigPoseScale = 0
    emoteBlend = 1

    -- One observer heals late-streamed Motor6Ds without a polling loop,
    -- including R6 rigs with a delayed Torso or RootJoint.
    rigDescendantConnection = nextCharacter.DescendantAdded:Connect(function(item)
        if item:IsA("Motor6D") or item:IsA("Humanoid")
            or (item:IsA("BasePart") and (
                item.Name == "Torso" or item.Name == "UpperTorso"
                or item.Name == "LowerTorso" or item.Name == "HumanoidRootPart"
            )) then
            task.defer(attachRig, nextCharacter, serial)
        end
    end)

    attachRig(nextCharacter, serial)
    if not humanoid then nextCharacter:WaitForChild("Humanoid", 5) end
    if not root then nextCharacter:WaitForChild("HumanoidRootPart", 5) end
    attachRig(nextCharacter, serial)
end

if player.Character then
    task.spawn(bind, player.Character)
end
player.CharacterAdded:Connect(bind)
player.CharacterRemoving:Connect(function(removingCharacter)
    -- CharacterRemoving from an earlier rig can arrive AFTER the new
    -- CharacterAdded. Releasing its motors must not erase the new owner.
    if character ~= removingCharacter then return end
    bindSerial += 1
    if humanoidStateConnection then
        humanoidStateConnection:Disconnect()
        humanoidStateConnection = nil
    end
    if rigDescendantConnection then
        rigDescendantConnection:Disconnect()
        rigDescendantConnection = nil
    end
    resetMotors()
    character = nil
    humanoid = nil
    root = nil
    waist = nil
    rootJoint = nil
    leftHip = nil
    rightHip = nil
    leftKnee = nil
    rightKnee = nil
    leftShoulder = nil
    rightShoulder = nil
    rigPoseScale = 0
    emoteBlend = 1
end)

local function expAlpha(speed, dt)
    return 1 - math.exp(-speed * math.max(0, dt))
end

stateEvent.OnClientEvent:Connect(function(state)
    if type(state) ~= "table" then return end
    local candidate = tonumber(state.roundNumber)
    local number = candidate and candidate == candidate
        and candidate >= 1 and candidate < math.huge
        and candidate == math.floor(candidate) and candidate or nil
    if number and lastRoundNumber and number < lastRoundNumber then
        return
    end
    local newRound = number ~= nil and lastRoundNumber ~= nil
        and number ~= lastRoundNumber
    if number then lastRoundNumber = number end
    local oldPhase = roundPhase
    local nextPhase = tostring(state.phase or "waiting")
    local surge = false
    local lowGravity = false
    if nextPhase == "round" then
        for _, id in ipairs(type(state.disasterIds) == "table"
            and state.disasterIds or {}) do
            if id == "SpeedSurge" then
                surge = true
            elseif id == "LowGravity" then
                lowGravity = true
            end
        end
    end
    roundPhase = nextPhase
    speedSurgeActive = surge
    speedSurgeTempo = surge and (state.speedTempoPhase == "Surge" or state.speedTempoPhase == "Recover")
    lowGravityActive = lowGravity
    -- Ground decals and skid cues are short-lived. Repeated RoundState
    -- heartbeats must not destroy them; only actual phase/round changes
    -- invalidate the previous match's cosmetics and cue cooldown.
    if oldPhase ~= roundPhase or newRound then
        clearContact()
        hasMotionBaseline = false
        lastMoveDirection = Vector3.zero
        GroundFx.clear()
        lastGroundCueAt = -math.huge
        if newRound or roundPhase == "ready"
            or roundPhase == "waiting" or roundPhase == "intermission" then
            -- A previous winner must never enter the next match still
            -- wearing the old post-result body celebration pose.
            celebrationKind = nil
            celebrationWeight, celebrationUntil = 0, 0
        end
    end
end)

player:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    if player:GetAttribute("ReduceMotion") == true then
        GroundFx.clear()
    end
end)

player:GetAttributeChangedSignal("VfxQualityTier"):Connect(function()
    if VfxQuality.deviceTier(
        player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled
    ).Name == "Low" then
        GroundFx.clear()
    end
end)

mechanicFeedbackEvent.OnClientEvent:Connect(function(payload)
    if player:GetAttribute("ReduceMotion") == true
        or not ArenaMechanicReceipt.isCurrent(payload, roundPhase, lastRoundNumber,
            player, workspace:GetServerTimeNow()) or payload.relay == true then
        return
    end
    launchWeight = math.max(launchWeight,
        payload.overdrive == true and 1 or 0.72)
end)

hazardImpactEvent.OnClientEvent:Connect(function(payload)
    if not ImpactSetpieceRules.isForRound(payload, roundPhase, lastRoundNumber)
        or player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true
        or player:GetAttribute("ReduceMotion") == true
        or type(payload) ~= "table"
        or not root or root.Parent ~= character
    then
        return
    end

    local position = payload.position
    if not CharacterReactionRules.validPosition(position) then
        return
    end
    local radius = tonumber(payload.radius)
    if radius and (radius ~= radius or math.abs(radius) == math.huge
        or radius <= 0) then
        return
    end

    local proximity, side, forward = BodyMotionRules.blastResponse(
        root.CFrame, position, radius
    )
    if proximity > 0 then
        -- Keep the existing soft impulse envelope; new directional accents
        -- follow the hazard instead of rotating the player's character.
        if proximity * 0.82 >= impactWeight then
            impactSide = side
            impactForward = forward
        end
        impactWeight = math.max(impactWeight, proximity * 0.82)
    end
end)

feedbackEvent.OnClientEvent:Connect(function(feedback)
    if player:GetAttribute("ReduceMotion") == true
        or not ResultPresentation.acceptReceipt(
            feedback, roundPhase, lastRoundNumber, lastRoundNumber
        ) then
        return
    end
    local receiptRound = tonumber(feedback.roundNumber)
    if lastRoundNumber and receiptRound ~= lastRoundNumber then
        return
    end

    local survived = feedback.survived == true
    local momentumBest = math.max(0, math.floor(tonumber(feedback.momentumBest) or 0))
    local masterRound = survived
        and feedback.challengeCompleted == true
        and momentumBest >= 4
    local kind = masterRound and "master"
        or (survived and "survive" or "eliminated")
    -- A personalized receipt may legitimately upgrade a pending preview
    -- from survive to master. Identical duplicates must not restart pose.
    if receiptRound == lastCelebrationRound
        and kind == lastCelebrationKind then
        return
    end
    lastCelebrationRound, lastCelebrationKind = receiptRound, kind
    celebrationKind = kind
    celebrationWeight = 1
    celebrationUntil = os.clock()
        + (masterRound and 1.35 or (survived and 0.95 or 0.65))
end)

local function celebrationTargets(weight)
    if not celebrationKind or weight <= 0.001 then
        return CFrame.identity,
            CFrame.identity,
            CFrame.identity,
            CFrame.identity,
            CFrame.identity,
            CFrame.identity
    end

    if celebrationKind == "master" then
        return CFrame.Angles(math.rad(-7) * weight, 0, 0),
            CFrame.Angles(math.rad(-62) * weight, 0, math.rad(-26) * weight),
            CFrame.Angles(math.rad(-62) * weight, 0, math.rad(26) * weight),
            CFrame.new(0, 0.055 * weight, 0)
                * CFrame.Angles(math.rad(-2.5) * weight, 0, 0),
            CFrame.Angles(math.rad(4) * weight, 0, math.rad(-3) * weight),
            CFrame.Angles(math.rad(-4) * weight, 0, math.rad(3) * weight)
    elseif celebrationKind == "survive" then
        return CFrame.Angles(math.rad(-4) * weight, 0, 0),
            CFrame.Angles(math.rad(-23) * weight, 0, math.rad(-14) * weight),
            CFrame.Angles(math.rad(-23) * weight, 0, math.rad(14) * weight),
            CFrame.new(0, 0.025 * weight, 0),
            CFrame.Angles(math.rad(2) * weight, 0, math.rad(-1.5) * weight),
            CFrame.Angles(math.rad(-2) * weight, 0, math.rad(1.5) * weight)
    end

    return CFrame.Angles(math.rad(9) * weight, 0, 0),
        CFrame.Angles(math.rad(14) * weight, 0, math.rad(9) * weight),
        CFrame.Angles(math.rad(14) * weight, 0, math.rad(-9) * weight),
        CFrame.new(0, -0.055 * weight, 0)
            * CFrame.Angles(math.rad(3) * weight, 0, 0),
        CFrame.Angles(math.rad(5) * weight, 0, math.rad(3) * weight),
        CFrame.Angles(math.rad(5) * weight, 0, math.rad(-3) * weight)
end

RunService:BindToRenderStep(
    "ChaosBodyFeel",
    Enum.RenderPriority.Character.Value + 1,
    function(dt)
        -- Android app suspension can hand the render callback a long dt.
        -- Clamp only cosmetic spring and blend advancement; simulation and
        -- server-authoritative velocity are never altered.
        local rawDt = tonumber(dt) or 0
        if rawDt ~= rawDt or rawDt < 0 then return end
        local interrupted = rawDt > 0.30
        dt = math.min(rawDt, 1 / 15)
        if player.Character ~= character
            or not root or root.Parent ~= character
            or not humanoid or humanoid.Parent ~= character then
            return
        end
        if rigPoseScale == 0 or (not waist and not rootJoint) then
            return
        end

        local nativeState = humanoid:GetState()
        if humanoid.Health <= 0 or exclusiveState(nativeState) then
            yieldToNative()
            return
        end
        nativeExclusive = false
        local velocity = root.AssemblyLinearVelocity
        local localVelocity = root.CFrame:VectorToObjectSpace(Vector3.new(velocity.X, 0, velocity.Z))
        local nowSample = os.clock()
        local isFreefall = nativeState == H.Freefall
            and humanoid.FloorMaterial == Enum.Material.Air
        if interrupted then
            -- A suspended Android app must not replay an old impact.
            clearContact()
        end
        if isFreefall then
            if not airborne then
                airborne = true
                airborneStartedAt = nowSample
                peakFallSpeed = 0
            end
            peakFallSpeed = math.max(peakFallSpeed, math.max(0, -velocity.Y))
            if velocity.Y < -6 then
                local target = math.clamp(localVelocity.X / 16, -1, 1)
                airborneSide += (target - airborneSide) * expAlpha(14, dt)
            end
            lastAirSampleAt = nowSample
        end
        local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
        local moving = humanoid.MoveDirection.Magnitude > 0.05 and speed > 2.5
        local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
        -- A streamed-in avatar already moving at full speed must not
        -- create a fictitious acceleration or brake on its first sample.
        local settledGroundContact = grounded and previouslyGrounded
            and hasMotionBaseline
        previouslyGrounded = grounded
        hasMotionBaseline = not interrupted
        local reduced = player:GetAttribute("ReduceMotion") == true
        -- Native Showtime Action tracks take priority while dancing.
        -- Blend C0 corrections to neutral without stopping the track.
        emoteBlend = BodyMotionRules.emotePoseBlend(
            emoteBlend, player:GetAttribute("ChaosShowtimeEmoteActive") == true,
            dt
        )
        local scale = BodyMotionRules.motionScale(reduced)

        local acceleration = (speed - lastSpeed) / math.max(dt, 1 / 240)
        -- A fresh touchdown or resumed frame is not a genuine sprint
        -- launch, hard brake or pivot. Keep the landing's separate pose.
        if not settledGroundContact or interrupted then
            acceleration = 0
        end
        local launchTarget, skidTarget = LocomotionDynamics.acceleration(
            speed, lastSpeed, dt, settledGroundContact and not interrupted
        )
        -- Never turn a background/resume speed delta into a fake sprint,
        -- skid or ground VFX. Sample the new physical speed as baseline.
        if interrupted then
            launchTarget, skidTarget = 0, 0
        end
        lastSpeed = speed
        local cosmeticTier = VfxQuality.deviceTier(
            player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled
        ).Name
        local dynamicScale = LocomotionDynamics.profile(
            cosmeticTier, reduced
        )
        startPose += (launchTarget - startPose) * expAlpha(11, dt)
        skidPose += (skidTarget - skidPose) * expAlpha(12, dt)

        local moveDirection = humanoid.MoveDirection
        local previousMoveDirection = lastMoveDirection
        local signedTurn, turnSeverity = BodyMotionRules.turnResponse(
            previousMoveDirection,
            moveDirection
        )
        if interrupted or not settledGroundContact then
            signedTurn, turnSeverity = 0, 0
        end
        lastMoveDirection = moveDirection.Magnitude > 0.05 and moveDirection or Vector3.zero

        local brakeTarget = BodyMotionRules.brakeWeight(acceleration, moving)
        brakePose += (brakeTarget - brakePose) * expAlpha(10, dt)
        local cutTarget = LocomotionDynamics.cut(
            previousMoveDirection, moveDirection, speed,
            settledGroundContact and not interrupted
        )
        if interrupted then cutTarget = 0 end
        cutPose += (cutTarget - cutPose) * expAlpha(11, dt)

        local cue, cueStrength = LocomotionDynamics.groundCue(
            launchTarget, skidTarget, cutTarget,
            cosmeticTier, reduced, roundPhase
        )
        local now = os.clock()
        if cue and LocomotionDynamics.footworkEligible(
            roundPhase, player:GetAttribute("RoundParticipant"),
            player:GetAttribute("RoundEliminated"), humanoid.Health
        ) and now - lastGroundCueAt >= 0.55 then
            -- No extra per-frame loop: only a brief geometry burst for a
            -- grounded start, hard-stop skid or high-speed planted pivot.
            local contact = GroundFx.emit(
                root, cue, cueStrength, cosmeticTier
            )
            if contact then
                lastGroundCueAt = now
            end
        end
        local turnTarget = signedTurn * turnSeverity
        turnPose += (turnTarget - turnPose) * expAlpha(9, dt)

        local readyTarget = BodyMotionRules.readyStance(
            roundPhase,
            grounded,
            speed
        )
        readyPose += (readyTarget - readyPose) * expAlpha(
            readyTarget > readyPose and 9 or 12,
            dt
        )

        -- Native walk/run clips alone own the foot cadence. Do not mix
        -- in an independent sinusoid that drifts against every avatar pack.
        -- Intentional movement governs upper body weight, not a phase clock.
        local heading = speed > 1 and (moveDirection.X * velocity.X
            + moveDirection.Z * velocity.Z) / speed or 0
        local driveTarget = LocomotionDynamics.driveWeight(
            heading, speed, moving, grounded)
        drive += (driveTarget - drive) * expAlpha(12, dt)
        local ascentTarget, descentTarget = LocomotionDynamics.flight(
            velocity.Y, grounded, lowGravityActive
        )
        ascentReachPose += (ascentTarget - ascentReachPose) * expAlpha(9, dt)
        descentBracePose += (descentTarget - descentBracePose) * expAlpha(11, dt)

        landing *= math.exp(-dt * 11)
        launchWeight *= math.exp(-dt * 4.8)
        impactWeight *= math.exp(-dt * 8.5)
        impactSide *= math.exp(-dt * 7.2)
        impactForward *= math.exp(-dt * 7.2)
        jumpWeight *= math.exp(-dt * 6.5)

        if not grounded then
            local downward = math.clamp(-velocity.Y / 46, 0, 1)
            local upward = math.clamp(velocity.Y / 42, 0, 1)
            fallWeight = math.max(
                fallWeight * math.exp(-dt * 4.2),
                downward * (lowGravityActive and 0.45 or 1)
            )
            jumpWeight = math.max(jumpWeight, upward * 0.42)
        else
            fallWeight *= math.exp(-dt * 12)
        end
        local forward = math.clamp(-localVelocity.Z / 42, -1, 1)
        local side = math.clamp(localVelocity.X / 38, -1, 1)
        local moveWeight = drive

        if celebrationKind then
            if os.clock() <= celebrationUntil then
                celebrationWeight = math.min(1, celebrationWeight + dt * 8)
            else
                celebrationWeight *= math.exp(-dt * 5.5)
                if celebrationWeight < 0.01 then
                    celebrationKind = nil
                    celebrationWeight = 0
                end
            end
        end

        local celebrationScale = reduced and 0 or celebrationWeight
        local celebrationWaist,
            celebrationLeftShoulder,
            celebrationRightShoulder,
            celebrationRoot,
            celebrationLeftHip,
            celebrationRightHip = celebrationTargets(celebrationScale)

        local landingCompression, landingRebound = 0, 0
        if grounded and landingRecoveryStrength > 0 then
            landingRecoveryClock += dt
            landingCompression, landingRebound = LocomotionDynamics.landingRecovery(
                landingRecoveryStrength, landingRecoveryClock)
            if landingRecoveryClock >= 0.36 then
                landingRecoveryStrength = 0
                landingSide = 0
            end
        end
        landingCompression *= dynamicScale
        landingRebound *= dynamicScale

        local surgeBonus = speedSurgeActive and LocomotionDynamics.footworkEligible(
            roundPhase, player:GetAttribute("RoundParticipant"),
            player:GetAttribute("RoundEliminated"), humanoid.Health
        ) and SpeedSurgeFeedback.appliedBonus(humanoid:GetAttribute("SpeedSurgeProfile"),
            lastRoundNumber, humanoid.WalkSpeed, speedSurgeTempo) or 0
        local surgeLean = 3.1 * SpeedSurgeFeedback.drive(
            surgeBonus, speed, heading, grounded, moving, reduced)
        local moonFloat = lowGravityActive and not grounded
            and math.sin(os.clock() * 2.0) * 1.4
            or 0
        local actionPitch = (
            -launchWeight * 8.5
            - jumpWeight * 4.0
            + fallWeight * 5.5
            + impactWeight * 4.2
        ) * scale
        local actionRoll = (
            impactWeight * math.sin(os.clock() * 24) * math.rad(1.8)
            + impactSide * impactWeight * math.rad(6.0)
        ) * scale

        local waistTarget = CFrame.Angles(
            math.rad(
                -3.2 * forward * moveWeight
                - landing * 5.5
                - landingCompression * 4.6 + landingRebound * 2.2
                - readyPose * 5.2
                - surgeLean
                + moonFloat
                + brakePose * 4.0
                + impactForward * impactWeight * 4.8
            ) * scale
                + math.rad(
                    -startPose * 3.8 + skidPose * 5.0
                    + descentBracePose * 2.2
                ) * dynamicScale
                + math.rad(actionPitch),
            math.rad(turnPose * 3.2 + impactSide * impactWeight * 3.8) * scale,
            math.rad(
                -3.8 * side * moveWeight
                - turnPose * 1.6
            ) * scale + actionRoll
                + math.rad(cutPose * 5.5 - landingSide * landingCompression * 4.5) * dynamicScale
        ) * celebrationWaist
        local rootTarget = CFrame.new(
            0,
            grounded and (
                -0.035 * moveWeight - landing * 0.075
                - landingCompression * 0.085 + landingRebound * 0.025
                - skidPose * 0.025
            ) * scale or (-0.03 * jumpWeight + 0.025 * fallWeight) * scale,
            0
        ) * CFrame.Angles(
            math.rad(
                1.4 * forward * moveWeight
                + landing * 2.4
                + landingCompression * 3.1 - landingRebound * 1.6
                - launchWeight * 3.5
                + readyPose * 2.8
                + fallWeight * 2.0
                - brakePose * 1.8
            ) * scale
                + math.rad(-startPose * 2.2 + skidPose * 3.6) * dynamicScale,
            math.rad(turnPose * 1.4) * scale,
            math.rad(
                1.6 * side * moveWeight
                + turnPose * 1.1
            ) * scale
                + math.rad(-cutPose * 3.8) * dynamicScale
        ) * celebrationRoot

        local hipCounter = math.rad(
            1.5 * side * moveWeight
            + turnPose * 1.2
        ) * scale
        local moonLeg = lowGravityActive and not grounded and math.rad(4.5) * scale or 0
        local tuck = math.rad(
            (jumpWeight * 9.0)
            + (fallWeight * 5.5)
            + (readyPose * 3.6)
        ) * scale + math.rad(landingCompression * 4.5
            - landingRebound * 2.2)
        local pivotHip = math.rad(cutPose * 3.0) * dynamicScale
        local brakeKnee = math.rad(skidPose * 4.2) * dynamicScale
        local leftTarget = CFrame.Angles(
            moonLeg + tuck + brakeKnee,
            0,
            hipCounter + pivotHip
        ) * celebrationLeftHip
        local rightTarget = CFrame.Angles(
            -moonLeg + tuck + brakeKnee,
            0,
            hipCounter - pivotHip
        ) * celebrationRightHip

        local actionArmPitch = math.rad(
            -launchWeight * 24
            - readyPose * 7.5
            + jumpWeight * 10
            + fallWeight * 18
            - landing * 11
        ) * scale + math.rad(landingCompression * 8.0
            - landingRebound * 4.0)
        local impactArmRoll = math.rad(impactWeight * 11) * scale
        local impactAsymmetry = math.rad(impactSide * impactWeight * 9) * scale
        local turnArm = math.rad(turnPose * 4.0) * scale
        local reachArm = math.rad(
            ascentReachPose * 8.0 - descentBracePose * 10.5
            - startPose * 7.2 + skidPose * 6.4
        ) * dynamicScale
        local cutArm = math.rad(cutPose * 5.5) * dynamicScale
        local leftActionShoulder = CFrame.Angles(
            actionArmPitch + reachArm,
            turnArm,
            -impactArmRoll - cutArm - impactAsymmetry
        )
        local rightActionShoulder = CFrame.Angles(
            actionArmPitch + reachArm,
            -turnArm,
            impactArmRoll + cutArm - impactAsymmetry
        )

        local alpha = expAlpha(grounded and 11 or 7, dt)

        local function applyOffset(joint, offset)
            local original = joint and baseC0[joint]
            if joint and original then
                -- R15 keeps the original motion layer. R6 preserves the
                -- same cues at a more restrained joint amplitude.
                local addition = rigPoseScale == 1 and offset
                    or CFrame.identity:Lerp(offset, rigPoseScale)
                local layered = CFrame.identity:Lerp(addition, emoteBlend)
                local target = BodyMotionRules.motorTarget(original, layered)
                if joint.C0 ~= target then joint.C0 = joint.C0:Lerp(target, alpha) end
            end
        end

        applyOffset(waist, waistTarget)
        applyOffset(rootJoint, rootTarget)
        applyOffset(leftHip, leftTarget)
        applyOffset(rightHip, rightTarget)
        -- Only R15 has knees. Flex once at contact, with a small lateral
        -- bias from the verified descent, and no looping knee swing.
        if leftKnee or rightKnee then
            local bend = math.rad(10.5 * landingCompression)
            local bias = landingSide * 0.23
            applyOffset(leftKnee, CFrame.Angles(-bend * (1 - bias), 0, 0))
            applyOffset(rightKnee, CFrame.Angles(-bend * (1 + bias), 0, 0))
        end
        applyOffset(
            leftShoulder,
            leftActionShoulder * celebrationLeftShoulder
        )
        applyOffset(
            rightShoulder,
            rightActionShoulder * celebrationRightShoulder
        )
    end
)
