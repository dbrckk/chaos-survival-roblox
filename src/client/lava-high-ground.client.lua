-- Contextual lava high-ground guidance, built only from the server's
-- actual tier-four collision decks. No fake walkways, new physics or remotes.
-- Four billboards maximum; two on Low. No RenderStepped/polling.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")

local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local MapVisualReadiness = require(ReplicatedStorage.Shared.MapVisualReadiness)
local JumpRouteCueRules = require(ReplicatedStorage.Shared.JumpRouteCueRules)
local JumpRouteHazards = require(ReplicatedStorage.Shared.JumpRouteHazards)
local LavaGuidanceRules = require(ReplicatedStorage.Shared.LavaGuidanceRules)
local PlatformFinishKit = require(script.Parent.PlatformFinishKit)
local VisualTheme = require(ReplicatedStorage.Shared.VisualTheme)
local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local worldFolder = Instance.new("Folder")
worldFolder.Name = "LavaHighGroundOutlinesLocal"
worldFolder.Parent = workspace

local activeMap = nil
local activePlatforms = nil
local disconnectMap = nil
local disconnectPlatforms = nil
local signs = {}
local candidates = {}
local createSign
local lastCeiling = nil
local currentState = nil
local lastRoundNumber = nil
local warnings = {}
local warningsDirty = true
local refreshQueued = false
local rebuildQueued = false
local currentLava = nil
local lavaGeometryConnections = {}

local function lavaIsActive(state)
    if type(state) ~= "table"
        or state.phase ~= "round"
        or type(state.disasterIds) ~= "table" then
        return false
    end
    return table.find(state.disasterIds, "RisingLava") ~= nil
end

local function removeSign(platform)
    local sign = signs[platform]
    if not sign then return end
    signs[platform] = nil
    for _, connection in ipairs(sign.connections) do connection:Disconnect() end
    sign.billboard:Destroy()
    sign.outline:Destroy()
end

local function clear()
    for platform in pairs(signs) do removeSign(platform) end
end

local function visualQuality()
    return VfxQuality.deviceTier(
        player:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled).Name
end

local function isCurrentArena(state)
    if not activeMap or not activeMap.Parent then return false end
    local arena = activeMap:FindFirstChild("Arena")
    if not arena then return false end
    -- Fail closed while a new arena ID streams in after intermission.
    return type(state.arenaId) == "string" and state.arenaId == arena:GetAttribute("VariantId")
end

local function refresh()
    local active = lavaIsActive(currentState) and isCurrentArena(currentState)
        and player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
        and LavaGuidanceRules.matchesRound(currentLava, lastRoundNumber)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not active or not root or not root:IsA("BasePart") then clear() return end
    local arena = activeMap:FindFirstChild("Arena")
    local quality = visualQuality()
    local pressure = tonumber(player:GetAttribute("OptionalVfxPressure")) or 0
    local minimal = pressure >= 1 or quality == "Low" or player:GetAttribute("ReduceMotion") == true
    if warningsDirty then
        warnings = JumpRouteHazards.read(arena, lastRoundNumber)
        warningsDirty = false
    end
    local eligible = {}
    for _, platform in ipairs(candidates) do
        if platform.Parent == activePlatforms and JumpRouteCueRules.safeLandingTarget(platform)
            and LavaGuidanceRules.aboveFinalSurface(currentLava, platform) then
            local top = platform.Position + platform.CFrame.UpVector * (platform.Size.Y * 0.5)
            local markerRoot = top + Vector3.yAxis * 2.5
            local distance = (root.Position - markerRoot).Magnitude
            if distance <= 76 and JumpRouteCueRules.safeGuidedPath(markerRoot, markerRoot, warnings) then
                table.insert(eligible, {
                    platform = platform, distance = distance, id = platform.Name,
                    retained = signs[platform] ~= nil,
                })
            end
        end
    end
    -- Keep one real refuge under heavy load; don't sacrifice the actual
    -- route label to preserve secondary outlines or distant candidates.
    local selected = LavaGuidanceRules.chooseRefuges(eligible, pressure >= 2 and 1 or (minimal and 2 or 4))
    for platform in pairs(signs) do
        if not selected[platform] then removeSign(platform) end
    end
    local accent = VisualTheme.arena(tostring(arena:GetAttribute("VariantId") or "Classic")).Accent
    for platform in pairs(selected) do
        if not signs[platform] then createSign(platform, accent) end
        local sign = signs[platform]
        if not sign.billboard.Enabled then sign.billboard.Enabled = true end
        if sign.outline.Enabled ~= (not minimal) then sign.outline.Enabled = not minimal end
    end
