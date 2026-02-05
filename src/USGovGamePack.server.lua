local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")

local function upsertModule(parent, name, source)
    local existing = parent:FindFirstChild(name)
    if existing then
        existing:Destroy()
    end
    local module = Instance.new("ModuleScript")
    module.Name = name
    module.Source = source
    module.Parent = parent
    return module
end

local function upsertScript(parent, name, source, className)
    local existing = parent:FindFirstChild(name)
    if existing then
        existing:Destroy()
    end
    local scriptInstance = Instance.new(className or "Script")
    scriptInstance.Name = name
    scriptInstance.Source = source
    scriptInstance.Parent = parent
    return scriptInstance
end

local moduleFolder = ServerScriptService:FindFirstChild("USGovModules") or Instance.new("Folder")
moduleFolder.Name = "USGovModules"
moduleFolder.Parent = ServerScriptService

local adminPanelFolder = StarterPlayer:FindFirstChild("StarterPlayerScripts")
if not adminPanelFolder then
    adminPanelFolder = Instance.new("Folder")
    adminPanelFolder.Name = "StarterPlayerScripts"
    adminPanelFolder.Parent = StarterPlayer
end

upsertModule(moduleFolder, "GameConstants", [[local GameConstants = {}

GameConstants.Team = {
    Loyalist = "Loyalist",
    Conspirator = "Conspirator",
}

GameConstants.Role = {
    President = "President",
    VicePresident = "Vice President",
    Director = "Director",
    Loyalist = "Loyalist",
    Conspirator = "Conspirator",
}

GameConstants.Policy = {
    Democracy = "Democracy",
    Autocracy = "Autocracy",
}

GameConstants.Phase = {
    Lobby = "Lobby",
    Election = "Election",
    Legislative = "Legislative",
    Executive = "Executive",
    GameOver = "GameOver",
}

GameConstants.BoardTrack = {
    Democracy = { 0, 1, 2, 3, 4, 5 },
    Autocracy = { 0, 1, 2, 3, 4, 5 },
}

GameConstants.SpecialPowers = {
    Investigate = "Investigate",
    SpecialElection = "SpecialElection",
    PolicyPeek = "PolicyPeek",
    Execution = "Execution",
}

GameConstants.PlayerCounts = {
    [5] = { conspirators = 2, director = 1 },
    [6] = { conspirators = 2, director = 1 },
    [7] = { conspirators = 3, director = 1 },
    [8] = { conspirators = 3, director = 1 },
    [9] = { conspirators = 4, director = 1 },
    [10] = { conspirators = 4, director = 1 },
}

GameConstants.PolicyCounts = {
    Democracy = 6,
    Autocracy = 11,
}

GameConstants.Admin = {
    UserIds = {},
    CommandPrefix = "!",
    AutoFixInterval = 5,
}

GameConstants.AdminCommands = {
    Host = "host",
    Start = "start",
    End = "end",
    Skip = "skip",
    EnactDemocracy = "enact_democracy",
    EnactAutocracy = "enact_autocracy",
    ForcePresident = "force_president",
    Investigate = "investigate",
    SpecialElection = "special_election",
    PolicyPeek = "policy_peek",
    Execute = "execute",
}

return GameConstants
]])

