local RunService = game:GetService("RunService")

local GameConstants = require(script.Parent.GameConstants)

local GameAutoFixer = {}
GameAutoFixer.__index = GameAutoFixer

function GameAutoFixer.new(gameState)
    local self = setmetatable({}, GameAutoFixer)
    self.gameState = gameState
    self._lastTick = 0
    self.tickInterval = GameConstants.Admin.AutoFixInterval or 5
    return self
end

local function playerInList(players, player)
    for _, existing in ipairs(players) do
        if existing == player then
            return true
        end
    end
    return false
end

function GameAutoFixer:run()
    if not RunService:IsServer() then
        return
    end

    if os.clock() - self._lastTick < self.tickInterval then
        return
    end
    self._lastTick = os.clock()

    local gameState = self.gameState

    if #gameState.players < 5 and gameState.phase ~= GameConstants.Phase.Lobby then
        gameState.phase = GameConstants.Phase.Lobby
        gameState.currentPresident = nil
        gameState.currentVicePresident = nil
        gameState.voteMap = nil
        return
    end

    if gameState.phase == GameConstants.Phase.Election and not gameState.currentPresident then
        gameState:advancePresident()
    end

    if gameState.currentPresident and not playerInList(gameState.players, gameState.currentPresident) then
        gameState.currentPresident = nil
    end

    if gameState.currentVicePresident and not playerInList(gameState.players, gameState.currentVicePresident) then
        gameState.currentVicePresident = nil
    end

    if gameState.voteMap then
        for userId in pairs(gameState.voteMap) do
            local stillPresent = false
            for _, player in ipairs(gameState.players) do
                if player.UserId == userId then
                    stillPresent = true
                    break
                end
            end
            if not stillPresent then
                gameState.voteMap[userId] = nil
            end
        end
    end
end

return GameAutoFixer
