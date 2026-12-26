from pathlib import Path
from PIL import Image,GifImagePlugin as G
from zipfile import ZipFile,ZIP_DEFLATED
import json
out=Path('Delivery');base=out/'Midnight-Regent-200px/Normal';extra=out/'Encore'
seen=set()
for root in (base,extra):
 m=json.loads((root/'manifest.json').read_text())
 for kind,side in [('body',448),('fx',428)]:
  atlas=Image.open(root/(kind+'.png'))
  for k,(typ,y,n) in m['atlas'].items():
   if kind!=typ:continue
   for x in range(atlas.width//side):
    im=atlas.crop((x*side,y*side,(x+1)*side,(y+1)*side))
    if x>=n:assert not im.getbbox();continue
    p=root/kind/k/('%02d.png'%(x+1))
    assert im.tobytes()==Image.open(p).tobytes() and im.getbbox()
    assert set(im.getchannel('A').getdata())=={0,255}
    assert im.tobytes() not in seen,(k,x)
    seen.add(im.tobytes())
 for clip in m['timeline']['body'].values():
  for e in clip.get('events',[]):
   assert e['effect'] in m['timeline']['effects']
   assert sum(t['ms'] for t in e['track'])+e.get('delay',0)<=sum(f['ms'] for f in clip['frames'][e['first']-1:e['last']])
print(len(seen),'unique')
cues=[dict(clip=k,effect=e,start_ms=start,cell_ms=durations,anchor=a,scale=s) for k,e,start,durations,a,s in [('skill','charm',600,[100]*4,'primary',.5),('ult','gaze',250,[100,100,200,100],'above caster',.84),('ult','king',800,[550,100,150,150],'target square',.66),('ult','charm',1650,[100]*4,'current version primary only',.42)]]
(extra/'cues.json').write_text(json.dumps(cues,indent=2))
board=Image.new('RGB',(1008,756))
for folder,name,count,poses,offset in [('main','Midnight-Regent',139,[1,27,46,60,76,97],0),('future','Checkmate-Future',74,[30,49,65],6),('passive','Contingency',30,[6,13,16],9)]:
 files=sorted(Path(folder).glob('*.png'));assert len(files)==count
 dest=out/(name+'.gif')
 with dest.open('wb') as f:
  for idx,path in enumerate(files):
   i=Image.open(path).convert('RGB')
   q=i.quantize(256,method=2,dither=0)
   if idx==0:
    for chunk in G.getheader(q,info=dict(loop=0))[0]:f.write(chunk)
   for chunk in G.getdata(q,duration=50,include_color_table=idx!=0):f.write(chunk)
  f.write(b';')
 im=Image.open(dest);assert im.n_frames==count
 for idx in range(count):
  im.seek(idx);im.load();assert im.info['duration']==50
  if idx+1 in poses:
   a=offset+poses.index(idx+1);board.paste(im.convert('RGB').resize((336,187)),(336*(a%3),a//3*189))
 print(dest,im.n_frames)
board.save('play.png')
for name,src in [('Midnight-Regent-200px',base),('Midnight-Regent-Complete',out)]:
 dest=Path('../..')/(name+'.zip')
 with ZipFile(dest,'w',ZIP_DEFLATED) as z:
  for p in src.rglob('*'):
   if p.is_file():z.write(p,p.relative_to(out))
 with ZipFile(dest) as z:
  assert z.testzip()==None
  if src==base:assert len(z.namelist())==86
  print(dest,len(z.namelist()),dest.stat().st_size)
