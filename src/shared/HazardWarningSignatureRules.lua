-- Procedural, non-physical warning silhouettes placed in arena-local space.
-- The server's authoritative warning Part, lifetime and damage are untouched.
local HazardWarningSignatureRules = {}

local COUNTS = {
    Freeze = {Low = 4, Medium = 6, High = 8},
    JumpShock = {Low = 1, Medium = 3, High = 4},
}
local REDUCED = {Freeze = 2, JumpShock = 1}

-- Cached warning contrast recipes. Live automatic quality changes must
-- restyle existing Highlights rather than leave their previous intensity.
local PLATFORM_STYLES = {
    Low = {FillTransparency = 0.92, OutlineTransparency = 0.36},
    Standard = {FillTransparency = 0.84, OutlineTransparency = 0.18},
}

function HazardWarningSignatureRules.platformHighlightStyle(tier)
    return tier == "Low" and PLATFORM_STYLES.Low or PLATFORM_STYLES.Standard
end

-- Keep label draw distance in step with the adaptive Android VFX tier.
-- Otherwise warnings spawned on High remain expensive after a drop to Low.
function HazardWarningSignatureRules.labelDistance(tier)
    if tier == "Low" then return 68 end
    if tier == "Medium" then return 88 end
    return 105
end

function HazardWarningSignatureRules.count(kind, tier, reduced)
    local limits = COUNTS[kind]
    if not limits then return 0 end
    if reduced == true then return REDUCED[kind] end
    return limits[tier] or limits.Low
end

-- Use Base.CFrame rotation when it exists. The warning center remains the
-- server-supplied point, without moving/correcting its effective hitbox.
function HazardWarningSignatureRules.frame(position, deck)
    if typeof(position) ~= "Vector3" then return nil end
    if typeof(deck) == "CFrame" then
        return CFrame.new(position) * deck.Rotation
    end
    return CFrame.new(position)
end

-- Freeze uses short glass/ice-like faceted teeth near the warning perimeter.
-- Shock uses angular inward-facing strokes, not a duplicate solid ring.
function HazardWarningSignatureRules.recipe(kind, index, count, diameter, progress)
    if not COUNTS[kind] or type(index) ~= "number"
        or type(count) ~= "number" or index % 1 ~= 0
        or count < 1 or count > 8 or index < 1 or index > count
        or type(diameter) ~= "number" or diameter <= 0 then
        return nil
    end
    local t = math.clamp(tonumber(progress) or 0, 0, 1)
    local freeze = kind == "Freeze"
    local radius = math.clamp(diameter * 0.5, 3, 90)
    local angle = ((index - 1) / count) * math.pi * 2
        + (freeze and 0.20 or -0.16)
    local offsetRadius = radius * (freeze and 0.84 or 0.72)
    local localPosition = Vector3.new(
        math.cos(angle) * offsetRadius,
        freeze and 0.19 or 0.13,
        math.sin(angle) * offsetRadius
    )
    local tangent = CFrame.Angles(
        0, -angle - math.pi * 0.5
            + ((index % 2 == 0) and 0.21 or -0.17),
        freeze and ((index % 2 == 0) and 0.09 or -0.09) or 0
    )
    local baseLength = math.clamp(radius * (freeze and 0.16 or 0.20),
        freeze and 2.0 or 1.4, freeze and 11 or 12)
    local extension = freeze and (0.91 + 0.09 * t) or (0.78 + 0.22 * t)
    return {
        Wedge = freeze,
        Material = freeze and Enum.Material.Glass or Enum.Material.Neon,
        Offset = localPosition,
        Rotation = tangent,
        Size = Vector3.new(
            baseLength * extension,
            freeze and 0.12 or 0.055,
            freeze and 0.36 or 0.14
        ),
        Transparency = math.clamp(
            (freeze and 0.46 or 0.34) + t * (freeze and 0.25 or 0.48),
            0.30, 0.92
        ),
        Secondary = index % 2 == 0,
        Color = freeze and Color3.fromRGB(140, 222, 245)
            or Color3.fromRGB(76, 214, 255),
        SecondaryColor = freeze and Color3.fromRGB(203, 243, 255)
            or Color3.fromRGB(170, 235, 255),
    }
