local MapBuilder = {}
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
