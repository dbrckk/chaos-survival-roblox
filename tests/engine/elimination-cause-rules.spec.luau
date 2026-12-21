--!strict
local Lest = require("@lest")
local describe, it, expect = Lest.describe, Lest.it, Lest.expect

local EliminationCauseRules = require("../../src/server/EliminationCauseRules")

describe("Elimination cause rules", function()
    it("accepts only recent real hazard contacts", function()
        expect(EliminationCauseRules.recentHazardKind({
            kind = "Tornado",
            at = 10,
        }, 12, 2.25)).toBe("Tornado")

        expect(EliminationCauseRules.recentHazardKind({
            kind = "JumpShock",
            at = 10,
        }, 12.26, 2.25)).toBe(nil)

        expect(EliminationCauseRules.recentHazardKind({
            kind = "Tornado",
            at = 13,
        }, 12, 2.25)).toBe(nil)
    end)

    it("requires a real impulse before attributing a fall", function()
        local struck = {impulse = {kind = "Tornado", at = 10}}
        expect(EliminationCauseRules.resolve(struck, 12, true)).toBe("Tornado")
        expect(EliminationCauseRules.resolve(struck, 12.26, true)).toBe("Fall")
        expect(EliminationCauseRules.resolve(struck, 12, false)).toBe("Unknown")
    end)

    it("does not confuse an active map hazard with a proven death cause", function()
        expect(EliminationCauseRules.resolve({
            LowGravity = true, DisappearingPlatforms = true, ShrinkingArena = true,
        }, 12, true)).toBe("Fall")
        expect(EliminationCauseRules.resolve({
            impulse = {kind = "JumpShock", at = 11},
            fatal = {kind = "Lava", at = 11.99},
        }, 12, true)).toBe("Lava")
    end)
end)

return nil
