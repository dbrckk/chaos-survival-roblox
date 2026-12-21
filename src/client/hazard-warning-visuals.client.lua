local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local HazardGlyphs = require(ReplicatedStorage.Shared.HazardGlyphs)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local HazardWarningSignatureRules = require(ReplicatedStorage.Shared.HazardWarningSignatureRules)
local GroundOutline = require(script.Parent.HazardGroundOutlineKit)
local BombChargeRules = require(ReplicatedStorage.Shared.BombChargeRules)
local BombChargeKit = require(script.Parent.BombChargeKit)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)

local player = Players.LocalPlayer
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local currentPhase = "waiting"
local currentRound
local lastClosedRound
local tracked = {}
local localDecor = Instance.new("Folder")
localDecor.Name = "ChaosHazardWarningDecorLocal"
localDecor.Parent = workspace
local currentTier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"),
    UserInputService.TouchEnabled)
local loopStarted = false
local labelRefreshAt = 0
local selectedLabels = {}
local lastLabelCamera, lastLabelTier, lastHideGlobal
local chargeSlots = {}
local chargeRefreshAt = 0
local chargeViewerLast = nil
local chargeTierLast = nil
local warningNames = {
    BombWarning = true,
    MeteorWarning = true,
    FreezeWarning = true,
    JumpShockWarning = true,
}

player:GetAttributeChangedSignal("VfxQualityTier"):Connect(function()
    currentTier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"),
        UserInputService.TouchEnabled)
end)

local function warningDeckFrame(part, deck)
    return HazardWarningSignatureRules.frame(part.Position, deck)
end

local function destroyCharge(state)
    if state and state.bombCharge then
        BombChargeKit.clear(state.bombCharge)
    end
end

local function bombViewerPosition()
    local camera = workspace.CurrentCamera
    if camera then return camera.CFrame.Position end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    return root and root.Position or nil
end

local function syncBombCharge(part, state, progress, reduced, slot, viewerPosition)
    if state.kind ~= "Bomb" or not state.bombCharge then return end
    BombChargeKit.sync(
        state.bombCharge, part, localDecor, currentTier.Name,
        reduced, progress, viewerPosition, slot, BombChargeRules
    )
end

local function destroySignature(state)
    if not state or not state.signature then return end
    for _, piece in ipairs(state.signature) do
        if piece.Parent then piece:Destroy() end
    end
end

local function releaseVisuals(part, hideNative)
    local state = tracked[part]
    if hideNative and part.Parent == workspace then
        part.LocalTransparencyModifier = 1
    end
    if state then
        if state.ring then GroundOutline.destroy(state.ring) end
        if state.label then state.label:Destroy() end
        destroySignature(state)
        destroyCharge(state)
        tracked[part] = nil
        chargeRefreshAt = 0
        labelRefreshAt = 0
    end
end

-- Reconcile against live quality/accessibility without duplicating objects.
-- Existing pieces are retained where possible; old excess pieces are removed
-- on the very next render update when the player lowers their quality tier.
local function syncShockSignature(part, state, diameter, progress, reduced)
    if state.kind ~= "JumpShock" then return end
    local count = HazardWarningSignatureRules.count(
        "JumpShock", currentTier.Name, reduced
    )
    local pieces = state.signature
    if not pieces then return end
    if reduced then
        local pose = state.shockStaticPose
        if pose and pose.position == part.Position
            and pose.diameter == diameter and pose.count == count
            and pose.tier == currentTier.Name then
            local allLive = true
            for index = 1, count do
                local piece = pieces[index]
                if not piece or piece.Parent ~= localDecor then
                    allLive = false
                    break
                end
            end
            if allLive then return end
        end
    end
    while #pieces > count do
        local extra = table.remove(pieces)
        if extra and extra.Parent then extra:Destroy() end
    end
    local centerFrame = warningDeckFrame(part, state.deck)
    for index = 1, count do
        local design = HazardWarningSignatureRules.recipe(
            "JumpShock", index, count, diameter, reduced and 0 or progress
        )
        local piece = pieces[index]
        if piece and piece.Parent ~= localDecor then
            piece:Destroy()
            piece = nil
            pieces[index] = nil
        end
        if not piece then
            piece = Instance.new("Part")
            piece.Name = "JumpShockAngularWarning" .. index
            piece.Anchored = true
            piece.CanCollide = false
            piece.CanTouch = false
            piece.CanQuery = false
            piece.CastShadow = false
            piece.Parent = localDecor
            pieces[index] = piece
        end
        piece.Size = design.Size
        piece.CFrame = centerFrame * CFrame.new(design.Offset) * design.Rotation
        piece.Material = design.Material
        piece.Color = design.Secondary and design.SecondaryColor or design.Color
        piece.Transparency = reduced and 0.67 or design.Transparency
    end
    -- Animating the warning invalidates the static cached pose. When the
    -- player enables ReduceMotion again, the next tick rebuilds the final
    -- full-footprint signature rather than reusing mid-animation geometry.
    state.shockStaticPose = reduced and {
        position = part.Position,
        diameter = diameter,
        count = count,
        tier = currentTier.Name,
    } or nil
