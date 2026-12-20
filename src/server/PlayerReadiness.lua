local Players = game:GetService("Players")

local PlayerReadiness = {}

function PlayerReadiness.waitForDataLoaded(player)
    while player.Parent == Players and player:GetAttribute("DataLoaded") ~= true do
        task.wait(0.05)
    end

    return player.Parent == Players and player:GetAttribute("DataLoaded") == true
end

-- An engine character load can yield. Keep it out of the round loop and
-- never schedule a second forced load while the first one is in flight.
local loading = setmetatable({}, {__mode = "k"})

function PlayerReadiness.requestRespawn(player)
    if player.Parent ~= Players or loading[player] then return false end
    local previousCharacter = player.Character
    loading[player] = true
    task.spawn(function()
        if player.Parent == Players and player.Character == previousCharacter
            and player:GetAttribute("RoundParticipant") ~= true then
            local ok, err = pcall(player.LoadCharacter, player)
            if not ok then warn("Lobby avatar recovery failed:", player.UserId, err) end
        end
        loading[player] = nil
    end)
    return true
end

function PlayerReadiness.isRoundReady(player, expectedCharacter)
    if player.Parent ~= Players or loading[player]
        or player:GetAttribute("DataLoaded") ~= true then return false end
    local character = player.Character
    if not character or (expectedCharacter and character ~= expectedCharacter)
        or not character:IsDescendantOf(workspace) then return false end
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    return humanoid ~= nil and humanoid.Health > 0
        and root ~= nil and root:IsA("BasePart")
end

function PlayerReadiness.prepareRound(players, seconds)
    local budget = math.max(0, tonumber(seconds) or 4)
    local deadline = os.clock() + budget
    local roster = {}
    for _, player in ipairs(players) do
        if player.Parent == Players and player:GetAttribute("DataLoaded") == true then
            table.insert(roster, player)
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if not character or (humanoid and humanoid.Health <= 0) then
                PlayerReadiness.requestRespawn(player)
            end
        end
    end
    return roster, deadline
end

function PlayerReadiness.waitForRoundRoster(roster, deadline)
    while os.clock() < deadline do
        local pending = false
        for _, player in ipairs(roster) do
            if player.Parent == Players
                and player:GetAttribute("DataLoaded") == true
                and not PlayerReadiness.isRoundReady(player) then
                pending = true
                break
            end
        end
        if not pending then break end
        task.wait(math.min(0.05, math.max(0, deadline - os.clock())))
    end
end

return PlayerReadiness
