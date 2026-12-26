from pathlib import Path
import sys,json,shutil
from PIL import Image
sys.path.insert(0,'../../tools/sprites')
import packkit as pk
out=Path('Delivery');base=out/'Midnight-Regent-200px/Normal';extra=out/'Encore'
m=json.loads(Path('../../assets/sprites/Heroes/Tide-Surgeon-200px/Normal/manifest.json').read_text())
m.pop('aura',None);m['slots'].pop('RESCUE',None)
m.update(unit='midnight_regent',idleLeft=round(64+(Image.open(base/'reference.png').getbbox()[0]-224)*.42))
body=m['timeline']['body'];body.pop('rescue')
fx='knight tile pawn breakpiece fork lock board command'.split()
addon='gaze king charm clock'.split()
m['atlas']={k:v for k,v in m['atlas'].items() if k in body}
m['atlas'].update({k:['fx',j,4] for j,k in enumerate(fx)})
m['timeline']['effects']={k:dict(start=j*4,count=4,ms=50,loop=False) for j,k in enumerate(fx)}
hands=dict(attack=[(244,202),(263,192),(193,208),(267,251),(318,207),(266,204)],chase=[(253,247),(264,268),(301,281),(295,153),(286,135),(305,312),(310,322),(254,257)],skill=[(239,260),(254,190),(244,185),(254,198),(213,218),(277,221),(286,199),(295,198),(303,210),(248,255)],ult=[(249,255),(226,222),(251,202),(250,188),(249,257),(285,231),(155,206),(299,201),(272,233),(299,214),(299,230),(315,267),(216,219),(225,213)],passive=[(251,256),(246,213),(249,190),(281,211)])
beats=dict(attack='Touch collar|Pinch|Wind up|Step|Launch pawn|Retract',chase='Lean|Approach|Sweep low|Lift|Summon|Drive down|Hold|Recover',skill='Incline|Two fingers|Turn|Tap temple|Cross chest|Offer palm|Reach|Split|Command|Settle',ult='Bow|Gather|Cover eye|Reveal|Lift chin|Spread arms|Sweep cape|Point|Lean|Reach|Hover|Flick king|Pull back|Salute',passive='Notice|Tap clasp|Look up|Reclaim')
names=dict(attack='Opening Move',chase='Pin',skill='Royal Fork',ult='Checkmate',passive='Contingency')
hit=dict(attack=5,chase=6,skill=9,ult=12,passive=4)
desc=dict(attack='One hit. Release at 5 and resolve at impact 100 ms later in this preview. Attack Down, no launch.',chase='One hit. Low Float → Knockdown. Anchor the tile beneath the target.',skill='No damage. Charm the primary and Silence only adjacent enemies. Place locks only on occupied neighbors.',ult='No damage. Use either the current skill cooldown reduction and Charm or the future turn transfer.',passive='No hit. On qualifying cleanse only, return one turn of ultimate cooldown.')
notes=['# Midnight Regent · Move cards','The main scene starts at 1 idle, 17 dash, 21 attack, 31 skill, 51 chase, 67 ultimate, 109 hurt, 112 airborne, 118 knockback, 122 knockdown and 128 KO. End at 139.','Body art is 448 square. Ground (224,344), display size 268.8. FX cells are 428 square with center (214,214). Pins below are in art pixels. Convert to motion grid (64 + 0.3 × (x − 224), 116 + 0.3 × (y − 344)). Adjust positions to actual combatants. Idle, dash and airborne loop. All translation, jumps and hit reactions are game driven. Markers are 1-based and FX track cells are 0-based.']
card=dict(id=m['unit'],gates={},clips={},effects={k:dict(frames=4,ms=50,loop=False) for k in fx})
pas=dict(start=0,loop=False,frames=[dict(ms=n) for n in (100,100,100,200)])
for k,c in list(body.items())+[('passive',pas)]:
 frames=[dict(ms=f['ms']) for f in c['frames']]
 start=c['start'];loop=c['loop'];c.clear();c.update(start=start,loop=loop,frames=frames)
 cs=card['clips'][k]=dict(frames=[],effects=[])
 if k=='chase':cs.update(starts_on='LOW_FLOAT',causes='KNOCKDOWN')
 if k not in hands:cs['frames']=frames;continue
 c.update(clones=[],events=[])
 for j,f in enumerate(frames):
  h=list(hands[k][j]);f['hand']=pk.on_grid(h)
  if j+1==hit[k]:f['hit']=True
  cs['frames'].append(dict(f,hand=h,beat=beats[k].split('|')[j]))
