-- Standalone: luajit mods/game_speed_toggle/tests/logic.lua
-- Asserts the cycle ladder (1X -> 2X -> 4X -> 10X -> 1X), the gamepad
-- SELECT + LEFT BUMPER combo detector, and that the 9 key is consumed by
-- the wrap while every other key passes through.
package.path = "./?.lua;./?/init.lua;" .. package.path

local T = require("tests.modkit")

-- stub the engine call sites BEFORE the mod loads, so the wraps chain to
-- spies instead of the real game
local Game = require("src.core.Game")
local passed = { keys = 0, pads = 0, releases = 0 }
local originalKey = Game.keypressed
Game.keypressed = function(self, key, ...)
  passed.keys = passed.keys + 1
  return "passthrough"
end
local originalPad = Game.gamepadpressed
Game.gamepadpressed = function(self, joystick, button, ...)
  passed.pads = passed.pads + 1
  return "passthrough"
end
local originalRelease = Game.gamepadreleased
Game.gamepadreleased = function(self, joystick, button, ...)
  passed.releases = passed.releases + 1
  return "passthrough"
end

local run = T.sdk.loadMod("mods/game_speed_toggle")
T.eq(#run.errors, 0, "loads clean (" .. tostring(run.errors[1]) .. ")")
local exports = run.loader.exports.game_speed_toggle
T.check(exports ~= nil, "exports reachable")

-- ------- the cycle ladder

local written = 0
local fakeGame = {
  save = { options = { speed = 1 } },
  writeOptions = function() written = written + 1 end,
}
T.eq(exports.cycle(fakeGame), 2, "1X -> 2X")
T.eq(exports.cycle(fakeGame), 4, "2X -> 4X")
T.eq(exports.cycle(fakeGame), 10, "4X -> 10X")
T.eq(exports.cycle(fakeGame), 1, "10X wraps to 1X")
T.eq(written, 4, "every cycle persists through writeOptions")
T.eq(fakeGame.save.options.speed, 1, "the option lands on the save")

-- a stale hand-set speed snaps to the nearest level in the ladder
fakeGame.save.options.speed = 5
T.eq(exports.cycle(fakeGame), 10,
  "an off-ladder value snaps to 4X, then cycles on to 10X")

-- no save yet (launcher) -> no crash, no write
T.eq(exports.cycle({}), nil, "no save yields nil")
T.eq(exports.cycle(nil), nil, "no game yields nil")

-- ------- the gamepad combo (SELECT = "back", LEFT BUMPER = "leftshoulder")

local jid = "joy1"
T.eq(exports.notePad(jid, "a", true), false, "unrelated buttons never fire")
T.eq(exports.notePad(jid, "back", true), false, "SELECT alone does not fire")
T.eq(exports.notePad(jid, "leftshoulder", true), true,
  "LEFT BUMPER while SELECT is held fires the combo")
T.eq(exports.notePad(jid, "leftshoulder", false), false,
  "releasing a button re-arms")
T.eq(exports.notePad(jid, "back", false), false, "releasing SELECT stays calm")
T.eq(exports.notePad(jid, "back", true), false,
  "SELECT alone does not re-fire")
T.eq(exports.notePad(jid, "leftshoulder", true), true,
  "the combo fires again on the next pair")

-- ------- the wraps chain to the engine

fakeGame.save.options.speed = 1
T.eq(Game.keypressed(fakeGame, "9"), true, "the 9 key is consumed")
T.eq(fakeGame.save.options.speed, 2, "the 9 key cycled the speed")
T.eq(passed.keys, 0, "the engine never sees the 9 press")
T.eq(Game.keypressed(fakeGame, "z"), "passthrough", "other keys pass through")
T.eq(passed.keys, 1, "the engine sees other keys")

local joystick = { getID = function() return 1 end }
local before = fakeGame.save.options.speed
Game.gamepadpressed(fakeGame, joystick, "leftshoulder")
T.eq(passed.pads, 1, "the pad press reaches the engine")
Game.gamepadpressed(fakeGame, joystick, "back")
T.eq(fakeGame.save.options.speed, (before % 10) * 2,
  "the combo press cycled the speed")
T.eq(passed.pads, 2, "both pad presses reach the engine")
Game.gamepadreleased(fakeGame, joystick, "back")
Game.gamepadreleased(fakeGame, joystick, "leftshoulder")
T.eq(passed.releases, 2, "releases reach the engine")

-- restore the engine call sites for later suites
Game.keypressed = originalKey
Game.gamepadpressed = originalPad
Game.gamepadreleased = originalRelease
Game._speedToggleInstalled = nil

run.release()
T.finish("game_speed_toggle")
