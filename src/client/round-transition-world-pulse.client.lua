local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local UITheme = require(Shared.UITheme)
local VfxQuality = require(Shared.VfxQuality)
local RoundSnapshotOrder = require(Shared.RoundSnapshotOrder)
local MobileHudNotices = require(Shared.MobileHudNotices)
local CinematicPulseRingKit = require(script.Parent.CinematicPulseRingKit)

local player = Players.LocalPlayer
local touch = UserInputService.TouchEnabled
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")

local folder = Instance.new("Folder")
folder.Name = "RoundTransitionPulsesLocal"
folder.Parent = workspace

local previousPhase = "waiting"
local lastFinalRush = false
local lastRoundNumber = 0
local transitionEpoch = 0

local function clearPulses()
    transitionEpoch += 1
    folder:ClearAllChildren()
end

local function arenaBase(expectedVariant)
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    if type(expectedVariant) ~= "string" or not arena
        or arena:GetAttribute("VariantId") ~= expectedVariant then return nil end
    local base = arena:FindFirstChild("Base")
    return base and base:IsA("BasePart") and base.CanCollide and base or nil
end

local function eligible()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    return player:GetAttribute("RoundParticipant") == true
        and player:GetAttribute("RoundEliminated") ~= true
        and humanoid ~= nil and humanoid.Health > 0
        and (not touch or MobileHudNotices.current() ~= "imminent-hazard")
end

local function pulseArena(state, finalRush, epoch)
    local variant = state.arenaId
    local base = arenaBase(variant)
    if not base or not eligible() then return end
    local ids = type(state.disasterIds) == "table" and state.disasterIds or {}
    -- Don't paint artificial light across the deck in Blackout. The actual
    -- warning, camera, audio and hazard effects have separate owners.
    if table.find(ids, "Darkness") then return end

    local tier = VfxQuality.deviceTier(player:GetAttribute("VfxQualityTier"), touch)
    local reduced = player:GetAttribute("ReduceMotion") == true
    local pressure = tonumber(player:GetAttribute("OptionalVfxPressure")) or 0
    if pressure >= 2 then return end
    local quiet = touch or reduced or tier.Name == "Low" or pressure >= 1
    local frame = base.CFrame * CFrame.new(0, base.Size.Y * 0.5 + 0.22, 0)
    -- Fit the short axis on rectangular decks. Leave room for the tangential
    -- pieces themselves, not just for their centers.
    local diameter = math.min(base.Size.X, base.Size.Z)
    local firstColor = finalRush and UITheme.Colors.Orange
        or UITheme.disasterAccent(ids[1], UITheme.Colors.Cyan)
    local firstName = finalRush and "FinalRushArenaPulse" or "RoundStartArenaPulse"

    CinematicPulseRingKit.emit(folder, firstName, frame, firstColor,
        finalRush and diameter * 0.34 or 5, diameter * (quiet and 0.74 or 0.82),
        quiet and 0.30 or 0.52, quiet and "Low" or tier.Name, quiet, quiet and 0.72 or 0.54)

    if not quiet and (finalRush or (state.doubleChaos == true and ids[2] ~= nil)) then
        local secondColor = finalRush and UITheme.Colors.Red
            or UITheme.disasterAccent(ids[2], UITheme.Colors.Violet)
        task.delay(0.09, function()
            if epoch ~= transitionEpoch or previousPhase ~= "round" or base ~= arenaBase(variant)
                or not eligible() then return end
            CinematicPulseRingKit.emit(folder,
                finalRush and "FinalRushArenaPulseRed" or "RoundStartArenaPulseSecondary",
                frame * CFrame.new(0, 0.08, 0), secondColor,
                finalRush and diameter * 0.44 or 8, diameter * 0.86,
                0.56, tier.Name, false, 0.62)
        end)
    end
end

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    local phase = state.phase
    local current = state.roundNumber
    if type(current) ~= "number" or current ~= current or current < 1
        or current >= math.huge or current % 1 ~= 0 then
        if phase ~= "round" then
            if phase ~= previousPhase then clearPulses() end
            previousPhase, lastFinalRush = phase, false
        end
        return
    end
    if current < lastRoundNumber then return end
    local sameRound = current == lastRoundNumber
    local finalRush = phase == "round" and state.finalRush == true
    local start = sameRound and previousPhase == "ready" and phase == "round"
    local rush = sameRound and previousPhase == "round" and finalRush and not lastFinalRush
    if phase ~= previousPhase or not sameRound or finalRush ~= lastFinalRush then
        clearPulses()
    end
    previousPhase, lastRoundNumber, lastFinalRush = phase, current, finalRush

    -- Late joins shouldn't see a fake start or a decorative final-rush
    -- ring over the spectator feed. The timing HUD is unchanged.
    if (start or rush) and state.botShowdown ~= true then
        pulseArena(state, rush, transitionEpoch)
    end
end))

player.CharacterRemoving:Connect(clearPulses)
player:GetAttributeChangedSignal("RoundParticipant"):Connect(function()
    if player:GetAttribute("RoundParticipant") ~= true then clearPulses() end
end)
player:GetAttributeChangedSignal("RoundEliminated"):Connect(function()
    if player:GetAttribute("RoundEliminated") == true then clearPulses() end
end)
player:GetAttributeChangedSignal("ReduceMotion"):Connect(clearPulses)
player:GetAttributeChangedSignal("VfxQualityTier"):Connect(clearPulses)
player:GetAttributeChangedSignal("OptionalVfxPressure"):Connect(function()
    if (tonumber(player:GetAttribute("OptionalVfxPressure")) or 0) >= 1 then clearPulses() end
end)
if touch then
    MobileHudNotices.Changed:Connect(function(owner)
        if owner == "imminent-hazard" then clearPulses() end
    end)
end
