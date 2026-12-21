local UIResponsive = {}

function UIResponsive.classify(viewport, touch)
    local size = typeof(viewport) == "Vector2" and viewport or Vector2.new(1280, 720)
    local width = math.max(1, size.X)
    local height = math.max(1, size.Y)
    local aspect = width / height

    local tinyHeight = height < 420
    local compactHeight = height < 500
    local narrowWidth = width < 680
    local veryNarrow = width < 560
    local wide = aspect > 2.0

    return {
        touch = touch == true,
        width = width,
        height = height,
        aspect = aspect,
        tinyHeight = tinyHeight,
        compactHeight = compactHeight,
        narrowWidth = narrowWidth,
        veryNarrow = veryNarrow,
        wide = wide,
    }
end

function UIResponsive.mobileProfile(viewport)
    local c = UIResponsive.classify(viewport, true)

    local topHeight = c.tinyHeight and 46 or (c.compactHeight and 50 or (c.wide and 50 or 54))
    local timerSize = c.tinyHeight and 42 or (c.compactHeight and 44 or 46)
    local dockHeight = c.tinyHeight and 52 or 58
    local buttonHeight = c.tinyHeight and 44 or 48
    local coachHeight = c.tinyHeight and 40 or (c.compactHeight and 42 or 44)

    local voteHeight
    if c.tinyHeight then
        voteHeight = 138
    elseif c.compactHeight then
        voteHeight = 158
    else
        voteHeight = 176
    end

    return {
        narrowWidth = c.narrowWidth,
        veryNarrow = c.veryNarrow,
        tinyHeight = c.tinyHeight,
        compactHeight = c.compactHeight,
        wide = c.wide,
        -- On wide touch screens, reserve distinct lanes for PHOTO (left)
        -- and DASH (right) instead of extending the top header underneath.
        -- On wide landscape phones the Roblox native menu/chat rail owns
        -- the upper left ~28% of the screen (visible in Android captures).
        -- Offset the phase header right so the first words remain legible.
        topCenterXScale = c.wide and 0.60 or 0.50,
        topWidthScale = c.veryNarrow and 0.94 or (c.narrowWidth and 0.90 or (c.wide and 0.56 or 0.82)),
        topHeight = topHeight,
        timerSize = timerSize,
        dockWidthScale = c.veryNarrow and 0.98 or 0.94,
        dockHeight = dockHeight,
        dockButtonHeight = buttonHeight,
        voteWidthScale = c.veryNarrow and 0.98 or 0.94,
        voteHeight = voteHeight,
        coachWidthScale = c.veryNarrow and 0.92 or (c.wide and 0.72 or 0.82),
        coachHeight = coachHeight,
        resultWidthScale = c.veryNarrow and 0.96 or (c.wide and 0.70 or 0.88),
        resultHeight = c.tinyHeight and 176 or (c.compactHeight and 196 or 218),
        panelWidthScale = c.veryNarrow and 0.96 or (c.narrowWidth and 0.92 or 0.84),
        panelBottomOffset = dockHeight + 12,
        toastWidthScale = c.veryNarrow and 0.92 or 0.84,
        roundFocusWidthScale = c.veryNarrow and 0.90 or (c.narrowWidth and 0.82 or (c.wide and 0.44 or 0.68)),
        roundFocusHeight = c.tinyHeight and 42 or (c.wide and 42 or 46),
        roundFocusBottomOffset = c.tinyHeight and 72 or (c.compactHeight and 84 or 96),
    }
end

-- Optional district routes are secondary to survival alerts on touch.
-- Account for Roblox's native top-bar inset; unlike the primary ChaosHUD,
-- the expedition ScreenGui ignores the inset. Never overlap the header or
-- the bottom survival meter. If there is no room, hide this optional cue.
function UIResponsive.mobileExpeditionLayout(viewport, topInset)
    local c = UIResponsive.classify(viewport, true)
    local profile = UIResponsive.mobileProfile(viewport)
    -- The optional 2-coin objective in real Android landscape shots
    -- occupies too much of the left gameplay lane. Keep a readable
    -- 2-line card, with a smaller footprint on *wide* touch screens.
    local height = c.wide and 44
        or (profile.tinyHeight and 46 or 51)
    local inset = math.clamp(tonumber(topInset) or 0, 0, c.height)
    local minimumTop = inset + profile.topHeight + 48
    -- The top-center survival hazard is inset by Roblox native controls.
    -- On landscape phones, put the OPTIONAL route in the lower-left side
    -- lane, rather than the same top-center lane as the hazard banner.
    local targetTop = math.max(profile.topHeight + 62,
        inset + profile.topHeight + 78, c.height * 0.53)
    local maximumTop = c.height - profile.roundFocusBottomOffset - height - 10
    return {
        xScale = c.wide and 0.23 or 0.50,
        -- Only *short* narrow landscape screens need a 190px card.
        -- A 400x720 portrait has enough horizontal room for the
        -- readable 208px route title required by the mobile HUD contract.
        -- Preserve the compact 182px lane on ultra-wide Android.
        width = math.min(c.wide and 182
                or (profile.veryNarrow and profile.tinyHeight and 190 or 208),
            math.max(168, c.width - 20)),
        height = height,
        topOffset = math.max(0, math.min(targetTop, maximumTop)),
        fits = maximumTop >= minimumTop,
    }
