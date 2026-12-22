-- One real, depth-tested practice pad; no new course, reward, Remote,
-- timed prompt or loop. The spectator card keeps its existing schedule.
local LobbyArrivalGuide = {}

function LobbyArrivalGuide.new(world)
    local guide = {}
    local highlight, target
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.RespectCanCollide = true

    function guide:clear()
        if highlight then highlight:Destroy() end
        highlight, target = nil, nil
    end

    local function usable(pad, activities, lobby)
        return pad ~= nil and pad.Parent == activities and activities.Parent == lobby
            and pad:IsA("BasePart") and pad.CanTouch and pad.Transparency < 0.95
            and pad:GetAttribute("LobbyPracticePad") == true
    end

    function guide:show(lobby, floor, root)
        local activities = lobby and lobby:FindFirstChild("Activities")
        if not activities or not floor or not floor.CanCollide or not root then
            self:clear()
            return false
        end

        local candidates = {}
        local origin = root.Position
        local floorTop = floor.Size.Y * 0.5
        for _, pad in ipairs(activities:GetChildren()) do
            if usable(pad, activities, lobby) then
                local point = floor.CFrame:PointToObjectSpace(pad.Position)
                local delta = pad.Position - origin
                local flat = Vector3.new(delta.X, 0, delta.Z)
                local range = flat.Magnitude
                -- Only genuine lobby training pads with a short flat
                -- approach and a footprint on the supported floor.
                if math.abs(point.X) + pad.Size.X * 0.5 <= floor.Size.X * 0.5
                    and math.abs(point.Z) + pad.Size.Z * 0.5 <= floor.Size.Z * 0.5
                    and math.abs(point.Y - floorTop) <= 1.75
                    and range >= 1 and range <= 46 and math.abs(delta.Y) <= 7 then
                    table.insert(candidates, {
                        part = pad, flat = flat, range = range,
                        score = range - (pad == target and 3 or 0),
                    })
                end
            end
        end
        table.sort(candidates, function(a, b)
            return a.score == b.score and a.part.Name < b.part.Name or a.score < b.score
        end)
        params.FilterDescendantsInstances = {lobby}
        local chosen
        -- At most four real lobby pads. No tracing from a spectator
        -- camera and no arrow through a wall or onto a different floor.
        for i = 1, math.min(4, #candidates) do
            local candidate = candidates[i]
            local blocked = world:Blockcast(CFrame.new(origin),
                Vector3.new(2.2, 1.9, 2.2), candidate.flat, params)
            if not blocked then
                chosen = candidate.part
                break
            end
        end
        if not chosen then
            self:clear()
            return false
        end
        if chosen == target and highlight and highlight.Parent == chosen then return true end

        self:clear()
        local marker = Instance.new("Highlight")
        marker.Name = "LobbyArrivalBoostGuide"
        marker.Adornee = chosen
        marker.DepthMode = Enum.HighlightDepthMode.Occluded
        marker.FillColor = chosen.Color
        marker.FillTransparency = 0.76
        marker.OutlineColor = Color3.fromRGB(228, 250, 255)
        marker.OutlineTransparency = 0.08
        marker.Parent = chosen
        target, highlight = chosen, marker
        return true
    end

    return guide
end

return LobbyArrivalGuide
