local directory = assert(arg[1], 'Pass the Hammerspoon source directory')
local tick, now, buttons, names
local posts = 0
local position = { x = -2200, y = 700 }
hs = {
  timer = {
    doEvery = function(interval, fn) assert(interval == 0.5); tick = fn; return fn end,
    absoluteTime = function() return now end,
  },
  mouse = {
    names = function() return names end,
    absolutePosition = function() return position end,
  },
  eventtap = {
    checkMouseButtons = function() return buttons end,
    event = {
      types = { otherMouseUp = 7 },
      properties = { mouseEventButtonNumber = 3 },
      newMouseEvent = function(kind, point)
        assert(kind == 7 and point == position)
        return {
          setProperty = function(self, key, value)
            assert(key == 3 and value == 4)
            return self
          end,
          post = function() posts = posts + 1 end,
        }
      end,
    },
  },
}
local watchdog = dofile(directory .. '/rapoo_watchdog.lua')
local function sample(seconds, state, expected)
  now, buttons = seconds * 1e9, state
  tick()
  assert(posts == expected and watchdog.releases == expected, 'at ' .. seconds)
end
local stuck = { false, false, false, false, true }
names = { 'Logitech::USB Receiver' }
sample(0, stuck, 0)
sample(4, stuck, 0)
names[2] = 'Rapoo::Rapoo Gaming Device'
sample(5, stuck, 0)
sample(6, {}, 0)
sample(7, stuck, 0)
sample(9, { [1] = true, left = true, [5] = true }, 0)
sample(10, stuck, 0)
sample(11.5, stuck, 0)
sample(12, stuck, 1)
sample(14, stuck, 1)
sample(22, stuck, 2)
sample(23, {}, 2)
sample(24, stuck, 2)
names[2] = nil
sample(26, stuck, 2)
names[2] = 'Rapoo::Rapoo Gaming Device'
sample(27, stuck, 2)
sample(29, stuck, 3)
sample(30, { [2] = true }, 3)
print('Rapoo watchdog tests passed')