end

function UIResponsive.showOptionalRoute(hazardVisible, roundEventVisible, introVisible)
    return hazardVisible ~= true
        and roundEventVisible ~= true
        and introVisible ~= true
end

-- Foreground escalation uses one compact toast lane, never a second
-- full-width strip over the authoritative GEL / hazard timer.
function UIResponsive.mobileEscalationToast(viewport)
    local c = UIResponsive.classify(viewport, true)
    return {
        centerXScale = 0.50,
        centerYScale = c.tinyHeight and 0.44 or 0.40,
        widthScale = c.veryNarrow and 0.82 or (c.wide and 0.34 or 0.58),
        height = c.tinyHeight and 38 or 44,
        titleMaxTextSize = c.tinyHeight and 18 or 21,
        subtitleMaxTextSize = c.tinyHeight and 12 or 14,
    }
end

-- A permanently visible zero-progress 3D-mechanic tracker duplicates
-- the round objective and masks the avatar on Android. Show it at zero
-- only near a REAL interactive node; keep an active sequence visible
-- even while a player moves between platforms. Desktop is unchanged.
function UIResponsive.showMobileMechanicProgress(touch, active, stage, nearNode)
    if not active then return false end
    if not touch then return true end
    return (tonumber(stage) or 0) > 0 or nearNode == true
end

-- The secondary district route yields when the last seconds or a
-- compound/advanced hazard needs the central playfield. Critical hazard
-- instructions, touch controls and world prompts always remain visible.
function UIResponsive.showMobileOptionalExpedition(state)
    if type(state) ~= "table" or state.phase ~= "round" then return false end
    if state.finalRush == true or state.doubleChaos == true
        or state.impactWaveMode == "Sweep"
        or state.impactWaveMode == "Flanks" then return false end
    local seconds = tonumber(state.seconds)
    return seconds == nil or seconds > 12
end

-- Optional near-miss feedback shares the compact escalation lane.
-- Gameplay alerts and the bottom survival meter always take precedence.
-- Unlike the critical disaster cue, the near-miss card can be omitted
-- on very short split-screen viewports.
function UIResponsive.mobileOptionalNoticeFits(viewport)
    local c = UIResponsive.classify(viewport, true)
    local profile = UIResponsive.mobileProfile(viewport)
    local notice = UIResponsive.mobileEscalationToast(viewport)
    local top = notice.centerYScale * c.height - notice.height * 0.5
    local bottom = top + notice.height
    local headerBottom = 7 + profile.topHeight + 5 + 24 + 5
    local focusTop = c.height - profile.roundFocusBottomOffset
        - profile.roundFocusHeight - 6
    return top >= headerBottom and bottom <= focusTop
end

-- Optional pickup feedback stays out of the center avatar/camera lane.
-- Short phones may hide the route while this reward is on screen.
function UIResponsive.mobileShardToast(viewport)
    local c = UIResponsive.classify(viewport, true)
    local profile = UIResponsive.mobileProfile(viewport)
    local height = c.tinyHeight and 34 or 40
    -- The original 70–74% Y reward overlapped the 42–46px persistent
    -- survival meter on 320px/360px/440px Android landscape viewports.
    -- Clamp below the escalation strip and ABOVE the survival meter.
    local event = UIResponsive.mobileEscalationToast(viewport)
    local eventBottom = event.centerYScale * c.height + event.height * 0.5
    local minCenter = eventBottom + height * 0.5 + 2
    local maxCenter = c.height - profile.roundFocusBottomOffset
        - profile.roundFocusHeight - 8 - height * 0.5
    local desiredCenter = c.height * (c.compactHeight and 0.60 or 0.69)
    -- On short widescreens the optional route owns the left lane; the
    -- reward moves to center only while it owns the notice priority.
    local sideLane = c.wide and not c.compactHeight
    return {
        centerXScale = sideLane and 0.23 or 0.50,
        centerYScale = math.min(desiredCenter, maxCenter) / c.height,
        width = c.veryNarrow and 184 or 230,
        height = height,
        fits = maxCenter >= minCenter,
    }
end

