-- Four reusable, non-colliding contact brackets. A real collision
-- raycast anchors the preview; it never adds a platform or a movement buff.
-- Reused by the existing movement-feel render owner (no additional loop).
-- A red contact X also respects genuine server-authored disaster sweeps
-- and the actual width/phase of a Tower shutter. Never draw a false
-- cyan "safe" marker on a floor lane currently receiving a warning.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Rules = require(ReplicatedStorage.Shared.JumpLandingPreviewRules)
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)

local JumpLandingPreviewKit = {}

function JumpLandingPreviewKit.new(player)
    local folder = Instance.new("Folder")
    folder.Name = "JumpLandingPreviewLocal"
    folder.Parent = workspace

    local pieces = {}
    for index = 1, 4 do
        local part = Instance.new("Part")
        part.Name = "LandingContactBracket" .. index
        part.Size = Vector3.new(0.11, 0.045, 0.66)
        part.Material = Enum.Material.Neon
        part.Color = Color3.fromRGB(128, 224, 255)
        part.Transparency = 1
        part.Anchored = true
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.CastShadow = false
        part.Parent = folder
        pieces[index] = part
    end

    local nextSampleAt = 0
    local targetPart = nil
    local showing = false
    local lastSurfaceStatus = nil
    local lastTargetFrame, lastTargetSize

    -- Reuse one collision query rather than allocating RaycastParams and
    -- filter arrays ten times per second while the player is descending.
    -- Rebind only if streamed map sections are replaced or arrive late.
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Include
    rayParams.IgnoreWater = true
    rayParams.RespectCanCollide = true
    local observedArena = nil
    local observedBase = nil
    local observedPlatforms = nil
    local observedHelix = nil

    -- The server already creates live warning Parts at workspace root.
    -- Subscribe once; do not enumerate the full DataModel at 10 Hz while
    -- a player is airborne. Removed impacts disappear immediately from
    -- the next safety evaluation, even when their visual fade is mid-tween.
    local impactWarnings = {}
    local function trackImpact(part)
        if part:IsA("BasePart") and (part.Name == "MeteorWarning"
            or part.Name == "BombWarning") then
            impactWarnings[part] = true
        end
    end
    for _, part in ipairs(workspace:GetChildren()) do
        trackImpact(part)
    end
    workspace.ChildAdded:Connect(trackImpact)
    workspace.ChildRemoved:Connect(function(part)
        impactWarnings[part] = nil
    end)

    local function hide()
        -- No redundant property writes every RenderStep in the lobby or
        -- during a grounded run: Android needs the visual state, not 60Hz
        -- writes to the same four already-transparent Parts.
        if not showing and not targetPart then return end
        showing = false
        targetPart = nil
        lastSurfaceStatus = nil
        lastTargetFrame, lastTargetSize = nil, nil
        for _, part in ipairs(pieces) do
            part.Transparency = 1
        end
    end

    local function validSurface(hit)
        if not hit or hit.Normal.Y < 0.84
            or Rules.surfaceStatus(hit.Instance) == "Unavailable" then return false end
        local part = hit.Instance
        -- Rays see the whole arena, including solid scenery that would
        -- otherwise mask a lower platform. Do not mark the scenery itself.
        return part == observedBase or part:IsDescendantOf(observedPlatforms)
            or (observedHelix ~= nil and part:IsDescendantOf(observedHelix))
    end

    -- Inspect only currently tracked authoritative impact warnings and
    -- the three known mechanic folders, and only once a valid, near-term
    -- physical contact was raycast. No 10Hz workspace scan, extra collision
    -- rays, or second event/render owner.
    local function landingHazards(arena)
        local hazards = {}
        -- RoundLava is a non-queryable server hazard at workspace root,
        -- so collision rays cannot detect it. Its actual replicated
        -- surface must still turn the landing bracket into a danger X.
        local lava = workspace:FindFirstChild("RoundLava")
        if lava and lava:IsA("BasePart") then
            hazards[#hazards + 1] = lava
        end
        for marker in pairs(impactWarnings) do
            if marker.Parent == workspace then
                hazards[#hazards + 1] = marker
            else
                impactWarnings[marker] = nil
            end
        end
        local mechanics = arena and arena:FindFirstChild("Mechanics")
        if not mechanics then return hazards end
        for _, folderName in ipairs({
            "GridSweep", "HarborCargoSweep", "SkybridgeShutters",
        }) do
            local folder = mechanics:FindFirstChild(folderName)
            if folder then
                for _, candidate in ipairs(folder:GetChildren()) do
                    if candidate:IsA("BasePart")
                        and (candidate:GetAttribute("BridgeShutter") == true
                            or candidate.Name:match("^GridSweepBand%d+$")
                            or candidate.Name:match("^HarborSweepLane%d+$")) then
                        hazards[#hazards + 1] = candidate
                    end
                end
            end
        end
        return hazards
    end

    local function update(phase, root, humanoid, lunarActive, expectedArena)
        if not root or not root.Parent or not humanoid
            or not Rules.eligible(
                phase,
                player:GetAttribute("RoundParticipant"),
                player:GetAttribute("RoundEliminated"),
                humanoid.Health,
                humanoid:GetState(),
                humanoid.FloorMaterial ~= Enum.Material.Air,
                root.AssemblyLinearVelocity.Y
            )
        then
            hide()
            return
        end

        -- Collision and collapse can change between samples. Never leave a
        -- visible marker on a deck that has disappeared in the meantime.
        if targetPart and (not targetPart.Parent
            or Rules.surfaceStatus(targetPart) ~= lastSurfaceStatus
            or targetPart.CFrame ~= lastTargetFrame or targetPart.Size ~= lastTargetSize) then
            hide()
        end

        local now = os.clock()
        if now < nextSampleAt then return end
        nextSampleAt = now + Rules.SampleSeconds

        local generated = workspace:FindFirstChild("GeneratedMap")
        local arena = generated and generated:FindFirstChild("Arena")
        local base = arena and arena:FindFirstChild("Base")
        local platforms = arena and arena:FindFirstChild("Platforms")
        local helix = arena and arena:FindFirstChild("HelixCircuit")
        if not base or not platforms or expectedArena == nil
            or arena:GetAttribute("VariantId") ~= expectedArena then
            hide()
            return
        end

        if arena ~= observedArena or base ~= observedBase
            or platforms ~= observedPlatforms or helix ~= observedHelix then
            observedArena = arena
            observedBase = base
            observedPlatforms = platforms
            observedHelix = helix
            rayParams.FilterDescendantsInstances = {arena}
        end

        local worldGravity = workspace.Gravity
        local force = root:FindFirstChild("MoonGravityForce")
        local applied = force and force:IsA("VectorForce") and force.Enabled
            and force.RelativeTo == Enum.ActuatorRelativeTo.World
            and force.Attachment0 ~= nil and force.Attachment0.Parent == root
        local gravity = Rules.effectiveGravity(worldGravity, lunarActive or applied == true, root.AssemblyMass,
            applied and force.Force.Y or nil)
        if not gravity then hide() return end
        local goal = applied and force:GetAttribute("MoonGravityTideGoal") or nil

        local origin = root.Position + Vector3.new(0, 0.25, 0)
        local velocity = root.AssemblyLinearVelocity
        local horizontalVelocity = Vector3.new(velocity.X, 0, velocity.Z)
        local horizontalSpeed = horizontalVelocity.Magnitude
        local probes, checkApproach = Rules.probePlan(horizontalSpeed)
        local footOffset = root.Size.Y * 0.5 + humanoid.HipHeight
        local footY = root.Position.Y - footOffset

        -- A straight-down ray often hits the LOW base floor while the
        -- player is mid-jump over a gap between two higher decks. Probe the
        -- actual horizontal trajectory instead. This remains only a
        -- short-range visual estimate, with a confirmed physical landing
        -- target; no route prediction or gameplay authority.
        local bestCandidate = nil
        local bestTime = nil
        local bestError = math.huge
        for _, probeTime in ipairs(probes) do
            local offset = horizontalVelocity * probeTime
            if horizontalSpeed * probeTime > Rules.MaxHorizontalTravel then
                continue
            end
            local candidate = workspace:Raycast(
                origin + offset, Vector3.new(0, -24, 0), rayParams
            )
            if validSurface(candidate) then
                local contactTime = Rules.timeToSurface(
                    velocity.Y, gravity, footY - candidate.Position.Y
                )
                if Rules.probeMatches(probeTime, contactTime) then
                    local errorSeconds = math.abs(probeTime - contactTime)
                    -- Prefer first physical impact (the elevated
                    -- target), then the better-timed probe for ties.
                    if Rules.preferContact(
                        probeTime, contactTime, bestTime, bestError
                    ) and horizontalSpeed * contactTime <= Rules.MaxHorizontalTravel then
                        bestCandidate = candidate
                        bestTime = contactTime
                        bestError = errorSeconds
                    end
                end
            end
        end

        -- A final physical ray confirms the closest timed contact. A
        -- moving prediction reserves one query for an approach sweep;
        -- both paths remain within four collision queries per sample.
        if not bestCandidate then
            hide()
            return
        end
        local hit = workspace:Raycast(
            origin + horizontalVelocity * bestTime,
            Vector3.new(0, -24, 0),
            rayParams
        )
        if not validSurface(hit) or hit.Instance ~= bestCandidate.Instance then
            hide()
            return
        end

        local drop = footY - hit.Position.Y
        local confirmedTime = Rules.timeToSurface(velocity.Y, gravity, drop)
        local tideTime = type(goal) == "number"
            and Rules.timeToSurface(velocity.Y, math.min(goal, worldGravity), drop) or nil
        local margin = Rules.confirmContact(bestTime, confirmedTime, tideTime,
            horizontalSpeed, Rules.edgeMargin(hit.Instance, hit.Position), goal ~= nil)
        local visualScale = Rules.markerScale(margin)
        if not visualScale then hide() return end

        if checkApproach and horizontalSpeed * bestTime >= 0.80 then
            local width = math.clamp(root.Size.X * 0.65, 0.8, 1.5)
            local depth = math.clamp(root.Size.Z * 0.70, 0.7, 1.4)
            local height = math.clamp(footOffset + root.Size.Y * 0.45, 1.6, 3.1)
            local lift = Rules.sweepLift(hit.Normal.Y, width, depth) + height * 0.5
            local start = Vector3.new(root.Position.X, footY + lift, root.Position.Z)
            local finish = hit.Position + Vector3.new(0, lift, 0)
            if workspace:Blockcast(CFrame.new(start), Vector3.new(width, height, depth),
                    finish - start, rayParams) then
                hide()
                return
            end
        end

        targetPart = hit.Instance
        lastTargetFrame, lastTargetSize = targetPart.CFrame, targetPart.Size
        showing = true
        local caution = margin < 1.75
        local projectedRoot = hit.Position + Vector3.new(0, footOffset, 0)
        lastSurfaceStatus = Rules.surfaceStatus(hit.Instance)
        local warning = lastSurfaceStatus == "Warning" or Rules.hazardAt(
                projectedRoot, hit.Instance, landingHazards(arena)
            )
        -- Danger is communicated in both colour and silhouette. The
        -- same four reusable brackets contract into an unmistakable red
        -- X, without hiding the server's yellow 1.35-second warning.
        local color = warning and Color3.fromRGB(255, 80, 90)
            or (caution and Color3.fromRGB(255, 197, 107)
                or Color3.fromRGB(135, 222, 252))
        local tier = VfxQuality.deviceTier(
            player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled).Name
        local reduced = player:GetAttribute("ReduceMotion") == true
        -- A danger X needs all four EXISTING segments on Android Low,
        -- otherwise two fragments could resemble a safe landing bracket.
        local count = warning and 4 or (tier == "Low" and 2 or 4)
        local up = hit.Normal.Unit
        local forward = Vector3.new(0, 0, -1)
        forward = forward - up * forward:Dot(up)
        if forward.Magnitude < 0.1 then
            forward = Vector3.xAxis
        end
        -- Server-authored inset panels can sit 0.18 studs above the
        -- collision surface; lift only the thin outline to avoid z-fighting.
        local center = hit.Position + up * 0.22
        local basis = CFrame.lookAt(center, center + forward.Unit, up)
        for index, part in ipairs(pieces) do
            if index <= count then
                local angle = (index - 1) * math.pi * 0.5 + math.pi * 0.25
                part.CFrame = basis * CFrame.Angles(0, angle, 0)
                    * CFrame.new(0, 0, (warning and -0.43 or -0.77) * visualScale)
                part.Size = warning and Vector3.new(0.18 * visualScale, 0.045, 0.93 * visualScale)
                    or Vector3.new(0.11 * visualScale, 0.045, 0.66 * visualScale)
                part.Color = color
                -- Only outlines: never tint or cover an underlying hazard.
                part.Transparency = warning
                    and (reduced and 0.43 or 0.20)
                    or (reduced and 0.50
                        or (tier == "Low" and 0.44 or 0.34))
            else
                part.Transparency = 1
            end
        end
    end

    return {
        update = update,
        hide = hide,
    }
end

return JumpLandingPreviewKit
