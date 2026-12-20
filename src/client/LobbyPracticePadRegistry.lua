-- Client-only registry for late-replicated lobby boost pads.
-- Watch a small named lobby subtree rather than all workspace parts:
-- attributes may replicate after DescendantAdded and must be observed.
local Registry = {}

function Registry.isCandidate(pad)
    if typeof(pad) ~= "Instance" or not pad:IsA("BasePart") then
        return false
    end
    local activities = pad.Parent
    local lobby = activities and activities.Parent
    local generated = lobby and lobby.Parent
    return activities ~= nil and activities.Name == "Activities"
        and lobby ~= nil and lobby.Name == "Lobby"
        and generated ~= nil and generated.Name == "GeneratedMap"
end

function Registry.new(onAttach, onDetach)
    assert(type(onAttach) == "function", "onAttach callback required")
    assert(type(onDetach) == "function", "onDetach callback required")
    local watchers = {}

    local function stop(pad)
        local entry = watchers[pad]
        if not entry then return false end
        watchers[pad] = nil
        entry.changed:Disconnect()
        if entry.attached then onDetach(pad) end
        return true
    end

    local function watch(pad)
        if not Registry.isCandidate(pad) or watchers[pad] then
            return false
        end

        local entry = {attached = false}
        watchers[pad] = entry
        local function sync()
            if watchers[pad] ~= entry then return end
            local shouldAttach = pad:GetAttribute("LobbyPracticePad") == true
            if shouldAttach == entry.attached then return end
            entry.attached = shouldAttach
            if shouldAttach then
                onAttach(pad)
            else
                onDetach(pad)
            end
        end

        entry.changed = pad:GetAttributeChangedSignal("LobbyPracticePad")
            :Connect(sync)
        sync() -- attributes can be present before the observation begins.
        return true
    end

    local function count()
        local n = 0
        for _ in pairs(watchers) do n += 1 end
        return n
    end

    return {watch = watch, stop = stop, count = count}
end

-- Follow named direct children. Arena parts never enter the pad registry,
-- even when an arena is rebuilt while the lobby client remains alive.
local LOBBY_PATH = {"GeneratedMap", "Lobby", "Activities"}

function Registry.observeLobby(workspaceRoot, observers)
    local function bind(parent, level)
        local alive = true
        local expected = LOBBY_PATH[level]
        local child, disconnectChild
        local watched = {}
        local function sync(instance)
            if not alive then return end
            if expected then
                if instance and instance.Name ~= expected then return end
                local nextChild = parent:FindFirstChild(expected)
                if nextChild == child then return end
                if disconnectChild then disconnectChild() end
                child = nextChild
                disconnectChild = child and bind(child, level + 1) or nil
            elseif instance then
                -- Deferred add/remove events can describe an old parent.
                if instance.Parent == parent then
                    if observers.watch(instance) then
                        watched[instance] = true
                    end
                elseif watched[instance] then
                    watched[instance] = nil
                    observers.stop(instance)
                end
            end
        end

        local added = parent.ChildAdded:Connect(sync)
        local removed = parent.ChildRemoved:Connect(sync)
        if expected then
            sync()
        else
            for _, instance in ipairs(parent:GetChildren()) do
                sync(instance)
            end
        end

        return function()
            alive = false
            added:Disconnect()
            removed:Disconnect()
            if disconnectChild then disconnectChild() end
            for pad in pairs(watched) do
                observers.stop(pad)
            end
            table.clear(watched)
        end
    end

    return bind(workspaceRoot, 1)
end

return Registry
