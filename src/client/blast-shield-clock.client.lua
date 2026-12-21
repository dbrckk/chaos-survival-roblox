-- One local clock for all visible generators and corridors. No per-machine
-- render step and no replication traffic for the countdown text.
local CollectionService = game:GetService("CollectionService")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local CoreLocalization = require(Shared.CoreLocalization)
local ShieldPresentation = require(Shared.ShieldPresentation)

local french = CoreLocalization.language(LocalizationService.RobloxLocaleId) == "fr"
local PREFIX = if french
    then {recharge = "RECHARGE ", protection = "PROTECTION ", link = "RELIE SOUS "}
    else {recharge = "READY IN ", protection = "PROTECTED ", link = "LINK WITHIN "}
local TAG = "ChaosBlastShieldClock"
local bindings = {}
local ticking = {}
local running = false

local function draw(binding, now)
    local model = binding.model
    local phase = model:GetAttribute("ShieldPhase")
    if not phase and model:GetAttribute("ShieldCorridorActive") == true then
        phase = "Linked"
    end
    local seconds, mode = ShieldPresentation.countdown(phase,
        model:GetAttribute("ShieldActiveUntil"), model:GetAttribute("ShieldReadyAt"), now,
        model:GetAttribute("ShieldLinkStartUntil"))
    local label = binding.label
    if seconds then
        local copy = PREFIX[mode] .. seconds .. " s"
        if label.Text ~= copy then label.Text = copy end
    end
    local visible = seconds ~= nil and binding.banner.Enabled
    if label.Visible ~= visible then label.Visible = visible end
    ticking[label] = if seconds then binding else nil
end

local function refresh(binding)
    draw(binding, workspace:GetServerTimeNow())
    if not running and next(ticking) then
        running = true
        task.spawn(function()
            while next(ticking) do
                task.wait(0.16)
                local now = workspace:GetServerTimeNow()
                for _, current in pairs(ticking) do
                    draw(current, now)
                end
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
    local binding = {label = label, model = model, banner = banner, signals = {}}
    bindings[label] = binding
    local function onChange()
        if bindings[label] == binding then refresh(binding) end
    end
    for _, name in ipairs({"ShieldPhase", "ShieldActiveUntil", "ShieldReadyAt", "ShieldCorridorActive", "ShieldLinkStartUntil"}) do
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
    if CollectionService:HasTag(label, TAG) then bind(label) end
end)
for _, label in ipairs(CollectionService:GetTagged(TAG)) do bind(label) end
