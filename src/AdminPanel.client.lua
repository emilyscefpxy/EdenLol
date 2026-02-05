local Players = game:GetService("Players")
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
