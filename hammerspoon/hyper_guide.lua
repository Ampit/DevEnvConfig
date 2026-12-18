local apps = require('app_overrides')
local M = {held = false, layer = nil, enabled = hs.settings.get('hyperGuideEnabled') ~= false}
local menus = assert(hs.json.read(os.getenv('HOME') .. '/.config/karabiner/hyper-guide-menu.json'))
for _, menu in pairs(menus) do menu.items = apps.menuItems(menu.items) end
local canvas, pending, expiry
local icons = {}
local ink = {hex='#F6F7FA'}
local muted = {hex='#ACB1BD'}
local accent = {hex='#A7CBFF'}
local function rect(x,y,w,h,color,radius)
  return {type='rectangle', action='fill', frame={x=x,y=y,w=w,h=h}, fillColor=color, roundedRectRadii={xRadius=radius or 0,yRadius=radius or 0}}
end
local function text(value,x,y,w,size,color,font)
  return {type='text',text=value,frame={x=x,y=y,w=w,h=size*1.7},textSize=size,textColor=color or ink,textFont=font or '.AppleSystemUIFont',textLineBreak='truncateTail'}
end
function M.hide()
  if pending then pending:stop();pending=nil end
  if canvas then canvas:hide(0.12) end
end
function M.dismiss()
  if expiry then expiry:stop();expiry=nil end
  M.held=false
  M.layer=nil
  M.hide()
