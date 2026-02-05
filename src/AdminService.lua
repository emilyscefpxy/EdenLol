local Players = game:GetService("Players")

local GameConstants = require(script.Parent.GameConstants)

local AdminService = {}
AdminService.__index = AdminService

function AdminService.new(gameState)
    local self = setmetatable({}, AdminService)
    self.gameState = gameState
    return self
end

function AdminService:isAdmin(player)
    if not player then
        return false
    end
    if #GameConstants.Admin.UserIds == 0 then
        return player.UserId == game.CreatorId
    end
    for _, userId in ipairs(GameConstants.Admin.UserIds) do
        if player.UserId == userId then
            return true
        end
    end
    return false
end

function AdminService:resolvePlayer(identifier)
    if not identifier then
        return nil
    end
    local lower = string.lower(identifier)
    for _, player in ipairs(Players:GetPlayers()) do
        if string.lower(player.Name) == lower or string.lower(player.DisplayName) == lower then
            return player
        end
    end
    return nil
end

function AdminService:handleCommand(player, command, args)
    if not self:isAdmin(player) then
        return false, "Not authorized"
    end

    local constants = GameConstants.AdminCommands

    if command == constants.Host then
        self.gameState.phase = GameConstants.Phase.Lobby
        return true, "Lobby reset"
    end

    if command == constants.Start then
        self.gameState:startGame()
        self.gameState:advancePresident()
        return true, "Game started"
    end

    if command == constants.End then
        self.gameState:forceEndGame(args[1])
        return true, "Game ended"
    end

    if command == constants.Skip then
        self.gameState:advancePresident()
        return true, "President advanced"
    end

    if command == constants.EnactDemocracy then
        local winner = self.gameState:forceEnact(GameConstants.Policy.Democracy)
        return true, winner or "Democracy enacted"
    end

    if command == constants.EnactAutocracy then
        local winner = self.gameState:forceEnact(GameConstants.Policy.Autocracy)
        return true, winner or "Autocracy enacted"
    end

    if command == constants.ForcePresident then
        local target = self:resolvePlayer(args[1])
        if not target then
            return false, "Player not found"
        end
        self.gameState:forceSetPresident(target)
        return true, "President set"
    end

    if command == constants.Execute then
        local target = self:resolvePlayer(args[1])
        if not target then
            return false, "Player not found"
        end
        self.gameState:executePlayer(target)
        return true, "Player executed"
    end

    if command == constants.Investigate then
        local target = self:resolvePlayer(args[1])
        if not target then
            return false, "Player not found"
        end
        local assignment = self.gameState.assignments[target.UserId]
        return true, assignment and assignment.team or "Unknown"
    end

    if command == constants.SpecialElection then
        local target = self:resolvePlayer(args[1])
        if not target then
            return false, "Player not found"
        end
        self.gameState:forceSetPresident(target)
        return true, "Special election granted"
    end

    if command == constants.PolicyPeek then
        local cards = self.gameState.deck:peek(3)
        return true, table.concat(cards, ", ")
    end

    return false, "Unknown command"
end

function AdminService:parseChatCommand(message)
    if not message then
        return nil, {}
    end
    if string.sub(message, 1, 1) ~= GameConstants.Admin.CommandPrefix then
        return nil, {}
    end

    local raw = string.sub(message, 2)
    local parts = {}
    for token in string.gmatch(raw, "%S+") do
        table.insert(parts, token)
    end
    local command = string.lower(parts[1] or "")
    table.remove(parts, 1)
    return command, parts
end

return AdminService
