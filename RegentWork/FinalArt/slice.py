from inspect_art import *
from PIL import ImageDraw
import json,shutil
from pathlib import Path
out=Path('Delivery')
base=out/'Midnight-Regent-200px/Normal'
extra=out/'Encore'
out.mkdir(exist_ok=True)
shutil.copy('../../Midnight-Regent-Unmasked.png',out/'Midnight-Regent.png')
def quant(i):
 a=np.asarray(i)
 return Image.fromarray(a[a[:,:,3]>0,:3].reshape((-1,1,3))).quantize(24)
def fit(i,pal):
 r=i.convert('RGB').quantize(palette=pal,dither=Image.Dither.NONE).convert('RGBA')
 r.putalpha(i.getchannel('A'));return r
def save(key,i,root=base):
 target=root/(key+'.png');target.parent.mkdir(exist_ok=True,parents=True);i.save(target)
def cell(c,h,center):
 d=c.resize((round(c.width*h/c.height),h),Image.Resampling.NEAREST)
 d=d.crop(d.getbbox());a=np.asarray(d)[:,:,3]
 x=np.where(a[-7:])[1];cx=(int(x.min())+int(x.max()))//2
 if center:cx=round(d.width*center)
 out=Image.new('RGBA',(448,448))
 left=max(4,min(224-cx,444-d.width))
 out.paste(d,(left,345-d.height))
 return out
data={}
rows=['idle','attack','chase','skill','ult','finish','shared']
heights=[[200,202,200,200,197,200,200,200],[200,200,199,188,178,196],[195,178,159,201,217,143,146,199],[193,200,200,200,200,200,199,197,184,200],[196,198,199,200,200,199,197,194],[188,185,179,165,194,200],[168,168,175,140,119,54,126,67,119]]
for name,sizes in zip(rows,heights):
 n=len(sizes)//(3 if name=='shared' else 2)
 p=sorted(sorted(parts(name),key=lambda v:-np.count_nonzero(np.asarray(v[2])[:,:,3]))[:len(sizes)],key=lambda t:t[1]+t[2].height/2)
 p=sum([sorted(p[k:k+n]) for k in range(0,len(p),n)],[])
 assert len(p)==len(sizes),name
 for j,((x,y,c),h) in enumerate(zip(p,sizes)):
  d=cell(c,h,([.68,.68,0,.5,.5,.5,0,.5,0][j] if name=="shared" else 0))
  if name=='idle' and j==0:pal=quant(d)
  d=fit(d,pal)
  key=name
  if name=='idle' and j>=4:key='passive'
  if name=='finish':key='ult'
  if name=='shared':key=['dash','dash','hurt','airborne','airborne','knockdown','knockback','ko','spare'][j]
  if key=='spare':continue
  data.setdefault(key,[]).append(d)
  save('body/%s/%02d'%(key,len(data[key])),d,extra if key=='passive' else base)
save('reference',data['idle'][0])
fx='knight tile pawn breakpiece fork lock board command gaze king charm clock'.split()
for k in range(3):
 a=read(['fx','fx2','fx3'][k])
 for y,rr in enumerate(np.array_split(a,4)):
  nm=fx[k*4+y];data[nm]=[]
  for j,b in enumerate(np.array_split(rr,4,axis=1)):
   c=Image.fromarray(b);c.thumbnail((410,410),0)
   d=Image.new('RGBA',(428,428));d.paste(c,((428-c.width)//2,(428-c.height)//2))
   d=fit(d,quant(d));data[nm].append(d);save('fx/%s/%02d'%(nm,j+1),d,extra if k==2 else base)
board=Image.new('RGB',(1400,10*134),'#586886')
for y,key in enumerate(['idle','passive','attack','chase','skill','ult','dash','fx','fx','fx']):
 seq=data.get(key)
 if key=='dash':seq=seq+data['hurt']+data['airborne']+data['knockdown']+data['knockback']+data['ko']
 if y>=7:seq=sum([data[k] for k in fx[(y-7)*4:(y-6)*4]],[])
 for j,d in enumerate(seq):
  z=d.crop((124,105,324,373)).resize((100,134),0) if y<7 else d.resize((87,87),0)
  board.paste(z,(j*z.width,y*134),z)
board.save('contact.png')
print('palette',len(set(data['idle'][0].getdata())))


