package.path = arg[1]:match('^(.*)/') .. '/?.lua;' .. package.path
local timers, bindings, inputCallback = {}, {}
local visible = false
hs = {
 fs={attributes=function() return nil end},
 settings={get=function() return true end,set=function() end},
 json={read=function() return {root={title='Root',subtitle='',items={}},o={title='Apps',subtitle='',items={}}} end},
 window={focusedWindow=function() return nil end},
 mouse={getCurrentScreen=function() return {frame=function() return {x=0,y=0,w=1000,h=800} end} end},
 timer={doAfter=function(_,fn) local t={callback=fn,stopped=false};function t:stop() self.stopped=true end; timers[#timers+1]=t;return t end},
 canvas={new=function() local c={};for _,k in ipairs({'level','behavior','canvasMouseEvents','frame','replaceElements','alpha'}) do c[k]=function(self) return self end end;c.isShowing=function() return visible end;c.show=function() visible=true end;c.hide=function() visible=false end;c.delete=function() visible=false end;return c end},
 urlevent={bind=function(k,fn) bindings[k]=fn end},
 alert={show=function() end},
 eventtap={event={types={keyDown=1,leftMouseDown=2,rightMouseDown=3,otherMouseDown=4}},new=function(_,fn) inputCallback=fn;return {start=function(self) return self end,stop=function() end} end},
}
local function flush() local old=timers;timers={};for _,t in ipairs(old) do if not t.stopped then t.callback() end end end
local m=dofile(arg[1])
m.event('root','down');flush();assert(visible,'hold must show guide')
-- Reproduce the captured held=true / visible=true state when release delivery is lost.
if inputCallback then inputCallback({getType=function() return 1 end}) end
flush();assert(not visible,'guide remained visible after completing a shortcut with a missed release')
m.event('o','up');flush();assert(not visible,'late layer release must not reopen a dismissed guide')
m.event('root','up');m.event('root','down');flush();assert(visible,'next hold must show guide again')
m.event('root','up');flush();assert(not visible,'normal release must dismiss')
m.event('root','down');if inputCallback then inputCallback({getType=function() return 2 end}) end;flush();assert(not visible,'click must cancel pending guide')
m.stop()
local rendered={}
local baseCanvas=hs.canvas.new
hs.canvas.new=function(frame)
  local c=baseCanvas()
  c.replaceElements=function(self,...)
    rendered={}
    for _,element in ipairs({...}) do
      if element.text then rendered[element.text]=true end
    end
  end
  return c
end
hs.keycodes={map={g=5,left=123,right=124,down=125,up=126}}
local jsonRead=hs.json.read
hs.fs.attributes=function(path) if path:match('/local/skills.json$') then return 'file' end end
hs.json.read=function(path)
  if path:match('/local/skills.json$') then
    return {{title='First',items={{name='a',goal='A',example='Ex A'},{name='b',goal='B',example='Ex B'}}},
      {title='Second',items={{name='c',goal='C',example='Ex C'}}}}
  end
  return jsonRead(path)
end
local function key(k)
  return inputCallback({getType=function() return 1 end,getKeyCode=function() return hs.keycodes.map[k] end})
end
m=dofile(arg[1])
m.event('root','down');assert(not key('g'));flush();assert(not visible)
m.event('root','down');flush();assert(rendered['G  SKILLS'])
assert(not key('right') and not visible)
m.event('root','down');flush()
assert(key('g') and rendered['Ex A'])
assert(key('g') and rendered['Ex A'])
assert(key('up') and rendered['Ex B'])
assert(key('down') and rendered['Ex A'])
assert(key('right') and rendered['Ex C'])
assert(key('left') and rendered['Ex A'])
assert(key('left') and m.current=='root')
assert(key('g'));m.event('root','up');assert(not visible and not key('g'))
m.event('root','down');flush();m.event('o','down');flush();assert(not key('g'))
m.stop()
hs.json.read=function(path)
  if path:match('/local/skills.json$') then return {{items={}}} end
  return jsonRead(path)
end
m=dofile(arg[1])
m.event('root','down');flush();assert(not rendered['G  SKILLS'] and not key('g'))
m.stop()
print('Hyper Guide navigation and dismissal checks passed')
