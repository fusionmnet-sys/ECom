# Don't Act Human on Roblox: the voting meeting

The first piece of the Roblox version. Up to 7 people stand at a table, someone presses the red button,
everyone accuses and votes, and the server decides who is out. Computer players fill empty seats.

- Someone is voted out only with the most votes, no tie, and more votes than skips. Not voting is a skip.
- Votes stay secret. Players only see who has voted.
- The numbers to tune are in `src/shared/Config.luau`.
- `Systems/TestRound.luau` and `Systems/Room.luau` are stand-ins until the hunt and the factory are built.

Build a file for Roblox Studio with [Rojo](https://rojo.space): `rojo build -o DontActHuman-voting.rbxlx`