end


local function updateCountdownLabel(state, alpha, reduced)
    local text = state.warningText
    local secondsLeft = math.max(0, state.duration * (1 - alpha))
    local tenths = HazardWarningSignatureRules.displayTenths(secondsLeft)
    if tenths and tenths ~= state.pulseTenths then
        state.pulseTenths = tenths
        -- World labels describe the danger; the personal banner alone
        -- gives a timed action and arbitrates overlapping hazards.
        text.Text = state.labelName .. "   " .. CoreLocalization.text(
            player.LocaleId, "ALERT_SECONDS", tenths / 10)
    end
    local step = reduced and 8 or math.max(1, math.ceil((1 - alpha) * 8))
    if state.pulseRail and step ~= state.railStep then
        state.railStep = step
        state.pulseRail.Size = UDim2.fromScale(step / 8, 1)
    end
end

local function ensureRenderLoop()
    if loopStarted then
        return
    end
    loopStarted = true

    task.spawn(function()
        while next(tracked) ~= nil do
            currentTier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"),
                UserInputService.TouchEnabled)
            task.wait(math.max(1 / 30, currentTier.UpdateInterval))
            if next(tracked) == nil then break end

            -- All simultaneous warnings must use the SAME authoritative
            -- server-time snapshot: fewer engine calls and synchronized
            -- countdown rings during Bomb Rain + Meteor Shower.
            local serverNow = workspace:GetServerTimeNow()
            local reduced = player:GetAttribute("ReduceMotion") == true
            -- One camera lookup for all simultaneous Meteor/Bomb warnings.
            -- Far-off hollow contours stop consuming SurfaceGui rendering
            -- and 30 Hz property writes; their server markers remain visible.
            local activeCamera = workspace.CurrentCamera
            local contourViewer = activeCamera and activeCamera.CFrame.Position
            local bombViewer = bombViewerPosition()
            local chargeNow = os.clock()
            local movedFar = bombViewer and chargeViewerLast
                and (bombViewer - chargeViewerLast).Magnitude >= 6
            if chargeNow >= chargeRefreshAt
                or chargeTierLast ~= currentTier.Name or movedFar then
                chargeSlots = BombChargeRules.nearestSlots(
                    tracked, bombViewer, currentTier.Name
                )
                chargeRefreshAt = chargeNow + 0.12
                chargeViewerLast = bombViewer
                chargeTierLast = currentTier.Name
            end
            -- Readable foreground labels are a *separate* small UI budget;
            -- selecting them cannot suppress any ground collision warning.
            -- Update once every 0.18s rather than sorting labels at 30Hz.
            local now = os.clock()
            local hideGlobal = UserInputService.TouchEnabled
                and MobileHudNotices.current() == "imminent-hazard"
            if now >= labelRefreshAt or activeCamera ~= lastLabelCamera
                or currentTier.Name ~= lastLabelTier or hideGlobal ~= lastHideGlobal then
                labelRefreshAt = now + 0.18
                lastLabelCamera, lastLabelTier, lastHideGlobal =
                    activeCamera, currentTier.Name, hideGlobal
                local root
                if player:GetAttribute("RoundParticipant") == true
                    and player:GetAttribute("RoundEliminated") ~= true then
                    local character = player.Character
                    root = character and character:FindFirstChild("HumanoidRootPart")
                    if root and not root:IsA("BasePart") then root = nil end
                end
                local subject = activeCamera and activeCamera.CameraSubject
                local contestant = root ~= nil and subject ~= nil
                    and activeCamera.CameraType ~= Enum.CameraType.Scriptable
                    and subject:IsDescendantOf(root.Parent)
                local viewport = activeCamera and activeCamera.ViewportSize
                if viewport and viewport.X > 0 and viewport.Y > 0 then
                    selectedLabels = HazardWarningSignatureRules.selectLabelWarnings(
                        tracked, contestant and root.Position or contourViewer, currentTier.Name, {
                            serverNow = serverNow,
                            previous = selectedLabels,
                            hideGlobal = hideGlobal,
                            contestant = contestant,
                            cameraPosition = contourViewer,
                            width = viewport.X,
                            height = viewport.Y,
                            project = function(point) return activeCamera:WorldToViewportPoint(point) end,
                        }
                    )
                else
                    selectedLabels = {}
                end
            end
            for part, state in pairs(tracked) do
                if part.Parent ~= workspace then
                    releaseVisuals(part, false)
                    continue
                end

                local alpha = math.clamp(
                    (serverNow - state.startedAt) / state.duration,
                    0,
                    1
                )
                local pulse = reduced
                    and 0.5
                    or ((math.sin(alpha * math.pi * 6) + 1) * 0.5)

                if state.kind == "Freeze" then
                    local modifier = HazardWarningSignatureRules.globalWashModifier("Freeze", reduced)
                    if part.LocalTransparencyModifier ~= modifier then
                        part.LocalTransparencyModifier = modifier
                    end
                elseif state.kind == "JumpShock" then
                    local modifier = HazardWarningSignatureRules.globalWashModifier("JumpShock", reduced)
                    if part.LocalTransparencyModifier ~= modifier then
                        part.LocalTransparencyModifier = modifier
                    end
                    -- In ReduceMotion, show the final hazard coverage at once
                    -- instead of sweeping a large luminous disc across sightlines.
                    local diameter = HazardWarningSignatureRules.visualDiameter(
                        state.startSize, state.endSize, alpha, reduced
                    )
                    local newSize = Vector3.new(part.Size.X, diameter, diameter)
                    if part.Size ~= newSize then part.Size = newSize end
                    local transparency = reduced and 0.78
                        or (0.62 + 0.27 * alpha)
                    if part.Transparency ~= transparency then
                        part.Transparency = transparency
                    end

                    syncShockSignature(part, state, diameter, alpha, reduced)
                else
                    local diameter = HazardWarningSignatureRules.visualDiameter(
                        state.startSize, state.endSize, alpha, reduced
                    )
                    local newSize = Vector3.new(diameter, part.Size.Y, diameter)
                    if part.Size ~= newSize then part.Size = newSize end
                    -- Keep the exact, fixed danger boundary visible
                    -- from the start; the old changing fill is secondary.
                    local contourVisible = false
                    if state.ring then
                        local viewerDistance = contourViewer
                            and (contourViewer - part.Position).Magnitude or nil
                        contourVisible = GroundOutline.syncVisibility(
                            state.ring, currentTier.Name, viewerDistance
                        )
                        if contourVisible then
                            GroundOutline.update(
                                state.ring, part.Position, state.endSize,
                                alpha, reduced, pulse, currentTier.Name
                            )
                        end
                    end
                    local transparency = GroundOutline.fillTransparency(
                        state.kind, alpha, pulse, reduced, contourVisible)
                    if part.Transparency ~= transparency then
                        part.Transparency = transparency
                    end
                end

                if state.kind == "Bomb" then
                    -- Zero clears a distant or displaced charge immediately.
                    -- The server warning/ring persists on every bomb.
                    syncBombCharge(
                        part, state, alpha, reduced,
                        chargeSlots[part] or 0, bombViewer
                    )
                end

                if state.label and state.label.Parent then
                    -- Labels can be culled or combined, but the actual
                    -- ground shape above always renders independently.
                    local global = state.kind == "JumpShock" or state.kind == "Freeze"
                    local labelVisible = alpha < 1 and selectedLabels[part] == true
                        and not (global and hideGlobal)
                    if state.label.Enabled ~= labelVisible then
                        state.label.Enabled = labelVisible
                    end
                    local maxDistance = global and 180
                        or HazardWarningSignatureRules.labelDistance(currentTier.Name)
                    if state.label.MaxDistance ~= maxDistance then
                        state.label.MaxDistance = maxDistance
                    end
                    if labelVisible then updateCountdownLabel(state, alpha, reduced) end
                end

                if alpha >= 1 then
                    if state.ring then
                        GroundOutline.destroy(state.ring)
                    end
                    if state.label and state.label.Parent then
                        state.label:Destroy()
                    end
                    destroySignature(state)
                    destroyCharge(state)
                    tracked[part] = nil
                    labelRefreshAt = 0
                end
            end
        end
        loopStarted = false
    end)
