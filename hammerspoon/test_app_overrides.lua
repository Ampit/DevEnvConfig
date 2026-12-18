local directory = assert(arg[1], 'Pass the Hammerspoon source directory')
local configured
hs = {fs={attributes=function() return configured ~= nil end},
  json={read=function() return configured end}}
local function load(value)
  configured=value
  return dofile(directory .. '/app_overrides.lua')
end
local command="open -a 'IntelliJ IDEA OSS.app'"
local defaults=load(nil)
assert(defaults.command(command)==command)
local items={{key='v',app='IntelliJ IDEA OSS',label='IntelliJ IDEA OSS'},
  {key='h',app='Google Chrome',label='Google Chrome'},{key='w',label='Window studio',group=true}}
local disabled=load({['IntelliJ IDEA OSS']=false})
assert(disabled.command(command)==nil)
assert(disabled.command('some non-app action')=='some non-app action')
local menu=disabled.menuItems(items)
assert(#menu==2 and menu[1].key=='h' and menu[2].group)
assert(#items==3 and items[1].label=='IntelliJ IDEA OSS')
local replacement=load({['IntelliJ IDEA OSS']='Cursor'})
assert(replacement.command(command)=="open -a 'Cursor.app'")
assert(replacement.menuItems(items)[1].app=='Cursor')
assert(replacement.menuItems(items)[1].label=='Cursor')
assert(load({['IntelliJ IDEA OSS']="Amar's Editor"}).command(command)=="open -a 'Amar'\\''s Editor.app'")
assert(not pcall(load,{['IntelliJ IDEA OSS']=true}))
assert(not pcall(load,{['IntelliJ IDEA OSS']='bad\nname'}))
-- A disabled app must return before touching the pointer helper or spawning a task.
package.loaded.app_overrides=disabled
hs.json.read=function() return {} end
local receiver=dofile(directory .. '/command_receiver.lua')
receiver.run(command)
assert(receiver.lastCommand==nil and next(receiver.tasks)==nil)
local starts,activations=0,0
local minimized,success=false,true
package.loaded.pointer_navigation={keyboardSwitch=function()end}
hs.task={new=function() return {start=function() starts=starts+1;return true end} end}
local app={
  path=function() return '/Applications/Example.app' end,
  isHidden=function()return false end,isFrontmost=function()return false end,
  mainWindow=function()return {isMinimized=function()return minimized end}end,
  activate=function()activations=activations+1;return success end,
}
local running={app}
hs.application={infoForBundlePath=function()return {CFBundleIdentifier='example'}end,
  applicationsForBundleID=function()return running end}
local function switch() receiver.run("open -a 'Example.app'") end
for _=1,100 do switch() end
assert(activations==100 and starts==0)
minimized=true;switch();assert(starts==1 and activations==100)
minimized=false;success=false;switch();assert(starts==2 and activations==101)
running={};switch();assert(starts==3)
running={app,app};switch();assert(starts==4)
print('App override checks passed: defaults, disable, replacement, menu, validation, receiver')
