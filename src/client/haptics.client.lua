local HapticService = game:GetService("HapticService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local ArenaMechanicReceipt = require(ReplicatedStorage.Shared.ArenaMechanicReceipt)
local HapticFeedbackRules = require(ReplicatedStorage.Shared.HapticFeedbackRules)
local ImpactSetpieceRules = require(ReplicatedStorage.Shared.ImpactSetpieceRules)
local NearMissVisualRules = require(ReplicatedStorage.Shared.NearMissVisualRules)
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local mechanicEvent = remotes:WaitForChild("ArenaMechanicFeedback")
local impactEvent = remotes:WaitForChild("HazardImpactFeedback")
local nearMissEvent = remotes:WaitForChild("HazardNearMiss")
local shardEvent = remotes:WaitForChild("ChaosShardCollected")
local feedbackEvent = remotes:WaitForChild("RoundFeedback")
local stateEvent = remotes:WaitForChild("RoundState")

local lastPulseAt = -math.huge
local activeUntil = -math.huge
local lastPriority = 0
local activeTarget
local windowFocused = true
local impactPhase = "waiting"
local impactRound = nil
local lastFinalRush = false
local lastOutcomeRound
local roundEpoch = 0
local dashConnection
local watchedCharacter
local pulseToken = 0

local function isGamepad(input)
    return input and input.Value >= Enum.UserInputType.Gamepad1.Value
        and input.Value <= Enum.UserInputType.Gamepad8.Value
end

local lastGamepad

local function activeInput()
    local lastInput = UserInputService:GetLastInputType()
    if isGamepad(lastInput) then lastGamepad = lastInput end
    local preferred = UserInputService.PreferredInput
    if preferred == Enum.PreferredInput.Touch then
        return UserInputService.TouchEnabled and Enum.UserInputType.Touch or nil
    end
    if preferred ~= Enum.PreferredInput.Gamepad or not UserInputService.GamepadEnabled then
        return nil
    end
    if lastGamepad and UserInputService:GetGamepadConnected(lastGamepad) then
        return lastGamepad
    end
    -- Stable fallback until the first input from one of the connected pads.
    local first
    for _, input in ipairs(UserInputService:GetConnectedGamepads()) do
        if not first or input.Value < first.Value then first = input end
    end
    return first
end

local function supported(inputType, motor)
    local okVibration, vibration = pcall(
        HapticService.IsVibrationSupported,
        HapticService,
        inputType
    )
    if not okVibration or vibration ~= true then
        return false
    end

    local okMotor, motorSupported = pcall(
        HapticService.IsMotorSupported,
        HapticService,
        inputType,
        motor
    )
    return okMotor and motorSupported == true
end

local function setMotor(inputType, motor, strength)
    pcall(
        HapticService.SetMotor,
        HapticService,
        inputType,
        motor,
        math.clamp(strength, 0, 1)
    )
end

local function stopAllMotors()
    pulseToken += 1
    if activeTarget then
        setMotor(activeTarget.inputType, activeTarget.motor, 0)
        activeTarget = nil
    end
    activeUntil = -math.huge
end

local routedInput = activeInput()
local function refreshRoute()
    local input = activeInput()
    if input ~= routedInput then
        routedInput = input
        -- Do not carry a delayed second beat over to a different device.
        roundEpoch += 1
        stopAllMotors()
    end
    return input
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshRoute)
-- refreshRoute reads current input even for deferred signal callbacks.
UserInputService.LastInputTypeChanged:Connect(refreshRoute)
UserInputService.GamepadConnected:Connect(refreshRoute)
UserInputService.GamepadDisconnected:Connect(refreshRoute)
UserInputService.WindowFocusReleased:Connect(function()
    windowFocused = false
    roundEpoch += 1
    stopAllMotors()
end)
UserInputService.WindowFocused:Connect(function()
    windowFocused = true
    refreshRoute()
end)

local function pulse(strength, duration, large, priority)
    if not windowFocused or player:GetAttribute("HapticsDisabled") == true then return end
    local input = refreshRoute()
    if not input then return end

    local reducedMotion = player:GetAttribute("ReduceMotion") == true
    local now = os.clock()
    if not HapticFeedbackRules.canPulse(
        now, lastPulseAt, activeUntil, priority, lastPriority, reducedMotion) then return end

    local scale = reducedMotion and 0.40 or 1
    local amount = math.clamp((tonumber(strength) or 0) * scale, 0, 1)
    if amount <= 0 then return end

    local motor = large and Enum.VibrationMotor.Large or Enum.VibrationMotor.Small
    if not supported(input, motor) then
        if not large or not supported(input, Enum.VibrationMotor.Small) then return end
        motor = Enum.VibrationMotor.Small
        amount *= 0.86
    end

    -- Only interrupt the current pulse after finding a supported motor.
    stopAllMotors()
    lastPulseAt = now
    local length = math.clamp(duration, 0.03, 0.22)
    activeUntil, lastPriority = now + length, priority
    activeTarget = {inputType = input, motor = motor}
    local token = pulseToken
    setMotor(input, motor, amount)

    task.delay(length, function()
        if token == pulseToken then stopAllMotors() end
    end)
    return true
end

local function liveCharacter()
    if impactPhase ~= "round" or player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true then return nil end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    return humanoid and humanoid.Health > 0 and character or nil
end

