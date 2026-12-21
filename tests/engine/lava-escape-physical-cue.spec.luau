--!strict
-- Emergency Android coaching must refer only to genuinely live server
-- climb entries; no invented route to a high platform while lava rises.
local Lest = require("@lest")
local describe, it, expect = Lest.describe, Lest.it, Lest.expect
local Config = require("../../src/shared/Config")
local MapBuilder = require("../../src/server/MapBuilder")
local ArenaVariants = require("../../src/server/ArenaVariants")
local JumpRouteCueRules = require("../../src/shared/JumpRouteCueRules")
local LavaGuidanceRules = require("../../src/shared/LavaGuidanceRules")
local RisingLava = require("../../src/server/Disasters/RisingLava")

describe("Lava escape: find a genuine dry entry for new and veteran players", function()
    for _, id in ipairs(ArenaVariants.Order) do
        it("never advertises vanished, submerged or unreachable decks: " .. id,
            function()
                local root = MapBuilder.build(Config, id, ArenaVariants)
                local arena = root:FindFirstChild("Arena")
                local platforms = arena:FindFirstChild("Platforms")
                local base = arena:FindFirstChild("Base")
                local floor = base.Position
                    + Vector3.new(0, base.Size.Y * 0.5, 0)
                local decks = platforms:GetChildren()

                -- The full 320-stud arena still contains a genuine
                -- nearby, climbable route — not a fake goal in midair.
                local first = JumpRouteCueRules.nearestLavaClimbEntry(
                    decks, floor, nil, 106)
                expect(first ~= nil).toBe(true)
                expect(first:IsA("BasePart")).toBe(true)
                expect(first.CanCollide and first.Anchored).toBe(true)
                expect(first:GetAttribute("RouteTier")).toBe(1)
                expect(first.Parent).toBe(platforms)
                local top = first.Position.Y + first.Size.Y * 0.5
                expect(top - floor.Y >= 1.5 and top - floor.Y <= 5.2)
                    .toBe(true)

                -- A distant goal outside the strict range is never
                -- made reachable by increasing UI Billboard distance.
                expect(JumpRouteCueRules.nearestLavaClimbEntry(
                    decks, floor + Vector3.new(500, 0, 500),
                    nil, 12)).toBe(nil)

                -- Real server collapse metadata disqualifies the old
                -- takeoff immediately; the next safe one is acceptable.
                first:SetAttribute("CollapsePhase", "Warning")
                local alternate = JumpRouteCueRules.nearestLavaClimbEntry(
                    decks, floor, nil, 106)
                expect(alternate ~= first).toBe(true)
                first:SetAttribute("CollapsePhase", nil)

                local lava = Instance.new("Part")
                lava.Name = "RoundLava"
                lava.Size = Vector3.new(400, 4, 400)
                lava.Position = Vector3.new(
                    base.Position.X, top + 2, base.Position.Z)
                lava.Anchored = true
                lava.CanCollide = false
                lava.Parent = workspace
                expect(JumpRouteCueRules.lavaOnDeck(first, lava))
                    .toBe(true)
                lava:SetAttribute("Round", 12)
                expect(LavaGuidanceRules.matchesRound(lava, 12)).toBe(true)
                expect(LavaGuidanceRules.matchesRound(lava, 11)).toBe(false)
                local startTopY = lava.Position.Y + lava.Size.Y * 0.5
                local authoredTops = {}
                for _, platform in ipairs(decks) do
                    if platform:IsA("BasePart") and platform.CanCollide then
                        authoredTops[#authoredTops + 1] = platform.Position.Y + platform.Size.Y * 0.5
                    end
                end
                local final = startTopY + RisingLava.safeRiseDistance(startTopY, authoredTops, 25)
                lava:SetAttribute("FinalSurfaceY", final)
                expect(LavaGuidanceRules.aboveFinalSurface(lava, first)).toBe(false)
                local foot = Vector3.new(lava.Position.X, startTopY + 2.5, lava.Position.Z)
                expect(LavaGuidanceRules.climbMode(lava, foot)).toBe("urgent")
                expect(LavaGuidanceRules.climbMode(lava,
                    Vector3.new(foot.X, final + 8, foot.Z))).toBe(nil)
                expect(LavaGuidanceRules.climbMode(lava,
                    Vector3.new(foot.X + lava.Size.X, foot.Y, foot.Z))).toBe(nil)
                local escape = JumpRouteCueRules.nearestLavaClimbEntry(
                    decks, floor, lava, 106)
                expect(escape ~= first).toBe(true)

                lava:Destroy()
                expect(JumpRouteCueRules.nearestLavaClimbEntry(
                    decks, floor, nil, 106)).toBe(first)
                expect(JumpRouteCueRules.nearestLavaClimbEntry(
                    {}, floor, nil, 106)).toBe(nil)
                expect(JumpRouteCueRules.nearestLavaClimbEntry(
                    decks, nil, nil, 106)).toBe(nil)

                if id == "Orbital" then
                    local hazards = require("../../src/shared/JumpRouteHazards")
                    local ramp = arena.HelixCircuit.EntryRamp1
                    local rampEntry = ramp:GetAttribute("HelixStart")
                    assert(typeof(rampEntry) == "Vector3")
                    local entryLava = Instance.new("Part")
                    entryLava.Name = "RoundLava"
                    entryLava.Size = Vector3.one
                    entryLava.Position = rampEntry
                    entryLava.Anchored = true
                    entryLava.CanCollide = false
                    entryLava.Parent = workspace
                    local playerRoot = rampEntry + Vector3.new(0, 2.5, 4)
                    expect(hazards.landingPathIsSafe(playerRoot, ramp, {}, entryLava)).toBe(true)
                    expect(hazards.landingPathIsSafe(playerRoot, ramp, {}, entryLava, rampEntry)).toBe(false)
                    entryLava:Destroy()
                    expect(hazards.landingPathIsSafe(playerRoot, ramp, {}, entryLava, rampEntry)).toBe(true)
                end
                root:Destroy()
            end)
    end
end)

return nil