end

local WARNING_GLYPH_IDS = {
    Meteor = "Meteors",
    Bomb = "Bombs",
    Freeze = "Freeze",
    JumpShock = "JumpShock",
}

local function addWarningGlyph(parent, kind, color)
    local hazardId = WARNING_GLYPH_IDS[kind]
    local recipe = hazardId and HazardGlyphs.get(hazardId) or nil
    if not recipe then
        return
    end

    local glyph = Instance.new("Frame")
    glyph.Name = "WarningGlyph"
    glyph.AnchorPoint = Vector2.new(0, 0.5)
    glyph.Position = UDim2.fromScale(0.035, 0.5)
    glyph.Size = UDim2.fromScale(0.22, 0.72)
    glyph.BackgroundColor3 = color:Lerp(Color3.fromRGB(12, 16, 24), 0.70)
    glyph.BackgroundTransparency = 0.12
    glyph.BorderSizePixel = 0
    glyph.ZIndex = 2
    glyph.Parent = parent

    local glyphCorner = Instance.new("UICorner")
    glyphCorner.CornerRadius = UDim.new(0, 7)
    glyphCorner.Parent = glyph

    local canvas = Instance.new("Frame")
    canvas.AnchorPoint = Vector2.new(0.5, 0.5)
    canvas.Position = UDim2.fromScale(0.5, 0.5)
    canvas.Size = UDim2.fromScale(0.72, 0.72)
    canvas.BackgroundTransparency = 1
    canvas.ZIndex = 2
    canvas.Parent = glyph

    for _, def in ipairs(recipe) do
        local segment = Instance.new("Frame")
        segment.AnchorPoint = Vector2.new(0.5, 0.5)
        segment.Position = UDim2.fromScale(def.X, def.Y)
        segment.Size = UDim2.fromScale(def.Width, def.Height)
        segment.Rotation = def.Rotation or 0
        segment.BackgroundColor3 = color
        segment.BackgroundTransparency = 0.04
        segment.BorderSizePixel = 0
        segment.ZIndex = 2
        segment.Parent = canvas

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = segment
    end
