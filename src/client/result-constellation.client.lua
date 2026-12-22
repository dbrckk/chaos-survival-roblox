local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local VisualTheme = require(ReplicatedStorage.Shared.VisualTheme)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local ResultPresentation = require(ReplicatedStorage.Shared.ResultPresentation)
local HazardGlyphs = require(ReplicatedStorage.Shared.HazardGlyphs)

local player = Players.LocalPlayer
local localeId = LocalizationService.RobloxLocaleId
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local folder = Instance.new("Folder")
folder.Name = "ResultConstellationLocal"
folder.Parent = workspace

local links = {}
local touchDevice = UserInputService.TouchEnabled
local rendered
local animatedRound
local lastState = nil


local function removeLink(key)
    local link = links[key]
    if not link then return end
    link.beam:Destroy()
    link.attachment:Destroy()
    links[key] = nil
end

local function clear()
    rendered = nil
    for key in pairs(links) do removeLink(key) end
    folder:ClearAllChildren()
end

local function makePart(name, size, cframe, color, material, transparency)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.CFrame = cframe
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.Material = material
    part.Color = color
    part.Transparency = transparency
    part.Parent = folder
    return part
end

local function validModel(model)
    local root = model and model:FindFirstChild("HumanoidRootPart")
    local humanoid = model and model:FindFirstChildOfClass("Humanoid")
    if not model
        or not root
        or not root:IsA("BasePart")
        or not humanoid
        or humanoid.Health <= 0
    then
        return nil
    end
    return root
end

local function collectSurvivors(state, budget)
    local result = {}
    local seen = {}

    local ids = type(state.survivorUserIds) == "table"
        and state.survivorUserIds
        or {}

    for _, userId in ipairs(ids) do
        local numericId = tonumber(userId)
        local target = numericId and Players:GetPlayerByUserId(numericId) or nil
        local root = target and validModel(target.Character)
        if target and root then
            local key = "player:" .. tostring(target.UserId)
            seen[key] = true
            table.insert(result, {
                key = key,
                model = target.Character,
                root = root,
                localPlayer = target == player,
            })
        end
    end

    local slots = ResultPresentation.resultAISlots(state)
    local aiFolder = workspace:FindFirstChild("AISurvivors")
    if aiFolder and next(slots) ~= nil then
        local ai = {}
        for _, model in ipairs(aiFolder:GetChildren()) do
            local slot = tonumber(model:GetAttribute("AISurvivorSlot"))
            if slot and slots[slot] and model:IsA("Model")
                and model:GetAttribute("AISurvivor") == true
                and model:GetAttribute("AISurvivorInRound") == true then
                local root = validModel(model)
                if root then
                    table.insert(ai, {
                        slot = slot,
                        model = model,
                        root = root,
                    })
                end
            end
        end
        table.sort(ai, function(a, b)
            return a.slot < b.slot
        end)
        for _, item in ipairs(ai) do
            local key = "ai:" .. tostring(item.slot)
            if not seen[key] then
                table.insert(result, {
                    key = key,
                    model = item.model,
                    root = item.root,
                    localPlayer = false,
                })
            end
        end
    end

    table.sort(result, function(a, b)
        if a.localPlayer ~= b.localPlayer then
            return a.localPlayer
        end
        return a.key < b.key
    end)

    while #result > budget do
        table.remove(result)
    end

    return result
end

local function addHazardGlyph(parent, id, color, position)
    local recipe = HazardGlyphs.get(id)
    if not recipe then
        return nil
    end

    local holder = Instance.new("Frame")
    holder.Name = "HazardGlyph_" .. tostring(id)
    holder.AnchorPoint = Vector2.new(0.5, 0.5)
    holder.Position = position
    local size = touchDevice and 29 or 40
    holder.Size = UDim2.fromOffset(size, size)
    holder.BackgroundColor3 = UITheme.Colors.PanelSoft
    holder.BackgroundTransparency = 0.20
    holder.BorderSizePixel = 0
    holder.Parent = parent
    UITheme.addCorner(holder, UITheme.Corners.Pill)
    UITheme.addStroke(holder, color, 1.0, 0.42)

    for index, segment in ipairs(recipe) do
        local bar = Instance.new("Frame")
        bar.Name = "Stroke" .. tostring(index)
        bar.AnchorPoint = Vector2.new(0.5, 0.5)
        bar.Position = UDim2.fromScale(segment.X, segment.Y)
        bar.Size = UDim2.fromScale(segment.Width, segment.Height)
        bar.Rotation = segment.Rotation
        bar.BackgroundColor3 = color
        bar.BorderSizePixel = 0
        bar.Parent = holder

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = bar
    end

    return holder
end