local function bindDash(character)
    if dashConnection then dashConnection:Disconnect(); dashConnection = nil end
    watchedCharacter = character
    if not character then return end
    -- Existing attributes are a baseline, not a fresh action.
    local previous = character:GetAttribute("PhaseDashHapticStamp")
    dashConnection = character:GetAttributeChangedSignal("PhaseDashHapticStamp"):Connect(function()
        local stamp = character:GetAttribute("PhaseDashHapticStamp")
        if watchedCharacter ~= character or stamp == previous then return end
        previous = stamp
        if liveCharacter() ~= character then return end
        local kind = HapticFeedbackRules.dashKind(stamp, impactRound, workspace:GetServerTimeNow())
        if kind == "relay" then
            pulse(0.42, 0.072, false, 32)
        elseif kind == "dash" then
            pulse(0.30, 0.052, false, 32)
        end
    end)
end

player.CharacterAdded:Connect(function(character)
    if character == player.Character then bindDash(character) end
end)
player.CharacterRemoving:Connect(function(character)
    if watchedCharacter == character then
        bindDash(nil)
        stopAllMotors()
    end
end)
bindDash(player.Character)

mechanicEvent.OnClientEvent:Connect(function(payload)
    if not ArenaMechanicReceipt.isCurrent(payload, impactPhase, impactRound, player,
        workspace:GetServerTimeNow()) or not liveCharacter() then return end
    if payload.relay == true then
        pulse(0.20, 0.05, false, 21)
    else
        pulse(payload.overdrive == true and 0.42 or 0.28, 0.07, false, 26)
    end
end)

impactEvent.OnClientEvent:Connect(function(payload)
    if not ImpactSetpieceRules.isForRound(payload, impactPhase, impactRound) then return end
    local character = liveCharacter()
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then return end

    local radius = ImpactSetpieceRules.safeRadius(payload.radius)
    local reach = math.max(22, radius * 5.2)
    local distance = (root.Position - payload.position).Magnitude
    if distance > reach then
        return
    end

    local proximity = 1 - math.clamp(distance / reach, 0, 1)
    pulse(0.18 + proximity * 0.62, 0.06 + proximity * 0.08,
        proximity > 0.52, proximity > 0.52 and 45 or 23)
end)

local acceptNearMiss = NearMissVisualRules.receiptObserver()
nearMissEvent.OnClientEvent:Connect(function(payload)
    if not acceptNearMiss(payload, impactPhase, impactRound,
        player:GetAttribute("RoundParticipant"), player:GetAttribute("RoundEliminated"),
        workspace:GetServerTimeNow()) then return end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end
    local strength = NearMissVisualRules.feedbackStrength(payload)
    pulse(0.16 + 0.18 * strength, payload.kind == "JumpShock" and 0.055 or 0.040, false, 25)
end)

shardEvent.OnClientEvent:Connect(function(payload)
    if type(payload) ~= "table" or payload.roundNumber ~= impactRound
        or not liveCharacter() then return end
    pulse(payload.golden == true and 0.34 or 0.17, 0.045, false, 10)
end)

local function currentOutcome(round)
    return type(round) == "number" and round == impactRound
        and (impactPhase == "round" or impactPhase == "result")
end

feedbackEvent.OnClientEvent:Connect(function(feedback)
    if type(feedback) ~= "table" or type(feedback.survived) ~= "boolean"
        or feedback.spectating == true or not currentOutcome(feedback.roundNumber)
        or lastOutcomeRound == feedback.roundNumber then return end
    local round = feedback.roundNumber
    lastOutcomeRound = round
    if feedback.survived then
        local played = pulse(0.30, 0.10, false, 50)
        local character = player.Character
        local epoch = roundEpoch
        if played and player:GetAttribute("ReduceMotion") ~= true then
            task.delay(0.145, function()
                refreshRoute()
                if currentOutcome(round) and roundEpoch == epoch
                    and player.Character == character
                    and player:GetAttribute("ReduceMotion") ~= true then
                    pulse(0.20, 0.07, false, 50)
                end
            end)
        end
    else
        pulse(0.34, 0.10, true, 50)
    end
end)

stateEvent.OnClientEvent:Connect(require(ReplicatedStorage.Shared.RoundSnapshotOrder).observer(function(state)
    local number = tonumber(state.roundNumber)
    if number and (number < 1 or number >= math.huge or number ~= math.floor(number)) then number = nil end
    if number and impactRound and number < impactRound then return end
    local sameLiveRound = impactPhase == "round" and state.phase == "round"
        and number ~= nil and number == impactRound
    if (number and number ~= impactRound)
        or (state.phase ~= impactPhase and not (impactPhase == "round" and state.phase == "result")) then
        roundEpoch += 1
        stopAllMotors()
    end
    if number then impactRound = number end
    impactPhase = state.phase
    local finalRush = state.phase == "round" and state.finalRush == true
    if sameLiveRound and finalRush and not lastFinalRush
        and state.botShowdown ~= true and liveCharacter() then
        -- The closing seconds outrank a pickup, pad or dash; a close
        -- impact or confirmed result still wins.
        pulse(0.30, 0.08, false, 36)
    end
    lastFinalRush = finalRush
end))

player:GetAttributeChangedSignal("RoundEliminated"):Connect(function()
    if player:GetAttribute("RoundEliminated") == true then stopAllMotors() end
end)

player:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    if player:GetAttribute("ReduceMotion") == true then
        roundEpoch += 1
        stopAllMotors()
    end
end)


player:GetAttributeChangedSignal("HapticsDisabled"):Connect(function()
    if player:GetAttribute("HapticsDisabled") == true then
        roundEpoch += 1
        stopAllMotors()
    end
end)