-- The round introduction is SECONDARY to the persistent critical
-- hazard name/timer, survivor count and touch movement. Reserve those
-- lanes and keep the brief intro immediately beneath them, rather than
-- at a fixed 39% height where it can obscure the avatar on small Android.
-- On an extremely short split-screen viewport there is no safe room for
-- a duplicate introduction: return fits=false; the main HUD remains.
function UIResponsive.mobileRoundBanner(viewport, topInset)
    local c = UIResponsive.classify(viewport, true)
    local profile = UIResponsive.mobileProfile(viewport)
    local height = c.tinyHeight and 48 or (c.compactHeight and 52 or 58)
    -- ChaosHUD respects the native Roblox inset, whereas ChaosJuice
    -- ignores it. Account for the actual top bar on the raw viewport.
    local inset = math.clamp(tonumber(topInset) or 0, 0, c.height)
    local headerBottom = inset + 7 + profile.topHeight + 5 + 24 + 8
    local top = headerBottom + 8
    local survivalTop = c.height - profile.roundFocusBottomOffset
        - profile.roundFocusHeight - 8
    return {
        widthScale = c.veryNarrow and 0.84
            or (c.narrowWidth and 0.78 or (c.wide and 0.48 or 0.70)),
        height = height,
        topOffset = top,
        centerYScale = (top + height * 0.5) / c.height,
        fits = top + height <= survivalTop,
        titleMaxTextSize = c.tinyHeight and 17 or 21,
        subtitleMaxTextSize = c.tinyHeight and 12 or 15,
    }
end

-- Keep the optional edge arrow away from the top HUD and lower controls.
-- The important action card gets the centered lane even on shallow screens.
function UIResponsive.mobileHazardCue(viewport, topInset)
    local c = UIResponsive.classify(viewport, true)
    local header = UIResponsive.mobileRoundBanner(viewport, topInset)
    local compact = c.tinyHeight or not header.fits
    local height = compact and 36 or 46
    local top = math.min(header.topOffset, math.max(0, c.height - height - 8))
    local bottom = c.height - (c.tinyHeight and 138 or 160)
    local arrowTop = top + height + 24
    return {
        top = top,
        width = math.min(compact and 228 or 252, math.max(1, c.width - 16)),
        height = height,
        actionOnly = compact,
        showClock = c.width >= 240,
        arrowTop = arrowTop,
        arrowBottom = bottom,
        arrowFits = c.width >= 150 and bottom - arrowTop >= 20,
    }
end

-- Physically separate the two spectator actions on touch without
-- reducing either target below 44 px when the viewport gets shorter.
function UIResponsive.mobileSpectatorActions(viewport, twoActions)
    local c = UIResponsive.classify(viewport, true)
    local cardHeight = twoActions and (c.tinyHeight and 106 or 112)
        or (c.tinyHeight and 64 or 72)
    return {
        cardHeight = cardHeight,
        bottomScale = c.tinyHeight and 0.76 or 0.82,
        widthScale = c.veryNarrow and 0.92 or 0.78,
        actionWidth = c.tinyHeight and 88 or 98,
        actionHeight = 44,
        upperCenter = twoActions and 28 or cardHeight * 0.5,
        lowerCenter = twoActions and cardHeight - 28 or cardHeight * 0.5,
    }
end

-- The ready-phase strategy card must clear the alive counter, which
-- hangs 5px below the header on Android. Wide phones get a narrower
-- center card; narrower screens move it below the counter entirely.
function UIResponsive.mobileArenaGuideLayout(viewport)
    local c = UIResponsive.classify(viewport, true)
    local profile = UIResponsive.mobileProfile(viewport)
    return {
        centerXScale = 0.50,
        widthScale = c.wide and 0.54
            or (c.veryNarrow and 0.92 or 0.84),
        topOffset = profile.topHeight + (c.wide and 12 or 42),
        height = c.tinyHeight and 62 or 74,
        minWidth = c.veryNarrow and 240 or (c.wide and 260 or 280),
        minHeight = c.tinyHeight and 58 or 64,
    }
end

-- Ongoing GRID / FLUX progress is useful, but secondary to the
-- authoritative top hazard + survivor chip. These ScreenGuis IGNORE the
-- Roblox top inset, so include it explicitly for short Android landscapes.
function UIResponsive.mobileMechanicTracker(viewport, topInset)
    local c = UIResponsive.classify(viewport, true)
    local profile = UIResponsive.mobileProfile(viewport)
    local inset = math.clamp(tonumber(topInset) or 0, 0, c.height)
    local height = c.tinyHeight and 30 or 34
    local top = inset + 7 + profile.topHeight + 5 + 24 + 8
    local focusTop = c.height - profile.roundFocusBottomOffset
        - profile.roundFocusHeight
    return {
        -- Wide Android captures put this optional FLUX/GRID banner over
        -- the avatar and other players. Reserve a narrow LEFT status lane
        -- beneath the top hazard; keep centered on portrait devices.
        centerXScale = c.wide and 0.315 or 0.50,
        topOffset = top,
        height = height,
        width = math.min(c.wide and 218 or 254, math.max(174,
            c.width * (c.veryNarrow and 0.66 or 0.36))),
        fits = top + height + 8 <= focusTop,
    }
