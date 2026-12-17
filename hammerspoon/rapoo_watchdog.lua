-- Karabiner filters button 5, but macOS can retain a down state after reconnect.
-- Button state is system-wide. Never interrupt another click or drag.
local watchdog = { releases = 0 }
local deadline

local function rapooConnected()
  for _, name in ipairs(hs.mouse.names()) do
    if name == 'Rapoo::Rapoo Gaming Device' then return true end
  end
  return false
end

local function check()
  local buttons = hs.eventtap.checkMouseButtons()
  if not buttons[5] then
    deadline = nil
    return
  end
  for button, down in pairs(buttons) do
    if down and button ~= 5 then
      deadline = nil
      return
    end
  end

  local now = hs.timer.absoluteTime()
  if deadline and now < deadline then return end
  if not rapooConnected() then
    deadline = nil
    return
  end
  if not deadline then
    deadline = now + 2e9
    return
  end

  -- Quartz numbers buttons from zero. Post only an up event at the current pointer.
  local event = hs.eventtap.event
  local up = event.newMouseEvent(event.types.otherMouseUp, hs.mouse.absolutePosition())
  up:setProperty(event.properties.mouseEventButtonNumber, 4):post()
  watchdog.releases = watchdog.releases + 1
  deadline = now + 10e9
end

watchdog.timer = hs.timer.doEvery(0.5, check)
return watchdog