end

local function scheduleRefresh()
    if refreshQueued then return end
    refreshQueued = true
    task.defer(function()
        refreshQueued = false
        refresh()
    end)
end

-- Subscribe only to the replicated server hazard's actual motion.
-- No per-frame sweep, new polling loop, client physics or remote. Every
-- old lava connection is disconnected when the round replaces the Part.
local function bindLava(lava)
    if currentLava == lava then return end
    for _, connection in ipairs(lavaGeometryConnections) do
        connection:Disconnect()
    end
    table.clear(lavaGeometryConnections)
    currentLava = lava and lava:IsA("BasePart")
        and lava.Name == "RoundLava" and lava.Parent == workspace
        and lava or nil
    lastCeiling = currentLava and LavaGuidanceRules.ceilingY(currentLava) or nil
    if currentLava then
        local source = currentLava
        local function ceilingChanged()
            if currentLava ~= source then return end
            local ceiling = LavaGuidanceRules.ceilingY(source)
            if ceiling ~= lastCeiling then
                lastCeiling = ceiling
                scheduleRefresh()
            end
        end
        -- The server can move, resize or rotate the hazard volume.
        -- Re-evaluate actual standing-root clearance on any geometry
        -- update, without adding a polling loop or trusting deck tier.
        for _, property in ipairs({"Position", "Size", "CFrame"}) do
            lavaGeometryConnections[#lavaGeometryConnections + 1] =
                currentLava:GetPropertyChangedSignal(property):Connect(ceilingChanged)
        end
        for _, name in ipairs({"Round", "FinalSurfaceY"}) do
            lavaGeometryConnections[#lavaGeometryConnections + 1] =
                currentLava:GetAttributeChangedSignal(name):Connect(function()
                    if currentLava ~= source then return end
                    lastCeiling = LavaGuidanceRules.ceilingY(source)
                    scheduleRefresh()
                end)
        end
    end
    warningsDirty = true
    refresh()
end

createSign = function(platform, accent)
    local gui = Instance.new("BillboardGui")
    gui.Name = "HighGroundRouteSign"
    gui.Adornee = platform
    gui.AlwaysOnTop = false
    gui.LightInfluence = 0
    gui.MaxDistance = 70
    gui.Size = UDim2.fromOffset(112, 31)
    gui.StudsOffsetWorldSpace = Vector3.new(
        0, platform.Size.Y * 0.5 + 2.7, 0
    )
    gui.Enabled = false
    gui.ResetOnSpawn = false
    -- A direct PlayerGui LayerCollector with ResetOnSpawn=false survives
    -- a character death; a GUI nested under a Folder does not have that
    -- lifetime guarantee.
    gui.Parent = playerGui

    local panel = Instance.new("Frame")
    panel.Name = "RouteLabel"
    panel.Size = UDim2.fromScale(1, 1)
    panel.BackgroundColor3 = Color3.fromRGB(15, 31, 42)
    panel.BackgroundTransparency = 0.12
    panel.BorderSizePixel = 0
    panel.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = panel

    local border = Instance.new("UIStroke")
    border.Color = accent
    border.Thickness = 1.5
    border.Transparency = 0.20
    border.Parent = panel

    local stripe = Instance.new("Frame")
    stripe.Name = "SignalRail"
    stripe.Size = UDim2.new(0, 4, 0.62, 0)
    stripe.Position = UDim2.fromScale(0.07, 0.19)
    stripe.BackgroundColor3 = accent
    stripe.BorderSizePixel = 0
    stripe.Parent = panel

    local label = Instance.new("TextLabel")
    label.Name = "HighGroundText"
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromScale(0.17, 0.06)
    label.Size = UDim2.fromScale(0.77, 0.88)
    label.Font = Enum.Font.GothamBold
    label.Text = CoreLocalization.text(
        LocalizationService.RobloxLocaleId, "LAVA_HIGH_GROUND"
    )
    label.TextColor3 = Color3.fromRGB(232, 250, 255)
    label.TextScaled = true
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.Parent = panel

    local textLimit = Instance.new("UITextSizeConstraint")
    textLimit.MinTextSize = 10
    textLimit.MaxTextSize = 16
    textLimit.Parent = label

    -- Outline is client-only and occluded: it does not reveal decks
    -- behind solid obstacles or create a misleading safe floor.
    local outline = Instance.new("Highlight")
    outline.Name = "HighGroundRouteOutline"
    outline.Adornee = platform
    outline.FillColor = accent
    outline.FillTransparency = 0.94
    outline.OutlineColor = accent
    outline.OutlineTransparency = 0.36
    outline.DepthMode = Enum.HighlightDepthMode.Occluded
    outline.Enabled = false
    outline.Parent = worldFolder

    local connections = {}
    signs[platform] = {billboard = gui, outline = outline, connections = connections}
    -- Disable unsafe markers immediately, not after a rebuild.
    for _, name in ipairs({"CollapsePhase", "BridgeShutterPhase"}) do
        connections[#connections + 1] =
            platform:GetAttributeChangedSignal(name):Connect(refresh)
    end
    -- A streamed/reconfigured deck must not retain a "safe" sign after
    -- collision is disabled or it becomes visually absent.
    for _, property in ipairs({"CanCollide", "Transparency", "CFrame", "Size"}) do
        connections[#connections + 1] =
            platform:GetPropertyChangedSignal(property):Connect(scheduleRefresh)
    end
end

local function rebuild()
    local arena = activeMap and activeMap:FindFirstChild("Arena")
    local platforms = arena and arena:FindFirstChild("Platforms")
    table.clear(candidates)
    if not platforms or platforms ~= activePlatforms then clear() return end
    for _, platform in ipairs(PlatformFinishKit.orderedPlatforms(platforms)) do
        if tonumber(platform:GetAttribute("RouteTier")) == 4
            and platform.Name:match("^Platform%d+$") then
            table.insert(candidates, platform)
        end
    end
    refresh()
end

local function scheduleRebuild()
    if rebuildQueued then return end
    rebuildQueued = true
    task.defer(function()
        rebuildQueued = false
        rebuild()
    end)
end

local function bindPlatforms()
    local arena = activeMap and activeMap:FindFirstChild("Arena")
    local platforms = arena and arena:FindFirstChild("Platforms")
    if platforms == activePlatforms then
        -- The Arena VariantId can replicate after Platforms. The shared
        -- watcher fires on that attribute too: restyle any existing labels
        -- and recheck the READY arena gate without waiting for a new round.
        scheduleRebuild()
        return
    end
    if disconnectPlatforms then
        disconnectPlatforms()
        disconnectPlatforms = nil
    end
    activePlatforms = platforms
    if platforms then
        disconnectPlatforms = MapVisualReadiness.watchChildrenAttributes(
            platforms, {"RouteTier"},
            scheduleRebuild
        )
    end
    scheduleRebuild()
end

local function bindMap(map)
    if disconnectMap then
        disconnectMap()
        disconnectMap = nil
    end
    if disconnectPlatforms then
        disconnectPlatforms()
        disconnectPlatforms = nil
    end
    activePlatforms = nil
    activeMap = map
    warningsDirty = true
    clear()
    if map then
        -- The Platforms container is a Folder, so use the section watcher
        -- for arrival/removal and reselect its current folder explicitly.
        disconnectMap = MapVisualReadiness.watch(
            map, "Arena", "Platforms", bindPlatforms
        )
    end
    bindPlatforms()
end

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    if type(state) ~= "table" then return end
    local number = tonumber(state.roundNumber)
    local valid = number and number == number and number >= 1
        and number < math.huge and number % 1 == 0
    if valid and lastRoundNumber and number < lastRoundNumber then return end
    if valid and number ~= lastRoundNumber then
        lastRoundNumber = number
        warningsDirty = true
    end
    currentState = state
    refresh()
end))

workspace.ChildAdded:Connect(function(child)
    if child.Name == "RoundLava" and child:IsA("BasePart") then
        bindLava(child)
    end
    if child.Name == "GeneratedMap"
        and workspace:FindFirstChild("GeneratedMap") == child then
        bindMap(child)
    end
end)

workspace.ChildRemoved:Connect(function(child)
    if child == currentLava then
        bindLava(workspace:FindFirstChild("RoundLava"))
    end
    if child == activeMap then
        bindMap(workspace:FindFirstChild("GeneratedMap"))
    end
end)

JumpRouteHazards.WarningsChanged:Connect(function()
    warningsDirty = true
    if lavaIsActive(currentState) then refresh() end
end)
for _, attribute in ipairs({"VfxQualityTier", "OptionalVfxPressure", "ReduceMotion"}) do
    player:GetAttributeChangedSignal(attribute):Connect(refresh)
end
player:GetAttributeChangedSignal("RoundParticipant"):Connect(refresh)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(refresh)
bindMap(workspace:FindFirstChild("GeneratedMap"))
bindLava(workspace:FindFirstChild("RoundLava"))
