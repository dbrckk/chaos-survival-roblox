-- Local-only handoff from the existing velocity sampler to the sole
-- ground-contact renderer. No remote or additional render-step owner.
local contact = Instance.new("BindableEvent")

return {
    event = contact.Event,
    emit = function(character, root, fallSpeed, roundNumber, timestamp)
        contact:Fire(character, root, fallSpeed, roundNumber, timestamp)
    end,
}
