local GameConstants = require(script.Parent.GameConstants)

local RoleAssigner = {}
RoleAssigner.__index = RoleAssigner

function RoleAssigner.new(rng)
    local self = setmetatable({}, RoleAssigner)
    self._rng = rng or Random.new()
    return self
end

function RoleAssigner:assign(players)
    local count = #players
    local distribution = GameConstants.PlayerCounts[count]
    assert(distribution, "Unsupported player count: " .. tostring(count))

    local roles = {}
    for _ = 1, distribution.conspirators - 1 do
        table.insert(roles, GameConstants.Role.Conspirator)
    end
    table.insert(roles, GameConstants.Role.Director)

    for _ = 1, count - distribution.conspirators do
        table.insert(roles, GameConstants.Role.Loyalist)
    end

    for i = #roles, 2, -1 do
        local swapIndex = self._rng:NextInteger(1, i)
        roles[i], roles[swapIndex] = roles[swapIndex], roles[i]
    end

    local assignments = {}
    for index, player in ipairs(players) do
        assignments[player.UserId] = {
            player = player,
            role = roles[index],
            team = roles[index] == GameConstants.Role.Loyalist and GameConstants.Team.Loyalist or GameConstants.Team.Conspirator,
        }
    end

    return assignments
end

return RoleAssigner
