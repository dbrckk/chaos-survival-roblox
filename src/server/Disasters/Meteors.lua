local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local DisasterImpact = if script then require(script.Parent.Parent.DisasterImpact) else require("../DisasterImpact")
local ArenaTargeting = if script then require(script.Parent.Parent.ArenaTargeting) else require("../ArenaTargeting")
local HazardWarning = if script then require(script.Parent.Parent.HazardWarning) else require("../HazardWarning")

-- Never telegraph a lethal strike which cannot resolve before the
-- authoritative round ends. Use the same monotonic clock as the server.
local function canComplete(ctx, now, warning, travel)
    local deadline = ctx and tonumber(ctx.RoundEndsAt)
    if not deadline then return true end
    return (tonumber(now) or 0) + warning + travel + 0.25 <= deadline
end

local D = {Name = "METEOR SHOWER", Hint = "WATCH THE WARNING CIRCLES!"}
D.canComplete = canComplete

function D.start(ctx)
    -- Shared with the other impact disaster during Double Chaos; no new
    -- polling loop and no markers persist beyond the current round.
    local pending = ctx.PendingImpactWarnings
    if type(pending) ~= "table" then
        pending = setmetatable({}, {__mode = "k"})
        ctx.PendingImpactWarnings = pending
    end
    local profile = ctx.BalanceProfile or {}
    local warningSeconds = profile.MeteorWarningSeconds or 0.9
    local damage = profile.MeteorDamage or 50
    local radius = profile.MeteorRadius or 8
    local travelSeconds = 0.5
    local fallHeight = 52

    local sequence = 0
    local lastWaveMode = nil
    task.spawn(function()
        while ctx.Active() do
            if not canComplete(ctx, os.clock(), warningSeconds, travelSeconds) then
                break
            end
            sequence += 1
            local offset, waveMode = ArenaTargeting.evolvingImpactOffset(
                ctx, "Meteors", sequence, pending, 6, 42, 22
            )
            if waveMode ~= lastWaveMode then
                -- Start each newly announced storm act at its actual first
                -- lane rather than inheriting an arbitrary Scatter index.
                -- Independent per-hazard counters preserve Double Chaos.
                if sequence > 1 then
                    sequence = 1
                    offset, waveMode = ArenaTargeting.evolvingImpactOffset(
                        ctx, "Meteors", sequence, pending, 6, 42, 22
                    )
                end
                lastWaveMode = waveMode
            end
            local impactPosition = ctx.Config.ArenaCenter + offset + Vector3.new(0, 1.2, 0)

            local marker = Instance.new("Part")
            marker.Name = "MeteorWarning"
            marker.Size = Vector3.new(5.5, 0.15, 5.5)
            marker.Anchored = true
            marker.CanCollide = false
            marker.CanTouch = false
            marker.CanQuery = false
            marker.CastShadow = false
            marker.Material = Enum.Material.Neon
            marker.Color = Color3.fromRGB(255, 165, 60)
            -- A subtle impact wash, not a solid luminous floor that
            -- hides the safe path before client warning contours load.
            marker.Transparency = 0.65
            marker.Position = impactPosition
            marker:SetAttribute("ImpactWaveMode", waveMode)
            -- Publish the complete authoritative footprint and lead time
            -- BEFORE ChildAdded exposes this marker to server bot routing
            -- and client warning renderers. No small-radius first frame.
            -- The warning stays alive through the meteor's descent.
            HazardWarning.configure(
                marker, "Meteor",
                HazardWarning.impactLeadDuration(warningSeconds, travelSeconds),
                5.5, radius * 2, ctx.RoundNumber
            )
            marker.Parent = workspace
            pending[marker] = true
            ctx.Cleanup[#ctx.Cleanup+1] = marker

            -- Real damage still occurs after the full warning and fall.
            task.wait(warningSeconds)

            if not ctx.Active() then
                pending[marker] = nil
                if marker.Parent then marker:Destroy() end
                break
            end

            local meteor = Instance.new("Part")
            meteor.Name = "RoundMeteor"
            meteor.Shape = Enum.PartType.Ball
            meteor.Size = Vector3.new(7,7,7)
            -- A dark, rough core plus a separate cached comet ribbon
            -- reads as an actual falling rock, not a generic orange neon
            -- sphere. The server owns one immutable physics-free projectile;
            -- the adaptive client ribbon supplies its warm silhouette.
            meteor.Material = Enum.Material.Basalt
            meteor.Color = Color3.fromRGB(156, 91, 66)
            -- Approach at a shallow horizontal angle rather than falling
            -- straight down. This is purely a visual starting pose: the
            -- damage point, warning radius and 0.5s travel time do not change.
            local approachAngle = impactPosition.X * 0.041
                + impactPosition.Z * 0.067
            local entryDrift = Vector3.new(
                math.cos(approachAngle) * 16,
                fallHeight,
                math.sin(approachAngle) * 16
            )
            -- Tumble during descent so the textured rocky silhouette is
            -- animated even without client particles. No spin forces or
            -- physical interactions are applied to this anchored part.
            meteor.CFrame = CFrame.new(impactPosition + entryDrift)
                * CFrame.Angles(math.rad(18), approachAngle, math.rad(-38))
            meteor.Anchored = true
            meteor.CanCollide = false
            meteor.CanTouch = false
            meteor.CanQuery = false
            meteor.CastShadow = false
            meteor.Parent = workspace
            local impactVisualPosition = impactPosition + Vector3.new(0, 1, 0)
            TweenService:Create(
                meteor,
                TweenInfo.new(travelSeconds, Enum.EasingStyle.Linear),
                {
                    CFrame = CFrame.new(impactVisualPosition)
                        * CFrame.Angles(math.rad(138), approachAngle + 1.2, math.rad(25)),
                }
            ):Play()

            -- Do not remove the warning at the start of the meteor's fall.
            -- Its ground contour and accessible escape cue remain visible
            -- until the actual damage event.
            ctx.Cleanup[#ctx.Cleanup+1] = meteor
            Debris:AddItem(meteor, travelSeconds + 1)

            task.delay(travelSeconds, function()
                if not ctx.Active() then
                    pending[marker] = nil
                    if marker.Parent then marker:Destroy() end
                    if meteor.Parent then meteor:Destroy() end
                    return
                end

                if meteor.Parent then
                    meteor.Position = impactVisualPosition
                end

                local position = impactVisualPosition
                DisasterImpact.applyRadialDamage(ctx, position, radius, damage, "Meteor")
                -- Suppress late visual impact events if the last hit closed the round.
                if ctx.Active() and ctx.OnHazardImpact then
                    pcall(ctx.OnHazardImpact, position, Color3.fromRGB(255, 120, 40), radius, "Meteor")
                end

                pending[marker] = nil
                if marker.Parent then
                    marker:Destroy()
                end
                if meteor.Parent then
                    meteor:Destroy()
                end
            end)

            local intensity = ctx.Intensity and ctx.Intensity() or 1
            task.wait(math.max(0.48, 0.7 / intensity))
        end
    end)
end

return D
