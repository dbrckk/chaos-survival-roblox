--!strict
-- Small, deterministic pose envelopes for the existing R15 body-feel owner.
-- This module NEVER writes Motor6Ds, Humanoids or camera transforms.
local LocomotionDynamics = {}

-- The default third-person camera is already the aiming reference.
-- On touch screens, passive speed-FOV/lean must not change apparent deck
-- width while the player is descending toward a narrow physical platform.
-- Genuine disaster and landing impacts retain their own feedback layers.
-- No changes to humanoid steering, forces, camera target or jump height.
function LocomotionDynamics.precisionCameraFactor(touch, phase, grounded, verticalSpeed)
    if touch ~= true or phase ~= "round" or grounded == true
        or type(verticalSpeed) ~= "number"
        or verticalSpeed ~= verticalSpeed or math.abs(verticalSpeed) == math.huge
        or verticalSpeed >= -3 then
        return 1
    end
    return 0.48
end

function LocomotionDynamics.profile(tier, reduced)
    if reduced == true then
        return 0.10
    end
    if tier == "Low" then
        return 0.35
    elseif tier == "Medium" then
        return 0.70
    end
    return 1
end

-- Physically sampled speed change, including deceleration after input release.
-- This fixes the old brakeWeight gate that required MoveDirection > 0.
function LocomotionDynamics.acceleration(speed, previousSpeed, dt, grounded)
    if not grounded or type(dt) ~= "number" or dt <= 0 then
        return 0, 0
    end
    local current = math.max(0, tonumber(speed) or 0)
    local previous = math.max(0, tonumber(previousSpeed) or current)
    local acceleration = (current - previous) / math.max(dt, 1 / 120)
    local launch = math.clamp((acceleration - 24) / 125, 0, 1)
    local stop = math.max(current, previous) > 1.0
        and math.clamp((-acceleration - 18) / 115, 0, 1) or 0
    return launch, stop
end

-- A 180-degree reversal has almost no cross product. Preserve a readable
-- sign for that pivot without imparting movement or turning the root.
function LocomotionDynamics.cut(previousDirection, currentDirection, speed, grounded)
    if not grounded or typeof(previousDirection) ~= "Vector3"
        or typeof(currentDirection) ~= "Vector3"
    then
        return 0, 0
    end
    local before = Vector3.new(previousDirection.X, 0, previousDirection.Z)
    local after = Vector3.new(currentDirection.X, 0, currentDirection.Z)
    if before.Magnitude < 0.1 or after.Magnitude < 0.1 then
        return 0, 0
    end

    local first = before.Unit
    local second = after.Unit
    local dot = math.clamp(first:Dot(second), -1, 1)
    local severity = math.clamp((1 - dot) * 0.5, 0, 1)
    local speedWeight = math.clamp((tonumber(speed) or 0) / 17, 0, 1)
    local amount = severity * speedWeight
    if amount < 0.025 then
        return 0, 0
    end

    local direction = first:Cross(second).Y
    if math.abs(direction) < 0.04 and severity > 0.88 then
        direction = first.X + first.Z >= 0 and 1 or -1
    end
    return (direction < 0 and -1 or 1) * amount, amount
end

function LocomotionDynamics.footPlant(strideClock, strideWeight, grounded)
    if not grounded then
        return 0
    end
    local weight = math.clamp(tonumber(strideWeight) or 0, 0, 1)
    local phase = tonumber(strideClock) or 0
    -- Two foot contacts per stride cycle, softened to avoid camera-like bob.
    return math.clamp((0.5 + 0.5 * math.cos(phase * 2)) * weight, 0, 1)
end

function LocomotionDynamics.flight(verticalVelocity, grounded, lowGravity)
    if grounded then
        return 0, 0
    end
    local velocity = tonumber(verticalVelocity) or 0
    local scale = lowGravity == true and 0.55 or 1
    return math.clamp((velocity - 5) / 40, 0, 1) * scale,
        math.clamp((-velocity - 7) / 35, 0, 1) * scale
end

-- Only a sampled, recent, nontrivial airborne descent may trigger
-- landing poses and camera reactions. StateChanged(Landed) can arrive after
-- native physics has already zeroed the velocity; the caller supplies the
-- greatest downward speed observed during the current fall instead.
-- Never replay an old impact after Android app suspension / frame stalls.
function LocomotionDynamics.verifiedLandingSpeed(
    peakDownwardSpeed, airborneSeconds, secondsSinceAirSample
)
    local speed = tonumber(peakDownwardSpeed)
    local airborne = tonumber(airborneSeconds)
    local sampleGap = tonumber(secondsSinceAirSample)
    local function finite(n)
        return type(n) == "number" and n == n
            and n > -math.huge and n < math.huge
    end
    if not finite(speed) or not finite(airborne) or not finite(sampleGap)
        or speed <= 20 or airborne < 0.10 or airborne > 15
        or sampleGap < 0 or sampleGap > 0.30 then
        return 0
    end
    return math.clamp(speed, 0, 180)
end

-- Three authored stages, not a continuous wobble: settle into the
-- contact, unload once, then return to the native running pose.
local function smooth(t)
    local x = math.clamp(t, 0, 1)
    return x * x * (3 - 2 * x)
end

function LocomotionDynamics.landingRecovery(strength, elapsed)
    local intensity = tonumber(strength)
    local t = tonumber(elapsed)
    if type(intensity) ~= "number" or intensity ~= intensity
        or math.abs(intensity) == math.huge
        or type(t) ~= "number" or t ~= t
        or math.abs(t) == math.huge or t < 0 or t >= 0.36 then
        return 0, 0
    end
    intensity = math.clamp(intensity, 0, 1)
    if t < 0.075 then
        return (0.32 + 0.68 * smooth(t / 0.075)) * intensity, 0
    elseif t < 0.21 then
        return (1 - smooth((t - 0.075) / 0.135)) * intensity, 0
    end
    local rise = smooth((t - 0.21) / 0.05)
    local settle = 1 - smooth((t - 0.26) / 0.10)
    return 0, 0.31 * intensity * rise * settle
end

-- Release the sprint overlay from the current input before the native
-- animation stops. Grounded side speed is not a request to run or turn.
function LocomotionDynamics.driveWeight(alignment, speed, input, grounded)
    if not grounded or input ~= true then return 0 end
    local pull = math.clamp((alignment - 0.10) / 0.70, 0, 1)
    return pull * math.clamp((speed - 2.5) / 14.5, 0, 1)
end

-- Match server-owned participation: spectators, late joiners and eliminated
-- players can still move, but must not leave active-survivor battle scuffs.
function LocomotionDynamics.footworkEligible(phase, participant, eliminated, health)
    return phase == "round" and participant == true and eliminated ~= true
        and type(health) == "number" and health > 0
end

-- Only meaningful grounded impulses emit a ground cue. Keep short-lived
-- scuffs separate from persistent footsteps and impact decals.
function LocomotionDynamics.groundCue(launch, skid, cut, tier, reduced, phase)
    if reduced == true or phase ~= "round" or tier == "Low" then
        return nil, 0
    end
    local braking = math.clamp(tonumber(skid) or 0, 0, 1)
    local turning = math.clamp(math.abs(tonumber(cut) or 0), 0, 1)
    local accelerating = math.clamp(tonumber(launch) or 0, 0, 1)
    if braking >= 0.68 then
        return "Skid", braking
    elseif turning >= 0.77 then
        return "Pivot", turning
    elseif accelerating >= 0.68 then
        return "Launch", accelerating
    end
    return nil, 0
end

return LocomotionDynamics
