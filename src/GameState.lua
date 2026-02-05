local GameConstants = require(script.Parent.GameConstants)
local PolicyDeck = require(script.Parent.PolicyDeck)
local Board = require(script.Parent.Board)
local RoleAssigner = require(script.Parent.RoleAssigner)

local GameState = {}
GameState.__index = GameState

function GameState.new(rng)
    local self = setmetatable({}, GameState)
    self.rng = rng or Random.new()
    self.phase = GameConstants.Phase.Lobby
    self.players = {}
    self.assignments = {}
    self.presidentIndex = 0
    self.previousPresident = nil
    self.previousVicePresident = nil
    self.currentPresident = nil
    self.currentVicePresident = nil
    self.board = Board.new()
    self.deck = PolicyDeck.new(self.rng)
    self.roleAssigner = RoleAssigner.new(self.rng)
    self.lastElectionPassed = false
    return self
end

function GameState:addPlayer(player)
    table.insert(self.players, player)
end

function GameState:removePlayer(player)
    for index, existing in ipairs(self.players) do
        if existing == player then
            table.remove(self.players, index)
            break
        end
    end
end

function GameState:startGame()
    assert(#self.players >= 5, "At least 5 players required")
    self.assignments = self.roleAssigner:assign(self.players)
    self.phase = GameConstants.Phase.Election
    self.presidentIndex = 0
    self.board = Board.new()
    self.deck:reset()
    self.previousPresident = nil
    self.previousVicePresident = nil
    self.currentPresident = nil
    self.currentVicePresident = nil
    self.lastElectionPassed = false
end

function GameState:forceEndGame(winningTeam)
    self.phase = GameConstants.Phase.GameOver
    self.winningTeam = winningTeam
end

function GameState:forceSetPresident(player)
    for index, existing in ipairs(self.players) do
        if existing == player then
            self.presidentIndex = index - 1
            self:advancePresident()
            return true
        end
    end
    return false
end

function GameState:forceEnact(policy)
    self.board:enact(policy)
    return self.board:checkWin()
end

function GameState:executePlayer(target)
    if not target then
        return
    end
    self.executedPlayers = self.executedPlayers or {}
    self.executedPlayers[target.UserId] = true
    self:removePlayer(target)
end

function GameState:advancePresident()
    self.presidentIndex = (self.presidentIndex % #self.players) + 1
    self.currentPresident = self.players[self.presidentIndex]
end

function GameState:nominateVicePresident(candidate)
    self.currentVicePresident = candidate
end

function GameState:voteOnTicket(voteMap)
    local totalVotes = 0
    local yesVotes = 0
    for _, vote in pairs(voteMap) do
        totalVotes += 1
        if vote == true then
            yesVotes += 1
        end
    end

    local passes = yesVotes > (totalVotes / 2)
    if passes then
        self.previousPresident = self.currentPresident
        self.previousVicePresident = self.currentVicePresident
        self.lastElectionPassed = true
        self.phase = GameConstants.Phase.Legislative
        self.board:resetFailedElections()
    else
        self.lastElectionPassed = false
        local failedTopDeck = self.board:registerFailedElection()
        if failedTopDeck then
            local topPolicy = self.deck:draw(1)[1]
            self.board:enact(topPolicy)
        end
    end

    return passes
end

function GameState:drawLegislativeCards()
    assert(self.phase == GameConstants.Phase.Legislative, "Not in legislative phase")
    return self.deck:draw(3)
end

function GameState:presidentDiscards(cards, discardIndex)
    local discarded = table.remove(cards, discardIndex)
    self.deck:discard({ discarded })
    return cards
end

function GameState:vicePresidentDiscards(cards, discardIndex)
    local discarded = table.remove(cards, discardIndex)
    self.deck:discard({ discarded })
    local enacted = cards[1]
    self.board:enact(enacted)
    self.phase = GameConstants.Phase.Executive
    return enacted
end

function GameState:resolveExecutivePower()
    local power = self.board:getAutocracyPower(#self.players)
    self.phase = GameConstants.Phase.Election
    self.currentVicePresident = nil
    return power
end

function GameState:checkInstantWin()
    if self.board.autocracyPolicies >= 3 and self.currentVicePresident then
        local assignment = self.assignments[self.currentVicePresident.UserId]
        if assignment and assignment.role == GameConstants.Role.Director then
            return GameConstants.Team.Conspirator
        end
    end
    return self.board:checkWin()
end

function GameState:getAssignments()
    return self.assignments
end

return GameState