def event(k,key,first,pos,ms,s,delay=0):
 c=pas if k=='passive' else body[k]
 last=first
 while sum(f['ms'] for f in c['frames'][first-1:last])<sum(ms)+delay:
  last+=1;assert last<=len(c['frames']),(k,key)
 pins=[pk.on_grid(x) for x in (pos if isinstance(pos,list) else [pos]*4)]
 ev=dict(effect=key,first=first,last=last,pin=pins[0],angle=0,track=[dict(cell=i,ms=v,x=pins[i][0],y=pins[i][1],scale=s) for i,v in enumerate(ms)])
 if delay:ev['delay']=delay
 c['events'].append(ev);card['clips'][k]['effects'].append(ev)
event('attack','pawn',5,[(327,208),(360,209),(394,212),(421,216)],[50]*4,.43)
event('attack','breakpiece',5,(435,218),[50,50,50,50],.54,50)
event('chase','knight',4,[(390,162),(390,212),(390,281),(390,288)],[100,50,100,100],.71)
event('chase','tile',5,(390,338),[50,100,50,50],.85)
event('skill','fork',7,(430,224),[100,100,150,100],.9)
for x in (347,513):event('skill','lock',9,(x,207),[50,100,50,100],.38)
event('ult','board',5,(445,314),[100,100,100,1050],1.25)
event('ult','command',12,[(471,238),(386,210),(290,207),(184,213)],[100,100,100,150],.56,100)
event('passive','clock',3,(304,205),[50,100,100,50],.49)
for k in names:
 c=pas if k=='passive' else body[k]
 notes+=['','## '+names[k],desc[k],f"{len(c['frames'])} frames · {sum(f['ms'] for f in c['frames'])} ms",'','Frame | ms | Action | Hand | Cue | FX starting here (grid) | Source','---|---|---|---|---|---|---']
 for i,f in enumerate(c['frames'],1):
  ev=', '.join(e['effect']+' '+str(e['pin']) for e in c['events'] if e['first']==i)
  cue={'attack':'pawn at (435,218)','chase':'knight at (390,281)','skill':'eye → primary','ult':'king → allies','passive':'clock'}[k]
  notes.append(f"{i} | {f['ms']} | {beats[k].split('|')[i-1]} | {hands[k][i-1]} | {('hit' if k in ['attack','chase'] else 'support') if i==hit[k] else '–'} | {ev or '–'} | {cue if i==hit[k] else '–'}")
card['clips'].pop('passive')
def dump(p,d):p.write_text(json.dumps(d,indent=2),encoding='utf8')
dump(base/'manifest.json',m)
dump(extra/'manifest.json',dict(unit=m['unit'],cell=m['cell'],pivot=m['pivot'],fxCell=428,atlas={'passive':['body',0,4],**{k:['fx',i,4] for i,k in enumerate(addon)}},timeline=dict(cell=128,feet=[64,116],body={'passive':pas},effects={k:dict(start=i*4,count=4,ms=50,loop=False) for i,k in enumerate(addon)})))
for kind,clips,side,cols,root in [('body',body,448,14,base),('fx',fx,428,4,base),('body',['passive'],448,4,extra),('fx',addon,428,4,extra)]:
 atlas=Image.new('RGBA',(side*cols,side*len(clips)))
 for y,k in enumerate(clips):
  for x,p in enumerate(sorted((root/kind/k).glob('*.png'))):atlas.paste(Image.open(p),(x*side,y*side))
 atlas.save(root/(kind+'.png'))
(out/'Move cards.md').write_text('\n'.join(notes),encoding='utf8')
class Check(pk.Pack):
 def reference(self):return Image.open(base/'reference.png')
p=Check.__new__(Check);p.name=m['unit'];p.root=Path('../..');p.dir=base;p.card=card
print(pk.check(p))

