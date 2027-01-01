local directory = assert(arg[1], 'Pass the Hammerspoon source directory')
local now, log, tasks, timers, tap, alerts = 0, {}, {}, {}, nil, 0
hs = {
  printf = function() end,
  alert = {show = function() alerts = alerts + 1 end},
  timer = {
    secondsSinceEpoch = function() return now end,
    doAfter = function(delay, fn)
      local t = {at = now + delay, fn = fn}
      function t:stop() self.dead = true end
      timers[#timers + 1] = t
      return t
    end,
  },
  eventtap = {
    event = {types = {keyDown = 10}},
    new = function(_, fn)
      tap = {fn = fn, on = false}
      function tap:start() self.on = true end
      function tap:stop() self.on = false end
      return tap
    end,
  },
  task = {new = function(path, done, args)
    assert(path == '/opt/homebrew/bin/hex' and args[1] == 'dictation')
    return {start = function() log[#log + 1] = args[2]; tasks[#tasks + 1] = done; return true end}
  end},
}
local M
local function finish(code) while #tasks > 0 do table.remove(tasks, 1)(code or 0, '', '') end end
local function wait(seconds)
  now = now + seconds
  for _, t in ipairs(timers) do if not t.dead and t.at <= now then t.dead = true; t.fn() end end
end
local function key(code) if tap.on then tap.fn({getKeyCode = function() return code end}) end end
local function expect(name, commands, state)
  finish()
  local got = table.concat(log, ' ')
  assert(got == commands and M.state == state, name .. ': ' .. got .. ' / ' .. M.state)
  assert(tap.on == (state ~= 'idle'), name .. ': key listener')
  log = {}
end
local function fresh() M = dofile(directory .. '/dictation.lua'); log, timers, tasks = {}, {}, {} end
local function tapKey() M.press(); wait(0.1); M.release() end

fresh(); M.press(); wait(2); M.release(); expect('hold', 'start stop', 'idle')
fresh(); tapKey(); wait(1); expect('single tap', 'start cancel', 'idle')
fresh(); tapKey(); wait(0.1); tapKey(); wait(60); expect('double tap locks', 'start', 'locked')
key(0); expect('typing keeps the lock', '', 'locked')
M.press(); wait(0.1); M.release(); wait(1); expect('next tap stops', 'stop', 'idle')
M.press(); wait(1); M.release(); expect('works again', 'start stop', 'idle')
fresh(); M.press(); wait(0.1); key(8); wait(1); M.release(); expect('Right Command + C', 'start cancel', 'idle')
fresh(); M.press(); key(90); wait(1); M.release(); expect('signal is not typing', 'start stop', 'idle')
fresh(); tapKey(); tapKey(); key(53); expect('Esc discards a lock', 'start cancel', 'idle')
M.press(); wait(1); M.release(); expect('press after Esc starts', 'start stop', 'idle')
fresh(); M.press(); wait(5); M.press(); M.release(); expect('lost release recovers', 'start stop', 'idle')
fresh(); M.release(); expect('stray release', '', 'idle')
fresh(); M.press(); wait(1); M.release(); assert(#log == 1, 'stop waits for start'); expect('ordered', 'start stop', 'idle')
fresh(); M.press(); finish(3); assert(alerts == 1); M.release(); expect('Hex closed', 'start', 'idle')
print('Dictation tests passed')
