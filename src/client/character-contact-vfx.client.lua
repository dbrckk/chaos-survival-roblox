local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local VfxQuality = require(ReplicatedStorage.Shared.VfxQuality)
local GroundContactRules = require(ReplicatedStorage.Shared.GroundContactRules)
local LandingImprintKit = require(script.Parent.LandingImprintKit)
local LandingSurfaceResolver = require(script.Parent.LandingSurfaceResolver)
local RigRegistry = require(script.Parent.CharacterReactionRigRegistry)
local LandingContactSignal = require(script.Parent.LandingContactSignal)
local RoundSnapshotOrder = require(ReplicatedStorage.Shared.RoundSnapshotOrder)

local localPlayer = Players.LocalPlayer
local stateEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundState")
local finalRush = false
local botFolderConnection = nil
local botFolderRemovedConnection = nil
local botFolder = nil
local currentPhase = "waiting"
local lastRoundNumber = nil
local playerConnections = {}
local lastContact = setmetatable({}, {__mode = "k"})
local activePieces = setmetatable({}, {__mode = "k"})
local folder = Instance.new("Folder")
folder.Name = "CharacterContactLocal"
folder.Parent = workspace

local function countActive()
    local count = 0
    for instance in pairs(activePieces) do
        if not instance.Parent then
            activePieces[instance] = nil
        else
            count += 1
        end
    end
    return count
end

local function registerPart(part)
    activePieces[part] = true
end

local function surfaceFrame(position, normal, grain)
    local up = normal.Magnitude > 0.01 and normal.Unit or Vector3.yAxis
    local preferred = grain or Vector3.zAxis
    local guide = math.abs(up:Dot(preferred)) > 0.95
        and Vector3.xAxis or preferred
    local right = guide:Cross(up).Unit
    local back = up:Cross(right).Unit
    return CFrame.fromMatrix(position, right, up, back)
end

local function observerPosition()
    local character = localPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local camera = workspace.CurrentCamera
    local active = currentPhase == "round"
        and localPlayer:GetAttribute("RoundParticipant") == true
        and localPlayer:GetAttribute("RoundEliminated") ~= true
        and humanoid ~= nil and humanoid.Health > 0
    local followsAvatar = camera ~= nil and humanoid ~= nil
        and (camera.CameraSubject == humanoid or camera.CameraSubject == root)
    return GroundContactRules.observerPosition(
        root and root:IsA("BasePart") and root.Position or nil,
        camera and camera.CFrame.Position or nil,
        active, followsAvatar)
end

local sampleParams = RaycastParams.new()
sampleParams.FilterType = Enum.RaycastFilterType.Include
sampleParams.IgnoreWater = true
sampleParams.RespectCanCollide = true

local function sampleSurface(root, humanoid)
    local generated = workspace:FindFirstChild("GeneratedMap")
    local arena = generated and generated:FindFirstChild("Arena")
    if not arena then return nil end
    sampleParams.FilterDescendantsInstances = {arena}
    -- Probe at foot depth, not from above the head. Otherwise the
    -- underside of a passing upper deck can fake a landing on its roof.
    local length = math.clamp(humanoid.HipHeight + root.Size.Y * 0.5 + 1.0, 4.1, 8)
    local hit = workspace:Raycast(
        root.Position + Vector3.new(0, 0.10, 0),
        Vector3.new(0, -length, 0),
        sampleParams
    )
    return hit, arena
end

local function emitLanding(model, root, airtime, fallSpeed)
    if not root or not root:IsA("BasePart") or root.Parent ~= model
        or model:FindFirstChild("HumanoidRootPart") ~= root then
        return
    end

    local human = Players:GetPlayerFromCharacter(model)
    if not GroundContactRules.eligible(
        currentPhase, human ~= nil,
        human and human:GetAttribute("RoundParticipant"),
        human and human:GetAttribute("RoundEliminated"),
        model:GetAttribute("AISurvivor")
    ) then
        return
    end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end

    local quality = VfxQuality.deviceTier(
        localPlayer:GetAttribute("VfxQualityTier"), UserInputService.TouchEnabled)
    local reduced = localPlayer:GetAttribute("ReduceMotion") == true
    local localCharacter = model == localPlayer.Character
    local count = GroundContactRules.pieceBudget(
        quality.Name, reduced, finalRush, localCharacter)
    if count == 0 then return end
    local strength, heavy
    if localCharacter then
        strength, heavy = GroundContactRules.localImpact(fallSpeed, quality.Name)
        if not strength or humanoid.FloorMaterial == Enum.Material.Air then return end
    else
        if not airtime or airtime < GroundContactRules.minAirtime(quality.Name) then return end
        strength = math.clamp((airtime - 0.28) / 1.15, 0.18, 1)
    end
    local observer = observerPosition()
    if not observer or (observer - root.Position).Magnitude
        > GroundContactRules.maxDistance(quality.Name)
    then
        return
    end
    local now = os.clock()
    if not GroundContactRules.cooldownReady(now, lastContact[model]) then
        return
    end
    -- Keep the local player's feedback available even if all seven
    -- other entrants land together. Never raise the scene-wide cap.
    local limit = GroundContactRules.concurrentLimit(quality.Name)
    local reserve = localCharacter and 0
        or GroundContactRules.pieceBudget(quality.Name, reduced, finalRush, true)
    if countActive() + count > limit - reserve then return end

    local hit, arena = sampleSurface(root, humanoid)
    if not hit then return end
    local material, color, offset, fit, grain = LandingSurfaceResolver.resolve(
        arena, hit.Instance, hit.Position, hit.Normal, hit.Material)
    if not material then return end
    lastContact[model] = now
    local style = material == Enum.Material.CeramicTiles and "Ceramic"
        or GroundContactRules.materialStyle(material)

    if reduced then strength *= 0.45 end

    local lift = (style == "Timber" or style == "Mechanical") and 0.17 or 0.12
    local tint = color:Lerp(Color3.new(1, 1, 1),
        (heavy and not reduced) and lift + 0.14 or lift)
    local contactFrame = surfaceFrame(hit.Position + hit.Normal * offset,
        hit.Normal, style == "Timber" and grain or nil)
    local pieces = LandingImprintKit.build(
        folder, contactFrame, tint, style, material,
        count, strength, reduced, fit, heavy
    )
    for _, piece in ipairs(pieces) do
        registerPart(piece)
    end
