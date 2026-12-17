local apps = require('app_overrides')
local M = {held = false, layer = nil, enabled = hs.settings.get('hyperGuideEnabled') ~= false}
local menus = assert(hs.json.read(os.getenv('HOME') .. '/.config/karabiner/hyper-guide-menu.json'))
for _, menu in pairs(menus) do menu.items = apps.menuItems(menu.items) end
local canvas, pending
local page, selection = 0, 1
local function readSkills()
  local path=os.getenv('HOME') .. '/.config/local/skills.json'
  if hs.fs.attributes(path,'mode')~='file' then return {} end
  local ok, data=pcall(hs.json.read,path)
  if not ok or type(data)~='table' then return {} end
  for _,group in ipairs(data) do
    if type(group)~='table' or type(group.title)~='string' or type(group.items)~='table'
      or #group.items<1 or #group.items>10 then return {} end
    for _,item in ipairs(group.items) do
      if type(item)~='table' or type(item.name)~='string' or type(item.goal)~='string'
        or type(item.example)~='string' then return {} end
    end
  end
  return data
end
local skills=readSkills()
local icons = {}
local ink = {hex='#F2F3FA'}
local muted = {hex='#969BAE'}
local accent = {hex='#B9ACFF'}
local function rect(x,y,w,h,color,radius)
  return {type='rectangle', action='fill', frame={x=x,y=y,w=w,h=h}, fillColor=color, roundedRectRadii={xRadius=radius or 0,yRadius=radius or 0}}
end
local function text(value,x,y,w,size,color,font)
  return {type='text',text=value,frame={x=x,y=y,w=w,h=size*1.7},textSize=size,textColor=color or ink,textFont=font or '.AppleSystemUIFont',textLineBreak='truncateTail'}
end
function M.hide()
  page,selection=0,1
  if pending then pending:stop();pending=nil end
  if canvas then canvas:hide(0.12) end
end
function M.dismiss()
  M.held=false
  M.layer=nil
  M.hide()
