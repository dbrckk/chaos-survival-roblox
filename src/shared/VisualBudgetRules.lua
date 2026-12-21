local VisualBudgetRules = {}

VisualBudgetRules.LocalFolders = {
    "ArenaCinematicDepthLocal",
    -- Up to four brief READY strokes; parented to the streamed arena.
    "ArenaReadyAccentsLocal",
    -- Eleven maximum genuinely creator-approved skyline MeshPart Models
    -- at High desktop, pressure-adaptive 2/5/7 on Android Low/Medium/High.
    -- Count every imported local MeshPart inside the SAME 440/680/900
    -- local Part census, never bypass adaptive GPU quality decisions.
    "OriginalCinematicHorizonMeshesLocal",
    -- Original moving cargo/satellite/drone MeshParts replace the old
    -- two/four neon sky-traffic bars without a new animation owner.
    -- All welded imported pieces count against same 440/680/900 census.
    -- Medium 2/1/0, High 4/2/0, touch High 3/1/0, Low zero.
    "OriginalCinematicSkyTraffic3DLocal",
    -- Four AUTHENTIC seven-piece, creator-owned open 3D bridge-truss
    -- modules replace an Orbital halo rectangle. No new owner imports.
    -- Medium at most two sectors, High three on Android / five desktop,
    -- reducing to zero under serious GPU/telemetry pressure. EVERY
    -- actual imported MeshPart counts in 440/680/900 Parts budget.
    "OriginalOrbitalHaloTrussesLocal",
    "ArenaSurfaceReliefLocal",
    -- P4 real approved CornerGuard MeshParts sculpted over server-owned
    -- mobility pads: Medium up to 2, High touch 3 / desktop 4, Low 0;
    -- severe GPU pressure 0. Their imported MeshParts MUST count in
    -- the same existing 440/680/900 local Part census as ground shells.
    "OriginalMobilityPadHardwareLocal",
    "ArenaSilhouetteBreakupLocal",
    "ArenaMidgroundMassLocal",
    -- Authentic four-way outboard Classic/Crossroads skyline replacements.
    -- Same 440/680/900 mobile Parts census; genuine mesh caps 1/2/4.
    "OriginalMidgroundSkylineLocal",
    -- Six authentic compact Orbital stations share the Android Parts census.
    -- Seven MeshParts per visible station, pressure-adaptive tier caps 1/3/6.
    "OriginalOrbitalStationsLocal",
    -- Four near-playable sector scenes are purely local and tier-capped.
    "DistrictSectorSetpiecesLocal",
    "ArenaUnderstructureLocal",
    "ArenaHeroSceneryLocal",
    "ArenaArchitecturalDetailsLocal",
    -- Tiered 2/3/4 giant native air carriers. These client-owned models
    -- must count in the same live Parts ledger as all other local visuals.
    "ArenaSkyFleetLocal",
    -- Server-authored landmark fractures emit short-lived debris and dust
    -- here. Count the fragments AND their emitters against Android limits.
    "ArenaCataclysmDebrisLocal",
    -- New 3D signal arches are client-only and must count toward the
    -- mobile visual budget instead of silently bypassing telemetry.
    "DistrictSignalArchitectureLocal",
    "ArenaSignatureLocal",
    "AerialSurveyLocal",
    "ArenaEdgeProfileLocal",
    "ArenaServicePropsLocal",
    "ArenaNavigationLanguageLocal",
    "ArenaPlatformIdentityLocal",
    -- Actual owner-approved imported deck and skybridge MeshParts are local
    -- cosmetics welded to physical routes. Count every visible MeshPart
    -- against the SAME Android frame/instance budget; never bypass census.
    "PremiumRouteMeshLocal",
    -- Authenticated original 2,976-triangle floor tiles share the exact
    -- mobile Part/GPU census instead of bypassing adaptive backpressure.
    -- Camera-tier limits: 2/8/24 local tiles, at most seven MeshParts each.
    "OriginalPremiumGroundMeshesLocal",
    -- A near-camera client kit mounts approved creator-owned 3D portal
    -- meshes over the real district doors; count all clone MeshParts.
    -- Low 1 / Medium 2 / High 4 resident MODEL maximum (not Parts).
    "OriginalDistrictGatewaysLocal",
    -- Four approved, original triangulated district facade/roofline families
    -- mounted locally by PremiumDistrictFacadeMeshKit. Count *every*
    -- imported MeshPart against Android 440/680/900 Part budgets. This
    -- fixes the actual failed Build Validation #41630960261 and ensures
    -- genuine meshes cannot silently bypass adaptive quality pressure.
    "ApprovedDistrictFacadesLocal",
    -- Exactly one authenticated, creator-owned 1,764-triangle original
    -- sidewall shell source, six MeshParts per visible district building.
    -- Existing Android 440/680/900 Parts ledger, Low 0, Medium touch 3,
    -- High touch 8; no independent GPU quota or hidden untracked models.
    "ApprovedDistrictSidewallsLocal",
    "ApprovedDistrictFoundationsLocal",
    "ApprovedDistrictRoofsLocal",
    -- Five genuine creator-approved hero skyline MeshParts replace native
    -- silhouettes and must count in the existing Android Parts budget.
    "ApprovedOriginalHeroStructuresLocal",
    -- P4: exactly one near-camera source-approved original foundation
    -- chassis on healthy Android Low. The 7 MeshParts are parented to
    -- this local folder (NOT hidden within server-owned Original3DScenery)
    -- so the existing 440/680/900-part cooperative census sees the cost.
    "ApprovedFoundationChassisLocal",
    -- Four near-player perimeter stations can replace two primitive
    -- rectangular pillars apiece with previously creator-approved, real
    -- tall steel MeshParts. All mounted clones count in 440/680/900 local
    -- Part census; severe Android VFX pressure removes them first.
    "ApprovedPerimeterButtressesLocal",
    -- Reuse the existing Approved original 7-MeshPart arena-floor tile
    -- as one station deck engraving on Low, two Medium and High touch,
    -- four PC High. This is NOT a new 3D asset, nor a new PBR atlas.
    -- The six neon/glass/navigation cues stay native. Same Parts census.
    "ApprovedPerimeterStationDeckInlaysLocal",
    -- Three authentic MeshPart mechanical housings per selected real
    -- perimeter station, counted inside 440/680/900 local Part census.
    -- Low one near station (125 studs), strictly 7 MeshParts per source
    -- or native fallback. The Low machinery group is mutually exclusive
    -- with the 21-MeshPart Low rotor group in the existing LOD sampler.
    -- Medium one station, High touch two / desktop three as before;
    -- pressure demotes and native cuboids safely restore.
    "ApprovedPerimeterMachineryLocal",
    -- Each verified original Rotor Model is SEVEN real UV/tangent MeshParts.
    -- Exactly three rotors per selected perimeter station. All twenty-one
    -- MeshParts per station are in the existing Android 440/680/900 census.
    -- Low ONE near-camera station (130 studs), Medium one station,
    -- High touch two / PC three; first graphics pressure removes Low.
    -- All 21 optional Low MeshParts share the same 440-Part census.
    -- Low turbines are suspended only while Low machinery is mounted.
    "ApprovedPerimeterRotorsLocal",
    -- Four exact existing native angled wedges per original station are
    -- masked behind two Wing plus two Cap approved 3D Model clones only
    -- after ALL FOUR match. Each source has 7 real MeshParts: up to
    -- 28 pieces/station counted inside SAME 440/680/900 Android budget.
    "ApprovedPerimeterArmorLocal",
    -- Two further creator-approved original seven-MeshPart 3D structures
    -- per selected real perimeter station: 14 MeshParts/station in SAME
    -- Android 440/680/900 Part census. Low 0 / Medium 1 / High touch 2
    -- / High desktop 3 stations, with pressure-2 native fallback.
    "ApprovedPerimeterStructuresLocal",
    -- One original four-way variant apex Model (7 genuine MeshParts)
    -- per selected authentic station; in shared 440/680/900 census.
    -- Low 0 / Medium 1 / High touch 2 / High PC 3, pressure-adaptive.
    "ApprovedPerimeterVariantApexLocal",
    -- Four source-authenticated industrial skyline towers (seven MeshParts
    -- each), controlled by existing LOD and pressure on shared Android
    -- 440/680/900 Part census. Low 0, Medium 2, High touch 3 / PC 4.
    "ApprovedExteriorTowerMeshesLocal",
    -- P4 atmospheric pillars and horizon spines are direct Workspace
    -- seven-MeshPart owners. Count ALL clones in the shared cooperative
    -- Android 440/680/900 Parts census; Low 0 / Medium 2 / High touch 3
    -- / High desktop 4, with pressure-driven rollback to native bodies.
    "ApprovedAtmosphereColumnsLocal",
    -- One authentic 7-MeshPart Towers crown torus is mounted locally only
    -- after a real 20x20 cosmetic slab is verified; count its entire
    -- geometry against the SAME adaptive Android 440/680/900 part census.
    "ApprovedAtmosphereCrownLocal",
    "ApprovedExteriorRidgesLocal",
    -- Seven genuine toroidal MeshParts replace SIXTEEN Orbital native
    -- rectangular ReactorArcs in one visual swap. Shared existing
    -- Android 440/680/900 census. Low/pressure fallback retains natives.
    "ApprovedOrbitalSignatureTorusLocal",
    -- North monument foundations, supports and equipment. Includes every
    -- local clone in the shared Android budget, up to 8/16/24 MeshParts.
    "ApprovedNorthSignatureFinishingLocal",
    -- Separate southern observation ring, 7 creator-owned 3D MeshParts
    -- replace 14 nonphysical ObservationArc primitives, under SAME
    -- shared mobile visual budget and camera-pressure gating.
    "ApprovedSouthOrbitalObservationTorusLocal",
    "ApprovedSouthTowersSkytransferLocal",
    "ApprovedSouthTowersLiftTwinsLocal",
    "ApprovedSouthTowersFinishingLocal",
    "ApprovedSouthCrossroadsExchangeLocal",
    "ApprovedSouthOrbitalFinishingLocal",
    "ApprovedSouthHarborDrydockLocal",
    "ApprovedSouthClassicObservatoryLocal",
    -- P4 audit: eight recently approved 3D cosmetic owners were absent
    -- from the shared Parts/Lights/Effects census. Every actual seven-
    -- MeshPart clone must count toward the same Android adaptive limits,
    -- including the native-rollback skyline replacements. These are
    -- DIRECT workspace folders, not embedded under existing owners.
    -- The client LOD owns visibility; the census only observes it.
    "ApprovedClassicBroadcastFinLocal",
    "ApprovedCrossroadsEntrancePortalsLocal",
    "ApprovedCrossroadsOpenGantryLocal",
    "ApprovedOrbitalReactorLandmarksLocal",
    "ApprovedPrimarySkylineLocal",
    "ApprovedSkylineDepthLocal",
    "ApprovedExteriorRetrofitsLocal",
    "ApprovedOriginalIdentitySpinesLocal",
    "ApprovedTowersMachineryLocal",
    -- One original Towers forged bridge Model (seven genuine MeshParts)
    -- replaces exactly two decorative native slabs in a nonphysical
    -- outboard monument. Existing 440/680/900 Android/PC census owns it.
    "ApprovedTowersSignatureBridgeLocal",
    -- One creator-verified Crossroads forged double-deck sculpture, seven
    -- genuine 3D MeshParts replacing four nonphysical Part/WedgeParts.
    -- Existing Android 440/680/900 visual census and GPU LOD govern it.
    "ApprovedCrossroadsSignatureInterchangeLocal",
    -- Harbor creator-authenticated gantry: seven genuinely sculpted 3D
    -- material MeshParts replace three large nonphysical primitive Parts.
    -- Existing 440/680/900 census/pressure and LOD, no extra tick.
    "ApprovedHarborSignatureGantryLocal",
    -- Classic: ONE source-authenticated seven-MeshPart dual-dish
    -- observatory replaces seven nonphysical native silhouettes.
    -- Uses existing Android 440/680/900 part budget and LOD pressure.
    "ApprovedClassicSignatureObservatoryLocal",
    -- Seven actual approved 3D MeshParts replace five source-native
    -- large Classic support Parts; budgeted alongside the twin-dish
    -- primary original art in the existing Android parts census.
    "ApprovedClassicForgedSupportsLocal",
    -- Four original corner monuments are also client MeshPart owners;
    -- they were previously absent from the persistent visual ledger.
    "ApprovedOriginalCornerMonumentsLocal",
    "ArenaAmbientPropsLocal",
    "ArenaFocalLightingLocal",
    "ArenaSurfaceDetailLocal",
    "ChaosEnvironmentDepthLocal",
    "ChaosWorldPolishLocal",
    "ArenaCinematicDisasterAtmosphereLocal",
    -- Approved owner-imported arena lobby gate: seven inert original
    -- MeshParts on one client-local Model, no lights or extra frame owner.
    "OriginalLobbyGate3DLocal",
    -- Up to four genuine original forged lobby columns; every imported
    -- MeshPart is counted in the SAME Android 440/680/900 visual ledger.
    -- Physical four pylons stay server-authoritative even when masked.
    "OriginalLobbyPylons3DLocal",
    -- Real original approved 1,696-triangle high-bridge crown; 1/1/2
    -- imported Models on Low/Medium/High respectively, counted against
    -- the SAME adaptive Android Parts budget as all other visual meshes.
    "OriginalSkySpineCrownLocal",
    -- Five new source-moderated P0 structure originals (7 MeshParts each)
    -- share the SAME Low 440 / Medium 680 / High 900 Android part census;
    -- route signals and colliders remain native, with live GPU backoff.
    "ApprovedRemainingStructureMeshesLocal",
    -- Six genuine APPROVED Harbor cargo gantries (7 MeshParts each)
    -- replace the nine obsolete native Promenade Parts per selected arch.
    -- Count all MeshParts in the existing 440/680/900 Android ledger.
    "OriginalHarborPromenadePortalsLocal",
    -- Twelve High / five Medium (zero Low) approved original Harbor
    -- cargo caissons are seven real MeshParts EACH, tier/FPS reduced.
    -- Every locally welded visual remains in the Android 440/680/900
    -- instance census. Physical platform tops remain native.
    "OriginalHarborDockCaissonsLocal",
    -- One 7-MeshPart 4,918-triangle authentic Harbor container freighter,
    -- instead of the many distant native Part/WedgePart cargo shapes.
    "OriginalHarborFreighterLocal",
    -- Four 7-MeshPart authentic Harbor container-port cranes with real
    -- Trolley/Cable/Load animation. Strict source/Android LOD caps 0/2/4.
    -- Count *all* imported parts in the SAME 440/680/900 visual ledger.
    "OriginalHarborKineticGantryLocal",
    -- Full authentic near-camera 3D maritime signal tower, replacing 14+
    -- native hero Part/WedgePart cosmetics. Only seven imported MeshParts,
    -- three follow already animated radar/cable/weight Parts; budget 0/1/1.
    "OriginalHarborHeroStationLocal",
    -- Four uniquely sculpted authentic 3D shallow-draft Harbor barges;
    -- 7 imported MeshParts per Model, 1/2/4 healthy Low/Medium/High caps.
    -- Low permits exactly one within 145 studs, and none under pressure.
    -- Count their 3D impact against existing global Parts budgets.
    "OriginalHarborMidgroundBargesLocal",
    -- Authentic 960-stud authored coast annulus: 7 real marine PBR
    -- MeshParts, always an integral world landmark on Android tiers.
    -- Never part of player physics or an untracked giant hidden slab.
    "OriginalHarborSculptedSeaLocal",
    -- Five real seven-MeshPart industrial cooling megaspires outside
    -- Tower Run playable floor. Reversible native fallback, 1/2/5
    -- Android tier caps 1/2/5 (Low 1 only without FPS pressure).
    -- Count all local source MeshParts in normal 440/680/900 census.
    -- This adds at most seven genuine MeshParts on healthy Low Android.
    "OriginalTowerCoolingSpireLocal",
    -- Seven authentic material MeshParts per approved hanging keel MODEL;
    -- 1/3/5 tiered residents included in existing 440/680/900 budget.
    "OriginalArenaKeelLocal",
    -- Approved 3,072-triangle 3D chassis over original underfloor beams;
    -- twelve High-tier residents maximum; all MeshParts count against caps.
    "OriginalUnderstructureBeamsLocal",
    "LobbyCoreOrbitLocal",
    "LobbyCrewBeaconLocal",
    "ResultConstellationLocal",
    "ChaosHazardWarningDecorLocal",
    "ChaosPremiumDisasterVfxLocal",
    "ChaosMotionDisasterVfxLocal",
    "DisappearingPlatformReadabilityLocal",
    "DisasterClimaxLocal",
    "DisasterIntroGlyphLocal",
    "DisasterIntroMotionLocal",
    "DisasterResidueLocal",
    "ImpactSetpieceLocal",
    "CharacterContactLocal",
    "LocomotionContactLocal",
    "HazardRouteReadabilityLocal",
    -- Up to four static high-ground Highlight outlines; BillboardGui
    -- labels live in PlayerGui and don't count as world Parts.
    "LavaHighGroundOutlinesLocal",
    -- Four reusable non-colliding landing-position brackets; no new
    -- render owner, light or runtime allocation on each jump.
    "JumpLandingPreviewLocal",
    "HazardWarningSignaturesLocal",
    "LobbyPersonalProgressLocal",
    "LobbyPresentationLocal",
    "LobbyShowtimeLocal",
    "PhaseDashVfxLocal",
    "FluxRelayLocal",
    "GridCircuitLocal",
    "OrbitalHelixLocal",
    "TowerSkyrailLocal",
    "LobbyProfileHologramLocal",
    "LobbyRoundRecapLocal",
    "LobbySurfaceDetailLocal",
    "LobbyTimeTrialLocal",
    "LobbyWayfindingLocal",
    "PracticePadPolishLocal",
    -- Nested within that folder on marked lobby pads; the dedicated
    -- lobby-pad collector accounts for its Parts without double-counting.
    "PracticeVectorGlyphLocal",
    "ResultSurvivorSpotlightsLocal",
    "RoundTransitionPulsesLocal",
    "RoundCelebrationPulsesLocal",
    "RookieWorldGuideLocal",
    "TornadoDebrisLocal",
    -- Persistent, non-colliding tornado warning perimeter; retain it in
    -- the existing tiered VFX budget and runtime scenery audit.
    "TornadoWindBoundaryLocal",
}

