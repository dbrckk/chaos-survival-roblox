-- Localize only the existing relay signs and native proximity prompts.
local CollectionService = game:GetService("CollectionService")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)

if CoreLocalization.language(LocalizationService.RobloxLocaleId) ~= "fr" then
    return
end

local TAG = "ChaosTeamDashRelayCopy"
local bindings = {}

local function bind(instance)
    if bindings[instance] or not CollectionService:HasTag(instance, TAG)
        or not instance:IsDescendantOf(game) then return end
    local properties
    if instance:IsA("ProximityPrompt") then
        properties = {"ActionText", "ObjectText"}
    elseif instance:IsA("TextLabel") then
        properties = {"Text"}
    else
        return
    end

    local connections = {}
    bindings[instance] = connections
    instance.AutoLocalize = false
    for _, property in ipairs(properties) do
        local function translate()
            if bindings[instance] ~= connections then return end
            local current = instance[property]
            local localized = CoreLocalization.teamRelayCopy(current)
            if localized ~= current then
                instance[property] = localized
            end
        end
        table.insert(connections, instance:GetPropertyChangedSignal(property):Connect(translate))
        translate()
    end
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(bind)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(instance)
    local connections = bindings[instance]
    bindings[instance] = nil
    for _, connection in ipairs(connections or {}) do
        connection:Disconnect()
    end
    -- A deferred removal can arrive after this same tagged object streamed
    -- back in. Rebind only if the object is already back in the DataModel.
    bind(instance)
end)
for _, instance in ipairs(CollectionService:GetTagged(TAG)) do
    bind(instance)
end
