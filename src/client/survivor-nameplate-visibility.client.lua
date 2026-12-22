-- Use one local name/health distance policy for real players and AI rigs.
-- Native humanoids work even if their head or optional reaction widget
-- hasn't replicated. No per-frame work, world scans, or new visuals.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local BotNameplateRules = require(Shared.BotNameplateRules)
local VfxQuality = require(Shared.VfxQuality)
local RoundSnapshotOrder = require(Shared.RoundSnapshotOrder)

local player = Players.LocalPlayer
local touchDevice = UserInputService.TouchEnabled
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local phase, dark = "waiting", false
local style
local folder
local folderConnections = {}
local players = {}
local rigs = {}

local function disconnectAll(connections)
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
end

local function applyRig(model)
    local entry = rigs[model]
    if not entry or (entry.isBot and model:GetAttribute("AISurvivor") ~= true) then return end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject
        humanoid.NameOcclusion = Enum.NameOcclusion.OccludeAll
        humanoid.NameDisplayDistance = style.nameDistance
        humanoid.HealthDisplayDistance = style.healthDistance
        humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
    end

    if entry.isBot then
        local head = model:FindFirstChild("Head")
        local reaction = head and head:FindFirstChild("SurvivorNameplate")
        if reaction and reaction:IsA("BillboardGui") then
            -- Only the server may build or enable this optional reaction.
            reaction.AlwaysOnTop = false
            reaction.MaxDistance = style.reactionDistance
        end
    end
end

local function refreshStyle()
    local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touchDevice)
    local updated = BotNameplateRules.nativePresentation(phase, tier.Name, touchDevice, dark)
    if style and style.nameDistance == updated.nameDistance
        and style.healthDistance == updated.healthDistance
        and style.reactionDistance == updated.reactionDistance then return end
    style = updated
    for model in pairs(rigs) do applyRig(model) end
end

local function unwatchRig(model, owner)
    local entry = model and rigs[model]
    if not entry or entry.owner ~= owner then return end
    disconnectAll(entry.connections)
    rigs[model] = nil
end

local function watchRig(model, owner, isBot)
    if not model:IsA("Model") or rigs[model] then return end
    local entry = {owner = owner, isBot = isBot, connections = {}}
    rigs[model] = entry
    local queued = false
    local function refreshSoon()
        if queued then return end
        queued = true
        task.defer(function()
            queued = false
            if rigs[model] == entry then applyRig(model) end
        end)
    end
    table.insert(entry.connections, model.ChildAdded:Connect(function(child)
        if child:IsA("Humanoid") or (isBot and child.Name == "Head") then refreshSoon() end
    end))
    if isBot then
        table.insert(entry.connections, model:GetAttributeChangedSignal("AISurvivor"):Connect(refreshSoon))
        table.insert(entry.connections, model.DescendantAdded:Connect(function(child)
            if child.Name == "SurvivorNameplate" then refreshSoon() end
        end))
    end
    applyRig(model)
end

local function bindAI(nextFolder)
    if folder == nextFolder then return end
    disconnectAll(folderConnections)
    if folder then
        for model in pairs(rigs) do unwatchRig(model, folder) end
    end
    folder = nextFolder
    if not folder or not folder:IsA("Folder") then return end
    local owner = folder
    table.insert(folderConnections, owner.ChildAdded:Connect(function(model)
        if folder == owner and model.Parent == owner then watchRig(model, owner, true) end
    end))
    table.insert(folderConnections, owner.ChildRemoved:Connect(function(model)
        if model.Parent ~= owner then unwatchRig(model, owner) end
    end))
    for _, model in ipairs(owner:GetChildren()) do watchRig(model, owner, true) end
end

local function watchPlayer(target)
    if target.Parent ~= Players or players[target] then return end
    local entry = {connections = {}, character = nil}
    players[target] = entry
    local function bindCharacter(character)
        if players[target] ~= entry or target.Character ~= character then return end
        unwatchRig(entry.character, target)
        entry.character = character
        if character then watchRig(character, target, false) end
    end
    table.insert(entry.connections, target.CharacterAdded:Connect(bindCharacter))
    table.insert(entry.connections, target.CharacterRemoving:Connect(function(character)
        if entry.character ~= character then return end
        unwatchRig(character, target)
        entry.character = nil
    end))
    bindCharacter(target.Character)
end

refreshStyle()
stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local nextDark = state.phase == "round" and state.blackoutStage == "Dark"
    if phase == state.phase and dark == nextDark then return end
    phase, dark = state.phase, nextDark
    refreshStyle()
end))
player:GetAttributeChangedSignal("VfxQualityTier"):Connect(refreshStyle)

Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(function(target)
    local entry = players[target]
    if not entry then return end
    disconnectAll(entry.connections)
    unwatchRig(entry.character, target)
    players[target] = nil
end)
for _, target in ipairs(Players:GetPlayers()) do watchPlayer(target) end

workspace.ChildAdded:Connect(function(child)
    if child.Name == "AISurvivors" and workspace:FindFirstChild("AISurvivors") == child then
        bindAI(child)
    end
end)
workspace.ChildRemoved:Connect(function(child)
    if child == folder then bindAI(workspace:FindFirstChild("AISurvivors")) end
end)
bindAI(workspace:FindFirstChild("AISurvivors"))