VisualBudgetRules.Budgets = {
    High = {
        Parts = 900,
        Lights = 64,
        Effects = 110,
    },
    Medium = {
        Parts = 680,
        Lights = 48,
        Effects = 82,
    },
    Low = {
        Parts = 440,
        Lights = 32,
        Effects = 56,
    },
}

function VisualBudgetRules.isLight(instance)
    return instance ~= nil and instance:IsA("Light")
end

function VisualBudgetRules.isEffect(instance)
    return instance ~= nil
        and (
            instance:IsA("ParticleEmitter")
            or instance:IsA("Trail")
            or instance:IsA("Beam")
            or instance:IsA("Highlight")
            or instance:IsA("Smoke")
            or instance:IsA("Fire")
            or instance:IsA("Sparkles")
        )
end

-- Cosmetic owner names created on a character's HumanoidRootPart. These
-- are not descendants of the workspace-wide local visual folders.
-- The AI's server-owned motion trail is deliberately not attributed here.
local rootEffectTypes = {
    ChaosMotionTrail = "Trail",
    PhaseDashRibbon = "Trail",
    ChaosReactionDodge = "Beam",
    ChaosReactionShock = "Beam",
    ChaosReactionLanding = "Beam",
}

-- Local character/bot polish, human motion, dash and hazard feedback live
-- under character rigs. Count only named client-created GPU objects, never
-- server-owned rig Parts, lights or unrelated visual effects.
local function collectCharacterPolish(model, metrics, record)
    if not model or not model:IsA("Model") then return end
    local highlight = model:FindFirstChild("ChaosCharacterPolishHighlight")
    if highlight and highlight:IsA("Highlight") then
        metrics.Effects += 1
        if record then record("CharacterPolishLocal", "Effects") end
    end
    for _, part in ipairs(model:GetChildren()) do
        if part:IsA("BasePart") then
            for _, effect in ipairs(part:GetChildren()) do
                -- FrozenArmorKit belongs to the character torso rather than
                -- a root Workspace VFX folder. Count every local crystal so
                -- auto-quality telemetry cannot silently underreport parts.
                if (part.Name == "UpperTorso" or part.Name == "Torso")
                    and effect:IsA("WedgePart")
                    and string.match(effect.Name, "^LocalFreezeArmorFacet%d+$") then
                    metrics.Parts += 1
                    if record then record("CharacterPolishLocal", "Parts") end
                end
                if effect.Name == "ChaosCharacterPolishLight"
                    and effect:IsA("PointLight") then
                    metrics.Lights += 1
                    if record then record("CharacterPolishLocal", "Lights") end
                elseif part.Name == "HumanoidRootPart" then
                    local effectType = rootEffectTypes[effect.Name]
                    if effectType and effect:IsA(effectType) then
                        -- Disabled transient Effects still own Instances
                        -- until Debris/owner cleanup; audit both states.
                        metrics.Effects += 1
                        if record then record("CharacterPolishLocal", "Effects") end
                    end
                end
            end
        end
    end
