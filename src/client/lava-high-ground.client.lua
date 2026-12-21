-- Contextual lava high-ground guidance, built only from the server's
-- actual tier-four collision decks. No fake walkways, new physics or remotes.
-- Four billboards maximum (one in Orbital); no RenderStepped/polling.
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
local collapseConnections = {}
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

local function clear()
    for _, connection in ipairs(collapseConnections) do
        connection:Disconnect()
    end
    table.clear(collapseConnections)
    for _, sign in ipairs(signs) do
        sign.billboard:Destroy()
    end
    table.clear(signs)
    worldFolder:ClearAllChildren()
end

local function visualQuality()
    return VfxQuality.get(player:GetAttribute("VfxQualityTier")).Name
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
    local quality = visualQuality()
    if active and warningsDirty then
        local arena = activeMap:FindFirstChild("Arena")
        warnings = JumpRouteHazards.read(arena)
        warningsDirty = false
    end
    for _, sign in ipairs(signs) do
        local platform = sign.platform
        local visible = false
        if active and platform.Parent == activePlatforms
            and JumpRouteCueRules.safeLandingTarget(platform)
            and LavaGuidanceRules.aboveFinalSurface(currentLava, platform) then
            local top = platform.Position + platform.CFrame.UpVector * (platform.Size.Y * 0.5)
            local markerRoot = top + Vector3.yAxis * 2.5
            -- Mark a high point, never a promise about the route there.
            -- Other active threats can invalidate even its marked center.
            visible = JumpRouteCueRules.safeGuidedPath(markerRoot, markerRoot, warnings)
        end
        local outlineVisible = visible and quality ~= "Low"
        if sign.billboard.Enabled ~= visible then sign.billboard.Enabled = visible end
        if sign.outline.Enabled ~= outlineVisible then sign.outline.Enabled = outlineVisible end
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
    if currentLava then
        -- The server can move, resize or rotate the hazard volume.
        -- Re-evaluate actual standing-root clearance on any geometry
        -- update, without adding a polling loop or trusting deck tier.
        for _, property in ipairs({"Position", "Size", "CFrame"}) do
            lavaGeometryConnections[#lavaGeometryConnections + 1] =
                currentLava:GetPropertyChangedSignal(property):Connect(scheduleRefresh)
        end
        for _, name in ipairs({"Round", "FinalSurfaceY"}) do
            lavaGeometryConnections[#lavaGeometryConnections + 1] =
                currentLava:GetAttributeChangedSignal(name):Connect(scheduleRefresh)
        end
    end
    warningsDirty = true
    refresh()
end

local function createSign(platform, accent)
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

    signs[#signs + 1] = {
        platform = platform,
        billboard = gui,
        outline = outline,
    }
    -- Disable unsafe markers immediately, not after a rebuild.
    for _, name in ipairs({"CollapsePhase", "BridgeShutterPhase"}) do
        collapseConnections[#collapseConnections + 1] =
            platform:GetAttributeChangedSignal(name):Connect(refresh)
    end
    -- A streamed/reconfigured deck must not retain a "safe" sign after
    -- collision is disabled or it becomes visually absent.
    for _, property in ipairs({"CanCollide", "Transparency", "CFrame", "Size"}) do
        collapseConnections[#collapseConnections + 1] =
            platform:GetPropertyChangedSignal(property):Connect(scheduleRefresh)
    end
end

local function rebuild()
    clear()
    local arena = activeMap and activeMap:FindFirstChild("Arena")
    local platforms = arena and arena:FindFirstChild("Platforms")
    if not platforms or platforms ~= activePlatforms then return end

    local accent = VisualTheme.arena(
        tostring(arena:GetAttribute("VariantId") or "Classic")
    ).Accent
    local count = 0
    for _, platform in ipairs(PlatformFinishKit.orderedPlatforms(platforms)) do
        if tonumber(platform:GetAttribute("RouteTier")) == 4
            and platform.Name:match("^Platform%d+$") then
            createSign(platform, accent)
            count += 1
            if count >= 4 then break end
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

stateEvent.OnClientEvent:Connect(function(state)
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
end)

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
player:GetAttributeChangedSignal("VfxQualityTier"):Connect(refresh)
player:GetAttributeChangedSignal("RoundParticipant"):Connect(refresh)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(refresh)
bindMap(workspace:FindFirstChild("GeneratedMap"))
bindLava(workspace:FindFirstChild("RoundLava"))
