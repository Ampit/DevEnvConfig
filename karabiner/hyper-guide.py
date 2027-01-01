from pathlib import Path
import json, re, copy
root=Path(__file__).resolve().parent
config=root/'karabiner.json'
raw=config.read_text()
assert 'Hyper Guide: toggle hints' not in raw and 'hyperGuide.event(' not in raw and 'hammerspoon://hyper-guide?' not in raw, 'Build rules.ts before generating Hyper Guide'
data=json.loads(raw)
local_keyboard=root.parent/'local/keyboard.json'
removed=json.loads(local_keyboard.read_text()).get('remove',[]) if local_keyboard.exists() else []
assert isinstance(removed,list) and all(isinstance(pair,list) and len(pair)==2 and all(isinstance(key,str) and key for key in pair) for pair in removed), 'local/keyboard.json remove must contain [layer, key] pairs'
removed={tuple(pair) for pair in removed}
def keep_shortcut(manipulator):
 layer=next((c['name'].removeprefix('hyper_sublayer_') for c in manipulator.get('conditions',[]) if c.get('type')=='variable_if' and str(c.get('name','')).startswith('hyper_sublayer_') and c.get('value')==1),None)
 return (layer,manipulator.get('from',{}).get('key_code')) not in removed
for profile in data['profiles']:
 for rule in profile['complex_modifications']['rules']:
  rule['manipulators']=[m for m in rule.get('manipulators',[]) if keep_shortcut(m)]
menus={'root':{'title':'Your next move','subtitle':'One key away.','items':[]}}
titles={'o':'Daily apps','i':'More apps','w':'Window studio','b':'On the web','s':'System controls','v':'Arrows & scrolling','c':'Now playing','r':'Raycast tools','d':'Precise pointer','f':'Fast pointer'}
labels={'spacebar':'Pomodoro','h':'Pointer left','j':'Pointer down','k':'Pointer up','l':'Pointer right','e':'Left click','t':'Right click'}
friendly={'volume_increment':'Volume up','volume_decrement':'Volume down','display_brightness_increment':'Brightness up','display_brightness_decrement':'Brightness down','play_or_pause':'Play / pause','fastforward':'Next track','rewind':'Previous track','left_arrow':'Left','right_arrow':'Right','up_arrow':'Up','down_arrow':'Down','page_down':'Page down','page_up':'Page up'}
# Explicit slots must match on both Macs, even when a local shortcut is omitted.
# Only one layer can be held, so all layers share the return-to-root signal.
# F20 is off limits: a Caps Lock Hyper Key remap intercepts it.
# Stay out of the Command + Control dictation chord, including transient presses.
slots = {
 'left_option': {13:'down',14:'up',15:'back',16:'o',17:'i',18:'w',19:'b'},
 'left_control': {14:'v',15:'c',17:'r',18:'d',19:'f'},
 'left_shift': {13:'toggle',14:'skills',15:'s'},
}
signals = {action: {'key_code':f'f{index}','modifiers':[modifier],'repeat':False}
           for modifier, keys in slots.items() for index, action in keys.items()}
assert set(signals)==set(titles)|{'down','up','back','toggle','skills'}
for binding in json.loads((root/'command-receiver.json').read_text()):
 for signal in signals.values():
  assert (signal['key_code'],set(signal['modifiers'])) != (binding['key'],set(binding['modifiers'])), 'Guide signal conflicts with a command'
menus['root']['signals']=signals

def guide_hooks(m,key):
 # A second key cancels the hold timer. Quick shortcuts emit only their action.
 active={'type':'variable_if','name':'guide_active','value':1}
 waiting=[dict(active,value=0),dict(active,name='hyper')]
 reset={'set_variable':{'name':'guide_active','value':0}}
 root_key=key=='root'
 signal=signals['down' if root_key else key]
 m['parameters']={'basic.to_if_held_down_threshold_milliseconds':500}
 m['to_if_held_down']=[
  dict(signal,conditions=waiting),
  {'set_variable':{'name':'guide_active','value':1},'conditions':waiting},
 ]
 # Once visible, switching layers needs no second hold.
 m['to'].append(reset if root_key else dict(signal,conditions=[active]))
 release=m.setdefault('to_after_key_up',[])
 release.append(dict(signals['up' if root_key else 'back'],conditions=[active]))
 if root_key:release.append(reset)

