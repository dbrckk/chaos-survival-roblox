--!strict
local Lest = require("@lest")
local describe, it, expect = Lest.describe, Lest.it, Lest.expect

local MovementAssistRules = require("../../src/shared/MovementAssistRules")

describe("Movement assist rules", function()
    it("allows a short coyote jump after leaving the floor", function()
        expect(MovementAssistRules.canCoyoteJump(
            false,
            0.05,
            Enum.HumanoidStateType.Freefall,
            true
        )).toBe(true)

        expect(MovementAssistRules.canCoyoteJump(
            false,
            0.15,
            Enum.HumanoidStateType.Freefall,
            true
        )).toBe(false)
    end)

    it("does not turn a normal jump into a double jump", function()
        expect(MovementAssistRules.canCoyoteJump(
            false, 0.04, Enum.HumanoidStateType.Jumping, true
        )).toBe(false)
        -- Jumping may already have transitioned to Freefall inside
        -- the coyote window: the first jump must consume its allowance.
        expect(MovementAssistRules.canCoyoteJump(
            false, 0.04, Enum.HumanoidStateType.Freefall, true, true
        )).toBe(false)
        expect(MovementAssistRules.canCoyoteJump(
            false, 0.04, Enum.HumanoidStateType.Freefall, true, false
        )).toBe(true)
    end)

    it("never adds a second jump while already grounded", function()
        expect(MovementAssistRules.canCoyoteJump(
            true,
            0,
            Enum.HumanoidStateType.Running,
            true
        )).toBe(false)
    end)

    it("respects disabled or blocked jump states", function()
        expect(MovementAssistRules.canCoyoteJump(
            false,
            0.04,
            Enum.HumanoidStateType.Seated,
            true
        )).toBe(false)

        expect(MovementAssistRules.canCoyoteJump(
            false,
            0.04,
            Enum.HumanoidStateType.Freefall,
            false
        )).toBe(false)
    end)

    it("respects the active Roblox jump mode and Freeze Pulse disable", function()
        local enabled = MovementAssistRules.jumpEnabled
        expect(enabled(100, true, 50, 0, true)).toBe(true)
        expect(enabled(100, false, 0, 7.2, true)).toBe(true)
        -- The inactive control can remain at its previous nonzero default.
        expect(enabled(100, true, 0, 7.2, true)).toBe(false)
        expect(enabled(100, false, 50, 0, true)).toBe(false)
        expect(enabled(100, true, 50, 7.2, false)).toBe(false)
        expect(enabled(0, true, 50, 7.2, true)).toBe(false)
        expect(enabled(100, true, math.huge, 7.2, true)).toBe(false)
        expect(enabled(100, false, 50, 0 / 0, true)).toBe(false)
    end)

    it("keeps the buffered jump window short and deterministic", function()
        local expires = MovementAssistRules.bufferUntil(10)
        expect(math.abs(expires - 10.12) < 0.001).toBe(true)
        expect(MovementAssistRules.bufferActive(10.08, expires)).toBe(true)
        expect(MovementAssistRules.bufferActive(10.13, expires)).toBe(false)
    end)
    it("delivers one buffered jump only after grounded R15 contact, regardless of signal order", function()
        local eligible = MovementAssistRules.canDispatchBufferedJump
        local landed = Enum.HumanoidStateType.Landed
        local running = Enum.HumanoidStateType.Running
        local oldJump = Enum.HumanoidStateType.Jumping
        local freefall = Enum.HumanoidStateType.Freefall
        local expiry = MovementAssistRules.bufferUntil(40)
        expect(eligible(40.08, expiry, true, landed, true)).toBe(true)
        expect(eligible(40.08, expiry, true, running, true)).toBe(true)
        expect(eligible(
            40.08, expiry, true, Enum.HumanoidStateType.RunningNoPhysics, true
        )).toBe(true)

        -- Roblox can replicate FloorMaterial first, then StateChanged.
        -- Never jump while the old Freefall / Jumping state persists.
        expect(eligible(40.04, expiry, true, freefall, true)).toBe(false)
        expect(eligible(40.04, expiry, true, oldJump, true)).toBe(false)
        expect(eligible(40.04, expiry, false, landed, true)).toBe(false)
        expect(eligible(40.04, expiry, true, landed, false)).toBe(false)
        expect(eligible(40.04, expiry, true,
            Enum.HumanoidStateType.Seated, true)).toBe(false)
        expect(eligible(40.14, expiry, true, landed, true)).toBe(false)
        expect(eligible(40.08, -math.huge, true, landed, true)).toBe(false)
        -- A single consumed buffer cannot be replayed by a subsequent
        -- FloorMaterial / Running event for the same landing.
        expect(eligible(40.09, -math.huge, true, running, true)).toBe(false)
    end)

    it("preserves exact coyote limits and never jumps after Freeze disables it", function()
        local allowed = MovementAssistRules.canCoyoteJump
        local freefall = Enum.HumanoidStateType.Freefall
        expect(allowed(false, 0.10, freefall, true, false)).toBe(true)
        expect(allowed(false, 0.1001, freefall, true, false)).toBe(false)
        expect(allowed(false, 0.07, freefall, false, false)).toBe(false)
        expect(allowed(false, 0.07, freefall, true, true)).toBe(false)
    end)

    it("never marks a real sweep lane safe during the server's warned or active phase", function()
        local Rules = require("../../src/shared/JumpLandingPreviewRules")
        local folder = Instance.new("Folder")
        folder.Name = "LandingWarningRegression"
        folder.Parent = workspace
        local deck = Instance.new("Part")
        deck.Name = "Platform12"
        deck.Size = Vector3.new(12, 2, 12)
        deck.Anchored = true
        deck.CFrame = CFrame.new(0, 0, 0)
        deck.Parent = folder
        local sweep = Instance.new("Part")
        sweep.Name = "GridSweepBand1"
        sweep.Size = Vector3.new(7.8, 0.10, 64)
        sweep.Anchored = true
        sweep.CanCollide = false
        sweep.CFrame = CFrame.new(0, 0.29, 0)
        sweep:SetAttribute("GridSweepPhase", "Warning")
        sweep.Parent = folder

        local imminentRoot = Vector3.new(0, 2.9, 0)
        expect(Rules.surfaceStatus(deck)).toBe("Safe")
        expect(Rules.hazardAt(imminentRoot, deck, {sweep})).toBe(true)
        sweep:SetAttribute("GridSweepPhase", "Pulse")
        expect(Rules.hazardAt(imminentRoot, deck, {sweep})).toBe(true)
        sweep:SetAttribute("GridSweepPhase", "Idle")
        expect(Rules.hazardAt(imminentRoot, deck, {sweep})).toBe(false)
        -- Elevated collision decks escape these genuinely FLOOR-only bands.
        sweep:SetAttribute("GridSweepPhase", "Warning")
        expect(Rules.hazardAt(Vector3.new(0, 10, 0), deck, {sweep}))
            .toBe(false)
        expect(Rules.hazardAt(Vector3.new(13, 2.9, 0), deck, {sweep}))
            .toBe(false)
        expect(Rules.hazardAt(nil, deck, {sweep})).toBe(false)
        expect(Rules.hazardAt(imminentRoot, deck, nil)).toBe(false)

        -- Harbor uses rotated real service corridors rather than all
        -- global X/Z space. Verify the exact CFrame footprint.
        local harbor = Instance.new("Part")
        harbor.Name = "HarborSweepLane1"
        harbor.Size = Vector3.new(7.5, 0.1, 68)
        harbor.CFrame = CFrame.new(25, 0.29, 18)
            * CFrame.Angles(0, math.rad(35), 0)
        harbor:SetAttribute("HarborSweepPhase", "Warning")
        harbor.Parent = folder
        local center = harbor.CFrame:PointToWorldSpace(Vector3.new(0, 2.6, 0))
        local flank = harbor.CFrame:PointToWorldSpace(Vector3.new(12, 2.6, 0))
        expect(Rules.hazardAt(center, deck, {harbor})).toBe(true)
        expect(Rules.hazardAt(flank, deck, {harbor})).toBe(false)
        expect(Rules.hazardAt(center, deck, {sweep, harbor})).toBe(true)
        harbor:SetAttribute("HarborSweepPhase", "Idle")
        expect(Rules.hazardAt(center, deck, {harbor})).toBe(false)
        folder:Destroy()
    end)

    it("warns only at the real physical Tower shutter footprint, never the whole bridge", function()
        local Rules = require("../../src/shared/JumpLandingPreviewRules")
        local folder = Instance.new("Folder")
        folder.Name = "LandingShutterRegression"
        folder.Parent = workspace
        local bridge = Instance.new("Part")
        bridge.Name = "Skybridge18"
        bridge.Size = Vector3.new(49, 1, 4.5)
        bridge.Parent = folder
        local other = Instance.new("Part")
        other.Name = "Skybridge19"
        other.Parent = folder
        local shutter = Instance.new("Part")
        shutter.Name = "BridgeShutterSkybridge18"
        shutter.Size = Vector3.new(0.85, 2.05, 4.38)
        shutter.CFrame = CFrame.new(0, 1.6, 0)
        shutter:SetAttribute("BridgeShutter", true)
        shutter:SetAttribute("BridgeName", "Skybridge18")
        shutter:SetAttribute("ShutterPhase", "Warning")
        shutter.Parent = folder

        expect(Rules.hazardAt(Vector3.new(0, 2.9, 0), bridge, {shutter}))
            .toBe(true)
        expect(Rules.hazardAt(Vector3.new(9, 2.9, 0), bridge, {shutter}))
            .toBe(false)
        expect(Rules.hazardAt(Vector3.new(0, 2.9, 0), other, {shutter}))
            .toBe(false)
        shutter:SetAttribute("ShutterPhase", "Raising")
        expect(Rules.hazardAt(Vector3.new(0, 2.9, 0), bridge, {shutter}))
            .toBe(true)
        shutter:SetAttribute("ShutterPhase", "Raised")
        expect(Rules.hazardAt(Vector3.new(0, 2.9, 0), bridge, {shutter}))
            .toBe(true)
        shutter:SetAttribute("ShutterPhase", "Idle")
        expect(Rules.hazardAt(Vector3.new(0, 2.9, 0), bridge, {shutter}))
            .toBe(false)
        shutter:SetAttribute("ShutterPhase", "Warning")
        shutter:SetAttribute("BridgeName", "Skybridge99")
        expect(Rules.hazardAt(Vector3.new(0, 2.9, 0), bridge, {shutter}))
            .toBe(false)
        folder:Destroy()
    end)

    it("shows landing danger only inside live meteor or bomb blast spheres", function()
        local Rules = require("../../src/shared/JumpLandingPreviewRules")
        local deck = Instance.new("Part")
        deck.Name = "Platform17"
        deck.Size = Vector3.new(12, 2, 12)
        deck.Anchored = true
        deck.Parent = workspace
        local marker = Instance.new("Part")
        marker.Name = "MeteorWarning"
        marker.Anchored = true
        marker.CanCollide = false
        marker.CanQuery = false
        marker.Size = Vector3.new(5.5, 0.15, 5.5)
        marker.Position = Vector3.new(20, 2, 0)
        marker.Parent = workspace

        local blastCenter = marker.Position + Vector3.new(0, 1, 0)
        -- Marker can be visible before the server has replicated complete
        -- HazardWarning metadata; never infer a made-up blast footprint.
        expect(Rules.impactWarningAt(blastCenter, marker)).toBe(false)
        marker:SetAttribute("WarningEndSize", 16)
        expect(Rules.impactWarningAt(blastCenter, marker)).toBe(false)
        marker:SetAttribute("WarningKind", "Meteor")
        expect(Rules.impactWarningAt(blastCenter, marker)).toBe(true)
        expect(Rules.hazardAt(blastCenter, deck, {marker})).toBe(true)
        expect(Rules.impactWarningAt(blastCenter + Vector3.new(7.9, 0, 0),
            marker)).toBe(true)
        expect(Rules.impactWarningAt(blastCenter + Vector3.new(8.1, 0, 0),
            marker)).toBe(false)
        -- A rooftop ABOVE the server-owned 3D damage sphere remains safe
        -- despite being inside the same visible ground-warning X/Z circle.
        expect(Rules.hazardAt(blastCenter + Vector3.new(0, 10, 0),
            deck, {marker})).toBe(false)
        expect(Rules.hazardAt(Vector3.new(-30, 3, 0),
            deck, {marker})).toBe(false)

        marker.Name = "BombWarning"
        expect(Rules.impactWarningAt(blastCenter, marker)).toBe(false)
        marker:SetAttribute("WarningKind", "Bomb")
        expect(Rules.impactWarningAt(blastCenter, marker)).toBe(true)
        marker:SetAttribute("WarningEndSize", 0 / 0)
        expect(Rules.impactWarningAt(blastCenter, marker)).toBe(false)
        marker:SetAttribute("WarningEndSize", 16)
        marker:SetAttribute("WarningKind", "Unknown")
        expect(Rules.impactWarningAt(blastCenter, marker)).toBe(false)
        marker:SetAttribute("WarningKind", "Bomb")
        marker.Parent = nil
        expect(Rules.impactWarningAt(blastCenter, marker)).toBe(false)
        expect(Rules.hazardAt(blastCenter, deck, {marker})).toBe(false)

        marker:Destroy()
        deck:Destroy()
    end)

    it("never advertises a tier-four refuge covered by live RisingLava", function()
        local JumpRouteCueRules = require("../../src/shared/JumpRouteCueRules")
        local platform = Instance.new("Part")
        platform.Name = "Platform18"
        platform.Size = Vector3.new(12, 2, 12)
        platform.Position = Vector3.new(0, 12, 0)
        platform.Anchored = true
        platform:SetAttribute("RouteTier", 4)
        platform.Parent = workspace
        local lava = Instance.new("Part")
        lava.Name = "RoundLava"
        lava.Size = Vector3.new(48, 4, 48)
        lava.Anchored = true
        lava.CanCollide = false
        lava.Position = Vector3.new(0, 2, 0)
        lava.Parent = workspace

        -- Platform top Y=13. Root Y=15.5; server lava contact occurs at
        -- root.Y-2.5 <= lava.TopY, so even exactly Y=13 is lethal.
        expect(JumpRouteCueRules.lavaOnDeck(platform, lava)).toBe(false)
        lava.Position = Vector3.new(0, 10.99, 0)
        expect(JumpRouteCueRules.lavaOnDeck(platform, lava)).toBe(false)
        lava.Position = Vector3.new(0, 11, 0)
        expect(JumpRouteCueRules.lavaOnDeck(platform, lava)).toBe(true)
        lava.Position = Vector3.new(0, 15, 0)
        expect(JumpRouteCueRules.lavaOnDeck(platform, lava)).toBe(true)
        lava.Position = Vector3.new(50, 15, 0)
        expect(JumpRouteCueRules.lavaOnDeck(platform, lava)).toBe(false)
        lava.Position = Vector3.new(0, 15, 0)
        lava.Name = "OtherPart"
        expect(JumpRouteCueRules.lavaOnDeck(platform, lava)).toBe(false)
        lava.Name = "RoundLava"
        lava.Parent = nil
        expect(JumpRouteCueRules.lavaOnDeck(platform, lava)).toBe(false)

        lava:Destroy()
        platform:Destroy()
    end)

    it("predicts only near-term descending contact and validates edges", function()
        local Rules = require("../../src/shared/JumpLandingPreviewRules")
        local freefall = Enum.HumanoidStateType.Freefall
        local eligible = Rules.eligible
        expect(eligible("round", true, false, 100, freefall, false, -14)).toBe(true)
        expect(eligible("ready", true, false, 100, freefall, false, -14)).toBe(false)
        expect(eligible("round", false, false, 100, freefall, false, -14)).toBe(false)
        expect(eligible("round", true, true, 100, freefall, false, -14)).toBe(false)
        expect(eligible("round", true, false, 0, freefall, false, -14)).toBe(false)
        expect(eligible("round", true, false, 100, freefall, true, -14)).toBe(false)
        expect(eligible("round", true, false, 100, freefall, false, 8)).toBe(false)
        expect(eligible("round", true, false, 100, freefall, false, -14)).toBe(true)

        local time = Rules.timeToSurface(-20, 196.2, 3)
        expect(time ~= nil and time > 0 and time < 0.42).toBe(true)
        expect(Rules.timeToSurface(8, 196.2, 3)).toBe(nil)
        expect(Rules.timeToSurface(-10, 0, 3)).toBe(nil)
        expect(Rules.timeToSurface(-10, 196.2, 20)).toBe(nil)
        expect(Rules.timeToSurface(-4, 20, 13)).toBe(nil)
        expect(Rules.timeToSurface(-20, 196.2, -1)).toBe(nil)
        expect(Rules.timeToSurface(0 / 0, 196.2, 3)).toBe(nil)

        local moon = Rules.effectiveGravity(196.2, true, 80, 80 * (196.2 - 55))
        expect(moon ~= nil and math.abs(moon - 55) < 0.001).toBe(true)
        expect(Rules.effectiveGravity(196.2, false, nil, nil)).toBe(196.2)
        expect(Rules.effectiveGravity(196.2, true, 80, nil)).toBe(nil)
        expect(Rules.effectiveGravity(196.2, true, 0, 100)).toBe(nil)
        expect(Rules.timeToSurface(-20, moon, 3) > time).toBe(true)
        expect(Rules.confirmContact(0.20, 0.26, nil, 22, 2, false)).toBe(nil)
        expect(Rules.confirmContact(0.20, 0.20, 0.23, 18, 0.4, true)).toBe(nil)
        expect(Rules.confirmContact(0.20, 0.20, 0.23, 18, 2, true) > 1).toBe(true)

        -- The old straight-down-only ray could not preview a valid higher
        -- destination whenever the avatar passed over empty lower ground.
        -- Near/mid/late projections accept a physically timed target but
        -- reject a distant floor or an inconsistent contact instant.
        expect(#Rules.ProbeSeconds).toBe(3)
        expect(Rules.probeMatches(0.08, 0.07)).toBe(true)
        expect(Rules.probeMatches(0.23, 0.20)).toBe(true)
        expect(Rules.probeMatches(0.36, 0.40)).toBe(true)
        expect(Rules.probeMatches(0.08, 0.35)).toBe(false)
        expect(Rules.probeMatches(0.23, 0.42)).toBe(false)
        expect(Rules.probeMatches(0.08, nil)).toBe(false)
        expect(Rules.probeMatches(0 / 0, 0.10)).toBe(false)
        expect(Rules.probeMatches(-0.1, 0.08)).toBe(false)
        expect(Rules.probeMatches(0.36, 0.50)).toBe(false)

        -- A 20 studs/s forward jump: beneath the avatar lies base ground
        -- too low to be the imminent landing, but at t=0.23 the horizontal
        -- projection reaches an elevated, valid 7-stud deck. No physics
        -- buff is necessary; the visual can now select the real target.
        local surfaceTime = Rules.timeToSurface(-10, 196.2, 6)
        expect(surfaceTime ~= nil).toBe(true)
        expect(Rules.probeMatches(0.23, surfaceTime)).toBe(true)
        expect(math.abs(20 * surfaceTime - 4.0) < 0.5).toBe(true)
        local baseTime = Rules.timeToSurface(-10, 196.2, 13)
        expect(Rules.probeMatches(0.08, baseTime)).toBe(false)
        -- Even when the lower base has the smaller timestamp error,
        -- the closer elevated platform is the first physical contact.
        local lowerError = math.abs(0.36 - baseTime)
        expect(Rules.preferContact(0.36, baseTime, nil, math.huge)).toBe(true)
        expect(Rules.preferContact(
            0.08, surfaceTime, baseTime, lowerError
        )).toBe(true)
        expect(Rules.preferContact(
            0.36, baseTime, surfaceTime, 0.12
        )).toBe(false)
        expect(Rules.preferContact(0.08, nil, nil, 0)).toBe(false)
        expect(Rules.preferContact(-1, 0.08, nil, 0)).toBe(false)

        local deck = Instance.new("Part")
        deck.Size = Vector3.new(10, 2, 10)
        deck.CFrame = CFrame.new(9, 4, -7) * CFrame.Angles(0, math.rad(35), 0)
        local middle = deck.CFrame.Position
        expect(math.abs(Rules.edgeMargin(deck, middle) - 5) < 0.001).toBe(true)
        local nearEdge = deck.CFrame:PointToWorldSpace(Vector3.new(4.6, 0, 0))
        expect(Rules.edgeMargin(deck, nearEdge) < 1.75).toBe(true)
        expect(Rules.edgeMargin(deck, nil)).toBe(nil)
        deck:Destroy()
    end)
end)

return nil
