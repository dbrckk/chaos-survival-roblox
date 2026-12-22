-- One bounded, local countdown owner for the real Tower Run shutters.
-- No camera loop, new world parts, remote or gameplay authority.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)
local Cue = require(ReplicatedStorage.Shared.TowerShutterCueRules)
local MobileHudNotices = require(ReplicatedStorage.Shared.MobileHudNotices)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local roundState = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local phase, roundNumber = "waiting", nil
local tracked = {}
local scheduled = false
local refreshQueued = false

local PALETTE = {
    warning = Color3.fromRGB(255, 222, 155),
    raised = Color3.fromRGB(255, 181, 139),
}

local function actualBridge(gate)
    if gate:GetAttribute("BridgeShutter") ~= true then return nil end
    local folder = gate.Parent
    local mechanics = folder and folder.Parent
    local arena = mechanics and mechanics.Parent
    local map = workspace:FindFirstChild("GeneratedMap")
    if not arena or not map or arena ~= map:FindFirstChild("Arena")
        or arena:GetAttribute("VariantId") ~= "Towers" then return nil end
    local bridgeName = gate:GetAttribute("BridgeName")
    local platforms = arena:FindFirstChild("Platforms")
    local bridge = platforms and type(bridgeName) == "string" and platforms:FindFirstChild(bridgeName)
    if not bridge or not bridge:IsA("BasePart") or not bridge.CanCollide
        or bridge:GetAttribute("ChaosSkybridge") ~= true
        or bridge:GetAttribute("CollapsePhase") ~= nil then return nil end
    return bridge
end

local function rootInRound()
    if phase ~= "round" or not roundNumber
        or player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true then return nil end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    return humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") and root or nil
end

local refresh
refresh = function()
    local root = rootInRound()
    local reduce = player:GetAttribute("ReduceMotion") == true
    local hideForNotice = UserInputService.TouchEnabled
        and MobileHudNotices.current() == "imminent-hazard"
    local tickNeeded = false
    for gate, bundle in pairs(tracked) do
        local status = gate:GetAttribute("ShutterPhase")
        local active = root and gate.Parent and Cue.activePhase(status)
            and gate:GetAttribute("ShutterRound") == roundNumber
        tickNeeded = tickNeeded or active == true
        local bridge = active and not hideForNotice and actualBridge(gate)
        local visible = false
        if bridge then
            local rel = bridge.CFrame:PointToObjectSpace(root.Position)
            local size = bridge.Size
            local alongX = size.X > size.Z
            local along = alongX and rel.X or rel.Z
            local localVelocity = bridge.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
            visible = Cue.inApproach(along, alongX and rel.Z or rel.X,
                rel.Y - size.Y * 0.5, math.max(size.X, size.Z), math.min(size.X, size.Z))
                and not Cue.isMovingAway(along, alongX and localVelocity.X or localVelocity.Z)
        end
        local sign = bundle.sign
        if sign.Enabled ~= visible then sign.Enabled = visible end
        if visible then
            local start, finish = Cue.readClock(gate:GetAttribute("ShutterClock"), status)
            local key, seconds, rail = Cue.caption(
                status, gate.CanCollide, start, finish, workspace:GetServerTimeNow())
            local text = seconds and CoreLocalization.text(player.LocaleId, key, seconds)
                or CoreLocalization.text(player.LocaleId, key)
            if bundle.label.Text ~= text then bundle.label.Text = text end
            local tint = status == "Raised" and PALETTE.raised or PALETTE.warning
            if bundle.label.TextColor3 ~= tint then
                bundle.label.TextColor3 = tint
                bundle.rail.BackgroundColor3 = tint
                bundle.outline.Color = tint
            end
            local railVisible = rail ~= nil and not reduce
            if bundle.track.Visible ~= railVisible then bundle.track.Visible = railVisible end
            if railVisible and bundle.railStep ~= rail then
                bundle.railStep = rail
                bundle.rail.Size = UDim2.fromScale(rail / 8, 1)
            end
            if sign.Adornee ~= bridge then
                sign.Adornee = bridge
                sign.StudsOffsetWorldSpace = Vector3.new(0, bridge.Size.Y * 0.5 + 3.6, 0)
            end
        end
    end
    -- Sample proximity only while a genuine gate is active. No frame
    -- callbacks; one scheduled update at most, even at phase boundaries.
    if tickNeeded and not scheduled then
        scheduled = true
        task.delay(0.20, function()
            scheduled = false
            refresh()
        end)
    end
