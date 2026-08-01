# Game Speed Toggle

Cycle the game's speed between **1X, 2X, 4X and 10X** with the **9** key
on keyboard, or **SELECT + LEFT BUMPER** together on gamepad.  A small
box in the top-left of the playfield shows the new speed for a moment.

## Try it

```sh
# 1. install: copy the folder into the game's mods/ directory
cp -r mods/game_speed_toggle <game-dir>/mods/

# 2. run the game and press 9 — the speed cycles 1X -> 2X -> 4X -> 10X
love .

# 3. or on a controller: hold SELECT and press LEFT BUMPER together
```

## How it works

The value rides the engine's own `options.speed` ladder, so the
OPTIONS → GAME SPEED row stays in sync and the choice persists between
sessions.  Music and sound effects keep their normal tempo at any speed
(the engine runs audio off real time).  Link play always forces 1X, so
the toggle is a no-op there.

## Notes

- The engine's ladder goes higher than 10X for bot runs; this mod cycles
  only the four levels above.
- "LEFT BUMPER" is the controller's left shoulder button (SDL
  `leftshoulder`), "SELECT" the standard select/back button.
