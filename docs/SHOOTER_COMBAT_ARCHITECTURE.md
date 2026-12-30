# Chaos Survival — Shooter Combat Architecture (RFC)

**Product direction:** an eight-participant Roblox shooter, not merely a disaster-dodging obstacle game. The existing disasters and five arenas become dynamic combat modifiers, not replacements for gunplay. This RFC is a design/implementation contract; no weapon system is claimed to be live yet.

## Repository reality and compatibility
The current README, server disasters, parkour, bots, voting and HUD focus on survival and movement. A shooter conversion must be incremental, with no silent changes to existing reward or elimination semantics. Preserve the existing eight-participant autofill and server-owned round state. Ship combat behind an explicit server-owned feature flag until verified in Roblox Studio.

## Module boundaries (target)
- `src/shared/CombatConfig.lua`: frozen weapon definitions, ammo, recoil envelopes, fire cadence, falloff, team/friendly-fire policy, and bounded damage values.
- `src/shared/CombatProtocol.lua`: strict request/receipt schema and versioning; no client-supplied damage, victim, or hit location accepted as authoritative.
- `src/server/CombatService.lua`: weapon ownership, ammunition, reload and cooldown state, shot validation, server raycast with exclusion filtering, damage and kill attribution; round-phase and participant checks.
- `src/server/BotCombatController.lua`: bot perception, line of sight, aim error, cover choice, fire discipline, reaction delay and fair cooldowns, using the same server damage path as human players.
- `src/client/CombatController.client.lua`: input mapping (mouse, touch, controller), camera-safe reticle, firing, recoil and reload intent; client-side prediction limited to non-damaging cosmetic feedback.
- `src/client/CombatHUD.client.lua`: ammo, reload, weapon state, hit confirmation only after authoritative server receipt, mobile-friendly fire controls and accessibility.
- `src/client/CombatVFX.client.lua`: pooled muzzle flash, tracers, impacts, directional hit cues, sound budgets and low-end device quality tiers.

## Mandatory gameplay invariants
1. Exactly eight active participants maximum per round; bot slots fill vacancies using the existing autofill contract. No ninth participant or duplicate bot.
2. Server alone validates weapon, owner, alive state, round number, rate of fire, ammo, reload, origin tolerance, aim vector and hit; reject NaN/inf and stale round requests. Never trust a client-reported target or damage.
3. Per-player bounded remote frequency and sequence/replay rejection. Validate raycasts against solid map cover; no wallbang or aim assistance through occlusion. Ignore shooter character appropriately.
4. Friendly-fire behavior explicit and consistent for humans and bots. No spawn farming: short server-controlled spawn protection with visible feedback.
5. Bot aim is deliberately imperfect, obeys line of sight and fire cadence, and cannot detect opponents through walls. Matchmaking and combat never imply bots are real people in disclosures.
6. Existing hazards continue to work, with deterministic precedence for disaster deaths vs combat kills, and no duplicate XP/coins from simultaneous events.
7. Client rendering adapts to mobile pressure: cap active tracers/decals/lights, pool transient instances, disable nonessential bloom, retain readable damage cues and aim point.
8. Aim and fire affordances support touch, keyboard/mouse and gamepad; safe-area insets, left-handed layout and reduced-motion behavior are accounted for.

## Recommended first vertical slice
A single primary hitscan weapon (assault carbine) and one sidearm, limited ammunition, reload, server-validated damage, 8-slot bot combat, elimination feedback and spectator transition in one existing arena. Use existing arena geometry for cover; do not generate weapons as decorative-only props. Balance recoil, time-to-kill, range falloff and bot accuracy using real Studio sessions before expanding the arsenal.

## Visual direction
Distinct first/third-person weapon silhouettes, readable crosshair and hit feedback, physically plausible material response on metal/stone/wood, short muzzle flash and restrained impact sparks. Prioritize stable mobile frame pacing over heavy persistent lighting. Combat readability always outranks disaster spectacle.

## Delivery gates
1. Read and map current server round, damage, bot and client input contracts before implementation.
2. Implement shared protocol + server authoritative service; integrate with the current round manager rather than duplicating it.
3. Add client controls and HUD, bot combat, bounded effects and localization (FR/EN).
4. Validate Luau and Rojo, then manually verify 8 participants, touch/controller, replication latency, friendly fire, cover, stale remotes and death attribution in Studio.
5. Document actual checks and failures. Do not merge or publish publicly until a playable verified build exists. No new unit tests by default, per AGENTS.md.