end
local function drawSkills(elements,menu,width,pitch,height)
  local commandWidth=math.floor((width-56)*0.48)
  for i,item in ipairs(menu.items) do
    local y=119+(i-1)*pitch
    local active=i==selection
    if active then
      table.insert(elements,rect(20,y,width-40,pitch,{hex='#322E4A'},7))
      table.insert(elements,rect(20,y+4,3,pitch-8,accent,2))
    end
    local fontSize=math.min(13,math.floor((commandWidth-12)/(#item.name*0.61)))
    local top=y+math.floor((pitch-18)/2)
    table.insert(elements,text(item.name,32,top,commandWidth-8,fontSize,accent,'Menlo'))
    table.insert(elements,text(item.goal,32+commandWidth,top,width-commandWidth-60,13,active and ink or muted))
  end
  local entry=menu.items[selection]
  local hint=type(entry.hint)=='string' and ('     ·     '..entry.hint) or ''
  table.insert(elements,text('EXAMPLE   /   '..entry.name..hint,28,height-102,width-56,11,accent,'Menlo'))
  local example=text(entry.example,28,height-82,width-56,13,ink)
  example.textLineBreak='wordWrap'
  example.frame.h=52
  table.insert(elements,example)
  table.insert(elements,text('← →  GROUP     ↑ ↓  EXAMPLE     RELEASE CAPS TO DISMISS',28,height-25,width-56,10,muted,'Menlo'))
end
function M.show(key)
  if not M.enabled then return end
  local skillView=key=='skills'
  local menu=skillView and skills[page] or menus[key]
  if not menu then return end
  local win=hs.window.focusedWindow()
  local screen=win and win:screen() or hs.mouse.getCurrentScreen()
  local sf=screen:frame()
  local width=math.min(840,sf.w-64)
  local cols=width>=720 and 3 or 2
  local rows=math.ceil(#menu.items/cols)
  local pitch=math.min(36,math.floor((sf.h-270)/math.max(1,#menu.items)))
  local height=skillView and (230+#menu.items*pitch) or (162+rows*48)
  local frame={x=sf.x+(sf.w-width)/2,y=sf.y+math.max(20,(sf.h-height)*0.76),w=width,h=height}
  local wasVisible=canvas and canvas:isShowing()
  if not canvas then
    canvas=hs.canvas.new(frame):level('overlay'):behavior({'canJoinAllSpaces','fullScreenAuxiliary','ignoresCycle'})
    canvas:canvasMouseEvents(false,false,false,false)
  else canvas:frame(frame) end
  local elements={
    rect(0,0,width,height,{hex='#10131D',alpha=0.97},22),
    {type='rectangle',action='stroke',frame={x=0.5,y=0.5,w=width-1,h=height-1},strokeColor={hex='#85839F',alpha=0.32},strokeWidth=1,roundedRectRadii={xRadius=22,yRadius=22}},
    rect(28,26,4,38,accent,2),
    text('H Y P E R   G U I D E',44,22,240,10,accent,'.AppleSystemUIFont'),
    text(skillView and ('Skills  /  '..menu.title) or menu.title,44,39,width-230,24,ink,'.AppleSystemUIFont'),
    rect(width-148,29,120,30,{hex='#292638'},9),
    text(skillView and string.format('  %02d  /  %02d',page,#skills) or key=='root' and 'CAPS  /  HOLD' or 'CAPS  ›  '..key:upper(),width-136,36,104,11,accent,'Menlo'),
    text(skillView and 'Ask by name, or type $ in Codex and / in Claude Code. Browsing runs nothing.' or menu.subtitle,28,83,width-56,12,muted),
    rect(28,112,width-56,1,{hex='#FFFFFF',alpha=0.075})
  }
  if skillView then
    drawSkills(elements,menu,width,pitch,height)
  else
    local colWidth=(width-56)/cols
    for index,item in ipairs(menu.items) do
      local col=math.floor((index-1)/rows)
      local row=(index-1)%rows
      local x,y=28+col*colWidth,128+row*48
      local keyLabel=({spacebar='SPC',semicolon=';',slash='/'})[item.key] or item.key:upper()
      table.insert(elements,rect(x,y,34,30,{hex='#242837'},7))
      table.insert(elements,{type='rectangle',action='stroke',frame={x=x+0.5,y=y+0.5,w=33,h=29},strokeColor={hex='#FFFFFF',alpha=0.10},strokeWidth=1,roundedRectRadii={xRadius=7,yRadius=7}})
      table.insert(elements,text(keyLabel,x+(#keyLabel>1 and 4 or 12),y+6,30,#keyLabel>1 and 10 or 13,accent,'Menlo'))
      local labelX=x+47
      if item.app then
        if icons[item.app]==nil then
          local info=hs.application.infoForBundlePath('/Applications/'..item.app..'.app')
          icons[item.app]=info and hs.image.imageFromAppBundle(info.CFBundleIdentifier) or false
        end
        if icons[item.app] then
          table.insert(elements,{type='image',image=icons[item.app],frame={x=labelX,y=y+3,w=24,h=24},imageScaling='scaleProportionally'})
          labelX=labelX+31
        end
      end
      table.insert(elements,text(item.label,labelX,y+6,x+colWidth-labelX-16,13,ink))
      if item.group then table.insert(elements,text('›',x+colWidth-21,y+3,14,18,muted)) end
    end
    table.insert(elements,text('RELEASE CAPS TO DISMISS',28,height-25,300,9,muted,'Menlo'))
    if key=='root' and #skills>0 then
      table.insert(elements,text('G  SKILLS',width-115,height-28,94,12,accent,'Menlo'))
    else
      table.insert(elements,text(string.format('%02d  /  AVAILABLE',#menu.items),width-164,height-25,140,9,muted,'Menlo'))
    end
  end
  canvas:replaceElements(table.unpack(elements))
  canvas:alpha(1)
  if not wasVisible then canvas:show(0.12) end
  M.current=key
end
function M.event(key,state)
  page,selection=0,1
  if key=='root' then
    M.held=state=='down'
    if not M.held then M.layer=nil;M.hide();return end
  else
    if state=='down' then M.layer=key elseif M.layer==key then M.layer=nil end
  end
  if not M.held or not M.enabled then return end
  if pending then pending:stop() end
  pending=hs.timer.doAfter(canvas and canvas:isShowing() and 0.02 or 0.50,function()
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
M.input=hs.eventtap.new({events.keyDown,events.leftMouseDown,events.rightMouseDown,
  events.otherMouseDown},function(event)
  if M.enabled and M.held and not M.layer and #skills>0 and canvas and canvas:isShowing()
    and event:getType()==events.keyDown and (M.current=='root' or M.current=='skills') then
    local key=event:getKeyCode()
    local keys=hs.keycodes.map
    if page==0 and key==keys.g then
      page,selection=1,1
    elseif page>0 and key==keys.g then
      -- Holding G after opening the guide must not type into the focused app.
      return true
    elseif page>0 and (key==keys.right or key==keys.left) then
      page=(page+(key==keys.right and 1 or -1))%(#skills+1)
      selection=1
    elseif page>0 and (key==keys.down or key==keys.up) then
      selection=(selection-1+(key==keys.down and 1 or -1))%#skills[page].items+1
    else
      M.dismiss()
      return false
    end
    if pending then pending:stop();pending=nil end
    M.show(page==0 and 'root' or 'skills')
    return true
  end
  M.dismiss()
  return false
end):start()
return M
