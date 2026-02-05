local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local MapBuilder = require(script.Parent.MapBuilder)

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