end

-- Optional cooperative checkpoint for the 45s Android diagnostics.
-- Existing synchronous callers retain identical results and no yields.
-- The caller controls scheduling; no RenderStepped or per-Part listeners.
function VisualBudgetRules.collect(root, cooperativeCheckpoint)
    local yieldAt = type(cooperativeCheckpoint) == "function"
        and cooperativeCheckpoint or nil
    local visited = 0
    local function checkpoint()
        if not yieldAt then return end
        visited += 1
        if visited >= 160 then
            visited = 0
            yieldAt()
        end
    end

    local metrics = {
        Parts = 0,
        Lights = 0,
        Effects = 0,
    }
    local auditedFolders = 0
    -- The third return is an additive owner-by-owner ledger, populated in
    -- the SAME traversal as the original totals. No second world scan and
    -- no per-render-step telemetry loop are introduced.
    local byOwner = {}
    local function record(owner, kind)
        local counts = byOwner[owner]
        if not counts then
            counts = {Parts = 0, Lights = 0, Effects = 0}
            byOwner[owner] = counts
        end
        counts[kind] += 1
    end
    local function add(owner, kind)
        metrics[kind] += 1
        record(owner, kind)
    end

    if not root then
        return metrics, auditedFolders, byOwner
    end

    local generated = root:FindFirstChild("GeneratedMap")
    local activeArena = generated and generated:FindFirstChild("Arena")
    for _, folderName in ipairs(VisualBudgetRules.LocalFolders) do
        local ownerRoot = if folderName == "ArenaReadyAccentsLocal" then activeArena else root
        local folder = ownerRoot and ownerRoot:FindFirstChild(folderName)
        if folder then
            auditedFolders += 1
            for _, descendant in ipairs(folder:GetDescendants()) do
                if descendant:IsA("BasePart") then
                    add(folderName, "Parts")
                elseif VisualBudgetRules.isLight(descendant) then
                    add(folderName, "Lights")
                elseif VisualBudgetRules.isEffect(descendant) then
                    add(folderName, "Effects")
                end
                checkpoint()
            end
        end
    end

    -- Some cosmetic effects must be parented to server-owned hazard parts
    -- for their Attachment or SurfaceLight behavior. Audit those *named*
    -- client children rather than the authoritative shell/collision parts.
    -- Restrict names, parent types and ancestry so unrelated server FX do
    -- not become falsely attributed to the local graphics budget.
    for _, hazard in ipairs(root:GetChildren()) do
        if hazard:IsA("BasePart") then
            if hazard.Name == "RoundMeteor" then
                local trail = hazard:FindFirstChild("SignatureMeteorTrail")
                if trail and trail:IsA("Trail") then
                    add("AttachedMeteorCosmetics", "Effects")
                end
                -- MeteorCoreSculptKit's locally welded facets are children
                -- of the SERVER-owned projectile, outside LocalFolders.
                -- Never count the projectile itself or its server assets.
                for _, child in ipairs(hazard:GetChildren()) do
                    if child:IsA("WedgePart")
                        and string.match(child.Name, "^LocalMeteorFacet%d+$") then
                        add("AttachedMeteorCosmetics", "Parts")
                    end
                end
            elseif hazard.Name == "RoundLava" or hazard.Name == "FreezeWarning" then
                local isLava = hazard.Name == "RoundLava"
                local lightName = "LavaGlowLocal"
                local attachmentName = isLava and "LavaHeatLocal" or "FreezeMistLocal"
                local emitterName = isLava and "LavaEmbers" or "FreezeMist"
                if isLava then
                    for _, child in ipairs(hazard:GetChildren()) do
                        if child.Name == lightName and child:IsA("SurfaceLight") then
                            add("AttachedLavaFreezeCosmetics", "Lights")
                        end
                    end
                end
                for _, child in ipairs(hazard:GetChildren()) do
                    if child.Name == attachmentName and child:IsA("Attachment") then
                        for _, effect in ipairs(child:GetChildren()) do
                            if effect.Name == emitterName
                                and effect:IsA("ParticleEmitter") then
                                add("AttachedLavaFreezeCosmetics", "Effects")
                            end
                        end
                    end
                end
            end
        end
    end

    -- Practice pad cosmetics live under server-owned lobby Parts, not as
    -- direct workspace folders. The old direct-root lookup never saw them.
    -- Count only the client-owned named bundle on a real, marked pad, not
    -- the server-owned pad itself, its light, or unrelated server effects.
    local lobby = generated and generated:FindFirstChild("Lobby")
    local activities = lobby and lobby:FindFirstChild("Activities")
    if activities then
        for _, pad in ipairs(activities:GetChildren()) do
            if pad:IsA("BasePart")
                and pad:GetAttribute("LobbyPracticePad") == true then
                local localFolder = pad:FindFirstChild("PracticePadPolishLocal")
                local localAttachment = pad:FindFirstChild("PracticeMotesAttachment")
                local hasFolder = localFolder and localFolder:IsA("Folder")
                local hasAttachment = localAttachment
                    and localAttachment:IsA("Attachment")
                if hasFolder or hasAttachment then
                    auditedFolders += 1
                    if hasFolder then
                        for _, descendant in ipairs(localFolder:GetDescendants()) do
                            if descendant:IsA("BasePart") then
                                add("LobbyPracticePadsLocal", "Parts")
                            elseif VisualBudgetRules.isLight(descendant) then
                                add("LobbyPracticePadsLocal", "Lights")
                            elseif VisualBudgetRules.isEffect(descendant) then
                                add("LobbyPracticePadsLocal", "Effects")
                            end
                            checkpoint()
                        end
                    end
                    if hasAttachment then
                        for _, descendant in ipairs(localAttachment:GetDescendants()) do
                            if descendant.Name == "PracticeMotes"
                                and descendant:IsA("ParticleEmitter") then
                                add("LobbyPracticePadsLocal", "Effects")
                            end
                        end
                    end
                end
            end
        end
    end

    -- Arena mobility pads are server-owned BaseParts under GeneratedMap.
    -- Their locally created VFX attachment and Highlight are neither
    -- workspace-level local folders nor part of the player character.
    -- Audit *only* the named client-created effects on genuinely marked
    -- mobility pads. Do not count server-owned pad Parts or PointLights.
    local arena = generated and generated:FindFirstChild("Arena")
    local mechanics = arena and arena:FindFirstChild("Mechanics")
    if mechanics then
        for _, pad in ipairs(mechanics:GetChildren()) do
            if pad:IsA("BasePart")
                and pad:GetAttribute("ArenaMobilityPad") == true then
                local attachment = pad:FindFirstChild("LocalMobilityVfx")
                local highlight = pad:FindFirstChild("MobilityPadHighlightLocal")
                local emitter = attachment and attachment:IsA("Attachment")
                    and attachment:FindFirstChild("MobilityPulseLocal")
                local counted = false
                if emitter and emitter:IsA("ParticleEmitter") then
                    add("ArenaMobilityPadsLocal", "Effects")
                    counted = true
                end
                if highlight and highlight:IsA("Highlight") then
                    add("ArenaMobilityPadsLocal", "Effects")
                    counted = true
                end
                if counted then
                    auditedFolders += 1
                end
            end
        end
    end

    -- Player characters sit directly in workspace; solo AI contestants sit
    -- in workspace.AISurvivors. Both use the same client-only Polish owner.
    -- Only inspect these immediate model collections, not the entire map.
    for _, model in ipairs(root:GetChildren()) do
        if model:IsA("Model") then
            collectCharacterPolish(model, metrics, record)
        end
    end
    local bots = root:FindFirstChild("AISurvivors")
    if bots and bots:IsA("Folder") then
        for _, model in ipairs(bots:GetChildren()) do
            collectCharacterPolish(model, metrics, record)
        end
    end

    return metrics, auditedFolders, byOwner
