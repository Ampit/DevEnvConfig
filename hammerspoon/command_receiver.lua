local apps = require('app_overrides')
local M = {hotkeys = {}, tasks = {}, lastCommand = nil, dryRun = false}
local bindings = assert(hs.json.read(os.getenv('HOME') .. '/.config/karabiner/command-receiver.json'))

-- Avoid competing open processes when switching between running apps.
-- Leave launching, reopening windows and ambiguous installs to Launch Services.
local bundleIDs={}
local function activate(name)
  local path=name=='Finder' and '/System/Library/CoreServices/Finder.app' or '/Applications/'..name..'.app'
  local id=bundleIDs[path]
  if not id then
    local info=hs.application.infoForBundlePath(path)
    id=info and info.CFBundleIdentifier
    if not id then return false end
    bundleIDs[path]=id
  end
  local running=hs.application.applicationsForBundleID(id)
  if #running~=1 or running[1]:path()~=path then return false end
  local app=running[1]
  if app:isHidden() or app:isFrontmost() then return false end
  local window=app:mainWindow()
  return window and not window:isMinimized() and app:activate()
end

function M.run(command)
  command = apps.command(command)
  M.lastCommand = command
  if not command then return end
  if M.dryRun then return end
  local dictation = command:match("^/usr/bin/open %-g 'hammerspoon://dictation%-(%a+)'$")
  if dictation then return require('dictation')[dictation]() end
  require('pointer_navigation').keyboardSwitch()
  local name=command:match("^open %-a '([^'/]+)%.app'$")
  if name then
    local ok,activated=pcall(activate,name)
    if ok and activated then return end
  end
  local direction = command:match("^/usr/bin/open %-g 'hammerspoon://focus%-(%a+)'$")
  if direction then return require('directional_focus').focus(direction) end
  local task
  task = hs.task.new('/bin/sh', function(code, stdout, stderr)
    M.tasks[task] = nil
    if code ~= 0 then
      hs.printf('Shortcut failed (%d): %s\n%s', code, command, stderr)
      hs.alert.show('Shortcut failed. See Hammerspoon Console.')
    end
  end, {'-c', command})
  assert(task, 'Could not create shortcut task')
  M.tasks[task] = true
  if not task:start() then
    M.tasks[task] = nil
    hs.alert.show('Could not start shortcut task')
  end
end

function M.stop()
  for _, hotkey in ipairs(M.hotkeys) do hotkey:delete() end
  M.hotkeys = {}
end

for _, binding in ipairs(bindings) do
  assert(type(binding.command) == 'string' and type(binding.key) == 'string'
    and type(binding.receiverModifiers) == 'table', 'Invalid shortcut registry')
  if not hs.hotkey.assignable(binding.receiverModifiers, binding.key) then
    M.stop()
    error('Receiver key unavailable: ' .. binding.key)
  end
  local hotkey = hs.hotkey.bind(binding.receiverModifiers, binding.key, function() M.run(binding.command) end)
  if not hotkey then M.stop(); error('Receiver registration failed: ' .. binding.key) end
  M.hotkeys[#M.hotkeys + 1] = hotkey
end
return M