end


-- The ring grows toward the final impact diameter on ordinary graphics.
-- With ReduceMotion, display the full footprint without any growth.
-- Pure and bounded for late-arriving metadata and reduced-motion clients.
function HazardWarningSignatureRules.visualDiameter(startSize, endSize, progress, reduced)
    local function valid(value)
        return type(value) == "number" and value == value
            and math.abs(value) < math.huge and value > 0
    end
    if not valid(startSize) or not valid(endSize) then
        return nil
    end
    if reduced == true then
        return endSize
    end
    local t = math.clamp(tonumber(progress) or 0, 0, 1)
    return startSize + (endSize - startSize) * t
end

-- A replicated warning Part may arrive before its attributes, regardless of
-- their write order on the server. Never guess a 0.05-second warning from
-- partial metadata: that would hide the hazard cue before it is usable.
local WARNING_PARTS = {
    MeteorWarning = "Meteor",
    BombWarning = "Bomb",
    FreezeWarning = "Freeze",
    JumpShockWarning = "JumpShock",
}

local function finitePositive(value, minimum)
    return type(value) == "number" and value == value
        and math.abs(value) < math.huge and value >= minimum
end

function HazardWarningSignatureRules.roundId(value)
    if type(value) == "number" and value >= 1 and value < math.huge
        and value == math.floor(value) then return value end
    return nil
end

function HazardWarningSignatureRules.matchesRound(warningRound, phase, confirmedRound)
    return phase == "round" and confirmedRound ~= nil
        and HazardWarningSignatureRules.roundId(warningRound) == confirmedRound
end

function HazardWarningSignatureRules.snapshot(part, now)
    if typeof(part) ~= "Instance" or not part:IsA("BasePart") then return nil end
    local kind = WARNING_PARTS[part.Name]
    if not kind or part:GetAttribute("WarningKind") ~= kind then return nil end

    local startedAt = part:GetAttribute("WarningStartedAt")
    local duration = part:GetAttribute("WarningDuration")
    local startSize = part:GetAttribute("WarningStartSize")
    local endSize = part:GetAttribute("WarningEndSize")
    if not finitePositive(startedAt, 0) or not finitePositive(duration, 0.05)
        or not finitePositive(startSize, 0.1)
        or not finitePositive(endSize, 0.1)
        or not finitePositive(now, 0) then
        return nil
    end

    local elapsed = math.max(0, now - startedAt)
    if elapsed >= duration then return nil end
    return {
        Kind = kind,
        RoundNumber = HazardWarningSignatureRules.roundId(part:GetAttribute("WarningRound")),
        StartedAt = startedAt,
        Duration = duration,
        StartSize = startSize,
        EndSize = endSize,
        Progress = math.clamp(elapsed / duration, 0, 1),
    }
end

-- Jump Shock now has a server-verified airborne dodge. Its prompt
-- switches from anticipation to action shortly before the actual impact,
-- not on warning creation, or an early jump would be mistimed.
HazardWarningSignatureRules.JumpNowWindow = 0.42

function HazardWarningSignatureRules.jumpActionWindow(remaining)
    return type(remaining) == "number" and remaining > 0
        and remaining <= HazardWarningSignatureRules.JumpNowWindow
end

function HazardWarningSignatureRules.jumpPrompt(secondsRemaining, localeId, localization)
    local remaining = tonumber(secondsRemaining)
    if not remaining or remaining ~= remaining
        or math.abs(remaining) == math.huge or remaining <= 0 then
        return nil
    end
    local key = HazardWarningSignatureRules.jumpActionWindow(remaining)
        and "JUMP_SHOCK_NOW" or "JUMP_SHOCK_READY"
    if localization and type(localization.text) == "function" then
        return localization.text(localeId, key)
    end
    return key == "JUMP_SHOCK_NOW" and "JUMP!" or "GET READY"
end

