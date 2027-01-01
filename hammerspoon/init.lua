require('hs.ipc')
local focus = require('directional_focus')
for _, direction in ipairs({'left', 'down', 'up', 'right'}) do
  hs.urlevent.bind('focus-' .. direction, function() focus.focus(direction) end)
end
hs.autoLaunch(true)

commandReceiver = require('command_receiver')

pointerNavigation = require('pointer_navigation')

rapooWatchdog = dofile(os.getenv('HOME') .. '/.config/hammerspoon/rapoo_watchdog.lua')

hyperGuide = require('hyper_guide')

-- Keep macOS Auto off. Use Toronto without requesting Location Services.
solarAppearance = {}
function solarAppearance.schedule(now)
  local day = os.date('*t', now)
  local offset = tonumber(os.date('%z', now)) / 100
  local sunrise = hs.location.sunrise(43.65, -79.38, offset, day)
  local sunset = hs.location.sunset(43.65, -79.38, offset, day)
  if now < sunrise then return true, sunrise end
  if now < sunset then return false, sunset end
  return true, os.time({year=day.year, month=day.month, day=day.day+1, hour=0})
end

function solarAppearance.sync()
  if solarAppearance.timer then solarAppearance.timer:stop() end
  local now = os.time()
  local dark, nextCheck = solarAppearance.schedule(now)
  -- Recalculate hourly as well for daylight saving and clock changes.
  solarAppearance.timer = hs.timer.doAfter(math.min(3600, nextCheck-now), solarAppearance.sync)
  if (hs.host.interfaceStyle() == 'Dark') ~= dark then
    local ok, _, err = hs.osascript.applescript(
      'tell application "System Events" to set dark mode of appearance preferences to ' .. tostring(dark))
    if not ok then
      hs.printf('Appearance change failed: %s', hs.inspect(err))
      solarAppearance.timer:setNextTrigger(60)
    end
  end
end

function solarAppearance.onWake(event)
  if event == hs.caffeinate.watcher.systemDidWake or event == hs.caffeinate.watcher.screensDidWake then
    solarAppearance.sync()
  end
end
solarAppearance.watcher = hs.caffeinate.watcher.new(solarAppearance.onWake):start()
solarAppearance.sync()
