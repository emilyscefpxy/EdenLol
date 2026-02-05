local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local GameConstants = require(script.Parent.GameConstants)
local GameState = require(script.Parent.GameState)
local AdminService = require(script.Parent.AdminService)
local GameAutoFixer = require(script.Parent.GameAutoFixer)
local RunService = game:GetService("RunService")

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
