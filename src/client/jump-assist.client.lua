-- Preserve short coyote/buffered jumps without leaking input into an old rig.
-- Character and Humanoid replication may complete after a rapid respawn.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local MovementAssistRules = require(ReplicatedStorage.Shared.MovementAssistRules)

local player = Players.LocalPlayer
local character = nil
local humanoid = nil
local floorConnection = nil
local stateConnection = nil
local freezeConnection = nil
local childAddedConnection = nil
local childRemovedConnection = nil
local bindVersion = 0
local leftGroundAt = -math.huge
local groundedContact = false
local bufferedUntil = -math.huge
local coyoteConsumed = true

local function clearCoyote()
    groundedContact = false
    leftGroundAt = -math.huge
    coyoteConsumed = true
end

local function clearJumpIntent()
    clearCoyote()
    bufferedUntil = -math.huge
end

local function detachHumanoid()
    if floorConnection then floorConnection:Disconnect(); floorConnection = nil end
    if stateConnection then stateConnection:Disconnect(); stateConnection = nil end
    if freezeConnection then freezeConnection:Disconnect(); freezeConnection = nil end
    humanoid = nil
    clearJumpIntent()
end

local function disconnect()
    bindVersion += 1
    detachHumanoid()
    if childAddedConnection then
        childAddedConnection:Disconnect()
        childAddedConnection = nil
    end
    if childRemovedConnection then
        childRemovedConnection:Disconnect()
        childRemovedConnection = nil
    end
    character = nil

end

local function isCurrent(version, boundCharacter, boundHumanoid)
    return bindVersion == version
        and character == boundCharacter
        and player.Character == boundCharacter
        and humanoid == boundHumanoid
        and boundHumanoid ~= nil
        and boundHumanoid.Parent == boundCharacter
end

local function jumpEnabled(h)
    return h ~= nil and h:GetAttribute("ChaosFrozen") ~= true and MovementAssistRules.jumpEnabled(
        h.Health,
        h.UseJumpPower,
        h.JumpPower,
        h.JumpHeight,
        h:GetStateEnabled(Enum.HumanoidStateType.Jumping)
    )
end

-- Running on a single material can generate no signal for minutes.
-- Stamp the FIRST loss of confirmed contact, not the last material or
-- state change while grounded. Either the floor or state can lead.
local function syncContact(grounded, state, enabled, now)
    if not enabled or not MovementAssistRules.stateAllowsJump(state)
        or state == Enum.HumanoidStateType.Jumping then
        clearCoyote()
    elseif grounded and MovementAssistRules.groundedState(state) then
        if not groundedContact then
            groundedContact = true
            leftGroundAt = -math.huge
            coyoteConsumed = false
        end
    elseif groundedContact then
        if state == Enum.HumanoidStateType.Freefall
            or (not grounded and MovementAssistRules.groundedState(state)) then
            groundedContact = false
            leftGroundAt = now
        else
            clearCoyote()
        end
    end
end

local function syncHumanoidContact(active)
    syncContact(active.FloorMaterial ~= Enum.Material.Air,
        active:GetState(), jumpEnabled(active), os.clock())
end

local function requestAssistedJump()
    local active = humanoid
    if not active or character ~= player.Character or active.Parent ~= character then
        return
    end

    local now = os.clock()
    local grounded = active.FloorMaterial ~= Enum.Material.Air
    local state = active:GetState()

    local enabled = jumpEnabled(active)
    syncContact(grounded, state, enabled, now)
    local action = MovementAssistRules.requestAction(grounded, state, enabled)
    if action == "native" then
        bufferedUntil = -math.huge
        -- A native jump request owns this contact. Do not grant a
        -- second assisted takeoff if the departure signals arrive first.
        coyoteConsumed = true
        return
    elseif action == "landing" then
        bufferedUntil = MovementAssistRules.bufferUntil(now)
        return
    elseif action ~= "air" then
        bufferedUntil = -math.huge
        return
    end

    if MovementAssistRules.canCoyoteJump(false, now - leftGroundAt, state, enabled, coyoteConsumed) then
        coyoteConsumed = true
        bufferedUntil = -math.huge
        active.Jump = true
        return
    end
    bufferedUntil = MovementAssistRules.bufferUntil(now)
end