upsertModule(moduleFolder, "PolicyDeck", [[local GameConstants = require(script.Parent.GameConstants)

local PolicyDeck = {}
PolicyDeck.__index = PolicyDeck

function PolicyDeck.new(rng)
    local self = setmetatable({}, PolicyDeck)
    self._rng = rng or Random.new()
    self:reset()
    return self
end

function PolicyDeck:reset()
    self.drawPile = {}
    self.discardPile = {}

    for _ = 1, GameConstants.PolicyCounts.Democracy do
        table.insert(self.drawPile, GameConstants.Policy.Democracy)
    end

    for _ = 1, GameConstants.PolicyCounts.Autocracy do
        table.insert(self.drawPile, GameConstants.Policy.Autocracy)
    end

    self:shuffle()
end

function PolicyDeck:shuffle()
    for i = #self.drawPile, 2, -1 do
        local swapIndex = self._rng:NextInteger(1, i)
        self.drawPile[i], self.drawPile[swapIndex] = self.drawPile[swapIndex], self.drawPile[i]
    end
end

function PolicyDeck:draw(count)
    local cards = {}
    for _ = 1, count do
        if #self.drawPile == 0 then
            self:rebuildFromDiscard()
        end
        table.insert(cards, table.remove(self.drawPile, #self.drawPile))
    end
    return cards
end

function PolicyDeck:discard(cards)
    for _, card in ipairs(cards) do
        table.insert(self.discardPile, card)
    end
end

function PolicyDeck:peek(count)
    local peeked = {}
    for i = 1, math.min(count, #self.drawPile) do
        table.insert(peeked, self.drawPile[#self.drawPile - i + 1])
    end
    return peeked
end

function PolicyDeck:rebuildFromDiscard()
    for _, card in ipairs(self.discardPile) do
        table.insert(self.drawPile, card)
    end
    self.discardPile = {}
    self:shuffle()
end

return PolicyDeck
]])

upsertModule(moduleFolder, "RoleAssigner", [[local GameConstants = require(script.Parent.GameConstants)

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
]])

upsertModule(moduleFolder, "Board", [[local GameConstants = require(script.Parent.GameConstants)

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
]])

upsertModule(moduleFolder, "GameState", [[local GameConstants = require(script.Parent.GameConstants)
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
]])

upsertModule(moduleFolder, "AdminService", [[local Players = game:GetService("Players")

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
]])

upsertModule(moduleFolder, "MapBuilder", [[local MapBuilder = {}
MapBuilder.__index = MapBuilder

function MapBuilder.new()
    local self = setmetatable({}, MapBuilder)
    return self
end

local function createPart(config)
    local part = Instance.new("Part")
    part.Name = config.Name or "Part"
    part.Size = config.Size or Vector3.new(4, 1, 4)
    part.Position = config.Position or Vector3.new(0, 0, 0)
    part.Anchored = config.Anchored ~= false
    part.Material = config.Material or Enum.Material.SmoothPlastic
    part.Color = config.Color or Color3.fromRGB(80, 80, 80)
    part.Parent = config.Parent
    return part
end

function MapBuilder:buildMap(parent)
    local container = Instance.new("Folder")
    container.Name = "USGovMap"
    container.Parent = parent

    createPart({
        Name = "Floor",
        Size = Vector3.new(200, 2, 200),
        Position = Vector3.new(0, 0, 0),
        Color = Color3.fromRGB(46, 59, 86),
        Material = Enum.Material.Slate,
        Parent = container,
    })

    local wallConfig = {
        Size = Vector3.new(200, 30, 4),
        Color = Color3.fromRGB(20, 20, 20),
        Material = Enum.Material.Concrete,
        Parent = container,
    }

    createPart({
        Name = "WallNorth",
        Size = wallConfig.Size,
        Position = Vector3.new(0, 15, -98),
        Color = wallConfig.Color,
        Material = wallConfig.Material,
        Parent = wallConfig.Parent,
    })

    createPart({
        Name = "WallSouth",
        Size = wallConfig.Size,
        Position = Vector3.new(0, 15, 98),
        Color = wallConfig.Color,
        Material = wallConfig.Material,
        Parent = wallConfig.Parent,
    })

    createPart({
        Name = "WallEast",
        Size = Vector3.new(4, 30, 200),
        Position = Vector3.new(98, 15, 0),
        Color = wallConfig.Color,
        Material = wallConfig.Material,
        Parent = wallConfig.Parent,
    })

    createPart({
        Name = "WallWest",
        Size = Vector3.new(4, 30, 200),
        Position = Vector3.new(-98, 15, 0),
        Color = wallConfig.Color,
        Material = wallConfig.Material,
        Parent = wallConfig.Parent,
    })

    createPart({
        Name = "CentralTable",
        Size = Vector3.new(30, 2, 16),
        Position = Vector3.new(0, 2, 0),
        Color = Color3.fromRGB(120, 84, 54),
        Material = Enum.Material.Wood,
        Parent = container,
    })

    for i = 1, 6 do
        createPart({
            Name = "Chair" .. i,
            Size = Vector3.new(3, 3, 3),
            Position = Vector3.new(-15 + (i - 1) * 6, 2, -12),
            Color = Color3.fromRGB(68, 42, 25),
            Material = Enum.Material.WoodPlanks,
            Parent = container,
        })
    end

    createPart({
        Name = "PolicyBoard",
        Size = Vector3.new(40, 10, 2),
        Position = Vector3.new(0, 10, -70),
        Color = Color3.fromRGB(30, 30, 30),
        Material = Enum.Material.Metal,
        Parent = container,
    })

    for i = 1, 10 do
        createPart({
            Name = "Spawn" .. i,
            Size = Vector3.new(4, 1, 4),
            Position = Vector3.new(-60 + (i - 1) * 12, 2, 60),
            Color = Color3.fromRGB(0, 255, 255),
            Material = Enum.Material.Neon,
            Parent = container,
        })
    end

    return container
end

return MapBuilder
]])

upsertModule(moduleFolder, "GameAutoFixer", [[local RunService = game:GetService("RunService")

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
]])

upsertScript(ServerScriptService, "BuildGame", [[local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local MapBuilder = require(script.Parent.USGovModules.MapBuilder)

local function setupLighting()
    Lighting.Brightness = 2
    Lighting.ClockTime = 14
    Lighting.Ambient = Color3.fromRGB(70, 70, 90)
    Lighting.OutdoorAmbient = Color3.fromRGB(90, 90, 110)
end

local builder = MapBuilder.new()
setupLighting()

local existing = workspace:FindFirstChild("USGovMap")
if existing then
    existing:Destroy()
end

local map = builder:buildMap(workspace)

local spawnFolder = Instance.new("Folder")
spawnFolder.Name = "SpawnLocations"
spawnFolder.Parent = map

for _, part in ipairs(map:GetChildren()) do
    if string.find(part.Name, "Spawn") then
        part.Parent = spawnFolder
    end
end

local remotes = ReplicatedStorage:FindFirstChild("USGovRemotes")
if not remotes then
    remotes = Instance.new("Folder")
    remotes.Name = "USGovRemotes"
    remotes.Parent = ReplicatedStorage
end
]], "Script")

upsertScript(ServerScriptService, "GameManager", [[local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local GameConstants = require(script.Parent.USGovModules.GameConstants)
local GameState = require(script.Parent.USGovModules.GameState)
local AdminService = require(script.Parent.USGovModules.AdminService)
local GameAutoFixer = require(script.Parent.USGovModules.GameAutoFixer)

local Remotes = ReplicatedStorage:FindFirstChild("USGovRemotes") or Instance.new("Folder")
Remotes.Name = "USGovRemotes"
Remotes.Parent = ReplicatedStorage

local StartGameEvent = Remotes:FindFirstChild("StartGame") or Instance.new("RemoteEvent")
StartGameEvent.Name = "StartGame"
StartGameEvent.Parent = Remotes

local NominateEvent = Remotes:FindFirstChild("NominateVP") or Instance.new("RemoteEvent")
NominateEvent.Name = "NominateVP"
NominateEvent.Parent = Remotes

local VoteEvent = Remotes:FindFirstChild("VoteTicket") or Instance.new("RemoteEvent")
VoteEvent.Name = "VoteTicket"
VoteEvent.Parent = Remotes

local LegislativeEvent = Remotes:FindFirstChild("Legislative") or Instance.new("RemoteEvent")
LegislativeEvent.Name = "Legislative"
LegislativeEvent.Parent = Remotes

local StateEvent = Remotes:FindFirstChild("StateUpdate") or Instance.new("RemoteEvent")
StateEvent.Name = "StateUpdate"
StateEvent.Parent = Remotes

local AdminCommandEvent = Remotes:FindFirstChild("AdminCommand") or Instance.new("RemoteEvent")
AdminCommandEvent.Name = "AdminCommand"
AdminCommandEvent.Parent = Remotes

local AdminFeedbackEvent = Remotes:FindFirstChild("AdminFeedback") or Instance.new("RemoteEvent")
AdminFeedbackEvent.Name = "AdminFeedback"
AdminFeedbackEvent.Parent = Remotes

local gameState = GameState.new()
local adminService = AdminService.new(gameState)
local autoFixer = GameAutoFixer.new(gameState)

local function broadcastState()
    StateEvent:FireAllClients({
        phase = gameState.phase,
        president = gameState.currentPresident and gameState.currentPresident.UserId or nil,
        vicePresident = gameState.currentVicePresident and gameState.currentVicePresident.UserId or nil,
        board = {
            democracy = gameState.board.democracyPolicies,
            autocracy = gameState.board.autocracyPolicies,
            failedElections = gameState.board.failedElections,
        },
    })
end

local function countVotes(voteMap)
    local count = 0
    for _ in pairs(voteMap) do
        count += 1
    end
    return count
end

local function refreshPlayers()
    gameState.players = Players:GetPlayers()
end

local function sendAdminFeedback(player, message)
    if player then
        AdminFeedbackEvent:FireClient(player, message)
    end
end

Players.PlayerAdded:Connect(function()
    refreshPlayers()
    if gameState.phase == GameConstants.Phase.Lobby then
        broadcastState()
    end
end)

Players.PlayerAdded:Connect(function(player)
    player.Chatted:Connect(function(message)
        local command, args = adminService:parseChatCommand(message)
        if not command then
            return
        end

        local ok, result = adminService:handleCommand(player, command, args)
        sendAdminFeedback(player, tostring(result))
        if ok then
            broadcastState()
        end
    end)
end)

Players.PlayerRemoving:Connect(function()
    refreshPlayers()
    if gameState.phase ~= GameConstants.Phase.GameOver then
        broadcastState()
    end
end)

RunService.Heartbeat:Connect(function()
    autoFixer:run()
end)

StartGameEvent.OnServerEvent:Connect(function(player)
    refreshPlayers()
    if gameState.phase ~= GameConstants.Phase.Lobby then
        return
    end

    gameState:startGame()
    gameState:advancePresident()
    broadcastState()

    local assignments = gameState:getAssignments()
    for _, info in pairs(assignments) do
        StateEvent:FireClient(info.player, {
            role = info.role,
            team = info.team,
        })
    end
end)

AdminCommandEvent.OnServerEvent:Connect(function(player, payload)
    if typeof(payload) ~= "table" then
        return
    end
    local command = payload.command
    local args = payload.args or {}
    local ok, result = adminService:handleCommand(player, command, args)
    sendAdminFeedback(player, tostring(result))
    if ok then
        broadcastState()
    end
end)

NominateEvent.OnServerEvent:Connect(function(player, nominee)
    if gameState.phase ~= GameConstants.Phase.Election then
        return
    end
    if player ~= gameState.currentPresident then
        return
    end

    gameState:nominateVicePresident(nominee)
    broadcastState()
end)

VoteEvent.OnServerEvent:Connect(function(player, vote)
    if gameState.phase ~= GameConstants.Phase.Election then
        return
    end

    gameState.voteMap = gameState.voteMap or {}
    gameState.voteMap[player.UserId] = vote

    if countVotes(gameState.voteMap) == #gameState.players then
        local passes = gameState:voteOnTicket(gameState.voteMap)
        gameState.voteMap = nil
        broadcastState()
        if passes then
            local draw = gameState:drawLegislativeCards()
            LegislativeEvent:FireClient(gameState.currentPresident, { stage = "President", cards = draw })
        else
            gameState:advancePresident()
            broadcastState()
        end
    end
end)

LegislativeEvent.OnServerEvent:Connect(function(player, payload)
    if gameState.phase ~= GameConstants.Phase.Legislative then
        return
    end

    if payload.stage == "President" and player == gameState.currentPresident then
        local remaining = gameState:presidentDiscards(payload.cards, payload.discardIndex)
        LegislativeEvent:FireClient(gameState.currentVicePresident, { stage = "VicePresident", cards = remaining })
    elseif payload.stage == "VicePresident" and player == gameState.currentVicePresident then
        local enacted = gameState:vicePresidentDiscards(payload.cards, payload.discardIndex)
        local winner = gameState:checkInstantWin()
        if winner then
            gameState.phase = GameConstants.Phase.GameOver
        else
            gameState:resolveExecutivePower()
            gameState:advancePresident()
        end
        broadcastState()
        LegislativeEvent:FireAllClients({ stage = "Enacted", policy = enacted, winner = winner })
    end
end)
]], "Script")

upsertScript(adminPanelFolder, "AdminPanel", [[local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("USGovRemotes")
local adminEvent = remotes:WaitForChild("AdminCommand")
local adminFeedback = remotes:WaitForChild("AdminFeedback")

local AdminCommands = {
    Host = "host",
    Start = "start",
    End = "end",
    Skip = "skip",
    EnactDemocracy = "enact_democracy",
    EnactAutocracy = "enact_autocracy",
    ForcePresident = "force_president",
    Investigate = "investigate",
    SpecialElection = "special_election",
    PolicyPeek = "policy_peek",
    Execute = "execute",
}

local function createButton(parent, text, position)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0, 180, 0, 32)
    button.Position = position
    button.Text = text
    button.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    button.TextColor3 = Color3.fromRGB(240, 240, 240)
    button.Parent = parent
    return button
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "USGovAdminPanel"
screenGui.ResetOnSpawn = false
screenGui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 240, 0, 360)
panel.Position = UDim2.new(0, 20, 0.5, -180)
panel.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
panel.Parent = screenGui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.BackgroundTransparency = 1
title.Text = "Admin Controls"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Parent = panel

local targetBox = Instance.new("TextBox")
targetBox.Size = UDim2.new(1, -20, 0, 28)
targetBox.Position = UDim2.new(0, 10, 0, 40)
targetBox.PlaceholderText = "Target player name"
targetBox.Text = ""
targetBox.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
targetBox.TextColor3 = Color3.fromRGB(255, 255, 255)
targetBox.Parent = panel

local feedback = Instance.new("TextLabel")
feedback.Size = UDim2.new(1, -20, 0, 40)
feedback.Position = UDim2.new(0, 10, 1, -50)
feedback.BackgroundTransparency = 1
feedback.TextColor3 = Color3.fromRGB(255, 204, 102)
feedback.TextWrapped = true
feedback.Text = ""
feedback.Parent = panel

local buttonY = 80
local buttonSpacing = 36

local function addButton(label, command)
    local button = createButton(panel, label, UDim2.new(0, 30, 0, buttonY))
    buttonY += buttonSpacing
    button.MouseButton1Click:Connect(function()
        local payload = {
            command = command,
            args = {},
        }
        if targetBox.Text ~= "" then
            table.insert(payload.args, targetBox.Text)
        end
        adminEvent:FireServer(payload)
    end)
end

addButton("Host Lobby", AdminCommands.Host)
addButton("Start Game", AdminCommands.Start)
addButton("Skip President", AdminCommands.Skip)
addButton("Enact Democracy", AdminCommands.EnactDemocracy)
addButton("Enact Autocracy", AdminCommands.EnactAutocracy)
addButton("Force President", AdminCommands.ForcePresident)
addButton("Investigate", AdminCommands.Investigate)
addButton("Special Election", AdminCommands.SpecialElection)
addButton("Policy Peek", AdminCommands.PolicyPeek)
addButton("Execute Player", AdminCommands.Execute)

adminFeedback.OnClientEvent:Connect(function(message)
    feedback.Text = message
end)
]], "LocalScript")

local packInfo = Instance.new("Folder")
packInfo.Name = "USGovPackInfo"
packInfo.Parent = ReplicatedStorage

local status = Instance.new("StringValue")
status.Name = "Installed"
status.Value = "USGov game pack installed successfully"
status.Parent = packInfo