end

-- One safe, testable layout for the client-owned Dash action button.
-- The native Roblox jump control uses the bottom-right thumb zone.
-- Keep DASH above it, fully inside the visible viewport even when rotated
-- to a short Android landscape orientation. Sizes are physical pixels.
function UIResponsive.phaseDashLayout(viewport)
    local c = UIResponsive.classify(viewport, true)
    local width = c.veryNarrow and 74 or (c.compactHeight and 82 or 94)
    local height = c.tinyHeight and 48 or 54
    local rightInset = c.veryNarrow and 12 or 20
    local bottomInset = math.clamp(c.height * 0.32, 160, 208)
    -- In extremely shallow viewports, keep the whole control visible
    -- below the hazard header; never shrink its touch target to fit.
    bottomInset = math.min(bottomInset, math.max(0, c.height - height - 66))
    return {
        width = width,
        height = height,
        rightInset = rightInset,
        bottomInset = bottomInset,
        -- Room to the LEFT of the button, outside the top hazard HUD.
        hintWidth = math.min(168, width + 80,
            math.max(72, c.width - rightInset - width - 16)),
    }
end

-- Optional combo feedback belongs in the left-side mobile lane, away
-- from the top hazard/alive counter and the right-side DASH/jump buttons.
-- The shared notice priority hides the navigator while this chip is active.
function UIResponsive.mobileMomentumChip(viewport)
    local c = UIResponsive.classify(viewport, true)
    local profile = UIResponsive.mobileProfile(viewport)
    local centerY = c.tinyHeight and 0.54 or (c.compactHeight and 0.46 or 0.50)
    local height = c.tinyHeight and 34 or 38
    local top = centerY * c.height - height * 0.5
    local bottom = top + height
    return {
        leftInset = c.veryNarrow and 12 or (c.narrowWidth and 16 or 24),
        centerYScale = centerY,
        width = c.veryNarrow and 120 or (c.narrowWidth and 144 or 170),
        height = height,
        -- A 230px-tall split-screen leaves no room between the hazard and
        -- focus meter. Drop optional feedback instead of obscuring gameplay.
        fits = c.width >= 320
            and top >= profile.topHeight + 12
            and bottom <= c.height - profile.roundFocusBottomOffset
                - profile.roundFocusHeight - 6,
    }
end

-- Optional on-device performance diagnostics are requested from Settings.
-- Never spend touch input area on a permanent QA panel. Keep the small
-- noninteractive label in the far-left middle lane, clear of the top hazard,
-- bottom focus meter, Roblox thumb stick and right-side DASH/jump buttons.
-- Extremely shallow split screens have no safe lane: hide it entirely.
function UIResponsive.mobilePerformanceOverlay(viewport)
    local c = UIResponsive.classify(viewport, true)
    local profile = UIResponsive.mobileProfile(viewport)
    -- Very short landscape keeps two rows; taller screens can display
    -- the third PBR residency row without obscuring the focus meter.
    local height = c.tinyHeight and 48 or 66
    local width = c.veryNarrow and 156 or 176
    local left = c.veryNarrow and 12 or 16
    -- Portrait optional route guidance uses the 53% mid-screen lane.
    -- Keep the read-only counter below that guidance and above the
    -- bottom survival meter; do not place it over the thumb stick.
    local top = math.max(profile.topHeight + 92,
        c.height * (c.aspect < 1 and 0.64 or 0.46))
    local maximumTop = c.height - profile.roundFocusBottomOffset
        - profile.roundFocusHeight - height - 10
    return {
        leftInset = left,
        topOffset = top,
        width = width,
        height = height,
        fits = c.width >= 340
            and left + width < c.width * 0.50
            and top <= maximumTop,
    }
end

-- Performance counters are diagnostic, never a gameplay alert. Hide
-- the optional overlay whenever any foreground notification owns its lane,
-- including MOMENTUM. No input is intercepted while it is hidden.
function UIResponsive.showPerformanceOverlay(enabled, fits, noticeOwner)
    return enabled == true and fits == true and noticeOwner == nil
end

function UIResponsive.criticalTextMin(viewport)
    local c = UIResponsive.classify(viewport, true)
    if c.tinyHeight then
        return 13
    elseif c.compactHeight then
        return 14
    end
    return 15
end

function UIResponsive.touchTargetSatisfied(height)
    return (tonumber(height) or 0) >= 44
end

return UIResponsive
