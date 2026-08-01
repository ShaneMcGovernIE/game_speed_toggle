-- Game Speed Toggle: cycle the engine's game speed between 1X, 2X, 4X and
-- 10X with the 9 key (keyboard) or SELECT + LEFT BUMPER together
-- (gamepad).  The value rides the engine's own options.speed ladder, so
-- the OPTIONS -> GAME SPEED row stays in sync and the change persists.
--
-- Feedback is a small box in the top-left of the playfield that shows the
-- new speed for a moment (drawn through the render.hud hook, which runs
-- after the whole frame composites).

local Game = require("src.core.Game")
local GameSpeed = require("src.core.GameSpeed")

-- The engine's ladder has more levels (up to 200X for bot runs); this mod
-- cycles only these four.
local LEVELS = { 1, 2, 4, 10 }
local BANNER_FRAMES = 45

local padHeld = {} -- joystick id -> { back = bool, leftshoulder = bool }

return function(mod)
  local banner = nil -- { label = "10X", frames = n }

  -- Set the next speed in the engine's ladder and persist it.  Returns
  -- the new speed, or nil when there is no game/save yet (launcher).
  local function cycle(game)
    if not (game and game.save and game.save.options) then return nil end
    local opts = game.save.options
    local cur = GameSpeed.clamp(opts.speed or GameSpeed.DEFAULT)
    local idx = 1
    for i, level in ipairs(LEVELS) do
      if level == cur then idx = i break end
    end
    opts.speed = LEVELS[idx % #LEVELS + 1]
    if game.writeOptions then game:writeOptions() end
    banner = { label = tostring(opts.speed) .. "X", frames = BANNER_FRAMES }
    return opts.speed
  end

  -- The SELECT (SDL "back") + LEFT BUMPER ("leftshoulder") combo.  Feed
  -- every pad press/release here; returns true the moment both are held
  -- together (edge), which is when the toggle fires.
  local function notePad(id, button, pressed)
    if button ~= "back" and button ~= "leftshoulder" then return false end
    local held = padHeld[id] or {}
    padHeld[id] = held
    held[button] = pressed or nil
    return held.back and held.leftshoulder and true or false
  end

  mod.exports.cycle = cycle
  mod.exports.notePad = notePad
  mod.exports.LEVELS = LEVELS

  -- one wrap per boot; hot reload re-runs entry chunks without clearing
  -- the require cache, so the module table is the idempotence sentinel
  if Game._speedToggleInstalled then return end
  Game._speedToggleInstalled = true

  local originalKeypressed = Game.keypressed
  function Game.keypressed(self, key, ...)
    if key == "9" then
      cycle(self)
      return true
    end
    return originalKeypressed(self, key, ...)
  end

  local originalPadPressed = Game.gamepadpressed
  function Game.gamepadpressed(self, joystick, button, ...)
    if button == "back" or button == "leftshoulder" then
      local id = tostring(joystick and joystick.getID and joystick:getID() or button)
      if notePad(id, button, true) then cycle(self) end
    end
    return originalPadPressed(self, joystick, button, ...)
  end

  local originalPadReleased = Game.gamepadreleased
  function Game.gamepadreleased(self, joystick, button, ...)
    if button == "back" or button == "leftshoulder" then
      local id = tostring(joystick and joystick.getID and joystick:getID() or button)
      notePad(id, button, false)
    end
    return originalPadReleased(self, joystick, button, ...)
  end

  mod.hooks:wrap("render.hud", function(nextFn, game, viewport)
    nextFn(game, viewport)
    if banner then
      banner.frames = banner.frames - 1
      if banner.frames <= 0 then banner = nil end
      local g = love and love.graphics
      if g and g.push and g.scale and g.pop and g.rectangle then
        local sx = (viewport and viewport.scale or 1) / (viewport and viewport.dpiX or 1)
        local Font = require("src.render.Font")
        g.push("all")
        g.scale(sx)
        Font.drawBox(0, 0, 4, 1)
        g.setColor(0, 0, 0, 1)
        Font.draw(banner.label, 6, 4)
        g.pop()
      end
    end
  end)
end
