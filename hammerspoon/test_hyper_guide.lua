package.path = arg[1]:match('^(.*)/') .. '/?.lua;' .. package.path
local timers, bindings, inputCallback = {}, {}
local visible = false
local labels, width = {}, 1000
local items = {}
for _, k in ipairs({'o','i','b','w','r','s','c','v','d','f','h','j','k','l','e','t','slash','spacebar','p'}) do
  items[#items+1]={key=k,label='Action '..k}
end
local signals={}
for i,key in ipairs({'down','up','back','o','skills'}) do
  signals[key]={key_code='f'..i,modifiers={i==5 and 'left_option' or 'left_shift'}}
end
hs = {
 keycodes={map={f1=1,f2=2,f3=3,f4=4,f5=5}},
 fs={attributes=function() return nil end},
 settings={get=function() return true end,set=function() end},
 json={read=function() return {root={title='Root',signals=signals,subtitle='',items=items},o={title='Apps',subtitle='',items={}}} end},
 window={focusedWindow=function() return nil end},
 mouse={getCurrentScreen=function() return {fullFrame=function() return {x=0,y=0,w=width,h=800} end,frame=function() return {x=0,y=0,w=width,h=800} end} end},
 timer={doAfter=function(delay,fn) local t={delay=delay,callback=fn,stopped=false};function t:stop() self.stopped=true end; timers[#timers+1]=t;return t end},
 canvas={new=function() local c={};for _,k in ipairs({'level','behavior','canvasMouseEvents','frame','replaceElements','alpha'}) do c[k]=function(self) return self end end;c.replaceElements=function(_, ...)
    labels={}
    for _,e in ipairs({...}) do
      if e.type=='text' then labels[e.text]=(labels[e.text] or 0)+1 end
    end
  end
  c.isShowing=function() return visible end;c.show=function() visible=true end;c.hide=function() visible=false end;c.delete=function() visible=false end;return c end},
 urlevent={bind=function(k,fn) bindings[k]=fn end},
 alert={show=function() end},
 eventtap={event={types={keyDown=1,keyUp=5,mouseMoved=6,leftMouseDown=2,rightMouseDown=3,otherMouseDown=4}},new=function(_,fn) inputCallback=fn;return {start=function(self) return self end,stop=function() end} end},
}
local function flush(seconds)
  local old=timers
  timers={}
  for _,t in ipairs(old) do
    if not t.stopped then
      if t.delay<=(seconds or 1) then t.callback() else timers[#timers+1]=t end
    end
  end
end
local m=dofile(arg[1])
m.event('root','down');flush();assert(visible,'hold must show guide')
assert(labels.Workspace and labels.Controls and labels.Pointer)
for _,item in ipairs(items) do assert(labels[item.label]==1,item.key) end
width=800
m.show('root')
for _,item in ipairs(items) do assert(labels[item.label]==1,item.key) end
m.show('o')
assert(labels.Apps and not labels.Workspace)
-- Reproduce the captured held=true / visible=true state when release delivery is lost.
if inputCallback then inputCallback({getType=function() return 1 end,getKeyCode=function() return 0 end,getFlags=function() return {} end}) end
flush();assert(not visible,'guide remained visible after completing a shortcut with a missed release')
m.event('o','up');flush();assert(not visible,'late layer release must not reopen a dismissed guide')
m.event('root','up');m.event('root','down');flush();assert(visible,'next hold must show guide again')
m.event('root','up');flush();assert(not visible,'normal release must dismiss')
m.event('root','down');if inputCallback then inputCallback({getType=function() return 2 end}) end;flush();assert(not visible,'click must cancel pending guide')
local function pulse(code)
  for _,kind in ipairs({1,5}) do
    assert(inputCallback({getType=function() return kind end,getKeyCode=function() return code end,
      getFlags=function() return {shift=code~=5,alt=code==5} end}))
  end
  flush()
end
pulse(1);assert(visible and m.current=='root')
pulse(4);assert(visible and m.current=='o')
pulse(3);assert(visible and m.current=='root')
pulse(2);assert(not visible)
pulse(4);assert(m.held and visible and m.current=='o');pulse(2)
assert(not inputCallback({getType=function()return 1 end,getKeyCode=function()return 4 end,
  getFlags=function()return {ctrl=true,shift=true} end}),'app chord swallowed')
pulse(1);flush(15);assert(not m.held and not visible)
pulse(1);inputCallback({getType=function() return 6 end,location=function() return {x=0,y=120} end})
assert(not m.held and not visible)
skillPalette={active=true,close=function() skillPalette.active=nil end}
pulse(1);pulse(4);pulse(3);pulse(2);assert(not visible and skillPalette.active)
pulse(5);assert(not skillPalette.active)
m.stop()
print('Hyper Guide dismissal regression checks passed')
