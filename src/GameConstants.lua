local GameConstants = {}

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
