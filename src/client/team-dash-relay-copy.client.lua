-- Localize world relay/shield signs and native proximity prompts.
local CollectionService = game:GetService("CollectionService")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreLocalization = require(ReplicatedStorage.Shared.CoreLocalization)

if CoreLocalization.language(LocalizationService.RobloxLocaleId) ~= "fr" then
    return
end

local function bindTag(tag, localize)
    local bindings = {}

    local function bind(instance)
        if bindings[instance] or not CollectionService:HasTag(instance, tag)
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
                local localized = localize(current)
                if localized ~= current then instance[property] = localized end
            end
            table.insert(connections, instance:GetPropertyChangedSignal(property):Connect(translate))
            translate()
        end
    end

    CollectionService:GetInstanceAddedSignal(tag):Connect(bind)
    CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
        local connections = bindings[instance]
        bindings[instance] = nil
        for _, connection in ipairs(connections or {}) do connection:Disconnect() end
        -- Same object might already be streamed back when removal fires.
        bind(instance)
    end)
    for _, instance in ipairs(CollectionService:GetTagged(tag)) do bind(instance) end
end

bindTag("ChaosTeamDashRelayCopy", CoreLocalization.teamRelayCopy)
bindTag("ChaosBlastShieldCopy", CoreLocalization.blastShieldCopy)
bindTag("ChaosSkyNetworkCopy", CoreLocalization.skyNetworkCopy)