local function addGroupLabel(centerAnchor, state, survivorCount, accentColor, champion)
    local gui = Instance.new("BillboardGui")
    gui.Name = "ResultConstellationLabel"
    gui.Adornee = centerAnchor
    gui.AlwaysOnTop = false
    gui.LightInfluence = 0
    gui.Size = touchDevice and UDim2.fromOffset(256, 64) or UDim2.fromOffset(360, 86)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 8.6, 0)
    gui.MaxDistance = 170
    gui.Parent = centerAnchor

    local panel = Instance.new("Frame")
    panel.Size = UDim2.fromScale(1, 1)
    panel.BackgroundColor3 = UITheme.Colors.Panel
    panel.BackgroundTransparency = 0.10
    panel.BorderSizePixel = 0
    panel.Parent = gui
    UITheme.addCorner(panel, UITheme.Corners.Large)
    UITheme.addStroke(panel, accentColor, 1.4, 0.24)

    local hairline = Instance.new("Frame")
    hairline.Size = UDim2.fromScale(0.25, 0.025)
    hairline.Position = UDim2.fromScale(0.375, 0.075)
    hairline.BorderSizePixel = 0
    hairline.BackgroundColor3 = accentColor
    hairline.Parent = panel

    local title = Instance.new("TextLabel")
    title.Position = UDim2.fromScale(0.17, 0.17)
    title.Size = UDim2.fromScale(0.66, 0.38)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBlack
    title.Text = champion
        and CoreLocalization.text(localeId, "RESULT_SOLE_SURVIVOR")
        or CoreLocalization.text(localeId, "RESULT_SURVIVOR_COUNT", survivorCount)
    title.TextColor3 = accentColor
    title.TextScaled = true
    title.Parent = panel
    UITheme.addTextConstraint(title, 15, 24)

    local disasterName = CoreLocalization.hazardTitle(
        localeId,
        state.disasterIds,
        tostring(state.title or "CHAOS")
    )
    local arenaName = CoreLocalization.arenaName(
        localeId,
        state.arenaId or state.arenaName,
        state.arenaName or "ARENA"
    )

    local subtitle = Instance.new("TextLabel")
    subtitle.Position = UDim2.fromScale(0.17, 0.58)
    subtitle.Size = UDim2.fromScale(0.66, 0.30)
    subtitle.BackgroundTransparency = 1
    subtitle.Font = Enum.Font.GothamBold
    subtitle.Text = tostring(disasterName) .. "  •  " .. tostring(arenaName)
    subtitle.TextColor3 = UITheme.Colors.Muted
    subtitle.TextScaled = true
    subtitle.TextWrapped = true
    subtitle.Parent = panel
    UITheme.addTextConstraint(subtitle, 10, 15)

    local ids = type(state.disasterIds) == "table" and state.disasterIds or {}
    local primaryId = ids[1]
    local secondaryId = ids[2]
    if primaryId then
        addHazardGlyph(
            panel,
            primaryId,
            UITheme.disasterAccent(primaryId, accentColor),
            UDim2.fromScale(0.085, 0.50)
        )
    end
    if secondaryId then
        addHazardGlyph(
            panel,
            secondaryId,
            UITheme.disasterAccent(secondaryId, UITheme.Colors.Violet),
            UDim2.fromScale(0.915, 0.50)
        )
    end
end

-- Ground inlay, not a full transparent sheet. Keep it within the
-- actual post-disaster floor and align the artwork to the floor itself.
local function addInlay(floor, radius, tier, accent, secondary, animate)
    local count = touchDevice and 4 or (tier.Name == "High" and 8 or 4)
    for index = 1, count do
        local angle = (index - 1) * 2 * math.pi / count
        local distance = radius * (index % 2 == 0 and 0.92 or 1)
        local width = index % 2 == 0 and 0.19 or 0.32
        local frame = floor * CFrame.new(
            math.cos(angle) * distance, 0, math.sin(angle) * distance)
            * CFrame.Angles(0, -(angle + math.pi * 0.5), 0)
        local length = 2 * radius * math.sin(math.pi / count) * 0.57
        local ink = index % 2 == 0 and secondary or accent
        local line = makePart("ResultInlay_" .. index,
            Vector3.new(length, 0.065, width),
            frame, ink, Enum.Material.Neon, animate and 1 or 0.39)
        if animate then
            TweenService:Create(line, TweenInfo.new(0.30 + index * 0.018),
                {Transparency = 0.39}):Play()
        end
    end
end

local function addArchitecture(floor, radius, accent, secondary, tier, count, animate)
    if touchDevice or radius < 5 then return end
    local profile = ResultPresentation.architectureProfile(tier.Name, count)
    for index = 1, profile.Pylons do
        local angle = (index - 1) * 2 * math.pi / profile.Pylons + math.pi / 4
        local distance = radius * profile.RadiusScale
        local height = profile.Height * 0.65
        local frame = floor * CFrame.new(math.cos(angle) * distance, height * 0.5,
            math.sin(angle) * distance) * CFrame.Angles(0, -angle + math.pi * 0.5, 0)
        local trim = index % 2 == 0 and secondary or accent
        makePart("ResultVictoryPylonBody" .. index, Vector3.new(0.76, height, 0.96),
            frame, VisualTheme.World.Metal, Enum.Material.Metal, 0.18)
        local strip = makePart("ResultVictoryPylonAccent" .. index,
            Vector3.new(0.16, height * 0.76, 0.08), frame * CFrame.new(0, 0, -0.51),
            trim, Enum.Material.Neon, animate and 1 or 0.24)
        if animate then
            TweenService:Create(strip, TweenInfo.new(0.34 + index * 0.03),
                {Transparency = 0.24}):Play()
        end
    end
