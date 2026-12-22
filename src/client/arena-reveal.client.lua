local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local VisualTheme = require(ReplicatedStorage.Shared.VisualTheme)
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local DisasterVisuals = require(ReplicatedStorage.Shared.DisasterVisuals)
local HazardGlyphs = require(ReplicatedStorage.Shared.HazardGlyphs)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)

local ArenaRevealArt = require(script.Parent.ArenaRevealArt)
local ArenaPresentation = require(ReplicatedStorage.Shared.ArenaPresentation)

local player = Players.LocalPlayer
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local rootConnections = {}
local arenaConnections = {}
local watchedMap, watchedArena
local revealFolder
local lastRevealKey
local readyState
local newestRound
local touch = UserInputService.TouchEnabled
local hazardHologram = nil
local hazardHologramSignature = ""

local function clearHazardHologram()
    if hazardHologram and hazardHologram.Parent then
        hazardHologram:Destroy()
    end
    hazardHologram = nil
    hazardHologramSignature = ""
end

local function addGlyphSegments(parent, hazardId, color)
    local recipe = HazardGlyphs.get(hazardId)
    if not recipe then
        return false
    end

    for _, def in ipairs(recipe) do
        local segment = Instance.new("Frame")
        segment.AnchorPoint = Vector2.new(0.5, 0.5)
        segment.Position = UDim2.fromScale(def.X, def.Y)
        segment.Size = UDim2.fromScale(def.Width, def.Height)
        segment.Rotation = def.Rotation or 0
        segment.BackgroundColor3 = color
        segment.BackgroundTransparency = 0.10
        segment.BorderSizePixel = 0
        segment.Parent = parent

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = segment
    end

    return true
end

local function showHazardHologram(arena, state)
    if not arena or not arena.Parent or not state then
        clearHazardHologram()
        return
    end

    -- The top HUD already owns ready-phase hazard identification on touch.
    -- A world-centered billboard competes with the player and escape lanes.
    -- Keep it only for desktop spectacle, without affecting disaster cues.
    if touch then
        clearHazardHologram()
        return
    end

    local tier = VfxQuality.get(player:GetAttribute("VfxQualityTier"))
    if tier.Name == "Low" then
        clearHazardHologram()
        return
    end

    local ids = type(state.disasterIds) == "table" and state.disasterIds or {}
    if not ids[1] then
        clearHazardHologram()
        return
    end

    local base = arena:FindFirstChild("Base")
    if not base or not base:IsA("BasePart") then
        return
    end

    local doubleChaos = ids[2] ~= nil
    local reducedMotion = player:GetAttribute("ReduceMotion") == true
    local signature = table.concat(ids, "|")
        .. "|" .. tier.Name
        .. "|" .. tostring(reducedMotion)

    if hazardHologram
        and hazardHologram.Parent
        and hazardHologram.Parent == base
        and hazardHologramSignature == signature
    then
        return
    end

    clearHazardHologram()
    hazardHologramSignature = signature

    local gui = Instance.new("BillboardGui")
    gui.Name = "ArenaHazardHologramLocal"
    gui.Adornee = base
    gui.AlwaysOnTop = false
    gui.LightInfluence = 0
    gui.MaxDistance = 240
    gui.Size = UDim2.fromOffset(
        tier.Name == "High" and 260 or 220,
        tier.Name == "High" and 108 or 92
    )
    gui.StudsOffsetWorldSpace = Vector3.new(
        0,
        math.max(9, base.Size.Y * 0.5 + 8),
        0
    )
    gui.Parent = base

    local panel = Instance.new("Frame")
    panel.Size = UDim2.fromScale(1, 1)
    panel.BackgroundColor3 = VisualTheme.World.Deep
    panel.BackgroundTransparency = 0.20
    panel.BorderSizePixel = 0
    panel.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 18)
    corner.Parent = panel

    local primaryProfile = DisasterVisuals.get(ids[1])
    local primaryColor = primaryProfile and primaryProfile.Accent or VisualTheme.Accents.Cyan

    local stroke = Instance.new("UIStroke")
    stroke.Color = primaryColor
    stroke.Thickness = tier.Name == "High" and 2 or 1.5
    stroke.Transparency = 0.18
    stroke.Parent = panel

    local accentRail = Instance.new("Frame")
    accentRail.AnchorPoint = Vector2.new(0.5, 0)
    accentRail.Position = UDim2.fromScale(0.5, 0.06)
    accentRail.Size = UDim2.fromScale(doubleChaos and 0.82 or 0.62, 0.055)
    accentRail.BackgroundColor3 = primaryColor
    accentRail.BorderSizePixel = 0
    accentRail.Parent = panel

    local railCorner = Instance.new("UICorner")
    railCorner.CornerRadius = UDim.new(1, 0)
    railCorner.Parent = accentRail

    local function glyphSlot(hazardId, x, color)
        local slot = Instance.new("Frame")
        slot.AnchorPoint = Vector2.new(0.5, 0.5)
        slot.Position = UDim2.fromScale(x, 0.56)
        slot.Size = UDim2.fromScale(doubleChaos and 0.32 or 0.42, 0.68)
        slot.BackgroundTransparency = 1
        slot.Parent = panel
        addGlyphSegments(slot, hazardId, color)
    end

    glyphSlot(ids[1], doubleChaos and 0.30 or 0.50, primaryColor)

    if doubleChaos then
        local secondaryProfile = DisasterVisuals.get(ids[2])
        local secondaryColor = secondaryProfile and secondaryProfile.Accent or VisualTheme.Accents.Violet
        glyphSlot(ids[2], 0.70, secondaryColor)

        local divider = Instance.new("Frame")
        divider.AnchorPoint = Vector2.new(0.5, 0.5)
        divider.Position = UDim2.fromScale(0.5, 0.57)
        divider.Size = UDim2.fromScale(0.012, 0.48)
        divider.BackgroundColor3 = primaryColor:Lerp(secondaryColor, 0.5)
        divider.BackgroundTransparency = 0.42
        divider.BorderSizePixel = 0
        divider.Parent = panel
        local dividerCorner = Instance.new("UICorner")
        dividerCorner.CornerRadius = UDim.new(1, 0)
        dividerCorner.Parent = divider
    end

    local scale = Instance.new("UIScale")
    scale.Scale = reducedMotion and 1 or 0.84
    scale.Parent = panel
    if not reducedMotion then
        TweenService:Create(
            scale,
            TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            {Scale = 1}
        ):Play()
    end

    hazardHologram = gui