end

local function register(part, snapshot)
    if not part:IsA("BasePart") or tracked[part] or not snapshot then
        return
    end

    local kind = snapshot.Kind
    local global = kind == "Freeze" or kind == "JumpShock"

    local ring = nil
    if kind == "Meteor" or kind == "Bomb" then
        ring = GroundOutline.create(localDecor, kind)
    end

    local signature = nil
    local signatureDeck = nil
    if kind == "JumpShock" then
        local generated = workspace:FindFirstChild("GeneratedMap")
        local arena = generated and generated:FindFirstChild("Arena")
        local base = arena and arena:FindFirstChild("Base")
        signatureDeck = base and base:IsA("BasePart") and base.CFrame or nil
        signature = {}
    end


    local label = Instance.new("BillboardGui")
    label.Name = kind .. "WarningLabelLocal"
    label.Adornee = part
    local labelWidth, labelHeight = HazardWarningSignatureRules.labelSize(kind)
    label.Size = UDim2.fromOffset(labelWidth, labelHeight)
    label.StudsOffsetWorldSpace = HazardWarningSignatureRules.labelOffset()
    -- A dozen always-on-top world labels obscure the player's avatar on
    -- narrow Android cameras. Depth test labels, keep the ground ring.
    label.AlwaysOnTop = false
    -- First update selects the most useful limited labels; a newly
    -- replicated warning must not briefly flash an overlapping UI banner.
    label.Enabled = false
    label.LightInfluence = 0
    label.MaxDistance = (kind == "Freeze" or kind == "JumpShock")
        and 180 or HazardWarningSignatureRules.labelDistance(currentTier.Name)
    label.Parent = localDecor

    local warningText = Instance.new("TextLabel")
    warningText.Name = "WarningText"
    warningText.Size = UDim2.fromScale(1, 1)
    warningText.BackgroundColor3 = Color3.fromRGB(12, 16, 24)
    warningText.BackgroundTransparency = 0.18
    warningText.BorderSizePixel = 0
    warningText.Font = Enum.Font.GothamBlack
    local textKey = kind == "JumpShock" and "ALERT_SHOCK"
        or (kind == "Freeze" and "ALERT_FREEZE"
            or (kind == "Meteor" and "ALERT_METEOR" or "ALERT_BOMB"))
    local labelName = CoreLocalization.text(player.LocaleId, textKey)
    warningText.Text = labelName
    warningText.TextColor3 = kind == "Bomb"
        and Color3.fromRGB(255, 120, 120)
        or (kind == "Meteor"
            and Color3.fromRGB(255, 205, 115)
            or Color3.fromRGB(170, 225, 255))
    warningText.TextScaled = true
    warningText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    warningText.TextStrokeTransparency = 0.42
    warningText.ZIndex = 1
    warningText.Parent = label

    local textPadding = Instance.new("UIPadding")
    textPadding.PaddingLeft = UDim.new(0, 38)
    textPadding.PaddingRight = UDim.new(0, 7)
    textPadding.Parent = warningText

    addWarningGlyph(warningText, kind, warningText.TextColor3)

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = warningText

    local stroke = Instance.new("UIStroke")
    stroke.Color = warningText.TextColor3
    stroke.Thickness = 1
    stroke.Transparency = 0.35
    stroke.Parent = warningText

    local pulseRail
    if global then
        local railTrack = Instance.new("Frame")
        railTrack.Name = "TimeUntilPulse"
        railTrack.Size = UDim2.new(1, -48, 0, 3)
        railTrack.Position = UDim2.new(0, 38, 1, -5)
        railTrack.BackgroundColor3 = Color3.fromRGB(38, 60, 77)
        railTrack.BorderSizePixel = 0
        railTrack.ZIndex = 3
        railTrack.Parent = warningText
        pulseRail = Instance.new("Frame")
        pulseRail.Size = UDim2.fromScale(1, 1)
        pulseRail.BackgroundColor3 = warningText.TextColor3
        pulseRail.BorderSizePixel = 0
        pulseRail.ZIndex = 4
        pulseRail.Parent = railTrack
    end

    -- A new authoritative marker invalidates the throttled slot cache.
    chargeRefreshAt = 0
    labelRefreshAt = 0
    tracked[part] = {
        roundNumber = snapshot.RoundNumber,
        startedAt = snapshot.StartedAt,
        kind = kind,
        duration = snapshot.Duration,
        startSize = snapshot.StartSize,
        endSize = snapshot.EndSize,
        ring = ring,
        signature = signature,
        bombCharge = kind == "Bomb" and {parts = {}} or nil,
        deck = signatureDeck,
        label = label,
        warningText = warningText,
        labelName = labelName,
        pulseRail = pulseRail,
    }

    -- Initial client appearance must also use the authoritative elapsed
    -- fraction; otherwise a late join first shows the wrong impact radius.
    local reduced = player:GetAttribute("ReduceMotion") == true
    local diameter = HazardWarningSignatureRules.visualDiameter(
        snapshot.StartSize, snapshot.EndSize, snapshot.Progress, reduced
    )
    if global then
        part.LocalTransparencyModifier = HazardWarningSignatureRules.globalWashModifier(kind, reduced)
    end
    if ring then
        part.Size = Vector3.new(diameter, part.Size.Y, diameter)
        local pulse = reduced and 0.5
            or (math.sin(snapshot.Progress * math.pi * 6) + 1) * 0.5
        local viewer = bombViewerPosition()
        local contourVisible = GroundOutline.syncVisibility(
            ring, currentTier.Name,
            viewer and (viewer - part.Position).Magnitude or nil
        )
        part.Transparency = GroundOutline.fillTransparency(
            kind, snapshot.Progress, pulse, reduced, contourVisible)
        GroundOutline.update(
            ring, part.Position, snapshot.EndSize, snapshot.Progress,
            reduced, pulse, currentTier.Name
        )
    elseif kind == "JumpShock" then
        -- Shock's cylinder uses Y/Z for its warning diameter. Match the
        -- replicated elapsed fraction on the first frame as well.
        part.Size = Vector3.new(part.Size.X, diameter, diameter)
        part.Transparency = reduced and 0.78
            or (0.62 + 0.27 * snapshot.Progress)
    end
    if kind == "JumpShock" then
        syncShockSignature(part, tracked[part], diameter, snapshot.Progress, reduced)
    elseif kind == "Bomb" then
        -- Show the falling charge immediately, even on late-joining clients;
        -- the renderer might have been dormant for the last 180ms.
        local viewer = bombViewerPosition()
        local initialSlots = BombChargeRules.nearestSlots(
            tracked, viewer, currentTier.Name
        )
        syncBombCharge(
            part, tracked[part], snapshot.Progress, reduced,
            initialSlots[part] or 0, viewer
        )
    end
    ensureRenderLoop()
