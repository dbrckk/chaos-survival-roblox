local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Shared.Config)
local isStudioE2E = false
local isStudioVisualAI = false
local studioVisualArena = nil

if RunService:IsStudio() then
    local okService, StudioTestService = pcall(game.GetService, game, "StudioTestService")
    if okService and StudioTestService then
        local okArgs, args = pcall(StudioTestService.GetTestArgs, StudioTestService)
        if okArgs and type(args) == "table" and args.suite == "ChaosE2E" then
            isStudioE2E = true
            Config.IntermissionSeconds = 2
            Config.VoteSeconds = 2
            Config.ReadySeconds = 1
            Config.RoundSeconds = 6
            Config.PostRoundSeconds = 2
            Config.Solo.IntermissionSeconds = 2
            Config.Solo.VoteSeconds = 2
            Config.Solo.ReadySeconds = 1
            Config.Solo.RoundSeconds = 5
            Config.Solo.PostRoundSeconds = 2
        elseif okArgs and type(args) == "table"
            and args.suite == "ChaosVisualAI" then
            -- Signed-in Studio-only capture: a fully playable, longer solo
            -- round so its 15 photographs depict live AI hazard decisions.
            -- This does not change public round duration or bot abilities.
            isStudioVisualAI = true
            local allowed = {
                Classic = true, Towers = true, Crossroads = true,
                Orbital = true, Harbor = true,
            }
            studioVisualArena = allowed[args.arenaVariant]
                and args.arenaVariant or "Harbor"
            Config.Solo.IntermissionSeconds = 2
            Config.Solo.VoteSeconds = 2
            Config.Solo.ReadySeconds = 2
            Config.Solo.RoundSeconds = 65
            Config.Solo.PostRoundSeconds = 2
        end
    end
end
local MapBuilder = require(script.MapBuilder)
local OriginalMeshScenery = require(script.OriginalMeshScenery)
-- Scope the 46 entirely optional source owners away from the main
-- round loop. Keeping all 46 top-level locals alive pushed Luau beyond
-- its 200-register limit in the round settlement block. Scheduling is
-- unchanged per owner; moving requires into a deferred startup also
-- avoids paying the heavy cosmetic module initialization on the server's
-- critical gameplay-boot path.
local function startPremiumAssets()
    local PremiumRouteMeshAssets = require(script.PremiumRouteMeshAssets)
    local PremiumDistrictFacadeAssets = require(script.PremiumDistrictFacadeAssets)
    local PremiumSkyfleetMeshAssets = require(script.PremiumSkyfleetMeshAssets)
    local PremiumServiceEquipmentAssets = require(script.PremiumServiceEquipmentAssets)
    local PremiumPerimeterRotorAssets = require(script.PremiumPerimeterRotorAssets)
    local PremiumPerimeterArmorAssets = require(script.PremiumPerimeterArmorAssets)
    local PremiumPerimeterStructuresAssets = require(script.PremiumPerimeterStructuresAssets)
    local PremiumPerimeterVariantApexAssets = require(script.PremiumPerimeterVariantApexAssets)
    local PremiumExteriorTowerAssets = require(script.PremiumExteriorTowerAssets)
    local PremiumExteriorRidgeAssets = require(script.PremiumExteriorRidgeAssets)
    local PremiumSkylineDepthSculptAssets = require(script.PremiumSkylineDepthSculptAssets)
    local PremiumVariantTowersLandmarkAssets = require(script.PremiumVariantTowersLandmarkAssets)
    local PremiumCrossroadsGantryAssets = require(script.PremiumCrossroadsGantryAssets)
    local PremiumClassicBroadcastFinAssets = require(script.PremiumClassicBroadcastFinAssets)
    local PremiumOrbitalReactorLandmarkAssets = require(script.PremiumOrbitalReactorLandmarkAssets)
    local PremiumCrossroadsEntrancePortalAssets = require(script.PremiumCrossroadsEntrancePortalAssets)
    local PremiumVariantIdentitySpineAssets = require(script.PremiumVariantIdentitySpineAssets)
    local PremiumOrbitalSignatureRingAssets = require(script.PremiumOrbitalSignatureRingAssets)
    local PremiumSouthOrbitalObservationRingAssets = require(script.PremiumSouthOrbitalObservationRingAssets)
    local PremiumSouthTowersSkytransferAssets = require(script.PremiumSouthTowersSkytransferAssets)
    local PremiumSouthTowersLiftTwinsAssets = require(script.PremiumSouthTowersLiftTwinsAssets)
    local PremiumSouthTowersFinishingAssets = require(script.PremiumSouthTowersFinishingAssets)
    local PremiumSouthCrossroadsExchangeAssets = require(script.PremiumSouthCrossroadsExchangeAssets)
    local PremiumSouthOrbitalFinishingAssets = require(script.PremiumSouthOrbitalFinishingAssets)
    local PremiumSouthHarborDrydockAssets = require(script.PremiumSouthHarborDrydockAssets)
    local PremiumSouthClassicObservatoryAssets = require(script.PremiumSouthClassicObservatoryAssets)
    local PremiumTowersSignatureBridgeAssets = require(script.PremiumTowersSignatureBridgeAssets)
    local PremiumCrossroadsSignatureInterchangeAssets = require(script.PremiumCrossroadsSignatureInterchangeAssets)
    local PremiumHarborSignatureGantryAssets = require(script.PremiumHarborSignatureGantryAssets)
    local PremiumClassicSignatureObservatoryAssets = require(script.PremiumClassicSignatureObservatoryAssets)
    local PremiumClassicForgedSupportsAssets = require(script.PremiumClassicForgedSupportsAssets)
    local PremiumAmbientMotionAssets = require(script.PremiumAmbientMotionAssets)
    local PremiumFloorReliefAssets = require(script.PremiumFloorReliefAssets)
    local PremiumPlatformSideAssets = require(script.PremiumPlatformSideAssets)
    local PremiumLargeDeckHullAssets = require(script.PremiumLargeDeckHullAssets)
    local PremiumPlatformRimAssets = require(script.PremiumPlatformRimAssets)
    local PremiumLargeStructureAssets = require(script.PremiumLargeStructureAssets)
    local PremiumLobbyGateMeshAssets = require(script.PremiumLobbyGateMeshAssets)
    local PremiumLobbyPylonShellAssets = require(script.PremiumLobbyPylonShellAssets)
    local PremiumHarborPromenadePortalAssets = require(script.PremiumHarborPromenadePortalAssets)
    local PremiumHarborDockCaissonAssets = require(script.PremiumHarborDockCaissonAssets)
    local PremiumHarborFreighterAssets = require(script.PremiumHarborFreighterAssets)
    local PremiumHarborGantryAssets = require(script.PremiumHarborGantryAssets)
    local PremiumHarborHeroStationAssets = require(script.PremiumHarborHeroStationAssets)
    local PremiumHarborMidgroundBargeAssets = require(script.PremiumHarborMidgroundBargeAssets)
    local PremiumHarborSeaAssets = require(script.PremiumHarborSeaAssets)
    local PremiumTowerCoolingSpireAssets = require(script.PremiumTowerCoolingSpireAssets)
    local PremiumTowersHollowStackAssets = require(script.PremiumTowersHollowStackAssets)

    -- Only approved, sanitized original MeshParts; load separately so
    -- joining/AI/hazards never wait on extra optional 3D artwork.
    task.defer(PremiumRouteMeshAssets.start)
    task.defer(PremiumDistrictFacadeAssets.start)
    -- Original owner-approved six-material sidewall shell; required only
    -- after import approval, independent of player join and round startup.
    task.defer(function()
        require(script.PremiumDistrictSidewallAssets).start()
    end)
    -- Five newly Approved original 3D gateway/casing/helix sources load
    -- late and serially through the SAME global AssetService gate. This
    -- owner never delays real gameplay, round start or public route physics.
    task.defer(function()
        require(script.PremiumRemainingStructureAssets).start()
    end)
    -- Heavy original skyfleet art is purely optional and loads later to
    -- avoid Roblox owner-wide AssetService throttling at player arrival.
    task.defer(PremiumSkyfleetMeshAssets.start)
    -- Five late-loading moderated miniature machines; never block a round.
    task.defer(PremiumServiceEquipmentAssets.start)
    -- Verified approved seven-material rotor Model; delayed separate
    -- optional import, never blocking a human join, AI or disaster.
    task.defer(PremiumPerimeterRotorAssets.start)
    -- Original 3D forged wing and cap assets; deferred, optional, nonphysical.
    task.defer(PremiumPerimeterArmorAssets.start)
    -- Actual owner-approved 3D open truss and machined rotor guard.
    -- Late optional load, no collision or round lifecycle change.
    task.defer(PremiumPerimeterStructuresAssets.start)
    -- Four authenticated 3D apex silhouettes, late-loaded as optional art.
    -- One of four Model templates is selected per actual arena variant.
    task.defer(PremiumPerimeterVariantApexAssets.start)
    -- Four moderated full-height skyline Models, source-only, optional
    -- cosmetic imports delayed after critical round/AI startup.
    task.defer(PremiumExteriorTowerAssets.start)
    task.defer(PremiumExteriorRidgeAssets.start)
    task.defer(PremiumSkylineDepthSculptAssets.start)
    -- Creator-approved Towers corner machinery: one optional original source.
    task.defer(PremiumVariantTowersLandmarkAssets.start)
    -- Verified owner-approved open-frame Crossroads gantries; no physics.
    task.defer(PremiumCrossroadsGantryAssets.start)
    -- Authentic approved Classic broadcast aerofoil, four decorative fins.
    task.defer(PremiumClassicBroadcastFinAssets.start)
    -- Two original moderated Orbital reactor Models, one sequential source lane.
    task.defer(PremiumOrbitalReactorLandmarkAssets.start)
    -- Creator-approved four-entry portal Model, shared and nonphysical.
    task.defer(PremiumCrossroadsEntrancePortalAssets.start)
    -- Two moderated source-authentic identity masts; animated lights native.
    task.defer(PremiumVariantIdentitySpineAssets.start)
    -- A single genuine continuous Orbital megareactor torus, separate
    -- optional Model importer; never blocks rounds, human or AI spawn.
    task.defer(PremiumOrbitalSignatureRingAssets.start)
    -- Separate southern observation torus, actual owner approved asset.
    -- Optional delayed art; never change the northern reactor/gameplay.
    task.defer(PremiumSouthOrbitalObservationRingAssets.start)
    task.defer(PremiumSouthTowersSkytransferAssets.start)
    task.defer(PremiumSouthTowersLiftTwinsAssets.start)
    task.defer(PremiumSouthTowersFinishingAssets.start)
    task.defer(PremiumSouthCrossroadsExchangeAssets.start)
    task.defer(PremiumSouthOrbitalFinishingAssets.start)
    task.defer(PremiumSouthHarborDrydockAssets.start)
    task.defer(PremiumSouthClassicObservatoryAssets.start)
    -- Approved creator-owned true bridge sculpture for the nonphysical
    -- Towers horizon signature only; Skyrail remains gameplay-owned.
    task.defer(PremiumTowersSignatureBridgeAssets.start)
    -- Original approved seven-material Crossroads interchange sculpture.
    -- Optional delayed art; the switchyard and bot route remain physical.
    task.defer(PremiumCrossroadsSignatureInterchangeAssets.start)
    -- Genuine owner-verified Harbor industrial signature gantry source.
    -- Delayed cosmetic Model import, detached from real hoist/gameplay.
    task.defer(PremiumHarborSignatureGantryAssets.start)
    -- Original creator-verified Classic mast and two true concave dishes.
    -- Source-authenticated optional art, never changes gameplay physics.
    task.defer(PremiumClassicSignatureObservatoryAssets.start)
    -- Optional original five-support Classic load-frame art. Does NOT
    -- alter the seven-piece dual-dish Model or any player collision.
    task.defer(PremiumClassicForgedSupportsAssets.start)
    -- Optional creator-approved animated sky traffic; safely delayed and
    -- serialized so original model API calls never block an actual round.
    task.defer(PremiumAmbientMotionAssets.start)
    -- Six original, owner-approved shallow floor relief assets are cosmetic.
    -- Late serialized loading must not block hazard timers, bots or joining.
    task.defer(PremiumFloorReliefAssets.start)
    task.defer(PremiumPlatformSideAssets.start)
    task.defer(PremiumLargeDeckHullAssets.start)
    -- Owner-verified seven-MeshPart sculpted perimeter rims for the
    -- formerly primitive long and rectangular jump deck bevels.
    task.defer(PremiumPlatformRimAssets.start)
    task.defer(PremiumLargeStructureAssets.start)
    task.defer(PremiumLobbyGateMeshAssets.start)
    -- Owner-approved, closed 3D shells for the four physical lobby pylons.
    -- Async and cosmetic only; native collision must never wait on art.
    task.defer(PremiumLobbyPylonShellAssets.start)
    -- Distinct real 3D cargo-gantry art over six already-collidable Harbor
    -- promenades. Does not add a lane, support, hazard or server task loop.
    task.defer(PremiumHarborPromenadePortalAssets.start)
    -- Approved seven-material caissons skin Harbor's real jump decks.
    -- Late-load; native walkable platforms and all danger cues stay intact.
    task.defer(PremiumHarborDockCaissonAssets.start)
    -- Approved original static Harbor freighter replaces distant primitive
    -- silhouette locally; optional 66-second deferred cosmetic load.
    task.defer(PremiumHarborFreighterAssets.start)
    -- Four original distant industrial gantries: cargo and cable variants
    -- have independently animated genuine mesh components. Optional.
    task.defer(PremiumHarborGantryAssets.start)
    -- Replace the client-only signal station with original 3D sculpture,
    -- retaining its existing animated radar, lens, cable and weight.
    task.defer(PremiumHarborHeroStationAssets.start)
    -- Approved original chined cargo barges, after important first-screen
    -- assets. Entirely cosmetic: do not delay lobby or disaster logic.
    task.defer(PremiumHarborMidgroundBargeAssets.start)
    -- Massive true ocean model: one original noncolliding coastal annulus,
    -- zero triangles inside Harbor's authoritative survival floor.
    task.defer(PremiumHarborSeaAssets.start)
    -- Five original source-modeled 3D Tower Run cooling installations;
    -- strictly nonphysical, optional, deferred after first-screen assets.
    task.defer(PremiumTowerCoolingSpireAssets.start)
    -- Second genuine Tower Run cooling sculpture. Its source/Moderation
    -- is checked separately; no gameplay delay or extra physical Parts.
    task.defer(PremiumTowersHollowStackAssets.start)
