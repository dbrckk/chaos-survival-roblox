-- One local clock for all visible generators and corridors. No per-machine
-- render step and no replication traffic for the countdown text.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local CoreLocalization = require(Shared.CoreLocalization)
local ShieldPresentation = require(Shared.ShieldPresentation)
local ShieldCoverageNotice = require(Shared.ShieldCoverageNotice)

local french = CoreLocalization.language(LocalizationService.RobloxLocaleId) == "fr"
local player = Players.LocalPlayer
local LAST_CALL = Color3.fromRGB(255, 213, 133)
local COVERED = Color3.fromRGB(158, 255, 202)
local TAG = "ChaosBlastShieldClock"
local bindings = {}
local ticking = {}
local running = false

local function liveRootPosition()
    if player:GetAttribute("RoundParticipant") ~= true
        or player:GetAttribute("RoundEliminated") == true then return nil end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    return humanoid and humanoid.Health > 0 and root and root:IsA("BasePart")
        and root:IsDescendantOf(workspace) and root.Position or nil
end

local function isCovered(model, position)
    if not position then return false end
    local a = model:GetAttribute("ShieldCoverageA")
    local extent = model:GetAttribute("ShieldCoverageExtent")
    local b = model:GetAttribute("ShieldCoverageB")
    if typeof(a) ~= "Vector3" or typeof(extent) ~= "Vector3"
        or (model:GetAttribute("ShieldCorridor") == true and typeof(b) ~= "Vector3") then
        return false
    end
    return ShieldPresentation.withinVolume(position.X, position.Y, position.Z,
        a.X, a.Y, a.Z, b and b.X, b and b.Z, extent.X, extent.Y, extent.Z)
end

local function draw(binding, now, root)
    local model = binding.model
    local phase = model:GetAttribute("ShieldPhase")
    if not phase and model:GetAttribute("ShieldCorridorActive") == true then
        phase = "Linked"
    end
    local linkDeadline = model:GetAttribute("ShieldLinkStartUntil")
    local activeUntil = model:GetAttribute("ShieldActiveUntil")
    local seconds, mode = ShieldPresentation.countdown(phase,
        activeUntil, model:GetAttribute("ShieldReadyAt"), now, linkDeadline)
    local label = binding.label
    local visible = seconds ~= nil and binding.banner.Enabled and model:IsDescendantOf(workspace)
    local sheltered = visible and mode == "protection" and isCovered(model, root)
    binding.shelteredUntil = if sheltered then activeUntil else nil
    if visible then
        local copy, style = ShieldPresentation.clockCopy(mode, seconds, now, linkDeadline, sheltered, french)
        if label.Text ~= copy then label.Text = copy end
        local tint = style == "covered" and COVERED or (style == "last-call" and LAST_CALL or binding.color)
        if label.TextColor3 ~= tint then label.TextColor3 = tint end
    end
    if label.Visible ~= visible then label.Visible = visible end
    ticking[label] = if visible then binding else nil
end

local function publishCoverage(now)
    local bestRound, bestDeadline
    for _, binding in pairs(ticking) do
        local folder = binding.model.Parent
        local roundNumber = folder and folder:GetAttribute("ShieldRoundNumber")
        local deadline = binding.shelteredUntil
        if type(roundNumber) == "number" and deadline and deadline > now
            and (not bestRound or roundNumber > bestRound
                or (roundNumber == bestRound and deadline > bestDeadline)) then
            bestRound, bestDeadline = roundNumber, deadline
        end
    end
    ShieldCoverageNotice.publish(bestRound, bestDeadline, now)
end

local function refreshAll()
    local now, root = workspace:GetServerTimeNow(), liveRootPosition()
    for _, current in pairs(ticking) do
        draw(current, now, root)
    end
    publishCoverage(now)
end

local function refresh(binding)
    local now = workspace:GetServerTimeNow()
    draw(binding, now, liveRootPosition())
    publishCoverage(now)
    if not running and next(ticking) then
        running = true
        task.spawn(function()
            while next(ticking) do
                task.wait(0.10)
                refreshAll()
            end
            running = false
        end)
    end
end

local function bind(label)
    if bindings[label] or not label:IsA("TextLabel")
        or not label:IsDescendantOf(workspace) then return end
    local banner = label.Parent
    local marker = banner and banner.Parent
    local model = marker and marker.Parent
    if not model or not model:IsA("Model")
        or not banner:IsA("BillboardGui") then return end
    local binding = {label = label, model = model, banner = banner, color = label.TextColor3, signals = {}}
    bindings[label] = binding
    local function onChange()
        if bindings[label] == binding then refresh(binding) end
    end
    for _, name in ipairs({"ShieldPhase", "ShieldActiveUntil", "ShieldReadyAt", "ShieldCorridorActive",
        "ShieldLinkStartUntil", "ShieldCoverageA", "ShieldCoverageB", "ShieldCoverageExtent"}) do
        table.insert(binding.signals, model:GetAttributeChangedSignal(name):Connect(onChange))
    end
    table.insert(binding.signals, banner:GetPropertyChangedSignal("Enabled"):Connect(onChange))
    onChange()
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(bind)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(label)
    local binding = bindings[label]
    if not binding then return end
    bindings[label] = nil
    ticking[label] = nil
    for _, signal in ipairs(binding.signals) do signal:Disconnect() end
    label.Visible = false
    label.TextColor3 = binding.color
    publishCoverage(workspace:GetServerTimeNow())
    if CollectionService:HasTag(label, TAG) then bind(label) end
end)
for _, label in ipairs(CollectionService:GetTagged(TAG)) do bind(label) end

-- A departure or KO clears personal cover immediately, even when the
-- world countdown is still visible to other contestants or spectators.
player:GetAttributeChangedSignal("RoundParticipant"):Connect(refreshAll)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(refreshAll)
