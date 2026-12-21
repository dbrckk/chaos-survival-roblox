-- Native track controller. Event-driven, never commands a Humanoid or
-- touches a bot's shell, network ownership or pathfinding.
local Controller = {}

local MOVEMENT = {"idle", "walk", "run", "jump", "fall"}
local function finite(number)
    return type(number) == "number" and number == number and math.abs(number) < math.huge
end

local function stride(kind)
    return kind == "walk" or kind == "run"
end

function Controller.transitionPhase(fromKind, toKind, time, length)
    if not stride(fromKind) or not stride(toKind) or fromKind == toKind
        or not finite(time) or not finite(length) or length <= 0 or time < 0 then return nil end
    return (time / length) % 1
end

function Controller.bind(tracks, policy, gaitScale, humanoid, root, connections)
    local mode, active, rate = "ground", nil, nil
    local function present(kind, nextRate)
        local oldKind = active
        local desired = tracks[kind]
        if kind ~= active or (desired and not desired.IsPlaying) then
            local old = tracks[active]
            local phase = old and old.IsPlaying
                and Controller.transitionPhase(oldKind, kind, old.TimePosition, old.Length)
            local fade = kind == "jump" and 0.045
                or math.max(0.055, policy.locomotionTransition(oldKind, kind))
            for _, name in ipairs(MOVEMENT) do
                local track = tracks[name]
                if track and name ~= kind and track.IsPlaying then track:Stop(fade) end
            end
            if desired and not desired.IsPlaying then
                desired:Play(fade, 1, nextRate)
                if phase and desired.Length > 0 then
                    desired.TimePosition = phase * desired.Length
                end
            end
            active, rate = kind, nextRate
        elseif desired and (rate == nil or math.abs(nextRate - rate) >= 0.035) then
            desired:AdjustSpeed(nextRate)
            rate = nextRate
        end
    end

    local h = Enum.HumanoidStateType
    local function naturalRate(kind)
        return policy.animationPlaybackScale(kind, 1, gaitScale)
    end
    local function ground(speed)
        local kind, playback = policy.locomotionAnimation(speed, false, gaitScale, active)
        if kind ~= "idle" and not tracks[kind] then
            kind = kind == "walk" and "run" or "walk"
            local reference = kind == "walk" and 10 or 16
            playback = math.clamp((finite(speed) and speed or 0) / reference, 0.23, 1.8)
        end
        present(kind, kind == "idle" and naturalRate(kind) or playback)
    end
    local function physicalSpeed()
        if not root or not root.Parent then return 0 end
        local velocity = root.AssemblyLinearVelocity
        return math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
    end

    ground(0)
    connections[#connections + 1] = humanoid.Running:Connect(function(speed)
        if mode == "ground" and humanoid.Health > 0 then ground(speed) end
    end)
    connections[#connections + 1] = humanoid.StateChanged:Connect(function(_, state)
        if state == h.Dead or state == h.Physics or state == h.Ragdoll
            or state == h.Seated or state == h.Swimming or state == h.Climbing
            or state == h.FallingDown or state == h.GettingUp then
            mode = "native"
            present("native", 1)
        elseif state == h.Jumping and humanoid.Health > 0 then
            mode = "air"
            present("jump", naturalRate("jump"))
        elseif state == h.Freefall and humanoid.Health > 0 then
            mode = "air"
            present("fall", naturalRate("fall"))
        elseif (state == h.Landed or state == h.Running or state == h.RunningNoPhysics)
            and humanoid.Health > 0 then
            mode = "ground"
            -- Do not jump immediately to WalkSpeed when the bot's feet
            -- actually hit a wall or a landing. Same-kind state events
            -- do not tear down and restart a playing loop.
            ground(physicalSpeed())
        end
    end)
end

return Controller