end

-- Listen until the exact server metadata bundle has replicated. Timers are
-- not reliable here: slow Android networks may deliver WarningStartedAt or
-- the final diameter well after the warning instance itself.
local pendingWarnings = {}

local function disconnectPending(part)
    local connections = pendingWarnings[part]
    if not connections then return end
    pendingWarnings[part] = nil
    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end
end

local function maybeRegister(part)
    if not part:IsA("BasePart") or not warningNames[part.Name]
        or part.Parent ~= workspace or tracked[part] then
        return
    end

    local snapshot = HazardWarningSignatureRules.snapshot(
        part, workspace:GetServerTimeNow()
    )
    local stampedRound = HazardWarningSignatureRules.roundId(part:GetAttribute("WarningRound"))
    if stampedRound and ((currentRound and stampedRound < currentRound)
        or (lastClosedRound and stampedRound <= lastClosedRound)) then
        disconnectPending(part)
        releaseVisuals(part, true)
        return
    end
    if snapshot and HazardWarningSignatureRules.matchesRound(
        snapshot.RoundNumber, currentPhase, currentRound) then
        disconnectPending(part)
        register(part, snapshot)
        return
    end
    if pendingWarnings[part] then return end

    local connections = {}
    pendingWarnings[part] = connections
    for _, name in ipairs({
        "WarningKind", "WarningStartedAt", "WarningDuration",
        "WarningStartSize", "WarningEndSize", "WarningRound",
    }) do
        table.insert(connections,
            part:GetAttributeChangedSignal(name):Connect(function()
                if part.Parent == workspace then
                    maybeRegister(part)
                else
                    disconnectPending(part)
                end
            end))
    end
    -- Close the subscription race if metadata became complete while
    -- the metadata listeners were being installed.
    maybeRegister(part)