end

local function queueRefresh()
    if refreshQueued then return end
    refreshQueued = true
    task.defer(function()
        refreshQueued = false
        refresh()
    end)
end

local function remove(gate)
    local bundle = tracked[gate]
    if not bundle then return end
    tracked[gate] = nil
    for _, connection in ipairs(bundle.connections) do connection:Disconnect() end
    bundle.sign:Destroy()
end

local function attach(gate)
    if not gate:IsA("BasePart") or tracked[gate] then return end
    local sign = Instance.new("BillboardGui")
    sign.Name = "TowerTimedGateGuide"
    sign.Size = UDim2.fromOffset(164, 38)
    sign.MaxDistance = 43
    sign.AlwaysOnTop = false
    sign.LightInfluence = 0.15
    sign.ResetOnSpawn = false
    sign.Enabled = false
    sign.Parent = playerGui

    local label = Instance.new("TextLabel")
    label.Name = "JumpOrWait"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundColor3 = Color3.fromRGB(21, 27, 36)
    label.BackgroundTransparency = 0.15
    label.BorderSizePixel = 0
    label.Font = Enum.Font.GothamBold
    label.TextColor3 = Color3.fromRGB(255, 236, 188)
    label.TextScaled = true
    label.TextWrapped = true
    label.Text = ""
    label.Parent = sign

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = label
    local outline = Instance.new("UIStroke")
    outline.Color = Color3.fromRGB(235, 182, 95)
    outline.Thickness = 1.4
    outline.Transparency = 0.2
    outline.Parent = label

    local track = Instance.new("Frame")
    track.Name = "TimeUntilGateChanges"
    track.Size = UDim2.new(0.82, 0, 0, 2)
    track.Position = UDim2.new(0.09, 0, 1, -3)
    track.BackgroundColor3 = Color3.fromRGB(72, 58, 46)
    track.BorderSizePixel = 0
    track.Visible = false
    track.Parent = label

    local rail = Instance.new("Frame")
    rail.Name = "Remaining"
    rail.Size = UDim2.fromScale(1, 1)
    rail.BackgroundColor3 = PALETTE.warning
    rail.BorderSizePixel = 0
    rail.Parent = track

    local bundle = {sign = sign, label = label, outline = outline, track = track,
        rail = rail, connections = {}}
    tracked[gate] = bundle
    -- A streamed tag, collision and its clock can arrive in separate
    -- updates. Coalesce each packet without waiting for the proximity poll.
    for _, key in ipairs({"BridgeShutter", "BridgeName", "ShutterPhase", "ShutterClock", "ShutterRound"}) do
        table.insert(bundle.connections, gate:GetAttributeChangedSignal(key):Connect(queueRefresh))
    end
    table.insert(bundle.connections, gate:GetPropertyChangedSignal("CanCollide"):Connect(queueRefresh))
    table.insert(bundle.connections, gate.AncestryChanged:Connect(queueRefresh))
    queueRefresh()
end

roundState.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local number = tonumber(state.roundNumber)
    if number and roundNumber and number < roundNumber then return end
    phase, roundNumber = state.phase, number
    refresh()
end))

player:GetAttributeChangedSignal("RoundParticipant"):Connect(refresh)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(refresh)
player:GetAttributeChangedSignal("ReduceMotion"):Connect(refresh)
player.CharacterAdded:Connect(refresh)
if UserInputService.TouchEnabled then MobileHudNotices.Changed:Connect(refresh) end

CollectionService:GetInstanceAddedSignal("TowerSkybridgeShutter")
    :Connect(attach)
CollectionService:GetInstanceRemovedSignal("TowerSkybridgeShutter")
    :Connect(remove)
for _, gate in ipairs(CollectionService:GetTagged("TowerSkybridgeShutter")) do
    attach(gate)
end
