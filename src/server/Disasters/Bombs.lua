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

local D = {Name = "BOMB RAIN", Hint = "WATCH THE RED MARKERS!"}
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
    local warningSeconds = profile.BombWarningSeconds or 1.25
    local damage = profile.BombDamage or 48
    local radius = profile.BombRadius or 8

    local sequence = 0
    local lastWaveMode = nil
    task.spawn(function()
        while ctx.Active() do
            if not canComplete(ctx, os.clock(), warningSeconds, 0) then
                break
            end
            sequence += 1
            local offset, waveMode = ArenaTargeting.evolvingImpactOffset(
                ctx, "Bombs", sequence, pending, 6, 42, 22
            )
            if waveMode ~= lastWaveMode then
                -- Start each newly announced storm act at its actual first
                -- lane rather than inheriting an arbitrary Scatter index.
                -- Independent per-hazard counters preserve Double Chaos.
                if sequence > 1 then
                    sequence = 1
                    offset, waveMode = ArenaTargeting.evolvingImpactOffset(
                        ctx, "Bombs", sequence, pending, 6, 42, 22
                    )
                end
                lastWaveMode = waveMode
            end
            local impactPosition = ctx.Config.ArenaCenter + offset + Vector3.new(0, 1.2, 0)

            local marker = Instance.new("Part")
            marker.Name = "BombWarning"
            marker.Size = Vector3.new(5.5,0.2,5.5)
            marker.Anchored = true
            marker.CanCollide = false
            marker.CanTouch = false
            marker.CanQuery = false
            marker.CastShadow = false
            marker.Material = Enum.Material.Neon
            marker.Color = Color3.fromRGB(255,50,50)
            marker.Position = impactPosition
            marker:SetAttribute("ImpactWaveMode", waveMode)
            -- Publish complete blast geometry and timing BEFORE this
            -- marker becomes visible to bots and clients. Previously
            -- configure() ran in a later spawned coroutine, leaving a
            -- temporary small, metadata-free warning in Workspace.
            HazardWarning.configure(
                marker, "Bomb", warningSeconds, 5.5, radius * 2, ctx.RoundNumber
            )
            marker.Parent = workspace
            pending[marker] = true
            ctx.Cleanup[#ctx.Cleanup+1] = marker

            task.spawn(function()
                task.wait(warningSeconds)
                if not marker.Parent or not ctx.Active() then
                    pending[marker] = nil
                    return
                end

                local position = marker.Position + Vector3.new(0, 1, 0)
                pending[marker] = nil
                marker:Destroy()

                DisasterImpact.applyRadialDamage(ctx, position, radius, damage, "Bomb")
                -- The blast may have ended the round during its damage callbacks.
                if ctx.Active() and ctx.OnHazardImpact then
                    pcall(ctx.OnHazardImpact, position, Color3.fromRGB(255, 65, 65), radius, "Bomb")
                end
            end)

            local intensity = ctx.Intensity and ctx.Intensity() or 1
            task.wait(math.max(0.68, 1.0 / intensity))
        end
    end)
end

return D