-- Choose ONE actionable instruction when Double Chaos combines global
-- Jump Shock with a nearby bomb/meteor. A jump only becomes urgent inside
-- the server-aligned 0.42-second action window; an impact striking sooner
-- still wins. Outside that final window the local escape route remains
-- the priority, so we never replace an imminent dodge with "GET READY".
-- Pure logic for reproducible Android QA without simulating any damage.
function HazardWarningSignatureRules.mobileActionCue(
    escapeClearance, escapeRemaining, shockRemaining, localSweep
)
    local function finite(value)
        return type(value) == "number" and value == value
            and math.abs(value) < math.huge
    end
    local escape = finite(escapeClearance) and escapeClearance <= 5
        and finite(escapeRemaining) and escapeRemaining > 0
    local shock = finite(shockRemaining) and shockRemaining > 0
    if HazardWarningSignatureRules.jumpActionWindow(shockRemaining)
        and (not escape or escapeRemaining > shockRemaining + 0.06) then
        return "shock"
    end
    if escape then return "escape" end
    -- A real lane that already contains the player outranks the blue
    -- wave's anticipation, but not the final window to jump.
    if localSweep == true then return "harbor" end
    if shock then return "shock" end
    return nil
end

-- Ceil the tenth: a live cue never shows 0.0 s and never implies
-- the deadline has already passed. An absent clock is an active phase.
function HazardWarningSignatureRules.displayTenths(remaining)
    if type(remaining) ~= "number" or remaining ~= remaining
        or remaining <= 0 or remaining == math.huge then
        return nil
    end
    return math.ceil(remaining * 10)
end

-- An expired or missing estimate must never imply that the server has
-- released the jump lock. Keep the active status but hide its clock.
function HazardWarningSignatureRules.freezeRecoveryRemaining(endsAt, now)
    if not finitePositive(endsAt, 0) or not finitePositive(now, 0) then
        return nil
    end
    local remaining = endsAt - now
    return remaining > 0 and remaining or nil
end

-- Derive the visual rail from the same authoritative countdown, not
-- from the time when the local player first noticed the danger.
function HazardWarningSignatureRules.clockProgress(tenths, duration)
    if type(tenths) ~= "number" or type(duration) ~= "number"
        or not (tenths > 0 and tenths < math.huge and duration > 0 and duration < math.huge) then
        return nil
    end
    return math.clamp((tenths / 10) / duration, 0, 1)
end

-- An arena-wide pulse affects the entire active roster, not just
-- avatars under the low decorative cylinder. Keep it as a faint wash:
-- a growing opaque floor falsely reads as a spatial danger boundary.
function HazardWarningSignatureRules.globalWashModifier(kind, reduced)
    if kind == "Freeze" then return reduced == true and 0.94 or 0.89 end
    if kind == "JumpShock" then return reduced == true and 0.96 or 0.91 end
    return nil
end

function HazardWarningSignatureRules.pulseCue(cueMode, freezeRemaining, frozen)
    -- Normally Freeze isn't paired with strikes or JumpShock. Keep a
    -- verified emergency authoritative even if metadata briefly overlaps.
    if cueMode ~= nil then return cueMode end
    if frozen == true then return "frozen" end
    if finitePositive(freezeRemaining, 0.021) then return "freeze" end
    return nil
end

-- Keep a small margin around the actual blast footprint. A nearby
-- marker is useful context but shouldn't suppress the real jump window
-- or urgent lava once the player is already outside the blast.
function HazardWarningSignatureRules.foregroundCue(
    clearance, strikeRemaining, shockRemaining, localSweep,
    freezeRemaining, frozen, lavaMode, windExposed, airborne
)
    if frozen == true then return "frozen" end
    local strike = type(clearance) == "number" and clearance == clearance
        and math.abs(clearance) < math.huge and clearance <= 5
        and finitePositive(strikeRemaining, 0.02)
    local exposed = strike and clearance <= 0.75
    if airborne ~= true and HazardWarningSignatureRules.jumpActionWindow(shockRemaining)
        and (not exposed or strikeRemaining > shockRemaining + 0.06) then
        return "shock"
    end
    if exposed then return "escape" end
    if lavaMode == "urgent" then return "lava" end
    if localSweep == true then return "harbor" end
    if windExposed == true then return "tornado" end
    if lavaMode == "climb" then return "lava" end
    if strike then return "escape" end
    if finitePositive(shockRemaining, 0.02) then return "shock" end
    return HazardWarningSignatureRules.pulseCue(nil, freezeRemaining, false)