end
function M.show(key)
  if not M.enabled then return end
  local menu = menus[key]
  if not menu then return end
  local win=hs.window.focusedWindow()
  local screen=win and win:screen() or hs.mouse.getCurrentScreen()
  local sf=screen:frame()
  local root=key=='root'
  local sections={
    {title='Workspace',color=accent,keys={'o','i','b','w','r'}},
    {title='Controls',color={hex='#A5E4CC'},keys={'s','c','v','d','f'}},
    {title='Pointer',color={hex='#D2BBFF'},keys={'h','j','k','l','e','t'}}
  }
  local footer={}
  local cols=math.min(math.max(1,math.floor((sf.w-60)/274)),root and 3 or math.ceil(#menu.items/8))
  cols=math.max(cols,1)
  local grouped=root and cols==3
  local rows=0
  if grouped then
    local byKey={}
    for _,section in ipairs(sections) do
      section.items={}
      for _,k in ipairs(section.keys) do byKey[k]=section.items end
    end
    for _,item in ipairs(menu.items) do
      local target=byKey[item.key] or footer
      target[#target+1]=item
      if target~=footer then rows=math.max(rows,#target) end
    end
    for _,section in ipairs(sections) do
      local order={}
      for i,k in ipairs(section.keys) do order[k]=i end
      table.sort(section.items,function(a,b) return order[a.key]<order[b.key] end)
    end
    grouped=#footer<=3
  end
  if not grouped then rows=math.ceil(#menu.items/cols) end
  local width=math.min(cols==1 and 440 or cols*302+36,sf.w-36)
  local top=grouped and 120 or 82
  local pitch=math.min(44,math.floor((sf.h-top-88)/math.max(1,rows)))
  local height=top+rows*pitch+(grouped and 74 or 56)
  local frame={x=sf.x+(sf.w-width)/2,y=sf.y+math.floor((sf.h-height)*.53),w=width,h=height}
  local wasVisible=canvas and canvas:isShowing()
  if not canvas then
    canvas=hs.canvas.new(frame):level('overlay'):behavior({'canJoinAllSpaces','fullScreenAuxiliary','ignoresCycle'})
    canvas:canvasMouseEvents(false,false,false,false)
  else canvas:frame(frame) end
  local bold='HelveticaNeue-Medium'
  local elements={
    rect(0,0,width,height,{hex='#17191F',alpha=.985},22),
    {type='rectangle',action='stroke',frame={x=.5,y=.5,w=width-1,h=height-1},strokeColor={white=1,alpha=.23},strokeWidth=1,roundedRectRadii={xRadius=22,yRadius=22}},
    rect(23,21,38,38,accent,11),
    text('⇪',31,24,31,24,{hex='#142945'}),
    text(root and 'Hyper Guide' or menu.title,75,23,width-224,23,ink,bold)
  }
  local function add(e) elements[#elements+1]=e end
  local function cap(k,x,y,color)
    local value=({spacebar='Space',semicolon=';',slash='/',root='Caps Lock'})[k] or k:upper()
    local w=k=='root' and 88 or k=='spacebar' and 58 or 30
    add(rect(x-w,y,w,27,{white=1,alpha=.095},7))
    local t=text(value,x-w,y+4,w,14,color or ink,bold)
    t.textAlignment='center'
    add(t)
  end
  cap('root',width-(root and 24 or 63),27,muted)
  if not root then cap(key,width-24,27,accent) end
  local colWidth=(width-24)/cols
  local function entry(item,x,y,w,color)
    cap(item.key,x+w-14,y,color)
    local left=x+15
    if item.app then
      if icons[item.app]==nil then
        local path=item.app=='Finder' and '/System/Library/CoreServices/Finder.app' or '/Applications/'..item.app..'.app'
        icons[item.app]=hs.fs.attributes(path) and hs.image.iconForFile(path) or false
      end
      if icons[item.app] then
        add({type='image',image=icons[item.app],frame={x=left,y=y,w=27,h=27},imageScaling='scaleProportionally'})
      else
        add(rect(left+2,y+2,23,23,{white=1,alpha=.09},6))
        add(text(item.label:sub(1,1),left+9,y+5,15,13,accent,bold))
      end
      left=left+36
    end
    local edge=x+w-(item.key=='spacebar' and 80 or 52)
    if item.group then
      add(text('›',edge-17,y-2,16,21,muted))
      edge=edge-20
    end
    add(text(item.label,left,y+3,edge-left,16,ink))
  end
  for col=1,cols do
    local x=math.floor(18+(col-1)*colWidth)
    local w=math.floor(colWidth)-12
    add(rect(x,76,w,height-140+(grouped and 0 or 16),{hex='#23262E'},14))
    local section=sections[col]
    if grouped then
      add(rect(x+16,96,7,7,section.color,4))
      add(text(section.title,x+32,89,w-50,15,section.color,bold))
    end
    for row=1,rows do
      local item
      if grouped then item=section.items[row] else item=menu.items[(col-1)*rows+row] end
      if item then entry(item,x,top+(row-1)*pitch+math.floor((pitch-27)/2),w,grouped and section.color or accent) end
    end
  end
  if grouped then
    for i,item in ipairs(footer) do
      local x=math.floor(18+(i-1)*colWidth)
      if item.key=='p' then add(rect(x,height-54,colWidth-12,42,{hex='#253B56'},11)) end
      entry(item,x,height-47,colWidth-12,accent)
    end
  else
    add(text('Release Caps Lock to close',26,height-34,width-148,13,muted))
    local count=text(#menu.items..' shortcuts',width-140,height-34,114,13,muted)
    count.textAlignment='right'
    add(count)
  end
  canvas:replaceElements(table.unpack(elements))
  canvas:alpha(1)
  if not wasVisible then canvas:show(0.12) end
  M.current=key
end
function M.event(key,state)
  if key=='root' then
    if state~='down' then M.dismiss();return end
    M.held=true
    M.layer=nil
  elseif not M.held then return
  else
    if state=='down' then M.layer=key elseif M.layer==key then M.layer=nil end
  end
  -- A release may land on another Mac if focus moves during a hold.
  if expiry then expiry:stop() end
  expiry=hs.timer.doAfter(15,M.dismiss)
  if not M.enabled then return end
  if pending then pending:stop() end
  pending=hs.timer.doAfter(0.02,function()
    pending=nil
    if M.held then M.show(M.layer or 'root') end
  end)
end
function M.toggle()
  M.enabled=not M.enabled
  hs.settings.set('hyperGuideEnabled',M.enabled)
  M.hide()
  hs.alert.show('Hyper Guide ' .. (M.enabled and 'on' or 'off'), 1)
  return M.enabled
end
function M.stop()
  M.dismiss()
  if M.input then M.input:stop();M.input=nil end
  if canvas then canvas:delete();canvas=nil end
end
function M.snapshot(path)
  if canvas then canvas:imageFromCanvas():saveToFile(path) end
end
local events=hs.eventtap.event.types
local banks={shift={},alt={},ctrl={}}
local modifiers={left_shift='shift',left_option='alt',left_control='ctrl'}
for action,signal in pairs(menus.root.signals or {}) do
  local bank=banks[assert(modifiers[signal.modifiers[1]])]
  bank[assert(hs.keycodes.map[signal.key_code])]=action
end

-- Either input tap can run first. The tap that handles a signal consumes it.
function M.receive(event)
  local kind=event:getType()
  if kind~=events.keyDown and kind~=events.keyUp then return false end
  local code=event:getKeyCode()
  if not (banks.shift[code] or banks.alt[code] or banks.ctrl[code]) then return false end
  local flags=event:getFlags()
  if flags.cmd then return false end
  local bank
  for modifier,keys in pairs(banks) do
    if flags[modifier] then
      if bank then return false end
      bank=keys
    end
  end
  local action=bank and bank[code]
  if not action then return false end
  if kind==events.keyUp then return true end
  if action=='skills' then
    M.dismiss()
    if skillPalette and skillPalette.active then
      skillPalette.close()
    else
      local path=os.getenv('HOME')..'/.config/local/skill-palette.lua'
      if hs.fs.attributes(path) then
        skillPalette=dofile(path)
        skillPalette.open()
      end
    end
  elseif skillPalette and skillPalette.active then
    return true
  elseif action=='toggle' then
    M.dismiss()
    M.toggle()
  elseif action=='down' or action=='up' then
    M.event('root',action)
  elseif action=='back' then
    if M.layer then M.event(M.layer,'up') end
  else
    -- Holding a layer directly cancels the root hold in Karabiner.
    M.held=true
    M.event(action,'down')
  end
  return true
end

local function atEdge(point)
  local f=hs.mouse.getCurrentScreen():fullFrame()
  return point.x<=f.x or point.x>=f.x+f.w-1 or point.y<=f.y or point.y>=f.y+f.h-1
end
M.input=hs.eventtap.new({events.keyDown,events.keyUp,events.leftMouseDown,events.rightMouseDown,
  events.otherMouseDown,events.mouseMoved},function(event)
  if event:getType()==events.mouseMoved then
    if (M.held or (skillPalette and skillPalette.active)) and atEdge(event:location()) then
      M.dismiss()
      if skillPalette and skillPalette.active then skillPalette.close() end
    end
    return false
  end
  if M.receive(event) then return true end
  if M.held and event:getType()~=events.keyUp then M.dismiss() end
  return false
end):start()
return M