end

local function clearReveal()
    if revealFolder then
        revealFolder:Destroy()
        revealFolder = nil
    end
end

local function playReveal(arena, base, variant, tier, reducedMotion, key)
    clearReveal()
    local folder = Instance.new("Folder")
    folder.Name = "ArenaReadyAccentsLocal"
    folder.Parent = arena
    revealFolder = folder
    Debris:AddItem(folder, 0.82)

    local theme = VisualTheme.arena(variant)
    local baseArt = base.CFrame * CFrame.new(0,
        ArenaPresentation.deckArtOffset(base, 0.05) + 0.10, 0)
    local plan = ArenaRevealArt.plan(
        variant, tier, reducedMotion, base.Size.X, base.Size.Z)
    for i, stroke in ipairs(plan) do
        task.delay(stroke.delay, function()
            -- No delayed neon survives a round or streamed map change.
            if revealFolder ~= folder or lastRevealKey ~= key or not readyState
                or folder.Parent ~= arena or arena ~= watchedArena or arena.Parent ~= watchedMap
                or watchedMap.Parent ~= workspace or arena:FindFirstChild("Base") ~= base
                or not base.CanCollide or arena:GetAttribute("VariantId") ~= variant then
                return
            end
            local frame = baseArt * CFrame.new(stroke.x, 0, stroke.z)
                * CFrame.Angles(0, stroke.yaw, 0)
            local part = Instance.new("Part")
            part.Name = "ArenaReadyStroke" .. i
            part.Size = Vector3.new(stroke.length, 0.05, stroke.width)
            part.CFrame = frame * CFrame.new(0, stroke.startHeight, 0)
            part.Anchored = true
            part.CanCollide = false
            part.CanTouch = false
            part.CanQuery = false
            part.CastShadow = false
            part.Material = Enum.Material.Neon
            part.Color = stroke.tone == 1 and theme.Accent or theme.Secondary
            part.Transparency = stroke.alpha
            part.Parent = folder

            local goal = {Transparency = 1}
            if stroke.travel ~= 0 or stroke.finishHeight ~= stroke.startHeight then
                goal.CFrame = frame * CFrame.new(stroke.travel, stroke.finishHeight, 0)
            end
            if stroke.finishLength ~= stroke.length then
                goal.Size = Vector3.new(stroke.finishLength, 0.05, stroke.width)
            end
            TweenService:Create(part, TweenInfo.new(stroke.duration,
                Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
        end)
    end
end

local function reconcile()
    local arena, state = watchedArena, readyState
    local base = arena and arena:FindFirstChild("Base")
    if not state or not watchedMap or watchedMap.Parent ~= workspace
        or not arena or arena.Parent ~= watchedMap
        or not base or not base:IsA("BasePart") or not base.CanCollide
        or arena:GetAttribute("VariantId") ~= state.arenaId then
        clearReveal()
        clearHazardHologram()
        return
    end

    showHazardHologram(arena, state)
    -- Do not replay the same intro on every READY packet, streaming update,
    -- graphics change or variant tag delivery. READY owns the only trigger.
    local key = tostring(state.roundNumber) .. "/" .. tostring(state.ballotSerial) .. "/" .. state.arenaId
    if key == lastRevealKey then return end
    lastRevealKey = key
    local pressure = tonumber(player:GetAttribute("OptionalVfxPressure")) or 0
    if touch and pressure >= 2 then return end
    local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touch).Name
    if touch and pressure >= 1 then tier = "Low" end
    playReveal(arena, base, state.arenaId, tier,
        player:GetAttribute("ReduceMotion") == true, key)
end

local function disconnectAll(list)
    for _, connection in ipairs(list) do connection:Disconnect() end
    table.clear(list)
end

local function bindArena(arena)
    if arena == watchedArena then return end
    disconnectAll(arenaConnections)
    clearReveal()
    clearHazardHologram()
    watchedArena = arena
    if arena then
        table.insert(arenaConnections, arena.ChildAdded:Connect(function(child)
            if child.Name == "Base" then reconcile() end
        end))
        table.insert(arenaConnections, arena.ChildRemoved:Connect(function(child)
            if child.Name == "Base" then reconcile() end
        end))
        table.insert(arenaConnections, arena:GetAttributeChangedSignal(
            "VariantId"):Connect(reconcile))
    end
    reconcile()
end

local function bindGeneratedMap(root)
    if root == watchedMap then return end
    disconnectAll(rootConnections)
    watchedMap = root
    bindArena(root and root:FindFirstChild("Arena"))
    if not root then return end
    table.insert(rootConnections, root.ChildAdded:Connect(function(child)
        if watchedMap == root and child.Name == "Arena" then
            bindArena(root:FindFirstChild("Arena"))
        end
    end))
    table.insert(rootConnections, root.ChildRemoved:Connect(function(child)
        if watchedMap == root and child == watchedArena then bindArena(root:FindFirstChild("Arena")) end
    end))
end

workspace.ChildAdded:Connect(function(child)
    if child.Name == "GeneratedMap" then bindGeneratedMap(workspace:FindFirstChild("GeneratedMap")) end
end)
workspace.ChildRemoved:Connect(function(child)
    if child == watchedMap then bindGeneratedMap(workspace:FindFirstChild("GeneratedMap")) end
end)
bindGeneratedMap(workspace:FindFirstChild("GeneratedMap"))

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local round = state.roundNumber
    if type(round) == "number" then
        if newestRound and round < newestRound then return end
        newestRound = round
    end
    readyState = state.phase == "ready" and type(state.arenaId) == "string"
        and type(state.roundNumber) == "number" and state or nil
    -- A cancelled READY can reuse the upcoming round number. A new
    -- genuine READY phase may show the intro again in that case.
    if not readyState then lastRevealKey = nil end
    reconcile()
end))

player:GetAttributeChangedSignal("OptionalVfxPressure"):Connect(function()
    if touch and (tonumber(player:GetAttribute("OptionalVfxPressure")) or 0) >= 1 then
        clearReveal()
    end
end)

for _, attribute in ipairs({"VfxQualityTier", "ReduceMotion"}) do
    player:GetAttributeChangedSignal(attribute):Connect(function()
        -- Changing accessibility settings mid-effect should stop it now,
        -- not wait for an old tween to finish or replay the intro.
        clearReveal()
        reconcile()
    end)
end