end

function HazardWarningSignatureRules.waveInstruction(remaining, airborne, localeId, localization)
    if airborne == true then
        return localization and localization.text(localeId, "ALERT_SHOCK") or "SHOCKWAVE"
    end
    return HazardWarningSignatureRules.jumpPrompt(remaining, localeId, localization)
end

-- On touch, many translucent escape chevrons obscure moving hazards and
-- the player's feet. Only the most actionable nearby strike gets arrows;
-- desktop continues to show multiple strikes except at Low/final rush.
function HazardWarningSignatureRules.nearestEscapeArrowsOnly(touch, tier, finalRush)
    return touch == true or tier == "Low" or finalRush == true
end

-- The world-space warning and the top-of-screen mobile cue share this
-- localized timeline and the server's replicated impact countdown.
local WARNING_IDS = {
    Meteor = "Meteors",
    Bomb = "Bombs",
    Freeze = "Freeze",
    JumpShock = "JumpShock",
}
function HazardWarningSignatureRules.label(kind, localeId, localization)
    local id = WARNING_IDS[kind]
    if not id then return nil end
    if not localization then return string.upper(kind) end
    local label
    if kind == "Meteor" or kind == "Bomb" then
        label = localization.hazardAction(localeId, id)
    elseif kind == "JumpShock" then
        label = HazardWarningSignatureRules.jumpPrompt(1, localeId, localization)
    else
        label = localization.hazardName(localeId, id)
    end
    return label or string.upper(kind)
end

-- Alert timing derives from the authoritative warning start, so players
-- joining during an active hazard see the remaining animation rather than
-- a fresh full-duration countdown.
function HazardWarningSignatureRules.window(startedAt, duration, now)
    local start = tonumber(startedAt)
    local span = tonumber(duration)
    local clock = tonumber(now)
    if not start or not span or not clock
        or start ~= start or span ~= span or clock ~= clock
        or math.abs(start) == math.huge or math.abs(clock) == math.huge
        or span < 0.05 or span == math.huge then
        return nil, nil
    end
    span = math.clamp(span, 0.05, 2.5)
    local progress = math.clamp((clock - start) / span, 0, 1)
    return span * (1 - progress), progress
end

function HazardWarningSignatureRules.activeLimit(tier, reduced)
    if reduced == true then return 4 end
    return ({Low = 6, Medium = 10, High = 14})[tier] or 6
end

-- Separate budget for optional 3D columns/crosses. The primary timed
-- warning, labels, particles and collision logic are not part of this cap.
function HazardWarningSignatureRules.decorationLimit(tier, touch, reduced, pressure)
    local load = tonumber(pressure) or 0
    if reduced or load >= 2 then return 0 end
    if touch then
        local limit = tier == "High" and 3 or (tier == "Low" and 1 or 2)
        return load >= 1 and math.min(1, limit) or limit
    end
    local limit = tier == "High" and 10 or (tier == "Low" and 3 or 6)
    return load >= 1 and math.min(3, limit) or limit
end

function HazardWarningSignatureRules.decorationRank(distance, forward, clearance, remaining, touch, resident)
    if type(distance) ~= "number" or distance ~= distance or distance < 0
        or type(remaining) ~= "number" or remaining ~= remaining or remaining <= 0.05 then return nil end
    local inside = type(clearance) == "number" and clearance <= 0
    local reach = touch and 60 or 100
    if resident then reach += 9 end
    if distance > reach and not (inside and distance <= (touch and 90 or 125)) then return nil end
    if not inside and forward < -3 then return nil end
    -- Exact blast eligibility first, then an urgency band so tiny timing
    -- differences don't evict a better view every sampling tick.
    return inside and 0 or 1, inside and math.floor(remaining / 0.16) or 0,
        distance - (resident and 4 or 0)
end

-- Limit floating world-space warning labels on narrow Android screens.
-- The authoritative world warning, ring, escape arrows and global top HUD
-- are ALWAYS retained. Global timed actions outrank local strike labels;
-- local strikes then use distance from the actual contestant, not unordered
-- Workspace arrival order. Rendering is refreshed by an existing client loop.
local LABEL_BUDGETS = {Low = 3, Medium = 4, High = 5}