end
local SpawnSafety = require(script.SpawnSafety)
local LobbySpawnSafety = require(script.LobbySpawnSafety)
local LobbyReturnFormation = require(script.LobbyReturnFormation)
local LobbyActivities = require(script.LobbyActivities)
local PlayerData = require(script.PlayerData)
local PlayerReadiness = require(script.PlayerReadiness)
local RemoteRegistry = require(script.RemoteRegistry)
local RateLimiter = require(script.RateLimiter)
local CosmeticService = require(script.CosmeticService)
local MonetizationService = require(script.MonetizationService)
local AchievementService = require(script.AchievementService)
local SoloRules = require(script.SoloRules)
local GameAnalytics = require(script.GameAnalytics)
local ArenaVariants = require(script.ArenaVariants)
local ArenaMechanics = require(script.ArenaMechanics)
local PhaseDashService = require(script.PhaseDashService)
local TeamDashRelay = require(script.TeamDashRelay)
local DisasterBalance = require(script.DisasterBalance)
local EliminationCauseRules = require(script.EliminationCauseRules)
local SessionStreak = require(script.SessionStreak)
local RoundVariety = require(script.RoundVariety)
local RoundIntensity = require(script.RoundIntensity)
local ImpactWaveDirector = require(script.ImpactWaveDirector)
local ArenaTargeting = require(script.ArenaTargeting)
local RoundCleanup = require(script.RoundCleanup)
local RoundSettlement = require(script.RoundSettlement)
local RoundResultState = require(script.RoundResultState)
local SurvivalFeedback = require(script.SurvivalFeedback)
local RoundCollectibles = require(script.RoundCollectibles)
local ArenaDistrictCaches = require(script.ArenaDistrictCaches)
local ArenaDistrictTransit = require(script.ArenaDistrictTransit)
local ArenaStructuralCollapse = require(script.ArenaStructuralCollapse)
local ArenaSkyShieldNetwork = require(script.ArenaSkyShieldNetwork)
local SkySpineSwitchyard = require(script.SkySpineSwitchyard)
local DistrictSignalRush = require(script.DistrictSignalRush)
local RoundChallenge = require(script.RoundChallenge)
local HighGroundMastery = require(script.HighGroundMastery)
local ParkourFlow = require(script.ParkourFlow)
local RoundMedals = require(script.RoundMedals)
local FlowCombo = require(script.FlowCombo)
local ChaosFusion = require(script.ChaosFusion)
local RoundMomentum = require(script.RoundMomentum)
local AISurvivorService = require(script.AISurvivorService)
local Mastery = require(script.Mastery)
local FirstTimeExperience = require(ReplicatedStorage.Shared.FirstTimeExperience)
local SocialExperienceRules = require(ReplicatedStorage.Shared.SocialExperienceRules)
local VisualBudgetRules = require(ReplicatedStorage.Shared.VisualBudgetRules)
local PerformancePulseRules = require(ReplicatedStorage.Shared.PerformancePulseRules)
local HazardImpactAudience = require(ReplicatedStorage.Shared.HazardImpactAudience)
local ResultPresentation = require(ReplicatedStorage.Shared.ResultPresentation)

local remotes = RemoteRegistry.ensureFolder(ReplicatedStorage, "Remotes")
local stateEvent = RemoteRegistry.ensureRemoteEvent(remotes, "RoundState")
local voteEvent = RemoteRegistry.ensureRemoteEvent(remotes, "VoteDisaster")
local dailyRewardEvent = RemoteRegistry.ensureRemoteEvent(remotes, "DailyReward")
local questEvent = RemoteRegistry.ensureRemoteEvent(remotes, "QuestUpdate")
local roundFeedbackEvent = RemoteRegistry.ensureRemoteEvent(remotes, "RoundFeedback")
local clientReadyEvent = RemoteRegistry.ensureRemoteEvent(remotes, "ClientReady")
local arenaMechanicFeedbackEvent = RemoteRegistry.ensureRemoteEvent(remotes, "ArenaMechanicFeedback")
local phaseDashEvent = RemoteRegistry.ensureRemoteEvent(remotes, "PhaseDash")
local hazardImpactFeedbackEvent = RemoteRegistry.ensureRemoteEvent(remotes, "HazardImpactFeedback")
local hazardNearMissEvent = RemoteRegistry.ensureRemoteEvent(remotes, "HazardNearMiss")
local chaosShardCollectedEvent = RemoteRegistry.ensureRemoteEvent(remotes, "ChaosShardCollected")
local performancePulseEvent = RemoteRegistry.ensureRemoteEvent(remotes, "PerformancePulse")
local accessibilitySettingsEvent = RemoteRegistry.ensureRemoteEvent(remotes, "AccessibilitySettings")
local AudioMixRules = require(ReplicatedStorage.Shared.AudioMixRules)
local socialSignalEvent = RemoteRegistry.ensureRemoteEvent(remotes, "SocialSignal")
local socialReactionEvent = RemoteRegistry.ensureRemoteEvent(remotes, "SocialReaction")

PlayerData.init()
CosmeticService.init(remotes, RateLimiter)
MonetizationService.init(remotes, RateLimiter, CosmeticService)
AchievementService.init(remotes)

local allowAccessibilityChange = RateLimiter.new(0.35)
accessibilitySettingsEvent.OnServerEvent:Connect(function(player, setting, value)
    if type(setting) ~= "string" then return end
    local isVolume = setting == "MusicVolume" or setting == "EffectsVolume"
    if isVolume then
        if not AudioMixRules.validServerVolume(value) then return end
    elseif setting ~= "ReduceMotion"
        and setting ~= "AudioMuted"
        and setting ~= "HapticsDisabled" then
        return
    elseif type(value) ~= "boolean" then
        return
    end
    if not allowAccessibilityChange(tostring(player.UserId) .. ":" .. setting) then
        return
    end
    if not PlayerData.canMutate(player) then
        return
    end

    player:SetAttribute(setting, value)
    task.spawn(PlayerData.save, player, true)
    GameAnalytics.custom(
        player,
        "AccessibilitySettingChanged",
        isVolume and value or (value and 1 or 0),
        "Setting:" .. setting,
        "Device:" .. (player:GetAttribute("ClientDeviceClass") or "Unknown")
    )
end)

-- Capacity is a Place setting, not writable from a server Script.
-- Surface mismatches in server logs instead of falsely claiming that a
-- GitHub change already altered the live Creator Dashboard setting.
if Players.MaxPlayers ~= Config.RecommendedHumanCapacity then
    warn(string.format(
        "Human capacity target is %d; live place currently admits %d. "
            .. "Set the start place's Maximum Visitor Count on Creator Dashboard.",
        Config.RecommendedHumanCapacity, Players.MaxPlayers
    ))
end

MapBuilder.build(Config, "Classic", ArenaVariants)
-- Mesh loading may yield or fail: it must never block player arrival,
-- round lifecycle or the original collision-tested native scenery.
-- Engine E2E suites exercise the generated native map deterministically.
if not isStudioE2E then
    task.defer(OriginalMeshScenery.start)
    -- Cosmetic source imports are optional and never block AI/players.
    task.defer(startPremiumAssets)
end
LobbySpawnSafety.start()
local lobbyActivitiesOk, lobbyActivitiesError = pcall(LobbyActivities.start, Config, GameAnalytics.practice)
if not lobbyActivitiesOk then
    warn("Lobby activities failed to start:", lobbyActivitiesError)
end

local aiSurvivorsOk, aiSurvivorsError = pcall(AISurvivorService.start, Config)
if not aiSurvivorsOk then
    warn("AI Survivors failed to start:", aiSurvivorsError)
end

local disasterModules = {}
for _, module in ipairs(script.Disasters:GetChildren()) do
    if module:IsA("ModuleScript") then
        table.insert(disasterModules, module)
    end
end
table.sort(disasterModules, function(a, b)
    return a.Name < b.Name
end)

local disasters = {}
for _, module in ipairs(disasterModules) do
        local ok, loaded = pcall(require, module)
        if not ok then
            warn("Disaster module failed to load:", module.Name, loaded)
            continue
        end

        if type(loaded) ~= "table"
            or type(loaded.start) ~= "function"
            or type(loaded.Name) ~= "string"
            or loaded.Name == ""
        then
            warn("Disaster module has an invalid contract:", module.Name)
            continue
        end

        loaded.Id = module.Name
        table.insert(disasters, loaded)