end

local function reconcileLinks(state, stage)
    -- A streamed character is optional; the frozen winner count and the
    -- main set piece don't depend on which avatars this client can see.
    if touchDevice or stage.tier.Name == "Low" or stage.reduced then return end
    local wanted = {}
    local budget = ResultPresentation.constellationBudget(stage.tier.Name)
    for _, item in ipairs(collectSurvivors(state, budget)) do
        wanted[item.key] = true
        local link = links[item.key]
        if link and (link.root ~= item.root or link.attachment.Parent ~= item.root) then
            removeLink(item.key)
            link = nil
        end
        if not link then
            local attachment = Instance.new("Attachment")
            attachment.Name = "ResultConstellationTargetLocal"
            attachment.Parent = item.root

            local beam = Instance.new("Beam")
            beam.Name = "ResultConstellationLink"
            beam.Attachment0 = stage.hub
            beam.Attachment1 = attachment
            beam.FaceCamera = true
            beam.LightEmission = 0.75
            beam.Segments = 1
            beam.Width0 = 0.044
            beam.Width1 = item.localPlayer and 0.075 or 0.05
            beam.Color = ColorSequence.new(stage.accent, stage.secondary)
            beam.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.82),
                NumberSequenceKeypoint.new(1, item.localPlayer and 0.52 or 0.68),
            })
            beam.Parent = stage.hub
            links[item.key] = {root = item.root, attachment = attachment, beam = beam}
        end
    end
    for key in pairs(links) do
        if not wanted[key] then removeLink(key) end
    end
end

local function rebuild(state)
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    local base = arena and arena:FindFirstChild("Base")
    local count = tonumber(state.survivorsAlive)
    local number = tonumber(state.roundNumber)
    local variant = arena and arena:GetAttribute("VariantId")
    if not base or not base:IsA("BasePart") or not base.CanCollide
        or (variant and state.arenaId and variant ~= state.arenaId)
        or not number or number < 1 or number >= math.huge or number ~= math.floor(number)
        or not count or count < 1 or count > 8 or count ~= math.floor(count) then
        if rendered then clear() end
        return
    end

    local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touchDevice)
    local reduced = player:GetAttribute("ReduceMotion") == true
    local champion = count == 1
        and (state.soleSurvivorUserId ~= nil or state.soleSurvivorAISlot ~= nil)
    local radius = math.min(ResultPresentation.constellationRadius(tier.Name),
        math.min(base.Size.X, base.Size.Z) * 0.38, touchDevice and 10 or math.huge)
    local floor = base.CFrame * CFrame.new(0, base.Size.Y * 0.5 + 0.15, 0)
    if rendered and rendered.base == base and rendered.round == number
        and rendered.count == count and rendered.champion == champion
        and rendered.tier == tier and rendered.reduced == reduced
        and rendered.floor == floor and rendered.radius == radius then
        reconcileLinks(state, rendered)
        return
    end

    clear()
    local animate = not reduced and not touchDevice and animatedRound ~= number
    animatedRound = number
    local theme = VisualTheme.arena(tostring(variant or state.arenaId or "Classic"))
    local accent = champion and UITheme.Colors.Gold or theme.Accent
    local secondary = champion and UITheme.Colors.Cyan or theme.Secondary
    if radius >= 2 then addInlay(floor, radius, tier, accent, secondary, animate) end
    addArchitecture(floor, radius, accent, secondary, tier, count, animate)

    local anchor = makePart("ResultConstellationAnchor", Vector3.new(0.2, 0.2, 0.2),
        floor * CFrame.new(0, 2.8, 0), accent, Enum.Material.SmoothPlastic, 1)
    local hub = Instance.new("Attachment")
    hub.Name = "ResultConstellationHub"
    hub.Parent = anchor
    addGroupLabel(anchor, state, count, accent, champion)
    rendered = {base = base, round = number, count = count, champion = champion,
        tier = tier, reduced = reduced, radius = radius, floor = floor, hub = hub,
        accent = accent, secondary = secondary}
    reconcileLinks(state, rendered)
end

stateEvent.OnClientEvent:Connect(require(ReplicatedStorage.Shared.RoundSnapshotOrder).observer(function(state)
    lastState = state
    if state.phase == "result" then
        rebuild(state)
    else
        if rendered then clear() end
        animatedRound = nil
    end
end))

for _, key in ipairs({"VfxQualityTier", "ReduceMotion"}) do
    player:GetAttributeChangedSignal(key):Connect(function()
        if lastState and lastState.phase == "result" then rebuild(lastState) end
    end)
end

workspace.ChildRemoved:Connect(function(child)
    if child.Name == "GeneratedMap" then
        clear()
    end
end)