end

function VisualBudgetRules.forTier(tierName)
    return VisualBudgetRules.Budgets[tierName] or VisualBudgetRules.Budgets.High
end

function VisualBudgetRules.withinBudget(tierName, metrics)
    local budget = VisualBudgetRules.forTier(tierName)
    local values = metrics or {}

    return (tonumber(values.Parts) or 0) <= budget.Parts
        and (tonumber(values.Lights) or 0) <= budget.Lights
        and (tonumber(values.Effects) or 0) <= budget.Effects
end

-- Rank existing local cosmetic owners without rewalking Workspace. A
-- 1.0 contribution means that owner alone would consume one tier's
-- allowance of Parts, Lights, or Effects. This is diagnostic only: the
-- wind boundary and hazard cues must never be auto-disabled by this score.
function VisualBudgetRules.rankOwners(tierName, byOwner, maxResults)
    local budget = VisualBudgetRules.forTier(tierName)
    if type(byOwner) ~= "table" then return {} end
    local n = tonumber(maxResults) or 5
    if n ~= n or math.abs(n) == math.huge then n = 5 end
    n = math.clamp(math.floor(n), 0, 10)
    local ranked = {}
    for name, values in pairs(byOwner) do
        if type(name) == "string" and type(values) == "table" then
            local parts = tonumber(values.Parts) or 0
            local lights = tonumber(values.Lights) or 0
            local effects = tonumber(values.Effects) or 0
            if parts >= 0 and lights >= 0 and effects >= 0
                and parts < math.huge and lights < math.huge
                and effects < math.huge then
                local score = parts / budget.Parts
                    + lights / budget.Lights + effects / budget.Effects
                if score > 0 then
                    ranked[#ranked + 1] = {
                        Name = name,
                        Parts = parts,
                        Lights = lights,
                        Effects = effects,
                        Pressure = score,
                    }
                end
            end
        end
    end
    table.sort(ranked, function(a, b)
        if a.Pressure == b.Pressure then return a.Name < b.Name end
        return a.Pressure > b.Pressure
    end)
    while #ranked > n do table.remove(ranked) end
    return ranked
