import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from stage import *
def show(k,start,x=310,future=False):
 c=body[k]
 t=start
 for j,f in enumerate(c['frames'],1):
  for _ in range(f['ms']//50):
   px=x
   if k=='dash':px=246+(t-16)*16
   if t>=109:px-=min(64,(t-109)*4)
   lift=max(0,54-abs(t-114)*15) if k=='airborne' else 0
   actor(t,k,j,px,365-lift)
   t+=1
 for ev in c.get('events',[]):
  at=start+(sum(f['ms'] for f in c['frames'][:ev['first']-1])+ev.get('delay',0))//50
  key=ev['effect']
  if future and key=='command':continue
  for step in ev['track']:
   for _ in range(step['ms']//50):
    xx=x+(step['x']-64)/.3
    yy=365+(step['y']-116)/.3
    if future and key=='board':xx=580
    z={'board':0,'tile':1,'lock':7 if xx>x+205 else 6,'breakpiece':8}.get(key,5)
    fx(at,key,step['cell'],round(xx),round(yy),step['scale'],z);at+=1
 if k=='skill':
  for j in range(8):fx(start+12+j,'charm',j//2,x+206,218,.50,8)
 if k=='ult':
  for j in range(10):fx(start+5+j,'gaze',[0,0,1,1,2,2,2,2,3,3][j],422,93,.84,8)
  for j in range(19):fx(start+16+j,'king',0 if j<11 else 1 if j<13 else 2 if j<16 else 3,580 if future else x+206,247,.66,6)
  if not future:
   for j in range(8):fx(start+33+j,'charm',j//2,x+240,180,.42,7)
 return t
t=1
for k in 'idle dash attack skill chase ult hurt airborne knockback knockdown ko'.split():
 main.timeline_markers.new(k.upper(),frame=t)
 t=show(k,t,246 if k=='idle' else 310)
assert t==140
build(main,139)
passive=b.data.scenes.new('Contingency')
for t in range(1,31):
 if t<9 or t>18:actor(t,'idle',1+(t//5)%4,375)
 else:actor(t,'passive',min(4,1+(t-9)//2),375)
 if 5<=t<=8:fx(t,'lock',t-5,483,222,.44)
 if 13<=t<=18:fx(t,'clock',[0,1,1,2,2,3][t-13],455,226,.49)
passive.timeline_markers.new('CLEANSE',frame=8);passive.timeline_markers.new('CREDIT',frame=15)
build(passive,30)
def bar(x,y,z,color,label):
 mesh=b.data.meshes.new(label);mesh.from_pydata([(0,0,0),(1,0,0),(1,1,0),(0,1,0)],[],[(0,1,2,3)])
 ob=b.data.objects.new(label,mesh);react.collection.objects.link(ob);ob.location=(x,468-y,z);ob.scale=(100,7,1)
 mat=b.data.materials.new(label);mat.use_nodes=True;nt=mat.node_tree
 e=nt.nodes.new('ShaderNodeEmission');e.inputs[0].default_value=(*color,1);nt.links.new(e.outputs[0],nt.nodes.get('Material Output').inputs[0]);mesh.materials.append(mat)
 return ob
for idx,(hero,x,initial,gain) in enumerate([('Tide-Surgeon',88,85,15),('Limitless-Frost',230,40,35),('Shrine-Tyrant',710,90,-50)]):
 path=Path('../../assets/sprites/Heroes')/(hero+'-200px')/'Normal/reference.png'
 for t in range(1,75):layer(t,hero,path,x,245,1.2+idx*.1)
 bar(x-50,398,8,(.065,.07,.13),hero+' track')
 fill=bar(x-50,398,9,(1,.55,.06) if gain>0 else (.95,.03,.13),hero+' progress')
 for t in range(1,75):
  n=max(0,min(50,(t-44)*5))
  fill.scale.x=initial+([min(n,15),max(0,n-15),-n][idx])
  fill.keyframe_insert('scale',frame=t)
for t in range(1,75):
 if t<13 or t>=55:actor(t,'idle',1+(t//5)%4,408)
 if 41<=t<=54:
  j=t-41;fx(t,'command',min(3,j//3),round(710-622*j/13),round(185-76*(1-((j-6.5)/6.5)**2)),.64,7)
show('ult',13,408,True)
react.timeline_markers.new('CHECKMATE',frame=13);react.timeline_markers.new('TRANSFER',frame=45)
build(react,74)
finish()
