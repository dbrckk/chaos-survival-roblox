local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhaseDashRules = require(ReplicatedStorage.Shared.PhaseDashRules)
local HapticFeedbackRules = require(ReplicatedStorage.Shared.HapticFeedbackRules)

local PhaseDashService = {}

-- The authoritative cooldown was previously private to start(). Shared
-- interaction stations need a narrow SERVER-ONLY way to replenish it.
-- Never trust a remote argument, client attribute or local timestamp.
local nextAllowed = {}
local relayReserve = {}
local phaseNow = nil

-- The charge is session/round-scoped and never a persistent economy item.
function PhaseDashService.resetRound(player)
    if player and player.Parent == Players then
        relayReserve[player] = nil
        player:SetAttribute("TeamDashReserve", 0)
    end
end

-- Read-only server eligibility for bot relay planning. The cooldown
-- and reserved charge are PRIVATE server tables; replicated attributes
-- alone cannot tell whether another charge would actually help.
function PhaseDashService.canRecharge(player)
    if not phaseNow or phaseNow() ~= "round"
        or not player or player.Parent ~= Players
        or player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true then
        return false
    end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not root
        or not root:IsA("BasePart") or not root:IsDescendantOf(workspace) then
        return false
    end
    if (nextAllowed[player] or 0) > os.clock() then
        return true, "recharge"
    end
    if relayReserve[player] ~= true then
        return true, "reserve"
    end
    return false
end

function PhaseDashService.recharge(player)
    if not PhaseDashService.canRecharge(player) then
        return false
    end
    local now = os.clock()
    if (nextAllowed[player] or 0) > now then
        nextAllowed[player] = 0
        player:SetAttribute("PhaseDashReadyAt", workspace:GetServerTimeNow())
        return true, "recharge"
    end
    -- Already ready? Store ONE emergency follow-up dash instead. This
    -- makes the physical team station meaningful before a storm starts.
    -- A second prompt never stacks bonus charges without limit.
    if relayReserve[player] == true then return false end
    relayReserve[player] = true
    player:SetAttribute("TeamDashReserve", 1)
    return true, "reserve"
end

function PhaseDashService.start(remote, phaseProvider)
    assert(remote and remote:IsA("RemoteEvent"), "PhaseDash requires RemoteEvent")
    assert(type(phaseProvider) == "function", "PhaseDash requires phase provider")
    phaseNow = phaseProvider

    Players.PlayerRemoving:Connect(function(player)
        nextAllowed[player] = nil
        relayReserve[player] = nil
    end)

    remote.OnServerEvent:Connect(function(player)
        if player.Parent ~= Players then
            return
        end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or not root or not root:IsA("BasePart")
            or not root:IsDescendantOf(workspace) then
            return
        end

        local now = os.clock()
        local phase, round = phaseProvider()
        if not PhaseDashRules.canActivate(
            phase,
            player:GetAttribute("RoundParticipant"),
            player:GetAttribute("RoundEliminated"),
            humanoid.Health,
            humanoid.FloorMaterial ~= Enum.Material.Air,
            now,
            nextAllowed[player]
        ) then
            return
        end

        -- Spend the reserved shared charge only when a real grounded
        -- dash has passed ALL the normal server checks. The next dash
        -- is ready after a 0.85s anti-spam recovery, not immediately.
        local shared = relayReserve[player] == true
        if shared then
            relayReserve[player] = nil
            player:SetAttribute("TeamDashReserve", 0)
        end
        local cooldown = shared and PhaseDashRules.RelayRecovery or PhaseDashRules.Cooldown
        nextAllowed[player] = now + cooldown
        -- The same server-validated heading drives movement and the
        -- replicated cosmetic shockwave (including sideways dashes).
        local heading = PhaseDashRules.direction(
            humanoid.MoveDirection, root.CFrame.LookVector
        )
        root.AssemblyLinearVelocity = PhaseDashRules.velocity(
            root.AssemblyLinearVelocity, heading, heading
        )
        local serverNow = workspace:GetServerTimeNow()
        local readyAt = serverNow + cooldown
        -- This is a HUD hint only. The server's private cooldown above
        -- remains the sole source of truth for the next request.
        player:SetAttribute("PhaseDashCooldownSpan", cooldown)
        player:SetAttribute("PhaseDashReadyAt", readyAt)

        -- Replicate the heading before the pulse so remote observers do
        -- not incorrectly orient strafe dashes along the avatar's facing.
        -- Older clients that lack this attribute still use avatar facing.
        character:SetAttribute("PhaseDashHeading", heading)
        if type(round) == "number" and round > 0 then
            character:SetAttribute("PhaseDashHapticStamp",
                HapticFeedbackRules.dashStamp(round, serverNow, shared))
        end
        -- Replicated one-shot on the character makes the effect visible to
        -- other players without trusting a VFX event from the requestor.
        character:SetAttribute(
            "PhaseDashPulse",
            (tonumber(character:GetAttribute("PhaseDashPulse")) or 0) + 1
        )
    end)
end

return PhaseDashService