def name(m,layer):
 d=m.get('description','')
 # Descriptions survive command routing, so app labels remain source-derived.
 if d:
  d=re.sub(r'^(Open|Window|Raycast):?\s*','',d)
  d=re.sub(r"^open -a ['\"]?",'',d);d=d.removesuffix(".app'")
  d=re.sub(r"^-a ['\"]?",'',d)
  if '://' not in d:return d.replace('-',' ').capitalize() if layer=='w' else d
  tail=d.rstrip("'\"").split('/')[-1].split('?',1)[0]
  return tail.replace('-',' ').capitalize()
 t=m.get('to',[{}])[0]
 if 'mouse_key' in t:
  mouse=t['mouse_key']
  if 'vertical_wheel' in mouse:return 'Scroll '+('down' if mouse['vertical_wheel']>0 else 'up')
  return 'Pointer '+({'h':'left','j':'down','k':'up','l':'right'}[m['from']['key_code']])
 k=m['from']['key_code']
 if layer=='w' and k=='x':return 'Quit app'
 if layer=='s' and k=='l':return 'Lock screen'
 return friendly.get(t.get('key_code'),t.get('key_code',k).replace('_',' ').capitalize())
for rule in data['profiles'][0]['complex_modifications']['rules']:
 for m in rule.get('manipulators',[]):
  variable=next((t['set_variable']['name'] for t in m.get('to',[]) if 'set_variable' in t and t['set_variable']['value']==1),None)
  if variable=='hyper' or (variable and variable.startswith('hyper_sublayer_')):
   key='root' if variable=='hyper' else variable.removeprefix('hyper_sublayer_')
   guide_hooks(m,key)
   if key!='root':
    menus[key]={'title':titles[key],'subtitle':'Keep Hyper held. Choose your next key.','items':[]}
    menus['root']['items'].append({'key':key,'label':titles[key],'group':True})
  elif any(c.get('type')=='variable_if' and c.get('name')=='hyper' and c.get('value')==1 for c in m.get('conditions',[])):
   k=m['from'].get('key_code')
   if k in labels:menus['root']['items'].append({'key':k,'label':labels[k]})
  else:
   layer=next((str(c['name']).removeprefix('hyper_sublayer_') for c in m.get('conditions',[]) if str(c.get('name','')).startswith('hyper_sublayer_') and c.get('value')==1),None)
   if layer in ('o','i'):
    # Release the receiver modifiers even if the user overlaps two app keys.
    for output in m['to']:
     if output.get('key_code','').startswith('f') and 'modifiers' in output:output['repeat']=False
   if layer in menus:menus[layer]['items'].append({'key':m['from']['key_code'],'label':name(m,layer),**({'app':name(m,layer)} if layer in ['o','i'] else {})})
rules=data['profiles'][0]['complex_modifications']['rules']
assert not any(m.get('from',{}).get('key_code')=='slash' for r in rules for m in r.get('manipulators',[])), 'Slash is already mapped; check conflicts before installing toggle'
root_command=next(m for r in rules for m in r.get('manipulators',[]) if m.get('from',{}).get('key_code')=='e' and any(c.get('name')=='hyper' and c.get('value')==1 for c in m.get('conditions',[])))
rules.append({'description':'Hyper Guide: toggle hints','manipulators':[{
 'type':'basic','from':{'key_code':'slash','modifiers':{'optional':['any']}},
 'conditions':copy.deepcopy(root_command['conditions']),
 'to':[], 'to_after_key_up':[signals['toggle']]
}]})
menus['root']['items'].append({'key':'slash','label':'Toggle Hyper Guide'})
if (root.parent/'local/skill-palette.lua').is_file():
 assert not any(m.get('from',{}).get('key_code')=='p' and any(c.get('name')=='hyper' and c.get('value')==1 for c in m.get('conditions',[])) for r in rules for m in r['manipulators']), 'Hyper P is already assigned'
 rules.append({'description':'Hyper Guide: skill palette','manipulators':[{
  'type':'basic','from':{'key_code':'p','modifiers':{'optional':['any']}},
  'conditions':copy.deepcopy(root_command['conditions']),
  'to':[signals['skills']]
 }]})
 menus['root']['items'].append({'key':'p','label':'Search skills'})
menus['root']['items'].sort(key=lambda i:(not i.get('group',False),i['key']))
(root/'hyper-guide-menu.json').write_text(json.dumps(menus,indent=2))
new=json.dumps(data,indent=2)
config.write_text(new)
print({k:len(v['items']) for k,v in menus.items()})