end

for _, child in ipairs(workspace:GetChildren()) do
    maybeRegister(child)
end

workspace.ChildAdded:Connect(maybeRegister)
workspace.ChildRemoved:Connect(function(child)
    disconnectPending(child)
    releaseVisuals(child, false)
end)

stateEvent.OnClientEvent:Connect(require(ReplicatedStorage.Shared.RoundSnapshotOrder).observer(function(state)
    if type(state) ~= "table" or type(state.phase) ~= "string" then return end
    local incoming = HazardWarningSignatureRules.roundId(tonumber(state.roundNumber))
    if incoming and currentRound and incoming < currentRound then return end
    local nextRound = incoming or currentRound
    if nextRound == currentRound and state.phase == currentPhase then return end
    if currentPhase == "round" and currentRound then
        lastClosedRound = math.max(lastClosedRound or 0, currentRound)
    end
    currentRound, currentPhase = nextRound, state.phase
    if currentPhase == "result" and currentRound then
        lastClosedRound = math.max(lastClosedRound or 0, currentRound)
    end
    for part, entry in pairs(tracked) do
        if not HazardWarningSignatureRules.matchesRound(
            entry.roundNumber, currentPhase, currentRound) then
            releaseVisuals(part, true)
        end
    end
    -- Only pending warning Parts: never rescan the arena or restart an
    -- already accepted countdown when another round-state packet arrives.
    for part in pairs(pendingWarnings) do
        maybeRegister(part)
    end
end))