local function bindCharacter(nextCharacter)
    if player.Character ~= nextCharacter then return end

    disconnect()
    local version = bindVersion
    character = nextCharacter

    -- There is NO timeout. Android streaming and delayed avatar assembly
    -- can take longer than WaitForChild("Humanoid", 5): that old path
    -- silently left the player without any assisted jumping until respawn.
    -- Keep only two event subscriptions on the current character.
    local function attachIfReady()
        if bindVersion ~= version or character ~= nextCharacter
            or player.Character ~= nextCharacter then
            return
        end
        local nextHumanoid = nextCharacter:FindFirstChildOfClass("Humanoid")
        if not nextHumanoid or nextHumanoid.Parent ~= nextCharacter then
            return
        end
        if humanoid == nextHumanoid then return end

        detachHumanoid()
        humanoid = nextHumanoid
        syncHumanoidContact(nextHumanoid)

        local dispatchQueued = false
        local function dispatchBufferedLanding()
            if not isCurrent(version, nextCharacter, nextHumanoid)
                or dispatchQueued then return end
            local now = os.clock()
            if not MovementAssistRules.bufferActive(now, bufferedUntil) then
                bufferedUntil = -math.huge
                return
            end
            if not MovementAssistRules.canDispatchBufferedJump(
                now, bufferedUntil,
                nextHumanoid.FloorMaterial ~= Enum.Material.Air,
                nextHumanoid:GetState(), jumpEnabled(nextHumanoid)
            ) then
                return
            end
            dispatchQueued = true
            task.defer(function()
                dispatchQueued = false
                if not isCurrent(version, nextCharacter, nextHumanoid) then
                    return
                end
                local sampleTime = os.clock()
                if MovementAssistRules.canDispatchBufferedJump(
                    sampleTime, bufferedUntil,
                    nextHumanoid.FloorMaterial ~= Enum.Material.Air,
                    nextHumanoid:GetState(), jumpEnabled(nextHumanoid)
                ) then
                    -- One consumed request, even if FloorMaterial and
                    -- StateChanged both announce the same R15 landing.
                    bufferedUntil = -math.huge
                    coyoteConsumed = true
                    nextHumanoid.Jump = true
                end
            end)
        end

        floorConnection = nextHumanoid:GetPropertyChangedSignal(
            "FloorMaterial"
        ):Connect(function()
            if not isCurrent(version, nextCharacter, nextHumanoid) then
                return
            end
            syncHumanoidContact(nextHumanoid)
            if nextHumanoid.FloorMaterial ~= Enum.Material.Air then
                dispatchBufferedLanding()
            end
        end)

        stateConnection = nextHumanoid.StateChanged:Connect(function(_, state)
            if not isCurrent(version, nextCharacter, nextHumanoid) then
                return
            end
            if state == Enum.HumanoidStateType.Jumping then
                -- Normal jump already happened: no coyote double-tap.
                clearJumpIntent()
            elseif not MovementAssistRules.stateAllowsJump(state) then
                clearJumpIntent()
            end
            syncHumanoidContact(nextHumanoid)
            if MovementAssistRules.groundedState(state) then
                dispatchBufferedLanding()
            end
        end)

        freezeConnection = nextHumanoid:GetAttributeChangedSignal("ChaosFrozen"):Connect(function()
            -- A request held before the server's lock is never replayed
            -- when the lock clears, even if the stat updates straddle it.
            if not isCurrent(version, nextCharacter, nextHumanoid) then return end
            if nextHumanoid:GetAttribute("ChaosFrozen") == true then
                clearJumpIntent()
            else
                syncHumanoidContact(nextHumanoid)
            end
        end)
    end

    childAddedConnection = nextCharacter.ChildAdded:Connect(function(child)
        if child:IsA("Humanoid") then
            task.defer(attachIfReady)
        end
    end)
    childRemovedConnection = nextCharacter.ChildRemoved:Connect(function(child)
        if child == humanoid then
            detachHumanoid()
            -- Handle a second Humanoid already replicated before the
            -- removal event; never reattach to the old rig.
            task.defer(attachIfReady)
        end
    end)
    attachIfReady()
end

UserInputService.JumpRequest:Connect(requestAssistedJump)

player.CharacterAdded:Connect(bindCharacter)
player.CharacterRemoving:Connect(function(removingCharacter)
    -- A delayed removal for the previous rig must not unbind the new one.
    if character == removingCharacter then
        disconnect()
    end
end)
if player.Character then
    task.spawn(bindCharacter, player.Character)
end
