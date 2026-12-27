# Don't Act Human, on Roblox

Seven people are locked in a factory. One of them is not human. Find five fuses before it kills you all, or vote it out.
Empty seats are taken by computer players, so you can play alone.

## Try it

1. Open `DontActHuman.rbxl` in Roblox Studio.
2. Press **Play**.

To try it with friends in Studio, use the **Test** tab, choose 2 or more players, and press **Start**.

| | Keyboard | Controller | Phone |
|---|---|---|---|
| Walk, look | WASD, mouse | sticks | thumb stick, drag |
| Run | Shift | L3 | Run |
| Crouch (for the crawl holes) | C | B | Crouch |
| Flashlight | F | Y | Light |
| Take, place, report, red button | hold E | hold X | hold the bubble |
| **Not human:** breathe | Space | A | Breathe |
| **Not human:** kill | click or Q | R2 | Kill |
| **Not human:** lights out | R | L1 | Lights out |

## Before you publish

- In Studio, **Game Settings → Avatar**: choose **R15**. The poses need it.
- On the game's page, set the server size to **7**.
- Fill in the content questionnaire honestly (scares, a monster, people being killed). It decides who may play.

## Change things

Every number is in `src/shared/Config.luau`: times, speeds, how many fuses, brightness (`LAMP_POWER`), and how high people sit (`SIT_HEIGHT`).
The building is `Workspace.Factory`. You can recolor and decorate it, but computer players find their way with `src/server/MapData.luau`, so walls and furniture should stay where they are.

## How it is built

- `src/server/RoundCore.luau`: the rules of a round. `MeetingCore.luau`: the vote. `Brain.luau`: computer players. `Nav.luau`: walls, sight and finding the way. None of these touch Roblox, so whole games can be run as tests.
- `src/server/Systems/`: `Round` connects the rules to players, `Bodies` handles figures, `Factory` the things you use, `GhostChat` keeps the dead from talking to the living.
- `src/client/Controllers/`: `View` (camera, running, flashlight), `Figures` (breath, crouching), `Lights`, `Speaker` (the talking loudspeaker), `HuntUI` and `MeetingUI`.
- The server decides everything. A player's device is never told who is not human until the round is over, unless it is them. The loudspeaker's words are not sent to the one who is not human.
- Build the file with [Rojo](https://rojo.space): `rojo build -o DontActHuman.rbxl`

## Not built yet

Guns, the last chase with keys and the gate, wandering creatures, hiding places, music and sound effects, and the story chapters.
