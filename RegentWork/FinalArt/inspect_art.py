from PIL import Image
from pathlib import Path
import numpy as np
from scipy import ndimage as nd
def read(n):
 a=np.array(Image.open(n+'.png').convert('RGBA'))
 a[:,:,3]=np.where(a[:,:,3]>127,255,0)
 a[a[:,:,3]==0]=0
 return a
def parts(name):
 a=read(name); lab,n=nd.label(a[:,:,3],np.ones((3,3)))
 sizes=np.bincount(lab.flatten()); boxes=nd.find_objects(lab)
 out=[]
 for idx in sorted(range(1,n+1),key=lambda i:-sizes[i]):
  if sizes[idx]<1600:break
  y,x=boxes[idx-1];c=a[y,x].copy();c[lab[y,x]!=idx]=0
  out.append((x.start,y.start,Image.fromarray(c)))
 return out
if __name__=='__main__':
 for f in Path('.').glob('*.png'):
  name=f.stem
  if '.' in name or Path(name+'.small.png').exists():continue
  i=Image.open(f); print(name,i.size,[(x,y,*c.size) for x,y,c in parts(name)] if 'fx' not in name else '')
  i.thumbnail((480,360));i.save(name+'.small.png')