function HazardWarningSignatureRules.labelBudget(tier)
    return LABEL_BUDGETS[tier] or LABEL_BUDGETS.Low
end

-- BillboardGui uses fixed pixel offsets, so reserve the same projected
-- rectangle that the client mounts. Ground rings never participate.
function HazardWarningSignatureRules.labelSize(kind)
    local global = kind == "Freeze" or kind == "JumpShock"
    return global and 170 or 144, global and 34 or 32
end

function HazardWarningSignatureRules.labelOffset()
    return Vector3.new(0, 2.66, 0)
end

function HazardWarningSignatureRules.selectLabelWarnings(tracked, viewer, tier, view)
    local selected = {}
    if type(tracked) ~= "table" or typeof(viewer) ~= "Vector3" then
        return selected
    end
    local candidates = {}
    for part, state in pairs(tracked) do
        if typeof(part) ~= "Instance" or not part:IsA("BasePart")
            or part.Parent ~= workspace or type(state) ~= "table" then continue end
        local kind = state.kind
        local global = kind == "JumpShock" or kind == "Freeze"
        if not global and kind ~= "Meteor" and kind ~= "Bomb" then continue end
        local position = part.Position
        local distance = (viewer - position).Magnitude
        if distance ~= distance or distance >= math.huge then continue end
        local priority = kind == "JumpShock" and 0 or (global and 1 or 3)
        local imminentBucket, expiresAt = 0, 0
        local screenX, screenY, width, height
        if view then
            if global and view.hideGlobal then continue end
            expiresAt = state.startedAt + state.duration
            local remaining = expiresAt - view.serverNow
            if remaining <= 0 then continue end
            local maxDistance = global and 180
                or HazardWarningSignatureRules.labelDistance(tier)
            -- Match BillboardGui.MaxDistance, which is camera-relative,
            -- even when the survivor and camera are on opposite decks.
            if (view.cameraPosition - position).Magnitude > maxDistance then continue end
            local point, visible = view.project(position + HazardWarningSignatureRules.labelOffset())
            if not visible or point.Z <= 0 then continue end
            screenX, screenY = point.X, point.Y
            width, height = HazardWarningSignatureRules.labelSize(kind)
            if screenX < width / 2 + 6 or screenX > view.width - width / 2 - 6
                or screenY < height / 2 + 6 or screenY > view.height - height / 2 - 6 then
                continue
            end
            local inside = view.contestant and not global and distance <= state.endSize * 0.5
            if inside then
                -- Equal 120 ms buckets prioritize the nearest overlapping
                -- center without a non-transitive pairwise "near tie".
                priority, imminentBucket = 2, math.floor(remaining / 0.12)
            elseif view.previous and view.previous[part] then
                distance -= 1.1 -- mild hysteresis for nearby passing labels
            end
        end
        candidates[#candidates + 1] = {
            part = part, priority = priority, distance = distance, eta = imminentBucket,
            x = screenX, y = screenY, width = width, height = height,
            position = position, kind = kind, expiresAt = expiresAt,
        }
    end
    table.sort(candidates, function(a, b)
        if a.priority ~= b.priority then return a.priority < b.priority end
        if a.eta ~= b.eta then return a.eta < b.eta end
        if a.distance ~= b.distance then return a.distance < b.distance end
        if a.expiresAt ~= b.expiresAt then return a.expiresAt < b.expiresAt end
        if a.kind ~= b.kind then return a.kind < b.kind end
        if a.position.X ~= b.position.X then return a.position.X < b.position.X end
        if a.position.Z ~= b.position.Z then return a.position.Z < b.position.Z end
        return a.position.Y < b.position.Y
    end)
    local retained = {}
    local limit = HazardWarningSignatureRules.labelBudget(tier)
    for _, candidate in ipairs(candidates) do
        local overlaps = false
        if view then
            for _, prior in ipairs(retained) do
                if math.abs(candidate.x - prior.x) < (candidate.width + prior.width) * 0.5 + 6
                    and math.abs(candidate.y - prior.y) < (candidate.height + prior.height) * 0.5 + 6 then
                    overlaps = true
                    break
                end
            end
        end
        if not overlaps then
            selected[candidate.part] = true
            retained[#retained + 1] = candidate
            if #retained >= limit then break end
        end
    end
    return selected
end

-- The shown ring is a countdown animation. Escape guidance must use
-- the FINAL damage radius, never the ring's interim size. Match the
-- authoritative DisasterImpact.applyRadialDamage 3D distance: elevated
-- platforms can be outside a blast even when directly above the marker.
-- Ground escape arrows must remain available for a player exactly at the
-- impact center, where horizontal displacement is zero. Prefer the true
-- outward radial bearing, then the character's horizontal facing direction.
-- A missing or vertical facing vector cannot safely imply an escape path.
function HazardWarningSignatureRules.escapeDirection(playerPosition, impactPosition, facing)
    if typeof(playerPosition) ~= "Vector3"
        or typeof(impactPosition) ~= "Vector3" then
        return nil
    end

    local delta = Vector3.new(
        playerPosition.X - impactPosition.X,
        0,
        playerPosition.Z - impactPosition.Z
    )
    if delta.Magnitude >= 0.15 then
        return delta.Unit
    end

    if typeof(facing) ~= "Vector3" then
        return nil
    end
    local flatFacing = Vector3.new(facing.X, 0, facing.Z)
    if flatFacing.Magnitude < 0.15 then
        return nil
    end
    return flatFacing.Unit
end

function HazardWarningSignatureRules.escapeClearance(playerPosition, impactPosition, endDiameter)
    if typeof(playerPosition) ~= "Vector3" or typeof(impactPosition) ~= "Vector3"
        or type(endDiameter) ~= "number" or endDiameter ~= endDiameter
        or math.abs(endDiameter) == math.huge or endDiameter <= 0 then
        return nil
    end
    return (playerPosition - impactPosition).Magnitude
        - math.max(1, endDiameter * 0.5)
end


-- Pick the most actionable overlapping Meteor/Bomb escape cue.
-- A player currently inside a blast's final 3D radius must see the
-- earliest imminent strike first; when impact times are nearly equal,
-- prioritize the deeper exposure. Outside both radii, preserve nearest
-- clearance so a distant impending blast does not eclipse local guidance.
function HazardWarningSignatureRules.preferThreat(
    clearance, remaining, previousClearance, previousRemaining
)
    local function finite(v)
        return type(v) == "number" and v == v and math.abs(v) < math.huge
    end
    if not finite(clearance) or not finite(remaining) or remaining < 0 then
        return false
    end
    if not finite(previousClearance) or not finite(previousRemaining) then
        return true
    end
    local inside = clearance <= 0
    local previousInside = previousClearance <= 0
    if inside ~= previousInside then return inside end
    if inside and math.abs(remaining - previousRemaining) > 0.12 then
        return remaining < previousRemaining
    end
    if clearance ~= previousClearance then return clearance < previousClearance end
    return remaining < previousRemaining
end

-- Compare near-simultaneous impacts against the earliest exposed strike,
-- not the currently selected item. Pairwise tolerance alone is not
-- transitive and can step through progressively later warnings.
function HazardWarningSignatureRules.selectEscapeThreat(candidates)
    local earliest = math.huge
    for _, candidate in ipairs(candidates) do
        if candidate.clearance <= 0 then
            earliest = math.min(earliest, candidate.remaining)
        end
    end
    local best = nil
    for _, candidate in ipairs(candidates) do
        local eligible = earliest == math.huge
            or (candidate.clearance <= 0 and candidate.remaining <= earliest + 0.12)
        if eligible and (not best
            or candidate.clearance < best.clearance
            or (candidate.clearance == best.clearance
                and (candidate.remaining < best.remaining
                    or (candidate.remaining == best.remaining and candidate.key < best.key)))) then
            best = candidate
        end
    end
    return best, earliest
end

function HazardWarningSignatureRules.showEscapeArrows(touch, mode)
    return touch ~= true or (mode ~= "shock" and mode ~= "harbor")
end

return HazardWarningSignatureRules