end

function VisualBudgetRules.status(tierName, metrics)
    if tierName ~= "High" and tierName ~= "Medium" and tierName ~= "Low" then
        return "UNKNOWN"
    end
    return VisualBudgetRules.withinBudget(tierName, metrics) and "OK" or "OVER"
end

function VisualBudgetRules.overages(tierName, metrics)
    local budget = VisualBudgetRules.forTier(tierName)
    local values = metrics or {}
    local result = {}

    for _, key in ipairs({"Parts", "Lights", "Effects"}) do
        local count = tonumber(values[key]) or 0
        local limit = budget[key]
        if count > limit then
            result[key] = count - limit
        end
    end

    return result
end

-- Explicit staging-only stress observations. These are raw, factual
-- counters, not an Android performance certification. The caller supplies
-- the RoundState disaster IDs; physical warning instances remain authoritative.
-- No descendant traversal, raycasting or polling is created by this function.
function VisualBudgetRules.hazardSnapshot(root, disasterIds)
    local snapshot = {
        ActiveDisasters = 0,
        Warnings = 0,
        BombWarnings = 0,
        MeteorWarnings = 0,
        FreezeWarnings = 0,
        JumpWarnings = 0,
        LiveMeteors = 0,
        LiveTornadoes = 0,
        LiveLava = 0,
    }
    if type(disasterIds) == "table" then
        local seen = {}
        for _, id in ipairs(disasterIds) do
            if type(id) == "string" and not seen[id] and id ~= "" then
                seen[id] = true
                snapshot.ActiveDisasters += 1
            end
        end
    end
    if typeof(root) ~= "Instance" then return snapshot end
    for _, child in ipairs(root:GetChildren()) do
        if child:IsA("BasePart") then
            local name = child.Name
            if name == "BombWarning" then
                snapshot.BombWarnings += 1
                snapshot.Warnings += 1
            elseif name == "MeteorWarning" then
                snapshot.MeteorWarnings += 1
                snapshot.Warnings += 1
            elseif name == "FreezeWarning" then
                snapshot.FreezeWarnings += 1
                snapshot.Warnings += 1
            elseif name == "JumpShockWarning" then
                snapshot.JumpWarnings += 1
                snapshot.Warnings += 1
            elseif name == "RoundMeteor" then
                snapshot.LiveMeteors += 1
            elseif name == "RoundLava" then
                snapshot.LiveLava += 1
            end
        elseif child:IsA("Model") and child.Name == "RoundTornado" then
            snapshot.LiveTornadoes += 1
        end
    end
    return snapshot
end

return VisualBudgetRules
