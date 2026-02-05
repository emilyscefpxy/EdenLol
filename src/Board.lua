local GameConstants = require(script.Parent.GameConstants)

local Board = {}
Board.__index = Board

function Board.new()
    local self = setmetatable({}, Board)
    self.democracyPolicies = 0
    self.autocracyPolicies = 0
    self.failedElections = 0
    return self
end

function Board:enact(policy)
    if policy == GameConstants.Policy.Democracy then
        self.democracyPolicies += 1
    elseif policy == GameConstants.Policy.Autocracy then
        self.autocracyPolicies += 1
    else
        error("Unknown policy: " .. tostring(policy))
    end

    self.failedElections = 0
end

function Board:registerFailedElection()
    self.failedElections += 1
    return self.failedElections >= 3
end

function Board:resetFailedElections()
    self.failedElections = 0
end

function Board:getAutocracyPower(playerCount)
    local powers = {
        [5] = { nil, nil, GameConstants.SpecialPowers.PolicyPeek, GameConstants.SpecialPowers.Execution, GameConstants.SpecialPowers.Execution },
        [6] = { nil, nil, GameConstants.SpecialPowers.PolicyPeek, GameConstants.SpecialPowers.Execution, GameConstants.SpecialPowers.Execution },
        [7] = { nil, GameConstants.SpecialPowers.Investigate, GameConstants.SpecialPowers.SpecialElection, GameConstants.SpecialPowers.Execution, GameConstants.SpecialPowers.Execution },
        [8] = { nil, GameConstants.SpecialPowers.Investigate, GameConstants.SpecialPowers.SpecialElection, GameConstants.SpecialPowers.Execution, GameConstants.SpecialPowers.Execution },
        [9] = { GameConstants.SpecialPowers.Investigate, GameConstants.SpecialPowers.Investigate, GameConstants.SpecialPowers.SpecialElection, GameConstants.SpecialPowers.Execution, GameConstants.SpecialPowers.Execution },
        [10] = { GameConstants.SpecialPowers.Investigate, GameConstants.SpecialPowers.Investigate, GameConstants.SpecialPowers.SpecialElection, GameConstants.SpecialPowers.Execution, GameConstants.SpecialPowers.Execution },
    }

    local powerTrack = powers[playerCount] or {}
    return powerTrack[self.autocracyPolicies]
end

function Board:checkWin()
    if self.democracyPolicies >= 5 then
        return GameConstants.Team.Loyalist
    end

    if self.autocracyPolicies >= 6 then
        return GameConstants.Team.Conspirator
    end

    return nil
end

return Board