end

LandingContactSignal.event:Connect(function(model, root, fallSpeed, roundNumber, timestamp)
    local age = os.clock() - timestamp
    if model ~= localPlayer.Character or roundNumber ~= lastRoundNumber
        or age < 0 or age > 0.12 then return end
    local camera = workspace.CurrentCamera
    local subject = camera and camera.CameraSubject
    if not subject or camera.CameraType == Enum.CameraType.Scriptable
        or not subject:IsDescendantOf(model) then return end
    emitLanding(model, root, nil, fallSpeed)
end)

local registry = RigRegistry.new(function(model, root, state, entry)
    if model == localPlayer.Character then return end
    if state == Enum.HumanoidStateType.Freefall then
        entry.airborneAt = currentPhase == "round"
            and (entry.airborneAt or os.clock()) or nil
    elseif state == Enum.HumanoidStateType.Landed
        or state == Enum.HumanoidStateType.Running
        or state == Enum.HumanoidStateType.RunningNoPhysics then
        local started = entry.airborneAt
        entry.airborneAt = nil
        if started and currentPhase == "round" then
            local airtime = os.clock() - started
            if airtime >= 0.34 and airtime <= 8 then emitLanding(model, root, airtime) end
        end
    else
        entry.airborneAt = nil
    end
end)
local function watchModel(model)
    registry.watch(model)
end
local function watchPlayer(player)
    if player == localPlayer or playerConnections[player] then return end
    local connections = {}
    playerConnections[player] = connections
    connections[#connections + 1] = player.CharacterAdded:Connect(function(model)
        task.defer(watchModel, model)
    end)
    connections[#connections + 1] = player.CharacterRemoving:Connect(function(model)
        registry.stop(model)
        lastContact[model] = nil
    end)
    if player.Character then task.defer(watchModel, player.Character) end
end
for _, player in ipairs(Players:GetPlayers()) do watchPlayer(player) end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(function(player)
    if player.Character then
        registry.stop(player.Character)
        lastContact[player.Character] = nil
    end
    local connections = playerConnections[player]
    if connections then
        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end
        playerConnections[player] = nil
    end
end)
local function watchBots(nextFolder)
    if botFolderConnection then botFolderConnection:Disconnect() end
    if botFolderRemovedConnection then botFolderRemovedConnection:Disconnect() end
    if botFolder and botFolder ~= nextFolder then
        for _, model in ipairs(botFolder:GetChildren()) do
            if model:IsA("Model") then registry.stop(model) end
        end
    end
    botFolder = nextFolder
    if not nextFolder then return end
    for _, model in ipairs(nextFolder:GetChildren()) do
        if model:IsA("Model") then task.defer(watchModel, model) end
    end
    botFolderConnection = nextFolder.ChildAdded:Connect(function(model)
        if model:IsA("Model") then task.defer(watchModel, model) end
    end)
    botFolderRemovedConnection = nextFolder.ChildRemoved:Connect(function(model)
        if model:IsA("Model") then
            registry.stop(model)
            lastContact[model] = nil
        end
    end)
end
watchBots(workspace:FindFirstChild("AISurvivors"))
workspace.ChildAdded:Connect(function(child)
    if child.Name == "AISurvivors" and child ~= botFolder then watchBots(child) end
end)
workspace.ChildRemoved:Connect(function(child)
    if child == botFolder then watchBots(nil) end
end)

stateEvent.OnClientEvent:Connect(RoundSnapshotOrder.observer(function(state)
    if type(state) ~= "table" then return end
    local nextPhase = tostring(state.phase or "waiting")
    local candidate = tonumber(state.roundNumber)
    local roundNumber = candidate and candidate == candidate
        and candidate >= 1 and candidate < math.huge
        and candidate == math.floor(candidate) and candidate or nil
    -- A late previous-round packet must not wipe the current landing FX.
    if roundNumber and lastRoundNumber and roundNumber < lastRoundNumber then
        return
    end
    local roundChanged = roundNumber ~= nil and lastRoundNumber ~= nil
        and roundNumber ~= lastRoundNumber
    if roundNumber then lastRoundNumber = roundNumber end
    local changedPhase = nextPhase ~= currentPhase
    currentPhase = nextPhase
    finalRush = currentPhase == "round" and state.finalRush == true

    if changedPhase or roundChanged then
        -- Preserve live landing imprints through recurring RoundState
        -- heartbeats. Clear only across a phase or numbered-round boundary;
        -- this also discards airborne timestamps from previous matches.
        registry.clearAirborne()
        table.clear(lastContact)
        folder:ClearAllChildren()
    end
end))

localPlayer:GetAttributeChangedSignal("ReduceMotion"):Connect(function()
    if localPlayer:GetAttribute("ReduceMotion") == true then
        folder:ClearAllChildren()
    end
end)
localPlayer:GetAttributeChangedSignal("VfxQualityTier"):Connect(function()
    folder:ClearAllChildren()
end)
