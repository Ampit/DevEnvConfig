-- Universal Control delivers the dictation signals only to the focused Mac.
-- Hex's own shortcuts stay off: its listener also hears keys meant for the other Mac.
local M = {tapSeconds = 0.25, doubleTapSeconds = 0.35, state = 'idle', queue = {}}
local hex = '/opt/homebrew/bin/hex'
local pressedAt = 0
local keyDown = hs.eventtap.event.types.keyDown
local ESC = 53
-- Reserved receiver keys F13-F20. These are signals, not typing.
local reserved = {[105]=true, [107]=true, [113]=true, [106]=true, [64]=true, [79]=true, [80]=true, [90]=true}

-- Run one command at a time so a quick tap cannot stop before it starts.
local function pump()
  if M.task or #M.queue == 0 then return end
  local action = table.remove(M.queue, 1)
  M.task = hs.task.new(hex, function(code, _, stderr)
    M.task = nil
    if code ~= 0 then
      hs.printf('Hex dictation %s failed (%d): %s', action, code, stderr)
      if action == 'start' then
        M.reset()
        M.queue = {}
        hs.alert.show(code == 3 and 'Hex is not running on this Mac' or 'Hex could not start dictation')
      end
    end
    pump()
  end, {'dictation', action})
  if not M.task or not M.task:start() then
    M.task = nil
    M.reset()
    M.queue = {}
    hs.alert.show('Could not run Hex')
  end
end

local function send(action)
  M.queue[#M.queue + 1] = action
  pump()
end

local function stopTimer()
  if M.timer then M.timer:stop(); M.timer = nil end
end

function M.reset()
  stopTimer()
  M.input:stop()
  M.state = 'idle'
end

-- States: idle, held, tapped (waiting for a second tap), locked.
function M.press()
  if M.state == 'locked' then
    M.reset()
    return send('stop')
  end
  if M.state == 'tapped' then
    stopTimer()
    M.state = 'locked'
    return
  end
  -- A press while held means the release went to the other Mac.
  if M.state == 'held' then
    M.reset()
    return send('stop')
  end
  M.state = 'held'
  pressedAt = hs.timer.secondsSinceEpoch()
  M.input:start()
  send('start')
end

function M.release()
  if M.state ~= 'held' then return end
  if hs.timer.secondsSinceEpoch() - pressedAt >= M.tapSeconds then
    M.reset()
    return send('stop')
  end
  M.state = 'tapped'
  M.timer = hs.timer.doAfter(M.doubleTapSeconds, function()
    M.reset()
    send('cancel')
  end)
end

-- Esc always discards. Any other key while holding is a normal shortcut, such as Right Command + C.
M.input = hs.eventtap.new({keyDown}, function(event)
  local code = event:getKeyCode()
  if code == ESC or (M.state ~= 'locked' and not reserved[code]) then
    M.reset()
    send('cancel')
  end
  return false
end)

return M
