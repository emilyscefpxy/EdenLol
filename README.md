# US Government Intrigue (Roblox Lua)

This repository contains Roblox Lua scripts to build a social deduction game inspired by *Secret Hitler*, reskinned for a US Government theme.

## Theme Mapping

| Original Concept | US Government Theme |
| --- | --- |
| Liberal | Loyalist |
| Fascist | Conspirator |
| Hitler | Director |
| President | President |
| Chancellor | Vice President |
| Liberal Policy | Democracy Policy |
| Fascist Policy | Autocracy Policy |

## Folder Layout

- `src/GameConstants.lua` - Core enums and configuration.
- `src/PolicyDeck.lua` - Deck + discard mechanics.
- `src/RoleAssigner.lua` - Role distribution and assignment.
- `src/Board.lua` - Tracks policies and special powers.
- `src/GameState.lua` - Central game flow and phases.
- `src/GameManager.server.lua` - Example server script that wires remotes.
- `src/AdminService.lua` - Admin command handling and authorization.
- `src/AdminPanel.client.lua` - Optional admin control panel UI.
- `src/MapBuilder.lua` - Map builder for a themed play space.
- `src/BuildGame.server.lua` - Script to build the map and lighting at runtime.
- `src/GameAutoFixer.lua` - Auto-fix helper that resolves common stuck states.
- `src/USGovGamePack.server.lua` - Single-file installer that builds every script in Studio.

## Setup in Roblox Studio

1. Create a Folder in `ReplicatedStorage` named `USGovRemotes` (the script will auto-create if missing).
2. Place `GameManager.server.lua` in `ServerScriptService`.
3. Place the remaining Lua modules in a folder (e.g., `ServerScriptService/USGovModules`).
4. Update `GameManager.server.lua` `require` paths if you change module locations.
5. Build a client UI that consumes the `StateUpdate`, `Legislative`, and `StartGame` remotes.
6. (Optional) Place `AdminPanel.client.lua` in `StarterPlayerScripts` for an admin panel UI.
7. (Optional) Place `BuildGame.server.lua` in `ServerScriptService` to auto-build the map.
8. (Optional) Drop `USGovGamePack.server.lua` into `ServerScriptService` to auto-generate all scripts.

## Admin Commands

Admins can use chat commands (prefix `!`) or the admin panel to run game-control actions. Configure admins via `GameConstants.Admin.UserIds`.

| Command | Description |
| --- | --- |
| `!host` | Reset to lobby. |
| `!start` | Force start the game. |
| `!end <team>` | End the game with a winning team. |
| `!skip` | Advance the president. |
| `!enact_democracy` | Force enact a democracy policy. |
| `!enact_autocracy` | Force enact an autocracy policy. |
| `!force_president <name>` | Set the current president. |
| `!investigate <name>` | Reveal a player's team. |
| `!special_election <name>` | Assign a special election president. |
| `!policy_peek` | Reveal the top 3 policies. |
| `!execute <name>` | Remove a player from the game. |

## Notes

- `GameState:checkInstantWin()` implements the Director (Hitler) instant win check after 3 Autocracy policies and a successful Vice President election.
- `Board:getAutocracyPower()` returns the special power to resolve based on player count.
- The server script is a base example; add validation, UI, and anti-cheat as needed.
- `GameAutoFixer` runs a light-weight auto-recovery loop to clear stuck phases or missing players.
