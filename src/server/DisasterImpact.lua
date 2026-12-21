local DisasterImpact = {}

-- Streaming/physics can yield NaN or infinite positions and parameters.
-- Invalid impact distances must never become center hits or near misses.
local function finiteNumber(value)
    local number = tonumber(value)
    if number == nil or number ~= number
        or number == math.huge or number == -math.huge then
        return nil
    end
    return number
end

function DisasterImpact.damageForDistance(distance, radius, maxDamage)
    local safeDistance = finiteNumber(distance)
    local safeDamage = finiteNumber(maxDamage)
    if safeDistance == nil or safeDamage == nil or safeDamage <= 0 then
        return 0
    end

    local safeRadius = math.max(0.001, finiteNumber(radius) or 0.001)
    safeDistance = math.max(0, safeDistance)

    if safeDistance > safeRadius then
        return 0
    end

    local alpha = math.clamp(safeDistance / safeRadius, 0, 1)
    local multiplier = 1 - (0.65 * alpha)
    return math.floor((safeDamage * multiplier) + 0.5)
end

function DisasterImpact.nearMissForDistance(distance, radius, margin)
    local safeDistance = finiteNumber(distance)
    if safeDistance == nil then
        return false
    end
    local safeRadius = math.max(0.001, finiteNumber(radius) or 0.001)
    local safeMargin = math.max(0, finiteNumber(margin) or 0)
    safeDistance = math.max(0, safeDistance)

    return safeDistance > safeRadius and safeDistance <= (safeRadius + safeMargin)
end

function DisasterImpact.applyRadialDamage(ctx, position, radius, maxDamage, hazardKind)
    local hits = 0

    for _, player in ipairs(ctx.HazardContestants or ctx.Contestants or {}) do
        -- An impact may eliminate the last survivor and end the round while
        -- its damage callbacks are still being delivered. Do not carry a
        -- single blast into the next lobby/round or credit a stale near miss.
        -- Some pure test contexts deliberately omit Active.
        if type(ctx.Active) == "function" and not ctx.Active() then
            break
        end
        if ctx.IsContestantActive and not ctx.IsContestantActive(player) then
            continue
        end

        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")

        if root and humanoid and humanoid.Health > 0 then
            local distance = (root.Position - position).Magnitude
            local damage = DisasterImpact.damageForDistance(distance, radius, maxDamage)
            if damage > 0 then
                local healthBefore = humanoid.Health
                local unprotectedLoss = math.min(damage, healthBefore)
                local appliedDamage = unprotectedLoss
                local reportShieldAbsorption, shieldSource
                -- A player-activated shared protective field may reduce
                -- only real Meteor/Bomb hits. Invoke the server-owned
                -- arena callback with the ACTUAL server character position,
                -- never a client-declared dodge or immunity request.
                if (hazardKind == "Meteor" or hazardKind == "Bomb")
                    and type(ctx.ImpactShieldMitigation) == "function" then
                    -- Apply the multiplier to the actual blast, not to
                    -- remaining HP. A lethal 50-point blast must not
                    -- become 3 points simply because the victim has 8 HP.
                    local ok, reduced, report, source = pcall(
                        ctx.ImpactShieldMitigation,
                        root.Position, hazardKind, damage
                    )
                    if ok and type(reduced) == "number"
                        and reduced == reduced
                        and reduced > -math.huge
                        and reduced < math.huge then
                        -- Humanoid.Health can be fractional. A nearly
                        -- defeated survivor must not trip a min > max
                        -- clamp or gain perfect immunity from rounding.
                        appliedDamage = math.clamp(
                            math.floor(reduced + 0.5),
                            math.min(1, unprotectedLoss), unprotectedLoss)
                        if type(report) == "function" then
                            reportShieldAbsorption, shieldSource = report, source
                        end
                    end
                end
                local cancelCause
                if hazardKind and ctx.OnHazardDamage then
                    local ok, cancel = pcall(ctx.OnHazardDamage,
                        player, hazardKind, appliedDamage, healthBefore)
                    if ok and type(cancel) == "function" then cancelCause = cancel end
                end
                humanoid:TakeDamage(appliedDamage)
                -- Before TakeDamage for synchronous Died handlers, but
                -- discard attribution immediately if damage was blocked.
                if cancelCause and humanoid.Health > 0 then pcall(cancelCause) end
                local actualLoss = healthBefore - humanoid.Health
                -- A ForceField or an already-lethal protected hit must
                -- never be credited as HP saved. Use actual health loss.
                if reportShieldAbsorption and actualLoss > 0 then
                    local saved = math.max(0, unprotectedLoss - actualLoss)
                    if saved > 0 then
                        pcall(reportShieldAbsorption, saved)
                        if type(ctx.OnBlastProtection) == "function" then
                            pcall(ctx.OnBlastProtection, player, saved, shieldSource)
                        end
                    end
                end
                hits += 1
            elseif hazardKind
                and DisasterImpact.nearMissForDistance(distance, radius, 3.5)
                and ctx.OnHazardNearMiss
            then
                pcall(ctx.OnHazardNearMiss, player, hazardKind, distance, radius)
            end
        end
    end

    return hits
end


return DisasterImpact