end
assert(#disasters >= 3, "At least 3 valid disasters are required")

local roundNumber = 0
local currentArenaVariant = "Classic"
local recentArenaVariantIds = {currentArenaVariant}
local playedArenaCycle = {}
local studioE2EArenaIndex = 0
local recentPrimaryDisasterIds = {}
local recentFusionPairs = {}
local lastPlayedDisasters = {}
local lastPlayedOptions = {}
local nextStandardChallenge = 1
local currentVotes = {}
local currentOptions = {}
local voteOpen = false
local ballotSerial = 0
local botVoteStarted = false
local allowVote = RateLimiter.new(0.2)
local allowHazardNearMiss = RateLimiter.new(0.9)
local allowPerformancePulse = RateLimiter.new(45)
local allowSocialSignal = RateLimiter.new(1.5)
local allowSocialReaction = RateLimiter.new(0.8)
local reactionRoundByUser = {}
local lastRoundState = {
    snapshotSerial = 1,
    phase = "waiting",
    title = "WAITING FOR PLAYERS",
    hint = "",
    seconds = 0,
}

local function broadcast(payload)
    pcall(AISurvivorService.setRoundState, payload)
    if payload.phase == "ready" then
        -- The first READY broadcast also spawns/positions the committed
        -- AI roster. Count only AFTER that transition, otherwise the
        -- opening HUD falsely reports a solo contestant while seven
        -- real bots are already entering the arena.
        local readyHumans = math.max(0,
            math.floor(tonumber(payload.readyHumanCount) or 0))
        local botsAlive = AISurvivorService.aliveRoundCount()
        payload.aiSurvivors = botsAlive
        payload.survivorsAlive = readyHumans + botsAlive
        payload.contestantCount = readyHumans
            + AISurvivorService.roundRosterCount()
    end
    -- Cache the fully assembled packet; a late join gets the exact same
    -- ordered state as an already-connected spectator.
    payload.snapshotSerial = lastRoundState.snapshotSerial + 1
    lastRoundState = payload
    stateEvent:FireAllClients(payload)
end

-- Remote only carries intent: physics, participant state, and cooldown are
-- evaluated on the authoritative server against this live phase.
PhaseDashService.start(phaseDashEvent, function()
    return lastRoundState.phase, roundNumber
end)

performancePulseEvent.OnServerEvent:Connect(function(player, payload)
    if player.Parent ~= Players
        or type(payload) ~= "table"
        or not allowPerformancePulse(player.UserId)
    then
        return
    end

    -- A single fail-closed conversion prevents NaN/Infinity from leaking into
    -- math.floor, string.format, visual budget checks or AnalyticsService.
    -- Normal gameplay clients send exactly the same finite numeric values.
    local sample = PerformancePulseRules.sanitize(payload)
    local fps = sample.averageFps
    local tier = sample.vfxTier
    local deviceClass = sample.deviceClass
    local pbrMode = sample.pbrMode
    local tierTransitions = sample.tierTransitions
    local visualParts = sample.visualParts
    local visualLights = sample.visualLights
    local visualEffects = sample.visualEffects
    local pbrActive = sample.pbrActive
    local pbrBudget = sample.pbrBudget
    local pbrCandidates = sample.pbrCandidates
    local totalMemoryMb = sample.totalMemoryMb
    local instanceCount = sample.instanceCount
    local frameTimeMs = sample.frameTimeMs
    local p95FrameMs = sample.p95FrameMs
    local slowFramePercent = sample.slowFramePercent
    local renderCpuMs = sample.renderCpuMs
    local renderGpuMs = sample.renderGpuMs

    local budgetStatus = VisualBudgetRules.status(tier, {
        Parts = visualParts,
        Lights = visualLights,
        Effects = visualEffects,
    })

    local phase = tostring(lastRoundState.phase or "unknown")
    local allowedPhases = {
        waiting = true,
        intermission = true,
        vote = true,
        ready = true,
        round = true,
        result = true,
    }
    if not allowedPhases[phase] then
        phase = "unknown"
    end
    local chaosCount = lastRoundState.doubleChaos == true and 2 or 1
    local finalRush = phase == "round" and lastRoundState.finalRush == true and 1 or 0

    GameAnalytics.custom(
        player,
        "ClientPerformancePulse",
        math.floor(fps + 0.5),
        "VFX:" .. tier,
        "Device:" .. deviceClass .. "|PBR:" .. pbrMode,
        "Round:" .. tostring(roundNumber)
            .. "|TierChanges:" .. tostring(tierTransitions)
            .. "|Visual:" .. tostring(visualParts)
            .. "/" .. tostring(visualLights)
            .. "/" .. tostring(visualEffects)
            .. "|Budget:" .. budgetStatus
            .. "|Phase:" .. phase
            .. "|Chaos:" .. tostring(chaosCount)
            .. "|Rush:" .. tostring(finalRush)
    )

    GameAnalytics.custom(
        player,
        "ClientMemoryPulse",
        math.floor(totalMemoryMb + 0.5),
        "VFX:" .. tier .. "|Device:" .. deviceClass .. "|PBR:" .. pbrMode,
        "Instances:" .. tostring(instanceCount),
        "FrameMs:" .. string.format("%.1f", frameTimeMs)
            .. "|P95:" .. tostring(p95FrameMs)
            .. "|Slow:" .. tostring(slowFramePercent)
            .. "|CPU:" .. string.format("%.1f", renderCpuMs)
            .. "|GPU:" .. string.format("%.1f", renderGpuMs)
            .. "|PBR:" .. tostring(pbrActive)
            .. "/" .. tostring(pbrBudget)
            .. "/" .. tostring(pbrCandidates)
    )

    -- One existing rate-limited, client-reported 45s pulse now reveals
    -- whether the five arena owners really mounted original 3D sources,
    -- rather than only being eligible to clone a Model. It does not
    -- affect server-owned physics, participants, payouts, or decisions.
    -- Limit Analytics dimensions to six arena values, six tier/device
    -- combinations and 64 yes/no residency/owner-health flags.
    local originalCount, arenaTag, deviceTierTag, presenceFlags =
        PerformancePulseRules.original3DAnalytics(sample)
    GameAnalytics.custom(
        player,
        "ClientOriginal3DResidencyPulse",
        originalCount,
        arenaTag,
        deviceTierTag,
        presenceFlags
    )
end)


local allowedSocialSignals = {
    invite_cta_shown = true,
    invite_prompt_opened = true,
    share_cta_shown = true,
    share_capture_requested = true,
    share_accepted = true,
    share_denied = true,
    share_failed = true,
}

socialSignalEvent.OnServerEvent:Connect(function(player, action)
    local signal = tostring(action or "")
    if not allowedSocialSignals[signal] then
        return
    end
    if not allowSocialSignal(player.UserId .. ":" .. signal) then
        return
    end

    local analyticsEvent = string.sub(signal, 1, 6) == "share_"
        and "SocialShare"
        or "SocialInvite"

    GameAnalytics.custom(
        player,
        analyticsEvent,
        1,
        "Action:" .. signal,
        "Games:" .. tostring(math.max(0, math.floor(tonumber(player:GetAttribute("Games")) or 0))),
        "Players:" .. tostring(#Players:GetPlayers())
    )
end)


socialReactionEvent.OnServerEvent:Connect(function(player, reactionId, resultRound)
    if player.Parent ~= Players then
        return
    end

    local acceptedRound = SocialExperienceRules.resultReactionRound(lastRoundState, player.UserId)
    local reactionKey = SocialExperienceRules.reactionKey(reactionId)
    if not acceptedRound or resultRound ~= acceptedRound or acceptedRound ~= roundNumber
        or not reactionKey
        or not SocialExperienceRules.canReact(
            lastRoundState.phase,
            #Players:GetPlayers(),
            player:GetAttribute("Games")
        )
    then
        return
    end

    if reactionRoundByUser[player.UserId] == acceptedRound
        or not allowSocialReaction(player.UserId)
    then
        return
    end
    reactionRoundByUser[player.UserId] = acceptedRound

    socialReactionEvent:FireAllClients({
        userId = player.UserId,
        reactionId = tostring(reactionId),
        roundNumber = acceptedRound,
    })
    GameAnalytics.custom(
        player,
        "SocialReaction",
        1,
        "Reaction:" .. tostring(reactionId),
        "Players:" .. tostring(#Players:GetPlayers())
    )
end)


local function sendQuestState(player, completed)
    questEvent:FireClient(player, {
        state = PlayerData.getQuestState(player),
        completed = completed or {},
    })
end

local function progressQuest(player, eventName, amount)
    if player.Parent ~= Players
        or player:GetAttribute("DataLoaded") ~= true
        or player:GetAttribute("DataPersistenceAvailable") ~= true
    then
        return
    end

    local completed = PlayerData.progressQuestEvent(player, eventName, amount or 1)
    sendQuestState(player, completed)

    if #completed > 0 then
        task.spawn(PlayerData.save, player, true)
    end

    for _, quest in ipairs(completed) do
        local weekly = quest.scope == "weekly"
        local eventName = weekly and "WeeklyChallengeCompleted" or "QuestCompleted"
        local economySource = weekly and "WeeklyChallenge" or "Quest"

        GameAnalytics.custom(
            player,
            eventName,
            1,
            (weekly and "Weekly:" or "Quest:") .. tostring(quest.id),
            "Level:" .. tostring(player:GetAttribute("Level") or 1)
        )
        GameAnalytics.economySource(
            player,
            quest.coins or 0,
            economySource,
            quest.id,
            #Players:GetPlayers() <= 1
        )
    end
end

local function readyPlayerCount()
    local count = 0
    for _, player in ipairs(Players:GetPlayers()) do
        if player:GetAttribute("DataLoaded") == true then
            count += 1
        end
    end
    return count
end

local function teleportToArena(player, index)
    local generatedMap = workspace:FindFirstChild("GeneratedMap")
    local arena = generatedMap and generatedMap:FindFirstChild("Arena")
    local spawnFolder = arena and arena:FindFirstChild("Spawns")
    if not spawnFolder then
        return false, "arena spawns unavailable"
    end

    local spawns = {}
    for _, entry in ipairs(spawnFolder:GetChildren()) do
        if entry:IsA("BasePart") then table.insert(spawns, entry) end
    end
    if #spawns == 0 then
        return false, "arena has no valid spawns"
    end
    table.sort(spawns, function(a, b)
        local ai = tonumber(string.match(a.Name, "^Spawn(%d+)$")) or 99999
        local bi = tonumber(string.match(b.Name, "^Spawn(%d+)$")) or 99999
        return ai < bi
    end)

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart") or not humanoid
        or humanoid.Health <= 0 then
        return false, "character root or humanoid unavailable"
    end

    -- A preferred marker may be blocked by a bridge, dynamic scenery or
    -- another living avatar. Trying only that marker can exclude a newcomer
    -- from an entire round even when other spawn markers are safe. Retain
    -- deterministic ordering but try each alternative before giving up.
    local preferredIndex = ((index - 1) % #spawns) + 1
    local marker = nil
    local landing = nil
    local selected = nil
    for offset = 0, #spawns - 1 do
        local candidate = spawns[((preferredIndex + offset - 1) % #spawns) + 1]
        local candidateLanding, candidateSlot =
            SpawnSafety.resolve(arena, candidate, humanoid, root)
        if candidateLanding then
            marker = candidate
            landing = candidateLanding
            selected = candidateSlot
            break
        end
        selected = candidateSlot
    end
    if not landing then
        player:SetAttribute("ArenaSpawnClear", false)
        return false, tostring(selected or "no safe arena marker")
    end

    -- Move the full rig so R6/R15 body parts never remain in an overhead
    -- deck. Clear old physics from the previous lobby/arena after teleport.
    character:PivotTo(landing)
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    if root.Anchored then root.Anchored = false end
    if humanoid.Sit then humanoid.Sit = false end
    if humanoid.PlatformStand then humanoid.PlatformStand = false end
    -- AI and respawned players already start at full health; surviving
    -- humans must not be punished for winning the previous match.
    -- Only restore after accepted landing at the READY boundary.
    SurvivalFeedback.restoreForNextRound(humanoid)
    player:SetAttribute("ArenaSpawnClear", true)
    player:SetAttribute("ArenaSpawnCandidate", selected)

    -- Validate once after physics settles; never auto-teleport someone
    -- during a disaster merely for standing still or not touching controls.
    task.delay(0.35, function()
        if player.Parent ~= Players or player.Character ~= character
            or player:GetAttribute("RoundParticipant") ~= true
            or root.Parent ~= character or humanoid.Health <= 0
            or not arena.Parent then return end
        local base = arena:FindFirstChild("Base")
        local floorY = base and base.Position.Y + base.Size.Y * 0.5
        local fellThrough = floorY ~= nil and root.Position.Y < floorY - 0.5
        if fellThrough or not SpawnSafety.clearAt(arena, root.Position) then
            local corrected, detail = SpawnSafety.resolve(arena, marker, humanoid, root)
            if corrected then
                character:PivotTo(corrected)
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
                warn("Arena spawn recovered after collision check:", player.UserId,
                    tostring(arena:GetAttribute("VariantId")))
            else
                player:SetAttribute("ArenaSpawnClear", false)
                warn("Arena spawn could not be recovered:", tostring(detail))
            end
        end
    end)
    return true
end

-- Survivors must be back in the safe lobby before the next map hot-swap.
-- A finished round is the ONLY time this transition runs; hazards, physics
-- and elimination during an active round remain server authoritative.
local function returnSurvivorToLobby(player, returnPosition)
    if player.Parent ~= Players then return false end

    local generated = workspace:FindFirstChild("GeneratedMap")
    local lobby = generated and generated:FindFirstChild("Lobby")
    local floor = lobby and lobby:FindFirstChild("Floor")
    local spawn = lobby and lobby:FindFirstChild("LobbySpawn")
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if not floor or not floor:IsA("BasePart")
        or not spawn or not spawn:IsA("SpawnLocation")
        or not humanoid or humanoid.Health <= 0
        or not root or not root:IsA("BasePart") then
        return false
    end

    local floorTop = floor.Position.Y + floor.Size.Y * 0.5
    local clearance = math.max(3.5, humanoid.HipHeight + root.Size.Y * 0.5 + 1.0)
    -- Never stack several survivors on the native spawn if the formation
    -- cannot supply a collision-checked slot. The caller will respawn the
    -- affected player instead of leaving them inside another avatar.
    if typeof(returnPosition) ~= "Vector3" then return false end
    local target = returnPosition
    character:PivotTo(CFrame.new(
        target.X,
        floorTop + clearance,
        target.Z
    ) * spawn.CFrame.Rotation)
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    root.Anchored = false
    if humanoid.Sit then humanoid.Sit = false end
    if humanoid.PlatformStand then humanoid.PlatformStand = false end
    return true
end

local function shuffle(pool)
    for i = #pool, 2, -1 do
        local j = math.random(1, i)
        pool[i], pool[j] = pool[j], pool[i]
    end
    return pool
end

local function chooseVoteOptions()
    local pool = RoundVariety.excludeRecent(
        shuffle(table.clone(disasters)),
        recentPrimaryDisasterIds,
        3
    )
    return shuffle(RoundVariety.rotatingBallot(pool, lastPlayedOptions, lastPlayedDisasters))
end

local function validOption(id)
    for _, d in ipairs(currentOptions) do
        if d.Id == id then return true end
    end
    return false
end

local function setupDailyReward(player)
    task.spawn(function()
        if not PlayerReadiness.waitForDataLoaded(player) then
            return
        end

        if player:GetAttribute("DataPersistenceAvailable") ~= true then
            sendQuestState(player)
            return
        end

        local claim = PlayerData.claimDaily(player)
        if claim then
            dailyRewardEvent:FireClient(player, {
                streak = claim.Streak,
                coins = claim.Coins,
                xp = claim.XP,
                rewardIndex = claim.RewardIndex,
            })

            GameAnalytics.custom(
                player,
                "DailyRewardClaimed",
                claim.Streak,
                "RewardDay:" .. tostring(claim.RewardIndex),
                "Streak:" .. tostring(claim.Streak)
            )
            GameAnalytics.economySource(player, claim.Coins, "DailyReward", "DailyDay" .. tostring(claim.RewardIndex), #Players:GetPlayers() <= 1)
            task.spawn(PlayerData.save, player, true)
        end

        sendQuestState(player)
    end)
end

local clientReady = {}

local function syncInitialClientState(player)
    if clientReady[player] then
        return
    end
    clientReady[player] = true
    GameAnalytics.clientReady(player)
    stateEvent:FireClient(player, lastRoundState)

    task.spawn(function()
        if not PlayerReadiness.waitForDataLoaded(player) then
            return
        end

        setupDailyReward(player)
        CosmeticService.sync(player)
        AchievementService.sync(player)
    end)
end

clientReadyEvent.OnServerEvent:Connect(function(player)
    syncInitialClientState(player)
end)

local function markCrewRound(contestants)
    local entries = {}
    local playersById = {}

    for _, contestant in ipairs(contestants or {}) do
        if contestant and contestant.Parent == Players then
            playersById[contestant.UserId] = contestant
            table.insert(entries, {
                userId = contestant.UserId,
                inviterUserId = contestant:GetAttribute("CrewSourceUserId")
                    or contestant:GetAttribute("InvitedByUserId"),
            })
        end
    end

    local participantIds = SocialExperienceRules.crewParticipantIds(entries)
    if #participantIds < 2 then
        return 0
    end

    for _, userId in ipairs(participantIds) do
        local target = playersById[userId]
        if target then
            local nextRounds = math.max(
                0,
                math.floor(tonumber(target:GetAttribute("SessionCrewRounds")) or 0)
            ) + 1
            target:SetAttribute("SessionCrewRounds", nextRounds)
            GameAnalytics.custom(
                target,
                "CrewRound",
                nextRounds,
                "CrewSize:" .. tostring(#participantIds),
                "Round:" .. tostring(roundNumber + 1)
            )
        end
    end

    return #participantIds
end

local function processInviteJoinData(player)
    task.spawn(function()
        for _ = 1, 10 do
            if player.Parent ~= Players then
                return
            end

            local okJoin, joinData = pcall(player.GetJoinData, player)
            local launchData = okJoin and type(joinData) == "table" and joinData.LaunchData or nil
            if type(launchData) == "string" and launchData ~= "" then
                local okDecode, payload = pcall(HttpService.JSONDecode, HttpService, launchData)
                local inviterUserId = okDecode
                    and SocialExperienceRules.inviterUserId(payload, player.UserId)
                    or nil
                local shareUserId = okDecode
                    and SocialExperienceRules.shareSourceUserId(payload, player.UserId)
                    or nil

                if inviterUserId then
                    player:SetAttribute("InvitedByUserId", inviterUserId)
                    player:SetAttribute("CrewSourceUserId", inviterUserId)
                    local inviter = Players:GetPlayerByUserId(inviterUserId)

                    GameAnalytics.custom(
                        player,
                        "InviteJoin",
                        1,
                        "InviterPresent:" .. tostring(inviter ~= nil),
                        "Players:" .. tostring(#Players:GetPlayers())
                    )

                    if inviter and inviter.Parent == Players then
                        inviter:SetAttribute(
                            "SessionFriendJoins",
                            math.max(0, math.floor(tonumber(inviter:GetAttribute("SessionFriendJoins")) or 0)) + 1
                        )
                        GameAnalytics.custom(
                            inviter,
                            "InviteFriendArrived",
                            1,
                            "SameServer:true",
                            "Players:" .. tostring(#Players:GetPlayers())
                        )
                        socialSignalEvent:FireClient(inviter, {
                            kind = "friend_joined",
                            displayName = player.DisplayName,
                        })
                    end
                elseif shareUserId then
                    player:SetAttribute("CrewSourceUserId", shareUserId)
                    local sharer = Players:GetPlayerByUserId(shareUserId)
                    local shareReason = SocialExperienceRules.shareReason(payload) or "highlight"

                    GameAnalytics.custom(
                        player,
                        "ShareJoin",
                        1,
                        "SharerPresent:" .. tostring(sharer ~= nil),
                        "Reason:" .. tostring(shareReason)
                    )

                    if sharer and sharer.Parent == Players then
                        GameAnalytics.custom(
                            sharer,
                            "SharedMomentPlayerArrived",
                            1,
                            "Reason:" .. tostring(shareReason),
                            "Players:" .. tostring(#Players:GetPlayers())
                        )
                        socialSignalEvent:FireClient(sharer, {
                            kind = "share_joined",
                            displayName = player.DisplayName,
                        })
                    end
                end
                return
            end

            task.wait(1)
        end
    end)
end

Players.PlayerAdded:Connect(function(player)
    player:SetAttribute("RoundParticipant", false)
    player:SetAttribute("RoundEliminated", false)
    player:SetAttribute("SessionCrewRounds", 0)
    GameAnalytics.sessionStarted(
        player, #Players:GetPlayers(),
        lastRoundState.phase, lastRoundState.seconds
    )
    processInviteJoinData(player)
end)

Players.PlayerRemoving:Connect(function(player)
    clientReady[player] = nil
    currentVotes[player.UserId] = nil
    reactionRoundByUser[player.UserId] = nil
    GameAnalytics.sessionEnded(player)
end)

for _, player in ipairs(Players:GetPlayers()) do
    if player:GetAttribute("SessionCrewRounds") == nil then
        player:SetAttribute("SessionCrewRounds", 0)
    end
    GameAnalytics.sessionStarted(
        player, #Players:GetPlayers(),
        lastRoundState.phase, lastRoundState.seconds
    )
    processInviteJoinData(player)
end

voteEvent.OnServerEvent:Connect(function(player, disasterId, serial, requestId)
    if not voteOpen or serial ~= ballotSerial then return end
    if player.Parent ~= Players or player:GetAttribute("DataLoaded") ~= true then return end
    if type(disasterId) ~= "string" or type(requestId) ~= "number"
        or not (requestId >= 1 and requestId <= 2147483647)
        or requestId ~= math.floor(requestId) then return end
    if not allowVote(player.UserId) then return end
    if not validOption(disasterId) then return end
    currentVotes[player.UserId] = disasterId
    voteEvent:FireClient(player, serial, requestId, disasterId)

    local currentRules = SoloRules.resolve(Config, readyPlayerCount())
    GameAnalytics.vote(player, disasterId, currentRules.Solo)
end)

local function humanVoteCounts()
    local counts = {}
    for _, d in ipairs(currentOptions) do
        counts[d.Id] = 0
    end

    for userId, id in pairs(currentVotes) do
        local player = Players:GetPlayerByUserId(userId)
        if player
            and player:GetAttribute("DataLoaded") == true
            and counts[id] ~= nil
        then
            counts[id] += 1
        end
    end

    return counts
end

local function currentVoteCounts()
    local counts = humanVoteCounts()
    local aiCounts = AISurvivorService.voteCounts()

    for id, amount in pairs(aiCounts) do
        if counts[id] ~= nil then
            counts[id] += math.max(0, math.floor(tonumber(amount) or 0))
        end
    end

    return counts
end

local function winningOption()
    local humanCounts = humanVoteCounts()
    local humanVotes = 0
    for _, count in pairs(humanCounts) do
        humanVotes += count
    end

    -- AI votes make the lobby feel populated, but humans always keep agency.
    local counts = humanVotes > 0 and humanCounts or currentVoteCounts()

    local bestCount = -1
    local winners = {}
    for _, d in ipairs(currentOptions) do
        local count = counts[d.Id] or 0
        if count > bestCount then
            bestCount = count
            winners = {d}
        elseif count == bestCount then
            table.insert(winners, d)
        end
    end

    return winners[math.random(1, #winners)]
end

local function roundExperience(player)
    return FirstTimeExperience.effectiveGames(
        player:GetAttribute("Games"),
        player:GetAttribute("SessionRoundsPlayed")
    )
end

local function runDisasterSet(selected, contestants, roundSettings)
    local roundStartedAt = os.clock()
    local hazardRoundNumber = roundNumber
    local nearMissChains = {}
    local NearMissVisualRules = require(ReplicatedStorage.Shared.NearMissVisualRules)
    local fusionName = #selected > 1 and ChaosFusion.name(selected[1].Id, selected[2].Id) or nil
    local roundActive = true
    local overdriveActive = false
    local finalRushActive = false
    local overdriveEligible = roundSettings.RoundSeconds >= 20
    local overdriveStartRemaining = math.floor(roundSettings.RoundSeconds * 0.58)
    local overdriveDuration = math.clamp(math.floor(roundSettings.RoundSeconds * 0.16), 5, 7)
    local overdriveEndRemaining = math.max(0, overdriveStartRemaining - overdriveDuration)
    local firstRoundContestant = false
    local allowDynamicArenas = true
    for _, player in ipairs(contestants) do
        local enteredRounds = roundExperience(player)
        if FirstTimeExperience.isFirstRound(enteredRounds) then
            firstRoundContestant = true
        end
        -- No new map hazards while ANY contestant is in their first three
        -- rounds. All players see identical server-owned bridge collisions.
        if enteredRounds <= 3 then
            allowDynamicArenas = false
        end
    end

    -- Challenge instructions are shared by every participant. If even one
    -- human is still learning in their first three rounds, offer the same
    -- achievable survival goal to everyone, instead of an advanced
    -- momentum/near-miss task during a protected onboarding round.
    local roundChallenge, followingStandardChallenge = RoundChallenge.forContext(
        roundNumber,
        not allowDynamicArenas,
        currentArenaVariant,
        selected,
        nextStandardChallenge
    )
    nextStandardChallenge = followingStandardChallenge or nextStandardChallenge
    local hazardContestants = AISurvivorService.hazardContestants(contestants)
    local cleanup = {}
    local onCleanup = {}
    -- Bound after the round context is complete, before hazards start.
    -- Meteors/Bombs report a true impact; never mutate a decorative arch
    -- from an arbitrary client event or a pre-impact warning.
    local structuralImpact = nil
    local eliminated = {}
    local eliminationCauses = {}
    local deathElapsed = {}
    local recentHazards = {}
    local deathConnections = {}
    local lastMechanicAt = {}
    local flowComboClaimed = {}
    local momentumLastAt = {}
    local groundMasteryStates = {}
    local parkourStates = {}
    local parkourConnections = {}

    local activeHazards = {}
    for _, disaster in ipairs(selected) do
        activeHazards[tostring(disaster.Id)] = true
    end

    local function recordEliminationEvidence(subject, path, kind)
        if not roundActive or AISurvivorService.isBotSubject(subject)
            or not subject or subject.Parent ~= Players
            or eliminated[subject.UserId] ~= false then return nil end
        local character = subject.Character
        if not character then return nil end
        local evidence = recentHazards[subject.UserId]
        if not evidence or evidence.character ~= character then
            evidence = {character = character}
            recentHazards[subject.UserId] = evidence
        end
        local event = {kind = kind, at = os.clock()}
        evidence[path] = event
        return evidence, event
    end

    for _, player in ipairs(contestants) do
        eliminated[player.UserId] = false
        PhaseDashService.resetRound(player)
        player:SetAttribute("RoundTeamRelaysActivated", 0)
        player:SetAttribute("RoundTeamDashShared", 0)
        player:SetAttribute("RoundTeamDashReceived", 0)
        -- Only successful NPC-to-human relay deliveries count as bot help.
        -- This is a per-round server-only statistic, never a cash grant.
        player:SetAttribute("RoundBotDashReceived", 0)
        player:SetAttribute("RoundBlastHPSaved", 0)
        player:SetAttribute("RoundCorridorHPSaved", 0)
        player:SetAttribute("RoundParticipant", true)
        player:SetAttribute("RoundEliminationHint", nil)
        player:SetAttribute("RoundEliminated", false)
        player:SetAttribute("RoundChaosShards", 0)
        player:SetAttribute("RoundShardCoins", 0)
        player:SetAttribute("RoundDistrictCaches", 0)
        player:SetAttribute("RoundDistrictCoins", 0)
        -- Authoritative per-tier reward state for the Android compass.
        -- Total caches alone cannot tell which physical detour is still
        -- claimable after the first chest was opened.
        player:SetAttribute("RoundDistrictEasyClaimed", false)
        player:SetAttribute("RoundDistrictEliteClaimed", false)
        player:SetAttribute("RoundDistrictSignals", 0)
        player:SetAttribute("RoundSignalCoins", 0)
        player:SetAttribute("RoundNearMisses", 0)
        player:SetAttribute("RoundMechanicUses", 0)
        -- A Classic circuit charge is single-round and never survives
        -- a transition to Towers, Crossroads, Orbital or Harbor.
        player:SetAttribute("RoundGridCircuitBoostReady", false)
        player:SetAttribute("RoundHelixFlowChain", 0)
        player:SetAttribute("RoundHelixFlowBest", 0)
        player:SetAttribute("RoundHelixMasterPulseEarned", false)
        player:SetAttribute("RoundHelixMasterPulseReady", false)
        player:SetAttribute("RoundSkyrailFlowCombo", 0)
        player:SetAttribute("RoundSkyrailFlowBest", 0)
        player:SetAttribute("RoundSkyrailAceBoostEarned", false)
        player:SetAttribute("RoundSkyrailAceBoostReady", false)
        player:SetAttribute("RoundHarborTransferEarned", false)
        player:SetAttribute("RoundHarborTransferReady", false)
        player:SetAttribute("RoundHarborTransferStep", 0)
        player:SetAttribute("RoundHarborTransferPad", 0)
        player:SetAttribute("RoundHarborTransferDeadline", 0)
        player:SetAttribute("RoundFluxWeaveCombo", 0)
        player:SetAttribute("RoundFluxWeaveBest", 0)
        player:SetAttribute("RoundFluxWeaveNextParity", -1)
        player:SetAttribute("RoundFluxWeaveDeadline", 0)
        player:SetAttribute("RoundFluxRelayPersonalReadyAt", 0)
        -- Crossroads mastery is earned at most once and spent at most
        -- once in this round, never carried into another arena.
        player:SetAttribute("RoundFluxJunctionBoostEarned", false)
        player:SetAttribute("RoundFluxJunctionBoostReady", false)
        player:SetAttribute("RoundOverdriveUses", 0)
        player:SetAttribute("RoundFlowCoins", 0)
        player:SetAttribute("RoundFlowCreditedCoins", 0)
        player:SetAttribute("RoundMomentum", 0)
        player:SetAttribute("RoundMomentumBest", 0)
        player:SetAttribute("RoundPeakTier", 0)
        player:SetAttribute("RoundParkourChain", 0)
        player:SetAttribute("RoundParkourBest", 0)

        local character = player.Character
        local hum = character and character:FindFirstChildOfClass("Humanoid")
        if hum then
            deathConnections[hum] = hum.StateChanged:Connect(function(_, state)
                local evidence = recentHazards[player.UserId]
                if state == Enum.HumanoidStateType.Landed and evidence
                    and evidence.character == character then
                    evidence.impulse = nil
                end
            end)
            deathConnections[player.UserId] = hum.Died:Connect(function()
                if not roundActive or eliminated[player.UserId] ~= false then return end
                eliminated[player.UserId] = true
                local now = os.clock()
                local lived = math.max(0, now - roundStartedAt)
                deathElapsed[player.UserId] = lived

                local evidence = recentHazards[player.UserId]
                if evidence and evidence.character ~= character then evidence = nil end
                local root = character:FindFirstChild("HumanoidRootPart")
                local fell = root ~= nil and root:IsA("BasePart")
                    and root.Position.Y < (Config.ArenaCenter.Y - 14)
                local cause = EliminationCauseRules.resolve(evidence, now, fell)
                eliminationCauses[player.UserId] = cause

                if player.Parent == Players then
                    -- Atomic match-local receipt. This shows cause and
                    -- player time before progression finishes settling.
                    player:SetAttribute("RoundEliminationHint",
                        string.format("%d:%s:%d", roundNumber, cause, math.floor(lived)))
                    player:SetAttribute("RoundEliminated", true)
                end
            end)
        end
    end

    local function bumpMomentum(player)
        if player.Parent ~= Players then
            return
        end

        local now = os.clock()
        local current = math.max(0, math.floor(tonumber(player:GetAttribute("RoundMomentum")) or 0))
        local nextCombo = RoundMomentum.next(current, momentumLastAt[player.UserId], now)
        momentumLastAt[player.UserId] = now

        player:SetAttribute("RoundMomentum", nextCombo)
        local best = math.max(
            nextCombo,
            math.max(0, math.floor(tonumber(player:GetAttribute("RoundMomentumBest")) or 0))
        )
        player:SetAttribute("RoundMomentumBest", best)
    end

    local function lastSurvivorUserId()
        local survivorUserId = nil
        local count = 0

        for _, player in ipairs(contestants) do
            if player.Parent == Players and not eliminated[player.UserId] then
                local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    count += 1
                    survivorUserId = player.UserId
                    if count > 1 then
                        return nil
                    end
                end
            end
        end

        return count == 1 and survivorUserId or nil
    end

    local function countContestantsRemaining()
        local count = 0
        for _, player in ipairs(contestants) do
            if player.Parent == Players and not eliminated[player.UserId] then
                local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    count += 1
                end
            end
        end
        return count
    end

    local ctx = {
        Config = Config,
        RoundSeconds = roundSettings.RoundSeconds,
        -- Explicit monotonic deadline; late hazard telegraphs must have
        -- enough time to complete and restore before the round ends.
        RoundEndsAt = roundStartedAt + roundSettings.RoundSeconds,
        RoundStartedAt = roundStartedAt,
        RoundNumber = roundNumber,
        -- Advanced strike patterns only after all human contestants have
        -- finished their first three learning rounds; the actual damage,
        -- telegraph durations and launch cadence remain unchanged.
        EnableImpactWaves = allowDynamicArenas
            and roundSettings.RoundSeconds >= ImpactWaveDirector.MinRoundSeconds
            and (activeHazards.Meteors or activeHazards.Bombs),
        ActiveDisasters = activeHazards,
        -- The first half remains a single collapse; veteran single-hazard
        -- rounds can later split into two distant simultaneous warnings.
        -- Do not stack multi-collapse on Double Chaos or rookie sessions.
        EnableCollapseWaves = allowDynamicArenas
            and #selected == 1
            and activeHazards.DisappearingPlatforms == true
            and roundSettings.RoundSeconds >= 24,
        -- Advanced solo-hazard storms may slowly traverse the arena only
        -- after the opening eight seconds; rookie and Double Chaos remain
        -- centered so high-ground escape routes are easy to learn.
        EnableTornadoDrift = allowDynamicArenas
            and #selected == 1
            and activeHazards.Tornado == true
            and roundSettings.RoundSeconds >= 28,
        -- New gravity windows belong to veteran, single-catastrophe rounds.
        -- Keep first-time play and Double Chaos steady and predictable.
        EnableGravityTides = allowDynamicArenas
            and #selected == 1
            and activeHazards.LowGravity == true
            and roundSettings.RoundSeconds >= 28,
        -- Only experienced single-disaster rounds get alternating speed
        -- windows; keep the first games and fusions steady.
        EnableSpeedTempo = allowDynamicArenas
            and #selected == 1
            and activeHazards.SpeedSurge == true
            and roundSettings.RoundSeconds >= 28,
        -- Rookie and Double Chaos lava keeps its predictable linear rise.
        -- Veteran single-hazard sessions receive one telegraphed surge.
        EnableLavaSurge = allowDynamicArenas
            and #selected == 1
            and activeHazards.RisingLava == true
            and roundSettings.RoundSeconds >= 28,
        -- Optional visibility windows appear only in experienced Blackout
        -- rounds. Never modulate the darkness of a Double Chaos fusion.
        EnableBlackoutWindows = allowDynamicArenas
            and #selected == 1
            and activeHazards.Darkness == true
            and roundSettings.RoundSeconds >= 28,
        EnableSkybridgePressure = currentArenaVariant == "Towers"
            and #selected == 1 and allowDynamicArenas,
        EnableClassicGridSweep = currentArenaVariant == "Classic"
            and #selected == 1 and allowDynamicArenas,
        EnableOrbitalPulse = currentArenaVariant == "Orbital"
            and #selected == 1 and allowDynamicArenas
            and not activeHazards.Tornado
            and not activeHazards.JumpShock
            and not activeHazards.Freeze
            and not activeHazards.LowGravity
            and not activeHazards.RisingLava
            and not activeHazards.SpeedSurge,
        EnableJunctionSwitchyard = currentArenaVariant == "Crossroads"
            and #selected == 1 and allowDynamicArenas
            and not activeHazards.RisingLava
            and not activeHazards.ShrinkingArena
            and not activeHazards.Freeze
            and not activeHazards.Tornado
            and not activeHazards.JumpShock
            and not activeHazards.LowGravity
            and not activeHazards.SpeedSurge,
        -- Advanced-only port challenge. No sweep on beginner maps,
        -- overlapping disasters, forced movement or moving/vanishing
        -- ground. Full server-owned warnings for humans and bots alike.
        EnableHarborCargoSweep = currentArenaVariant == "Harbor"
            and #selected == 1 and allowDynamicArenas
            and roundSettings.RoundSeconds >= 24
            and not activeHazards.DisappearingPlatforms
            and not activeHazards.ShrinkingArena
            and not activeHazards.RisingLava
            and not activeHazards.Freeze
            and not activeHazards.Tornado
            and not activeHazards.JumpShock
            and not activeHazards.LowGravity
            and not activeHazards.SpeedSurge,
        Cleanup = cleanup,
        OnCleanup = onCleanup,
        Active = function() return roundActive end,
        Overdrive = function() return overdriveActive end,
        FinalRush = function() return finalRushActive end,
        Contestants = contestants,
        HazardContestants = hazardContestants,
        IsContestantActive = function(subject)
            if AISurvivorService.isBotSubject(subject) then
                return AISurvivorService.isSubjectActive(subject)
            end

            if subject.Parent ~= Players or eliminated[subject.UserId] then
                return false
            end

            local hum = subject.Character and subject.Character:FindFirstChildOfClass("Humanoid")
            return hum ~= nil and hum.Health > 0
        end,
        BalanceProfile = DisasterBalance.mobileProfile(#contestants),
        Intensity = function()
            return RoundIntensity.factor(
                os.clock() - roundStartedAt,
                roundSettings.RoundSeconds,
                roundSettings.Solo,
                #selected > 1
            )
        end,
        OnHazardContact = function(subject, kind)
            recordEliminationEvidence(subject, "impulse", kind)
        end,
        OnHazardDamage = function(subject, kind, damage, healthBefore)
            -- A nonlethal hit cannot own a later fall or a different death.
            if damage < healthBefore then return nil end
            local evidence, event = recordEliminationEvidence(subject, "fatal", kind)
            if not evidence then return nil end
            return function()
                if evidence.fatal == event then evidence.fatal = nil end
            end
        end,
        OnFatalHazard = function(subject, kind)
            recordEliminationEvidence(subject, "fatal", kind)
        end,
        OnHazardImpact = function(position, color, radius, kind)
            if structuralImpact then
                local ok, err = pcall(structuralImpact, position, kind)
                if not ok then
                    warn("Arena structural response failed:", err)
                end
            end
            for _, player in ipairs(Players:GetPlayers()) do
                local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                -- A spectator's camera may follow a survivor across the
                -- arena even when their own avatar is in the lobby.
                if HazardImpactAudience.shouldSend(
                    position,
                    root and root.Position,
                    player:GetAttribute("RoundParticipant"),
                    player:GetAttribute("RoundEliminated"),
                    180
                ) then
                    hazardImpactFeedbackEvent:FireClient(player, {
                        roundNumber = roundNumber,
                        position = position,
                        color = color,
                        radius = radius,
                        kind = kind,
                    })
                end
            end
        end,
        OnBlastProtection = function(player, saved, source)
            if not roundActive or hazardRoundNumber ~= roundNumber
                or AISurvivorService.isBotSubject(player) or player.Parent ~= Players
                or eliminated[player.UserId] then return end
            player:SetAttribute("RoundBlastHPSaved",
                (tonumber(player:GetAttribute("RoundBlastHPSaved")) or 0) + saved)
            if source == "Corridor" then
                player:SetAttribute("RoundCorridorHPSaved",
                    (tonumber(player:GetAttribute("RoundCorridorHPSaved")) or 0) + saved)
            end
        end,
        OnHazardNearMiss = function(player, kind, distance, radius)
            if not roundActive or hazardRoundNumber ~= roundNumber
                or player.Parent ~= Players or eliminated[player.UserId]
                or not allowHazardNearMiss(player.UserId) then
                return
            end

            local total = math.max(0, math.floor(tonumber(player:GetAttribute("RoundNearMisses")) or 0)) + 1
            player:SetAttribute("RoundNearMisses", total)
            bumpMomentum(player)

            local occurredAt = workspace:GetServerTimeNow()
            local chain = nearMissChains[player.UserId]
            local consecutive = NearMissVisualRules.nextChain(
                chain and chain.at, chain and chain.count, occurredAt)
            nearMissChains[player.UserId] = {at = occurredAt, count = consecutive}

            hazardNearMissEvent:FireClient(player, {
                roundNumber = hazardRoundNumber,
                kind = kind,
                distance = distance,
                radius = radius,
                total = total,
                occurredAt = occurredAt,
                consecutive = consecutive,
            })
        end,
        OnArenaMechanicUsed = function(player, variantId, mechanicName, usedOverdrive)
            if not roundActive or hazardRoundNumber ~= roundNumber
                or player.Parent ~= Players or eliminated[player.UserId] then
                return
            end

            local mechanicUses = math.max(0, math.floor(tonumber(player:GetAttribute("RoundMechanicUses")) or 0)) + 1
            player:SetAttribute("RoundMechanicUses", mechanicUses)
            lastMechanicAt[player.UserId] = os.clock()
            bumpMomentum(player)
            if usedOverdrive == true then
                local overdriveUses = math.max(0, math.floor(tonumber(player:GetAttribute("RoundOverdriveUses")) or 0)) + 1
                player:SetAttribute("RoundOverdriveUses", overdriveUses)
            end

            arenaMechanicFeedbackEvent:FireClient(player, {
                roundNumber = hazardRoundNumber,
                occurredAt = workspace:GetServerTimeNow(),
                variantId = variantId,
                mechanicName = mechanicName,
                overdrive = usedOverdrive == true,
            })

            GameAnalytics.custom(
                player,
                "ArenaMechanicUsed",
                1,
                "Arena:" .. tostring(variantId),
                "Mechanic:" .. tostring(mechanicName),
                "Mode:" .. GameAnalytics.modeLabel(roundSettings.Solo)
                    .. "|Overdrive:" .. (usedOverdrive == true and "Yes" or "No")
            )
        end,
        SoloMode = roundSettings.Solo,
        EnableDistrictCaches = allowDynamicArenas,
        EnableDistrictSignals = allowDynamicArenas
            and activeHazards.ShrinkingArena ~= true,
        -- Newcomers focus on survival first. Shrinking Arena contracts
        -- the floor, so its stationary fast-travel stations stay disabled.
        EnableDistrictTransit = allowDynamicArenas
            and activeHazards.ShrinkingArena ~= true,
        -- Bot planners can ask whether a REAL human could receive a
        -- charge without spending one. The definitive activation still
        -- goes through exactly the same server-owned recharge gate.
        CanTeamDashBenefit = function(player)
            if not roundActive or player.Parent ~= Players
                or eliminated[player.UserId] then return false end
            return PhaseDashService.canRecharge(player)
        end,
        -- The actual PhaseDashService owns BOTH the private monotonic
        -- cooldown and the replicated UI timestamp. A cosmetic attribute
        -- alone cannot recharge a real dash; use its narrow server API.
        OnTeamDashCharge = function(player)
            if not roundActive or player.Parent ~= Players
                or eliminated[player.UserId] then return false end
            return PhaseDashService.recharge(player)
        end,
        OnTeamDashUsed = function(actor, station, helped)
            if not roundActive or actor.Parent ~= Players then return end
            local shared = 0
            local actorKind = nil
            for _, benefit in ipairs(helped) do
                local target = benefit.player
                if target and target.Parent == Players then
                    local received = math.max(0, math.floor(tonumber(
                        target:GetAttribute("RoundTeamDashReceived")) or 0))
                    target:SetAttribute("RoundTeamDashReceived", received + 1)
                    if target == actor then
                        actorKind = benefit.kind
                    else
                        shared += 1
                        arenaMechanicFeedbackEvent:FireClient(target, {
                            variantId = currentArenaVariant,
                            roundNumber = hazardRoundNumber,
                            occurredAt = workspace:GetServerTimeNow(),
                            relay = true,
                            mechanicName = benefit.kind == "reserve"
                                and "DASH RESERVE" or "DASH RECHARGED",
                            overdrive = false,
                        })
                    end
                end
            end
            local activations = math.max(0, math.floor(tonumber(
                actor:GetAttribute("RoundTeamRelaysActivated")) or 0))
            actor:SetAttribute("RoundTeamRelaysActivated", activations + 1)
            if shared > 0 then
                local previous = math.max(0, math.floor(tonumber(
                    actor:GetAttribute("RoundTeamDashShared")) or 0))
                actor:SetAttribute("RoundTeamDashShared", previous + shared)
            end
            -- The operator sees the cooperative outcome, not two
            -- competing toast messages inside the 180ms HUD throttle.
            -- Their own DASH button separately shows the real reserve.
            arenaMechanicFeedbackEvent:FireClient(actor, {
                variantId = currentArenaVariant,
                roundNumber = hazardRoundNumber,
                occurredAt = workspace:GetServerTimeNow(),
                relay = true,
                mechanicName = shared > 0 and "TEAM DASH SHARED"
                    or (actorKind == "reserve"
                        and "DASH RESERVE" or "DASH RECHARGED"),
                overdrive = false,
            })
            GameAnalytics.custom(actor, "TeamDashRelayUsed", 1,
                "Arena:" .. tostring(currentArenaVariant),
                "Station:" .. tostring(station),
                shared > 0 and "Team:Helped" or "Team:Solo")
        end,
        -- NPCs help only REAL humans at a physical relay. Do not
        -- attribute bot activations to a fabricated Player or count
        -- them as human-to-human cooperation.
        OnTeamDashBotUsed = function(botModel, station, helped)
            if not roundActive or not botModel or not botModel.Parent
                or botModel:GetAttribute("AISurvivor") ~= true then return end
            for _, benefit in ipairs(helped) do
                local target = benefit.player
                if target and target.Parent == Players
                    and not eliminated[target.UserId] then
                    local received = math.max(0, math.floor(tonumber(
                        target:GetAttribute("RoundTeamDashReceived")) or 0))
                    target:SetAttribute("RoundTeamDashReceived", received + 1)
                    local botHelp = math.max(0, math.floor(tonumber(
                        target:GetAttribute("RoundBotDashReceived")) or 0))
                    target:SetAttribute("RoundBotDashReceived", botHelp + 1)
                    arenaMechanicFeedbackEvent:FireClient(target, {
                        variantId = currentArenaVariant,
                        roundNumber = hazardRoundNumber,
                        occurredAt = workspace:GetServerTimeNow(),
                        relay = true,
                        mechanicName = benefit.kind == "reserve"
                            and "ALLY DASH RESERVE" or "ALLY DASH SHARED",
                        overdrive = false,
                    })
                    GameAnalytics.custom(target, "TeamDashBotHelped", 1,
                        "Arena:" .. tostring(currentArenaVariant),
                        "Station:" .. tostring(station),
                        benefit.kind == "reserve"
                            and "Help:Reserve" or "Help:Recharge")
                end
            end
        end,
        OnDistrictTransitUsed = function(player, route, outbound)
            if player.Parent ~= Players then return end
            GameAnalytics.custom(
                player, "DistrictTransitUsed", 1,
                "Arena:" .. tostring(currentArenaVariant),
                "Route:" .. tostring(route),
                "Direction:" .. (outbound and "Outer" or "Hub")
            )
        end,
        OnDistrictSignalClaimed = function(player, reward, position, route, wave)
            if not roundActive or not player or player.Parent ~= Players
                or player:GetAttribute("DataLoaded") ~= true
                or eliminated[player.UserId]
                or tonumber(player:GetAttribute("RoundDistrictSignals")) ~= 0
            then return false end

            local humanoid = player.Character
                and player.Character:FindFirstChildOfClass("Humanoid")
            if not humanoid or humanoid.Health <= 0 then return false end
            -- The claim system already enforces active phase, physical
            -- distance, and one claim per signal window. This final
            -- independent server guard limits personal payouts to 2 coins
            -- and one signal per round, even on duplicate callbacks.
            local amount = math.clamp(
                math.floor(tonumber(reward) or 0), 0, 2)
            if amount <= 0 then return false end
            local credited = PlayerData.canMutate(player) and amount or 0
            player:SetAttribute("RoundDistrictSignals", 1)
            player:SetAttribute("RoundSignalCoins", credited)
            if credited > 0 then PlayerData.add(player, "Coins", credited) end
            chaosShardCollectedEvent:FireClient(player, {
                reward = amount,
                creditedCoins = credited,
                creditedFlowCoins = 0,
                roundNumber = roundNumber,
                total = 1,
                position = position,
                golden = false,
                flowBonus = 0,
                source = "DistrictSignal",
            })
            if credited > 0 then progressQuest(player, "coins_earned", credited) end
            GameAnalytics.economySource(
                player, credited, "DistrictSignal",
                currentArenaVariant, roundSettings.Solo
            )
            GameAnalytics.custom(
                player, "DistrictSignalClaimed", 1,
                "Arena:" .. tostring(currentArenaVariant),
                "Route:" .. tostring(route),
                "Wave:" .. tostring(wave)
            )
            return true
        end,
        OnCollected = function(player, reward, position, golden, source)
            if not roundActive or player.Parent ~= Players
                or player:GetAttribute("DataLoaded") ~= true
                or eliminated[player.UserId]
            then
                return
            end

            local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if not humanoid or humanoid.Health <= 0 then
                return
            end

            local amount = math.max(0, math.floor(tonumber(reward) or 0))
            if amount <= 0 then
                return
            end

            local writable = PlayerData.canMutate(player)
            local credited = writable and amount or 0
            local isDistrictCache = source == "DistrictCache"
            local total = math.max(0,
                math.floor(tonumber(player:GetAttribute("RoundChaosShards")) or 0))
                + (isDistrictCache and 0 or 1)
            local shardCoinTotal = math.max(0,
                math.floor(tonumber(player:GetAttribute("RoundShardCoins")) or 0))
                + (isDistrictCache and 0 or credited)
            local districtTotal = math.max(0,
                math.floor(tonumber(player:GetAttribute("RoundDistrictCaches")) or 0))
                + (isDistrictCache and 1 or 0)
            local districtCoins = math.max(0,
                math.floor(tonumber(player:GetAttribute("RoundDistrictCoins")) or 0))
                + (isDistrictCache and credited or 0)
            local flowBonus = 0
            if FlowCombo.qualifies(lastMechanicAt[player.UserId], os.clock(), flowComboClaimed[player.UserId]) then
                flowComboClaimed[player.UserId] = true
                flowBonus = FlowCombo.BonusCoins
            end

            player:SetAttribute("RoundChaosShards", total)
            player:SetAttribute("RoundShardCoins", shardCoinTotal)
            player:SetAttribute("RoundDistrictCaches", districtTotal)
            player:SetAttribute("RoundDistrictCoins", districtCoins)
            bumpMomentum(player)
            if flowBonus > 0 then
                local flowTotal = math.max(0, math.floor(tonumber(player:GetAttribute("RoundFlowCoins")) or 0)) + flowBonus
                player:SetAttribute("RoundFlowCoins", flowTotal)
            end

            local creditedFlow = writable and flowBonus or 0
            if credited + creditedFlow > 0 then
                PlayerData.add(player, "Coins", credited + creditedFlow)
                player:SetAttribute("RoundFlowCreditedCoins", creditedFlow
                    + (tonumber(player:GetAttribute("RoundFlowCreditedCoins")) or 0))
            end

            chaosShardCollectedEvent:FireClient(player, {
                reward = amount,
                creditedCoins = credited,
                creditedFlowCoins = creditedFlow,
                roundNumber = roundNumber,
                total = total,
                position = position,
                golden = golden == true,
                flowBonus = flowBonus,
                source = source == "DistrictCache" and "DistrictCache"
                    or (source == "HarborCargo" and "HarborCargo"
                        or "ChaosShard"),
            })

            -- Supply exploration must not fake shard collection progress.
            if not isDistrictCache then
                progressQuest(player, "collect_shard", 1)
            end
            if credited + creditedFlow > 0 then
                progressQuest(player, "coins_earned", credited + creditedFlow)
            end

            GameAnalytics.economySource(
                player,
                credited,
                source == "DistrictCache" and "DistrictCache"
                    or (source == "HarborCargo" and "HarborCargo"
                        or (golden == true and "GoldenChaosShard"
                            or "ChaosShard")),
                currentArenaVariant,
                roundSettings.Solo
            )
            if flowBonus > 0 then
                GameAnalytics.economySource(
                    player,
                    creditedFlow,
                    "FlowCombo",
                    currentArenaVariant,
                    roundSettings.Solo
                )
                GameAnalytics.custom(
                    player,
                    "FlowComboCompleted",
                    1,
                    "Arena:" .. tostring(currentArenaVariant),
                    "Mode:" .. GameAnalytics.modeLabel(roundSettings.Solo)
                )
            end

            GameAnalytics.custom(
                player,
                isDistrictCache and "DistrictCacheCollected"
                    or "ChaosShardCollected",
                1,
                "Arena:" .. tostring(currentArenaVariant),
                "Mode:" .. GameAnalytics.modeLabel(roundSettings.Solo),
                "Count:" .. tostring(isDistrictCache and districtTotal or total)
            )
            if not isDistrictCache then
                GameAnalytics.onboarding(
                    player,
                    6,
                    "FirstShardCollected",
                    roundSettings.Solo
                )
            end
        end,
    }

    -- Structural damage operates on existing noncolliding promenade
    -- architecture, never on the server-owned playable decks. The
    -- destruction watcher is installed before any actual hazard lands.
    local cataclysmOk, cataclysmResult = pcall(ArenaStructuralCollapse.start, ctx)
    if cataclysmOk then
        structuralImpact = cataclysmResult
    else
        warn("Arena structural cataclysm failed to start:", cataclysmResult)
    end

    -- When real Bomb/Meteor rounds run, four large player-operated
    -- emergency generators create temporary protective volumes. Both
    -- humans and simulated survivors are protected by the SAME real
    -- DisasterImpact damage path; no separate damage or client remotes.
    local shieldsOk, impactShield = pcall(ArenaSkyShieldNetwork.start, ctx)
    if shieldsOk and type(impactShield) == "function" then
        ctx.ImpactShieldMitigation = impactShield
    elseif not shieldsOk then
        warn("Emergency skyline shield network failed:", impactShield)
    end

    local arenaMechanic = nil
    local mechanicOk, mechanicResult = pcall(ArenaMechanics.start, ctx, currentArenaVariant)
    if mechanicOk then
        arenaMechanic = mechanicResult
    else
        warn("Arena mechanic failed to start:", currentArenaVariant, mechanicResult)
    end

    -- Every arena has two tangible cooperative consoles. Humans can
    -- share one emergency dash with nearby allies; solo rounds still
    -- grant their operator a real cooldown refill or reserve.
    -- The newly authored physical H-shaped Sky Spine can be made
    -- gapless for the entire round by a player reaching either of the
    -- two genuine elevated switch stations. Never alter existing decks.
    local spineOk, spineResult = pcall(SkySpineSwitchyard.start, ctx)
    if not spineOk then
        warn("Cooperative Sky Spine switchyard failed:", spineResult)
    end

    local relayOk, relayResult = pcall(TeamDashRelay.start, ctx)
    if not relayOk then
        warn("Team DASH relays failed to start:", relayResult)
    end

    local transitOk, transitResult = pcall(ArenaDistrictTransit.start, ctx)
    if not transitOk then
        warn("District transit failed to start:", transitResult)
    end

    local collectibleOk, collectibleResult = pcall(RoundCollectibles.start, ctx)
    if not collectibleOk then
        warn("Round collectibles failed to start:", collectibleResult)
    end
    local districtOk, districtResult = pcall(ArenaDistrictCaches.start, ctx)
    if not districtOk then
        warn("Arena district caches failed to start:", districtResult)
    end
    local signalOk, signalResult = pcall(DistrictSignalRush.start, ctx)
    if not signalOk then
        warn("District signal rush failed to start:", signalResult)
    end

    for _, disaster in ipairs(selected) do
        local ok, err = pcall(disaster.start, ctx)
        if not ok then
            warn("Disaster failed to start:", disaster.Id, err)
        end
    end

    -- One server sampling pass in the existing 1 Hz round loop, only
    -- during high-ground objective rounds. Never trust client claims.
    local gameplayMap = workspace:FindFirstChild("GeneratedMap")
    local gameplayArena = gameplayMap and gameplayMap:FindFirstChild("Arena")
    local masteryPlatforms = gameplayArena and gameplayArena:FindFirstChild("Platforms")
    local parkourBase = gameplayArena and gameplayArena:FindFirstChild("Base")
    if masteryPlatforms and parkourBase then
        -- Only actual landed Humanoid states trigger a geometry check.
        -- No new Heartbeat, tick loop, player remote, or touch reward.
        for _, contestant in ipairs(contestants) do
            local character = contestant.Character
            local hum = character and character:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local userId = contestant.UserId
                local memory = {chain = 0, best = 0}
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = {character}
                params.RespectCanCollide = true
                parkourStates[userId] = memory

                local function sampleGroundedLanding()
                    if not roundActive or contestant.Parent ~= Players
                        or contestant:GetAttribute("RoundEliminated") == true
                        or eliminated[userId] == true
                        or contestant.Character ~= character
                        or hum.Parent ~= character
                        or masteryPlatforms.Parent ~= gameplayArena
                        or hum.FloorMaterial == Enum.Material.Air then
                        return
                    end
                    local root = character:FindFirstChild("HumanoidRootPart")
                    if not root or not root:IsA("BasePart") then return end
                    local deck = ParkourFlow.landedDeck(
                        character, masteryPlatforms, params
                    )
                    local nextState = ParkourFlow.advance(
                        memory, deck, masteryPlatforms,
                        parkourBase.Position, currentArenaVariant,
                        os.clock(), root.Position
                    )
                    parkourStates[userId] = nextState
                    local chain = nextState.chain or 0
                    local best = nextState.best or 0
                    if contestant:GetAttribute("RoundParkourChain") ~= chain then
                        contestant:SetAttribute("RoundParkourChain", chain)
                    end
                    if contestant:GetAttribute("RoundParkourBest") ~= best then
                        contestant:SetAttribute("RoundParkourBest", best)
                    end
                end

                -- A legitimate jump must have a prior server-observed
                -- takeoff from the deck. This closes the old exploit where
                -- walking between two Parts could award parkour XP.
                -- FloorMaterial can settle before StateChanged(Landed);
                -- observe BOTH without a delayed per-player polling loop.
                table.insert(parkourConnections,
                    hum.StateChanged:Connect(function(_, state)
                        if state == Enum.HumanoidStateType.Jumping then
                            local root = character:FindFirstChild("HumanoidRootPart")
                            if roundActive and contestant.Parent == Players
                                and contestant.Character == character
                                and eliminated[userId] ~= true
                                and root and root:IsA("BasePart") then
                                ParkourFlow.takeoff(
                                    memory, masteryPlatforms, root.Position, os.clock()
                                )
                            end
                        elseif state == Enum.HumanoidStateType.Landed
                            or state == Enum.HumanoidStateType.Running
                            or state == Enum.HumanoidStateType.RunningNoPhysics then
                            sampleGroundedLanding()
                        end
                    end))
                table.insert(parkourConnections,
                    hum:GetPropertyChangedSignal("FloorMaterial"):Connect(function()
                        if hum.FloorMaterial ~= Enum.Material.Air then
                            sampleGroundedLanding()
                        end
                    end))
                -- Capture a player already standing on the first deck when
                -- READY ends. Otherwise the first real jump cannot chain.
                if hum.FloorMaterial ~= Enum.Material.Air then
                    sampleGroundedLanding()
                end
            end
        end
        table.insert(onCleanup, function()
            for _, connection in pairs(parkourConnections) do
                connection:Disconnect()
            end
        end)
    end
    local endedEarly = false
    -- After the final human is eliminated, allow a short REAL bot finale.
    -- Existing hazards, AI and spectator camera keep running; no extra loop.
    -- A monotonic deadline bounds the finale even on a busy server where
    -- task.wait(1) can resume late. Never restart it after bot deaths or
    -- a newly connected late spectator.
    local botShowdownDeadlineAt = nil
    for t = roundSettings.RoundSeconds, 1, -1 do
        overdriveActive = overdriveEligible
            and t <= overdriveStartRemaining
            and t > overdriveEndRemaining
        finalRushActive = t <= 5

        local humanSurvivorsAlive = countContestantsRemaining()
        local aiSurvivorsAlive = AISurvivorService.aliveRoundCount()
        local survivorsAlive = humanSurvivorsAlive + aiSurvivorsAlive
        -- The private Studio AI-camera review still observes the full round.
        -- In public games, a defeated player can watch a bounded REAL finale,
        -- with server-authoritative hazards and AI still active. Do not wait
        -- when everyone is dead or when the server is empty.
        local botShowdownActive = false
        local botShowdownSeconds = nil
        if humanSurvivorsAlive <= 0 and not isStudioVisualAI then
            if aiSurvivorsAlive <= 0 or #Players:GetPlayers() == 0 then
                endedEarly = true
                break
            end
            -- In solo, a real last bot standing gets a short coda
            -- rather than the whole finale. Recheck live numbers on the
            -- same tick and never rewind or extend the physical deadline.
            local now = os.clock()
            botShowdownDeadlineAt = SoloRules.botFinaleDeadline(
                botShowdownDeadlineAt, now, ctx.RoundEndsAt, t,
                roundSettings.Solo, aiSurvivorsAlive
            )
            local remaining = botShowdownDeadlineAt - now
            if remaining <= 0 then
                endedEarly = true
                break
            end
            botShowdownActive = true
            botShowdownSeconds = math.max(1, math.ceil(remaining))
        end

        if roundChallenge.Metric == "highGround" and masteryPlatforms
            and masteryPlatforms.Parent == gameplayArena then
            local sampleAt = os.clock()
            for _, contestant in ipairs(contestants) do
                if contestant.Parent == Players
                    and contestant:GetAttribute("RoundParticipant") == true
                    and contestant:GetAttribute("RoundEliminated") ~= true
                    and eliminated[contestant.UserId] ~= true then
                    local memory = groundMasteryStates[contestant.UserId] or {}
                    local nextMemory, tier = HighGroundMastery.sample(
                        contestant.Character, masteryPlatforms, memory, sampleAt
                    )
                    groundMasteryStates[contestant.UserId] = nextMemory
                    if tier then
                        local previous = math.max(0, math.floor(tonumber(
                            contestant:GetAttribute("RoundPeakTier")) or 0))
                        if tier > previous then
                            contestant:SetAttribute("RoundPeakTier", tier)
                        end
                    end
                end
            end
        end

        local title = selected[1].Name
        local hint = selected[1].Hint

        if #selected > 1 then
            title = "CHAOS FUSION: " .. tostring(fusionName)
            hint = selected[1].Name .. " + " .. selected[2].Name .. " • " .. selected[1].Hint .. " / " .. selected[2].Hint
        elseif roundSettings.Solo then
            title = "QUICK RUSH: " .. title
        end

        local disasterIds = {}
        for _, disaster in ipairs(selected) do
            table.insert(disasterIds, disaster.Id)
        end

        local roundHint = roundSettings.Solo and ("Rush bonus active • " .. hint) or hint
        if firstRoundContestant then
            roundHint = "SURVIVE UNTIL 0 • " .. hint .. " • SHARDS = BONUS"
        end
        if finalRushActive then
            roundHint = "FINAL RUSH • Pads recharge faster • " .. roundHint
        elseif overdriveActive then
            roundHint = "OVERDRIVE • Boost pads + Shard surge • " .. roundHint
        end
        if botShowdownActive then
            title = "FINAL BOT SHOWDOWN"
            roundHint = "WATCH THE LAST BOTS • FINAL RESULT SOON"
        end

        local halfX, halfZ = ArenaTargeting.activeHalfExtents(6, 42)
        local impactWaveMode = ImpactWaveDirector.forContext(
            ctx, os.clock(), halfX, halfZ
        )
        broadcast({
            phase = "round",
            roundNumber = roundNumber,
            arenaId = currentArenaVariant,
            impactWaveMode = (impactWaveMode ~= ImpactWaveDirector.SCATTER)
                and impactWaveMode or nil,
            -- Only announce the second-collapse danger after real, spaced
            -- authoritative deck warnings were successfully staged.
            doubleCollapseUnlocked = ctx.DoubleCollapseUnlocked == true,
            -- Mirrors the active server rhythm. Clients use transitions to
            -- show an actionable cue without extra polling or remotes.
            speedTempoPhase = ctx.SpeedTempoPhase,
            -- The same server simulation that drives the gravity forces
            -- also drives the player's tactical mobile transition cue.
            gravityTideStage = ctx.GravityTideStage,
            -- Replicated from the actual server-driven lava animation.
            lavaStage = ctx.LavaStage,
            -- Server-confirmed, not guessed from a client's local timer.
            blackoutStage = ctx.BlackoutStage,
            title = title,
            hint = roundHint,
            -- Never overload the authoritative round timer: live client
            -- disaster and final-rush visuals use the real remaining time.
            seconds = t,
            botShowdown = botShowdownActive,
            botShowdownSeconds = botShowdownSeconds,
            botShowdownLastStanding = botShowdownActive and aiSurvivorsAlive == 1,
            doubleChaos = #selected > 1,
            fusionName = fusionName,
            soloMode = roundSettings.Solo,
            arenaName = roundSettings.ArenaName or currentArenaVariant,
            disasterIds = disasterIds,
            survivorsAlive = survivorsAlive,
            contestantCount = #contestants + AISurvivorService.roundRosterCount(),
            aiSurvivors = aiSurvivorsAlive,
            lastSurvivorUserId = (survivorsAlive == 1 and humanSurvivorsAlive == 1) and lastSurvivorUserId() or nil,
            lastSurvivorBotSlot = (survivorsAlive == 1 and aiSurvivorsAlive == 1)
                and AISurvivorService.soleAliveRoundSlot() or nil,
            arenaMechanicName = arenaMechanic and arenaMechanic.name or nil,
            arenaMechanicHint = arenaMechanic and arenaMechanic.hint or nil,
            -- This mode is derived only AFTER the real arena mechanic
            -- starts. No rookie is told to seek a forbidden shock lane.
            -- The existing 1Hz RoundState owns a short, no-extra-UI
            -- introduction; main hazard instructions retain priority.
            arenaMechanicMode = arenaMechanic and arenaMechanic.mode or nil,
            arenaMechanicIntro = t > roundSettings.RoundSeconds - 6,
            overdrive = overdriveActive,
            overdriveSeconds = overdriveActive and math.max(1, t - overdriveEndRemaining) or 0,
            finalRush = finalRushActive,
            skyNetworkCue = SkySpineSwitchyard.roundCue(
                ctx, finalRushActive, workspace:GetServerTimeNow()),
            challengeId = roundChallenge.Id,
            challengeTitle = roundChallenge.Title,
            challengeShort = roundChallenge.Short,
            challengeMetric = roundChallenge.Metric,
            challengeTarget = roundChallenge.Target,
            challengeCoins = roundChallenge.Coins,
            challengeXP = roundChallenge.XP,
            intensity = RoundIntensity.factor(
                roundSettings.RoundSeconds - t,
                roundSettings.RoundSeconds,
                roundSettings.Solo,
                #selected > 1
            ),
        })

        -- Preserve the ordinary 1 Hz rhythm, but never sleep beyond the
        -- remaining spectator finale budget after a slow server pass.
        if botShowdownActive then
            task.wait(math.min(
                1, math.max(0.03, botShowdownDeadlineAt - os.clock())
            ))
        else
            task.wait(1)
        end
    end

    overdriveActive = false
    finalRushActive = false
    roundActive = false
    local roundElapsed = math.max(0, os.clock() - roundStartedAt)

    local cleanupFailures = RoundCleanup.execute(
        deathConnections,
        onCleanup,
        cleanup,
        function(kind, key, err)
            warn("Round cleanup failure:", kind, key, err)
        end
    )
    if cleanupFailures > 0 then
        warn("Round cleanup completed with failures:", cleanupFailures)
    end

    return eliminated, endedEarly, roundElapsed, eliminationCauses, {
        deathSeconds = deathElapsed,
        -- Capture real server-created mechanics, not just eligibility flags:
        -- a missing arena/bridge folder must be classified as Extra:No.
        dynamicActive = arenaMechanic ~= nil
            and arenaMechanic.dynamicStarted == true,
        botsStarted = math.max(0, #hazardContestants - #contestants),
    }, roundChallenge
end

while true do
    while readyPlayerCount() < Config.MinimumPlayers do
        local connected = #Players:GetPlayers()
        broadcast({
            phase = "waiting",
            title = connected >= Config.MinimumPlayers and "PREPARING PLAYER DATA" or "WAITING FOR PLAYERS",
            hint = connected >= Config.MinimumPlayers and "Syncing your progress safely" or "",
            seconds = 0,
        })
        task.wait(1)
    end

    currentVotes = {}
    ballotSerial += 1
    currentOptions = chooseVoteOptions()
    voteOpen = false
    botVoteStarted = false
    AISurvivorService.clearVotes()

    if isStudioVisualAI then
        -- Exact real map selection for Studio visual evidence only.
        -- Never overridden in an ordinary public Roblox server.
        currentArenaVariant = studioVisualArena
    elseif isStudioE2E then
        studioE2EArenaIndex += 1
        local order = ArenaVariants.Order
        currentArenaVariant = order[((studioE2EArenaIndex - 1) % #order) + 1]
    else
        currentArenaVariant = RoundVariety.arenaFromCycle(
            ArenaVariants.Order, playedArenaCycle, recentArenaVariantIds)
    end
    local arenaDefinition = ArenaVariants.get(currentArenaVariant)
    local intermissionSettings = SoloRules.resolve(Config, readyPlayerCount())

    local firstSessionVote = false
    for _, player in ipairs(Players:GetPlayers()) do
        if player:GetAttribute("DataLoaded") == true
            and roundExperience(player) <= 0
        then
            firstSessionVote = true
            break
        end
    end

    local intermissionCancelled = false
    local remainingIntermission = intermissionSettings.IntermissionSeconds
    if firstSessionVote then
        -- Give a brand-new touch player a calm four-second control-reading
        -- window before the eight-second vote opens.
        remainingIntermission = math.max(remainingIntermission, 12)
    end
    -- Freeze the advertised vote window for this ballot. A second
    -- player joining/leaving can change the eventual mode, not rewind
    -- an already visible vote or steal part of its advertised duration.
    local voteWindowSeconds = firstSessionVote
        and math.max(intermissionSettings.VoteSeconds, 8)
        or intermissionSettings.VoteSeconds

    while remainingIntermission >= 1 do
        local loadedCount = readyPlayerCount()
        if loadedCount < Config.MinimumPlayers then
            voteOpen = false
            broadcast({
                phase = "waiting",
                title = #Players:GetPlayers() >= Config.MinimumPlayers and "PREPARING PLAYER DATA" or "WAITING FOR PLAYERS",
                hint = #Players:GetPlayers() >= Config.MinimumPlayers and "Syncing your progress safely" or "",
                seconds = 0,
            })
            intermissionCancelled = true
            break
        end

        local soloMode = SoloRules.resolve(Config, loadedCount).Solo
        local options = nil
        if remainingIntermission <= voteWindowSeconds then
            voteOpen = true
            if not botVoteStarted then
                botVoteStarted = true
                AISurvivorService.beginVote(currentOptions, roundNumber + 1)
            end
            options = {}
            -- Display only player votes. AI votes remain a fallback when no
            -- human votes, but showing them here would make the visible
            -- "leading" card disagree with the human-authoritative winner.
            local voteCounts = humanVoteCounts()

            for _, d in ipairs(currentOptions) do
                table.insert(options, {
                    id = d.Id,
                    name = d.Name,
                    hint = d.Hint,
                    style = RoundVariety.playstyle(d.Id),
                    votes = voteCounts[d.Id] or 0,
                })
            end
        else
            voteOpen = false
        end

        broadcast({
            phase = "intermission",
            title = options and "VOTE FOR THE NEXT CHAOS" or (soloMode and "QUICK RUSH" or "NEXT ROUND"),
            hint = options
                and (soloMode and "YOUR VOTE DECIDES • TAP A CHAOS" or "TAP A CHAOS TO VOTE")
                or ("SURVIVE UNTIL 0 • SHARDS = BONUS • " .. (arenaDefinition and arenaDefinition.Name or "ARENA")),
            seconds = remainingIntermission,
            voteOptions = options,
            ballotSerial = ballotSerial,
            soloMode = soloMode,
            arenaName = arenaDefinition and arenaDefinition.Name or currentArenaVariant,
        })
        task.wait(1)
        remainingIntermission -= 1
    end

    voteOpen = false

    if intermissionCancelled then
        task.wait(1)
        continue
    end

    local selected = winningOption()

    local contestants, readinessDeadline = PlayerReadiness.prepareRound(Players:GetPlayers(), 4)
    local roundSettings = SoloRules.resolve(Config, #contestants)
    roundSettings.ArenaName = arenaDefinition and arenaDefinition.Name or currentArenaVariant

    local function broadcastArenaPreparation()
        broadcast({
            phase = "intermission",
            preparingArena = true,
            ballotSerial = ballotSerial,
            selectedDisasterId = selected.Id,
            title = "PREPARING THE ARENA",
            hint = "The vote is closed. Get ready to move!",
            seconds = 0,
            soloMode = roundSettings.Solo,
            arenaName = roundSettings.ArenaName,
        })
    end
    broadcastArenaPreparation()

    local arenaBuilt, arenaBuildError = pcall(
        MapBuilder.buildArena,
        Config,
        currentArenaVariant,
        ArenaVariants
    )
    if not arenaBuilt then
        warn("Arena build failed:", currentArenaVariant, arenaBuildError)

        local fallbackBuilt, fallbackError = pcall(
            MapBuilder.buildArena,
            Config,
            "Classic",
            ArenaVariants
        )

        if fallbackBuilt then
            currentArenaVariant = "Classic"
            local fallbackDefinition = ArenaVariants.get("Classic")
            roundSettings.ArenaName = fallbackDefinition and fallbackDefinition.Name or "Classic"
            broadcastArenaPreparation()
        else
            warn("Classic arena fallback failed:", fallbackError)
            broadcast({
                phase = "waiting",
                title = "ARENA RECOVERY",
                hint = "Rebuilding the arena",
                seconds = 0,
            })
            task.wait(1)
            continue
        end
    end

    PlayerReadiness.waitForRoundRoster(contestants, readinessDeadline)
    local readyContestants = {}
    local admittedCharacters = {}
    for i, p in ipairs(contestants) do
        if p.Parent == Players then
            local ok, teleported, teleportError = true, false, "avatar not ready"
            if PlayerReadiness.isRoundReady(p) then
                ok, teleported, teleportError = pcall(teleportToArena, p, i)
            end

            if ok and teleported then
                table.insert(readyContestants, p)
                admittedCharacters[p] = p.Character
                -- The real in-arena player is already a participant in
                -- READY for camera, controls and guidance, not a spectator.
                p:SetAttribute("RoundParticipant", true)
                p:SetAttribute("RoundEliminated", false)
            else
                warn("Skipping unready contestant:", p.UserId,
                    ok and teleportError or teleported)
                p:SetAttribute("RoundParticipant", false)
                p:SetAttribute("RoundEliminated", false)
            end
        end
    end
    contestants = readyContestants

    if #contestants == 0 then
        broadcast({
            phase = "waiting",
            title = "WAITING FOR READY PLAYERS",
            hint = "Preparing the next round",
            seconds = 0,
        })
        task.wait(1)
        continue
    end

    local resolvedArenaName = roundSettings.ArenaName
    roundSettings = SoloRules.resolve(Config, #contestants)
    roundSettings.ArenaName = resolvedArenaName

    local upcomingRoundNumber = roundNumber + 1

    local selectedSet = {selected}
    local contestantGames = {}
    local firstRoundBriefing = false
    for _, player in ipairs(contestants) do
        -- Forecast the round being entered without writing progress for
        -- a READY that could still cancel.
        local games = roundExperience(player) + 1
        table.insert(contestantGames, games)
        if FirstTimeExperience.isFirstRound(games) then
            firstRoundBriefing = true
        end
    end

    local allowDoubleChaos = FirstTimeExperience.allowDoubleChaos(contestantGames)
    local forceDouble = allowDoubleChaos
        and (upcomingRoundNumber % roundSettings.DoubleChaosEvery == 0)
    if allowDoubleChaos
        and (forceDouble or math.random() < roundSettings.DoubleChaosChance)
    then
        local compatible = DisasterBalance.filterCompatible(selected.Id, disasters)
        local candidates = RoundVariety.freshFusionCandidates(
            selected.Id, compatible, recentFusionPairs
        )
        -- Usually aim for contrast, but keep every fresh compatible
        -- fusion possible instead of silently removing same-style pairs.
        if math.random() < 0.75 then
            candidates = RoundVariety.variedPartners(selected.Id, candidates, lastPlayedDisasters)
        end
        if #candidates > 0 then
            table.insert(selectedSet, candidates[math.random(1, #candidates)])
        end
    end

    local fusionName = #selectedSet > 1
        and ChaosFusion.name(selectedSet[1].Id, selectedSet[2].Id)
        or nil
    local readyTitle = selectedSet[1].Name
    local readyHint = selectedSet[1].Hint
    if #selectedSet > 1 then
        readyTitle = "CHAOS FUSION: " .. tostring(fusionName)
        readyHint = selectedSet[1].Name .. " + " .. selectedSet[2].Name .. " • " .. selectedSet[1].Hint .. " / " .. selectedSet[2].Hint
    elseif roundSettings.Solo then
        readyTitle = "QUICK RUSH: " .. readyTitle
    end

    local readyDisasterIds = {}
    for _, disaster in ipairs(selectedSet) do
        table.insert(readyDisasterIds, disaster.Id)
    end

    local function stillAdmitted(p)
        if p:GetAttribute("RoundParticipant") == true
            and p:GetAttribute("ArenaSpawnClear") == true
            and PlayerReadiness.isRoundReady(p, admittedCharacters[p]) then
            return true
        end
        if p.Parent == Players and p:GetAttribute("RoundParticipant") == true then
            p:SetAttribute("RoundParticipant", false)
            p:SetAttribute("RoundEliminated", false)
            -- Stay in the lobby after rejection. A native respawn that
            -- already replaced the admitted avatar must not be repeated.
            if p.Character == admittedCharacters[p] then
                PlayerReadiness.requestRespawn(p)
            end
        end
        return false
    end

    local readyCancelled = false
    local readySeconds = roundSettings.ReadySeconds
    if firstRoundBriefing then
        readySeconds = math.max(readySeconds, 5)
    end

    for t = readySeconds, 1, -1 do
        local readyCount = 0
        for _, p in ipairs(contestants) do
            if stillAdmitted(p) then readyCount += 1 end
        end

        if readyCount == 0 then
            broadcast({
                phase = "waiting",
                title = "ROUND CANCELLED",
                hint = "No ready players remain",
                seconds = 0,
            })
            readyCancelled = true
            break
        end

        local displayTitle = readyTitle
        if readyCount == 1 and #selectedSet == 1 and not string.find(displayTitle, "QUICK RUSH:", 1, true) then
            displayTitle = "QUICK RUSH: " .. selectedSet[1].Name
        end

        -- The broadcast reconciles and spawns bots before sampling
        -- the actual alive/admitted roster, even on READY's first tick.
        broadcast({
            phase = "ready",
            roundNumber = upcomingRoundNumber,
            ballotSerial = ballotSerial,
            title = "READY: " .. displayTitle,
            hint = firstRoundBriefing
                and ("SURVIVE UNTIL 0 • " .. readyHint .. " • SHARDS = BONUS")
                or ("SURVIVE UNTIL 0 • " .. readyHint),
            seconds = t,
            doubleChaos = #selectedSet > 1,
            fusionName = fusionName,
            soloMode = readyCount == 1,
            -- This is the authoritative human roster at the ready boundary.
            -- Late joiners and unready characters are not round contestants.
            readyHumanCount = readyCount,
            arenaName = roundSettings.ArenaName,
            arenaId = currentArenaVariant,
            disasterIds = readyDisasterIds,
        })
        task.wait(1)
    end

    if readyCancelled then
        task.wait(1)
        continue
    end

    local startingContestants = {}
    for _, p in ipairs(contestants) do
        if stillAdmitted(p) then table.insert(startingContestants, p) end
    end
    contestants = startingContestants

    if #contestants == 0 then
        broadcast({
            phase = "waiting",
            title = "ROUND CANCELLED",
            hint = "No ready players remain",
            seconds = 0,
        })
        task.wait(1)
        continue
    end

    local arenaName = roundSettings.ArenaName
    roundSettings = SoloRules.resolve(Config, #contestants)
    roundSettings.ArenaName = arenaName

    markCrewRound(contestants)

    roundNumber = upcomingRoundNumber
    RoundVariety.markArenaPlayed(playedArenaCycle, currentArenaVariant, ArenaVariants.Order)
    recentArenaVariantIds = ArenaVariants.pushRecent(recentArenaVariantIds, currentArenaVariant, 2)
    recentPrimaryDisasterIds = RoundVariety.pushRecent(recentPrimaryDisasterIds, selected.Id, 2)
    lastPlayedDisasters = readyDisasterIds
    lastPlayedOptions = currentOptions

    -- Do not count a candidate fusion that never reached ROUND: players may
    -- leave during READY and cancel it. Recent pairs describe *played*
    -- combinations, not attempted intermissions.
    if #selectedSet > 1 then
        local pairKey = RoundVariety.fusionKey(selectedSet[1].Id, selectedSet[2].Id)
        recentFusionPairs = RoundVariety.pushRecent(recentFusionPairs, pairKey, 4)
    end

    for _, p in ipairs(contestants) do
        -- A READY cancellation doesn't consume a tutorial round, game
        -- played or quest tick. Progress starts on the actual roster.
        p:SetAttribute("SessionRoundsPlayed",
            (tonumber(p:GetAttribute("SessionRoundsPlayed")) or 0) + 1)
        PlayerData.add(p, "Games", 1)
        progressQuest(p, "play_round", 1)
        GameAnalytics.roundStarted(p, roundNumber, roundSettings.Solo, selected.Id, #selectedSet > 1)
    end

    -- The same server-authoritative challenge used in the live HUD MUST
    -- reach settlement. Previously runDisasterSet kept it local, so the
    -- result loop indexed nil at roundChallenge.Target and died forever.
    local eliminated, endedEarly, roundElapsed, eliminationCauses,
        balanceMetrics, roundChallenge =
        runDisasterSet(selectedSet, contestants, roundSettings)
    assert(type(roundChallenge) == "table"
        and type(roundChallenge.Target) == "number"
        and type(roundChallenge.Id) == "string",
        "Round settlement missing the played challenge")

    -- Freeze the actual result BEFORE any reward or progression handler.
    -- One player's corrupt data or failed analytics must never remove that
    -- survivor from the winning roster or falsely reduce the public count.
    local participantUserIds, survivorUserIds, survivedById =
        RoundSettlement.snapshot(
            contestants, eliminated,
            function(player) return player.Parent == Players end, alive
        )
    local survivors = #survivorUserIds
    local survivorAISlots = AISurvivorService.aliveRoundSlots()
    local aiSurvivorsAtFinish = #survivorAISlots
    local feedbackDisasterName = selectedSet[1].Name
    if #selectedSet > 1 then
        feedbackDisasterName = selectedSet[1].Name .. " + " .. selectedSet[2].Name
    end

    -- Announce the frozen result before any slow/failing reward processing.
    -- Only the authoritative server roster determines survival.
    local resultSnapshot = RoundResultState.snapshot({
        roundNumber = roundNumber,
        seconds = roundSettings.PostRoundSeconds,
        elapsedSeconds = roundElapsed,
        plannedSeconds = roundSettings.RoundSeconds,
        participantUserIds = participantUserIds,
        survivorUserIds = survivorUserIds,
        survivorAISlots = survivorAISlots,
        contestantCount = #contestants + AISurvivorService.roundRosterCount(),
        doubleChaos = #selectedSet > 1,
        fusionName = fusionName,
        soloMode = roundSettings.Solo,
        arenaName = roundSettings.ArenaName,
        arenaId = currentArenaVariant,
        disasterIds = readyDisasterIds,
    })
    broadcast(resultSnapshot)

    local winCoins = SoloRules.reward(Config.WinCoins, roundSettings.WinCoinMultiplier)
    local winXP = SoloRules.reward(Config.WinXP, roundSettings.WinXPMultiplier)
    -- One player's malformed save/progression/achievement state must not
    -- strand every other participant on a finished match. Do not retry
    -- partial mutations here: replaying could double-award Coins or Wins.
    RoundSettlement.eachPlayer(contestants, function(p)
        if p.Parent == Players then
            local survived = survivedById[p.UserId] == true
            local writableAtStart = PlayerData.canMutate(p)
            local survivalStreak, bestSessionStreak = SessionStreak.update(
                p:GetAttribute("SessionSurvivalStreak"),
                p:GetAttribute("BestSessionSurvivalStreak"),
                survived
            )

            p:SetAttribute("SessionSurvivalStreak", survivalStreak)
            p:SetAttribute("BestSessionSurvivalStreak", bestSessionStreak)

            local streakBonusCoins = SessionStreak.bonusCoins(survivalStreak)
            local fusionBonusCoins = survived and #selectedSet > 1 and ChaosFusion.bonusCoins() or 0

            local criticalSurvival = false
            if survived then
                local humanoid = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
                if humanoid and humanoid.MaxHealth > 0 then
                    criticalSurvival = SurvivalFeedback.isCriticalHealth(humanoid.Health, humanoid.MaxHealth)
                end
            end

            if writableAtStart and survived then
                PlayerData.add(p, "Coins", winCoins + streakBonusCoins + fusionBonusCoins)
                PlayerData.add(p, "XP", winXP)
                PlayerData.add(p, "Wins", 1)

                GameAnalytics.economySource(p, winCoins, "RoundSurvival", selected.Id, roundSettings.Solo)
                if streakBonusCoins > 0 then
                    GameAnalytics.economySource(p, streakBonusCoins, "SurvivalStreak", "Streak" .. tostring(survivalStreak), roundSettings.Solo)
                end
                if fusionBonusCoins > 0 then
                    GameAnalytics.economySource(
                        p,
                        fusionBonusCoins,
                        "ChaosFusionSurvival",
                        tostring(fusionName),
                        roundSettings.Solo
                    )
                end
                progressQuest(p, "survive_round", 1)
                progressQuest(p, "coins_earned", winCoins + streakBonusCoins + fusionBonusCoins)

                if #selectedSet > 1 then
                    PlayerData.add(p, "DoubleChaosSurvivals", 1)
                    progressQuest(p, "survive_double", 1)
                end
            elseif writableAtStart then
                PlayerData.add(p, "Coins", Config.ParticipationCoins)
                PlayerData.add(p, "XP", Config.ParticipationXP)
                GameAnalytics.economySource(p, Config.ParticipationCoins, "RoundParticipation", selected.Id, roundSettings.Solo)
                progressQuest(p, "coins_earned", Config.ParticipationCoins)
            end

            local masteryGain = 0
            local arenaMasteryState, disasterMasteryState, arenaRankUp
            if writableAtStart and PlayerData.canMutate(p) then
                masteryGain = Mastery.roundGain(survived)
                local arenaRaw, arenaPoints, priorArenaPoints = Mastery.add(
                    p:GetAttribute("ArenaMastery"), tostring(currentArenaVariant), masteryGain
                )
                p:SetAttribute("ArenaMastery", arenaRaw)
                arenaMasteryState = Mastery.state(arenaPoints)
                arenaRankUp = Mastery.state(priorArenaPoints).tier ~= arenaMasteryState.tier
                    and arenaMasteryState.tier or nil

                local disasterRaw = p:GetAttribute("DisasterMastery")
                local primaryPoints = 0
                for _, disaster in ipairs(selectedSet) do
                    local nextRaw, points = Mastery.add(disasterRaw, tostring(disaster.Id), masteryGain)
                    disasterRaw = nextRaw
                    if disaster.Id == selected.Id then primaryPoints = points end
                end
                p:SetAttribute("DisasterMastery", disasterRaw)
                disasterMasteryState = Mastery.state(primaryPoints)
            end

            local roundShardCount = math.max(0, math.floor(tonumber(p:GetAttribute("RoundChaosShards")) or 0))
            local roundNearMissCount = math.max(0, math.floor(tonumber(p:GetAttribute("RoundNearMisses")) or 0))
            local roundMechanicUses = math.max(0, math.floor(tonumber(p:GetAttribute("RoundMechanicUses")) or 0))
            local roundOverdriveUses = math.max(0, math.floor(tonumber(p:GetAttribute("RoundOverdriveUses")) or 0))
            local roundMomentumBest = math.max(0, math.floor(tonumber(p:GetAttribute("RoundMomentumBest")) or 0))
            local roundFlowCoins = math.max(0, math.floor(tonumber(p:GetAttribute("RoundFlowCoins")) or 0))
            local roundPeakTier = math.max(0, math.floor(tonumber(p:GetAttribute("RoundPeakTier")) or 0))
            -- Cosmetic progression is always server-verified. The only
            -- economy effect is one capped XP grant during settlement.
            local roundParkourBest = math.clamp(
                math.floor(tonumber(p:GetAttribute("RoundParkourBest")) or 0),
                0, 7
            )
            -- During a no-save session medals remain cosmetic, but the
            -- result must not claim earned persistent XP that the DataStore
            -- owner refused to commit.
            local parkourXP = writableAtStart and PlayerData.canMutate(p)
                and ParkourFlow.bonusXP(roundParkourBest) or 0
            local oldParkourRecord = math.clamp(
                math.floor(tonumber(p:GetAttribute("ParkourBestRecord")) or 0),
                0, 7
            )
            if writableAtStart and roundParkourBest > oldParkourRecord then
                -- One monotonic DataSchema v9 record across ALL five arenas.
                -- PlayerData.add refuses mutation if DataStore ownership
                -- is unavailable: never claim persistent success offline.
                PlayerData.add(
                    p, "ParkourBestRecord", roundParkourBest - oldParkourRecord
                )
            end
            if parkourXP > 0 then
                PlayerData.add(p, "XP", parkourXP)
                GameAnalytics.custom(
                    p, "PhysicalParkourMastery", roundParkourBest,
                    "Arena:" .. tostring(currentArenaVariant),
                    "Mode:" .. GameAnalytics.modeLabel(roundSettings.Solo),
                    "XP:" .. tostring(parkourXP)
                )
            end
            -- Exactly one authentic parkour quest tick per completed round,
            -- independent of coin drops, client inputs and repeated jumps.
            -- A player who earns ACE then dies still earned that skill.
            -- PlayerData.progressQuestEvent requires DataStore session
            -- ownership and advances only quests subscribed to parkour_ace.
            if writableAtStart and roundParkourBest >= ParkourFlow.AceJumps then
                progressQuest(p, "parkour_ace", 1)
            end

            local challengeProgress = RoundChallenge.progress(
                roundChallenge,
                roundShardCount,
                roundMechanicUses,
                roundNearMissCount,
                roundMomentumBest,
                roundFlowCoins,
                survived,
                roundPeakTier,
                roundParkourBest
            )
            local challengeCompleted = challengeProgress >= roundChallenge.Target
            local challengeCoins = challengeCompleted and roundChallenge.Coins or 0
            local challengeXP = challengeCompleted and roundChallenge.XP or 0

            local medals = RoundMedals.evaluate({
                firstRound = roundExperience(p) == 1,
                shards = roundShardCount,
                pads = roundMechanicUses,
                nearMisses = roundNearMissCount,
                overdriveUses = roundOverdriveUses,
                momentumBest = roundMomentumBest,
                parkourBest = roundParkourBest,
                criticalSurvival = criticalSurvival,
                teamDashShared = p:GetAttribute("RoundTeamDashShared"),
                botDashReceived = p:GetAttribute("RoundBotDashReceived"),
                eliminationCause = survived and nil or eliminationCauses[p.UserId],
                arenaMastery = arenaMasteryState,
                arenaMasteryName = roundSettings.ArenaName,
                disasterMastery = disasterMasteryState,
                disasterMasteryName = selected.Name,
            })

            if challengeCompleted and writableAtStart and PlayerData.canMutate(p) then
                PlayerData.add(p, "Coins", challengeCoins)
                PlayerData.add(p, "XP", challengeXP)
                progressQuest(p, "coins_earned", challengeCoins)
                GameAnalytics.economySource(p, challengeCoins, "RoundChallenge", roundChallenge.Id, roundSettings.Solo)
                GameAnalytics.custom(
                    p,
                    "RoundChallengeCompleted",
                    1,
                    "Challenge:" .. roundChallenge.Id,
                    "Arena:" .. tostring(currentArenaVariant),
                    "Mode:" .. GameAnalytics.modeLabel(roundSettings.Solo)
                )
            end

            GameAnalytics.roundCompleted(
                p,
                survived,
                roundSettings.Solo,
                selected.Id,
                #selectedSet > 1,
                roundElapsed
            )
            -- Two end-of-round samples, no new Heartbeat/polling or remote.
            -- Lifetime is recorded on Humanoid.Died, rather than treating
            -- the entire round as survived by someone eliminated at 4s.
            local lifeSeconds = GameAnalytics.roundAliveSeconds(
                roundElapsed, balanceMetrics.deathSeconds[p.UserId], survived
            )
            GameAnalytics.arenaRoundMetrics(p, {
                arenaId = currentArenaVariant,
                primaryId = selected.Id,
                solo = roundSettings.Solo,
                doubleChaos = #selectedSet > 1,
                dynamicActive = balanceMetrics.dynamicActive,
                survived = survived,
                aliveSeconds = math.min(roundElapsed, lifeSeconds),
            })

            if criticalSurvival then
                GameAnalytics.custom(
                    p,
                    "CriticalSurvival",
                    1,
                    "Mode:" .. GameAnalytics.modeLabel(roundSettings.Solo),
                    "Disaster:" .. tostring(selected.Id),
                    "Double:" .. tostring(#selectedSet > 1)
                )
            end

            if writableAtStart then AchievementService.evaluate(p) end
            local rewardStatus = RoundSettlement.rewardStatus(writableAtStart, PlayerData.canMutate(p))
            local reportGains = rewardStatus == "applied"

            roundFeedbackEvent:FireClient(p, {
                survived = survived,
                soleSurvivor = survived
                    and resultSnapshot.soleSurvivorUserId == p.UserId,
                roundNumber = roundNumber,
                coins = reportGains and (survived and (winCoins + streakBonusCoins + fusionBonusCoins)
                    or Config.ParticipationCoins) or 0,
                xp = reportGains and (survived and winXP or Config.ParticipationXP) or 0,
                practiceRound = rewardStatus == "practice",
                rewardsUnavailable = rewardStatus == "unverified",
                streak = survivalStreak,
                streakBonusCoins = reportGains and survived and streakBonusCoins or 0,
                fusionBonusCoins = reportGains and fusionBonusCoins or 0,
                fusionName = fusionName,
                shardCount = roundShardCount,
                shardCoins = reportGains and math.max(0, math.floor(tonumber(p:GetAttribute("RoundShardCoins")) or 0)) or 0,
                districtCacheCount = math.max(0, math.floor(tonumber(p:GetAttribute("RoundDistrictCaches")) or 0)),
                districtCoins = reportGains and math.max(0, math.floor(tonumber(p:GetAttribute("RoundDistrictCoins")) or 0)) or 0,
                districtSignalCount = math.max(0, math.floor(tonumber(p:GetAttribute("RoundDistrictSignals")) or 0)),
                signalCoins = reportGains and math.max(0, math.floor(tonumber(p:GetAttribute("RoundSignalCoins")) or 0)) or 0,
                flowCoins = reportGains and (tonumber(p:GetAttribute("RoundFlowCreditedCoins")) or 0) or 0,
                nearMissCount = roundNearMissCount,
                mechanicUses = roundMechanicUses,
                challengeId = roundChallenge.Id,
                challengeTitle = roundChallenge.Title,
                challengeProgress = challengeProgress,
                challengeTarget = roundChallenge.Target,
                challengeCompleted = challengeCompleted,
                challengeCoins = reportGains and challengeCoins or 0,
                challengeXP = reportGains and challengeXP or 0,
                medals = medals,
                -- Visible, truthful cooperation receipt; these counts do
                -- not add Coins or XP beyond the existing payouts.
                teamDashShared = math.max(0, math.floor(tonumber(
                    p:GetAttribute("RoundTeamDashShared")) or 0)),
                blastHPSaved = math.max(0, math.floor(tonumber(
                    p:GetAttribute("RoundBlastHPSaved")) or 0)),
                corridorHPSaved = math.max(0, math.floor(tonumber(
                    p:GetAttribute("RoundCorridorHPSaved")) or 0)),
                botDashReceived = math.max(0, math.floor(tonumber(
                    p:GetAttribute("RoundBotDashReceived")) or 0)),
                parkourBest = roundParkourBest,
                parkourXP = reportGains and parkourXP or 0,
                momentumBest = roundMomentumBest,
                bestSessionStreak = bestSessionStreak,
                crewRounds = math.max(
                    0,
                    math.floor(tonumber(p:GetAttribute("SessionCrewRounds")) or 0)
                ),
                arenaName = roundSettings.ArenaName,
                arenaId = currentArenaVariant,
                disasterName = feedbackDisasterName,
                disasterIds = (function()
                    local ids = {}
                    for _, disaster in ipairs(selectedSet) do
                        table.insert(ids, disaster.Id)
                    end
                    return ids
                end)(),
                doubleChaos = #selectedSet > 1,
                soloMode = roundSettings.Solo,
                plannedSeconds = resultSnapshot.plannedSeconds,
                elapsedSeconds = ResultPresentation.playedSeconds(
                    survived, roundElapsed, balanceMetrics.deathSeconds[p.UserId]),
                criticalSurvival = criticalSurvival,
                eliminationCause = ResultPresentation.feedbackEliminationCause(
                    survived,
                    eliminationCauses[p.UserId]
                ),
                arenaMastery = reportGains and arenaMasteryState or nil,
                arenaMasteryName = roundSettings.ArenaName,
                arenaRankUp = reportGains and arenaRankUp or nil,
                disasterMastery = reportGains and disasterMasteryState or nil,
                disasterMasteryName = selected.Name,
                masteryGain = reportGains and masteryGain or 0,
            })
        end
    end, function(p, err)
        warn("Round settlement player failure:", p and p.UserId, err)
        -- A partial payment must NEVER be retried automatically: doing so
        -- could duplicate earlier Coins/Wins. But the player should still
        -- receive an honest win/loss result rather than an endless
        -- "rewards syncing" placeholder.
        if p and p.Parent == Players then
            pcall(function()
                roundFeedbackEvent:FireClient(p, {
                    roundNumber = roundNumber,
                    survived = survivedById[p.UserId] == true,
                    soleSurvivor = resultSnapshot.soleSurvivorUserId == p.UserId,
                    rewardsUnavailable = true,
                    plannedSeconds = resultSnapshot.plannedSeconds,
                    elapsedSeconds = ResultPresentation.playedSeconds(
                        survivedById[p.UserId] == true, roundElapsed,
                        balanceMetrics.deathSeconds[p.UserId]),
                    eliminationCause = ResultPresentation.feedbackEliminationCause(
                        survivedById[p.UserId] == true, eliminationCauses[p.UserId]),
                    arenaId = currentArenaVariant,
                    arenaName = roundSettings.ArenaName,
                    disasterIds = readyDisasterIds,
                    doubleChaos = #selectedSet > 1,
                    fusionName = fusionName,
                    soloMode = roundSettings.Solo,
                })
            end)
        end
    end)

    -- One AI aggregate per server round: attribute to a single connected
    -- human only because AnalyticsService requires a Player. Never emit
    -- an artificial per-bot user record or duplicate for each human.
    if balanceMetrics.botsStarted > 0 then
        for _, participant in ipairs(contestants) do
            if participant.Parent == Players then
                GameAnalytics.arenaBotMetrics(participant, {
                    arenaId = currentArenaVariant,
                    solo = roundSettings.Solo,
                    botsStarted = balanceMetrics.botsStarted,
                    botsSurvived = aiSurvivorsAtFinish,
                    endedEarly = endedEarly,
                })
                break
            end
        end
    end

    -- Keep the full results window after receipts have been processed.
    -- The provisional winner announcement has already been visible.
    for t = roundSettings.PostRoundSeconds, 1, -1 do
        broadcast(RoundResultState.atSecond(resultSnapshot, t))
        task.wait(1)
    end

    -- Allocate distinct, collision-checked arrival positions before the
    -- next arena swaps in. Previously every survivor was pivoted onto the
    -- same 8x8 native SpawnLocation and avatars could overlap on return.
    local lobby = workspace:FindFirstChild("GeneratedMap")
    lobby = lobby and lobby:FindFirstChild("Lobby")
    local formationOk, formation = pcall(
        LobbyReturnFormation.positions,
        lobby and lobby:FindFirstChild("LobbySpawn"),
        lobby and lobby:FindFirstChild("Floor"),
        lobby and lobby:FindFirstChild("Decor"),
        #contestants
    )
    if not formationOk then
        warn("Lobby return formation failed:", formation)
    end
    local returnPositions = formationOk and formation or {}

    for index, p in ipairs(contestants) do
        if p.Parent == Players then
            local wasEliminated = p:GetAttribute("RoundEliminated") == true
            p:SetAttribute("RoundParticipant", false)
            p:SetAttribute("RoundEliminated", false)
            -- Eliminated players who already respawned remain in the lobby.
            -- Handle every survivor independently: one missing character,
            -- collision-checked slot or failed PivotTo must never terminate
            -- the global round loop and strand all remaining players.
            if not wasEliminated then
                local returnedOk, returned = pcall(
                    returnSurvivorToLobby, p, returnPositions[index]
                )
                if not returnedOk or not returned then
                    warn(
                        "Survivor lobby return failed; respawning:",
                        p.UserId,
                        returnedOk and "no safe character/slot" or tostring(returned)
                    )
                    if p.Parent == Players then
                        -- A native respawn may yield. Keep other
                        -- survivors and the next ballot independent.
                        PlayerReadiness.requestRespawn(p)
                    end
                end
            end
        end
    end
end