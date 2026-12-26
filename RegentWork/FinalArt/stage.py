import bpy as b,json,os
from pathlib import Path
wd=Path(__file__).resolve().parent
os.chdir(wd)
out=wd/'Delivery'
base=out/'Midnight-Regent-200px/Normal'
extra=out/'Encore'
body=json.loads((base/'manifest.json').read_text())['timeline']['body']
b.ops.wm.read_factory_settings(use_empty=True)
main=b.context.scene
main.name='Midnight Regent | Final'
react=b.data.scenes.new('Checkmate | Future')
images={}
active={}
def layer(t,label,path,x,y,z,scale=1):
 path=path.resolve()
 if path not in images:
  im=b.data.images.load(str(path));im.name=path.parent.name+' '+path.stem;im.pack();images[path]=im
 active.setdefault((label,path),{})[t]=(x,y,z,scale)
def actor(t,k,i,x=310,y=365):
 layer(t,'Regent',(extra if k=='passive' else base)/'body'/k/('%02d.png'%i),x,y-120,2)
def fx(t,k,i,x,y,s=1,z=5):
 layer(t,k+str(z),(extra if k in ['gaze','king','charm','clock'] else base)/'fx'/k/('%02d.png'%(i+1)),x,y,z,s)
def build(scene,end):
 scene.frame_end=end;scene.render.fps=20
 scene.render.resolution_x=840;scene.render.resolution_y=468;scene.render.resolution_percentage=100
 scene.render.engine='CYCLES';scene.cycles.samples=1;scene.cycles.use_denoising=False;scene.cycles.max_bounces=0;scene.cycles.transparent_max_bounces=20;scene.cycles.pixel_filter_type='BOX'
 scene.view_settings.view_transform='Standard'
 scene.world=b.data.worlds.new('Midnight');scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.005,.011,.032,1)
 cam=b.data.cameras.new('Stage');cam.type='ORTHO';cam.ortho_scale=840;cam.clip_end=2000
 scene.camera=b.data.objects.new('Stage',cam);scene.collection.objects.link(scene.camera);scene.camera.location=(420,234,700)
 for (label,path),keys in active.items():
  img=images[path];w=img.size[0]/2
  mesh=b.data.meshes.new(label);mesh.from_pydata([(-w,-w,0),(w,-w,0),(w,w,0),(-w,w,0)],[],[(0,1,2,3)])
  uv=mesh.uv_layers.new()
  for n,p in enumerate([(0,0),(1,0),(1,1),(0,1)]):uv.data[n].uv=p
  ob=b.data.objects.new(img.name,mesh);scene.collection.objects.link(ob)
  mat=b.data.materials.new(img.name);mat.use_nodes=True
  N=mat.node_tree.nodes;N.clear();link=mat.node_tree.links.new
  tex=N.new('ShaderNodeTexImage');tex.image=img;tex.interpolation='Closest';tex.location=(-600,200)
  a=N.new('ShaderNodeBsdfTransparent');a.location=(-230,-160)
  e=N.new('ShaderNodeEmission');e.location=(-230,30)
  mix=N.new('ShaderNodeMixShader');mix.location=(0,0)
  final=N.new('ShaderNodeOutputMaterial');final.location=(240,0)
  link(tex.outputs[0],e.inputs[0]);link(tex.outputs[1],mix.inputs[0]);link(a.outputs[0],mix.inputs[1]);link(e.outputs[0],mix.inputs[2]);link(mix.outputs[0],final.inputs[0])
  mesh.materials.append(mat)
  last=None
  for t in range(1,end+1):
   pose=keys.get(t,(-3000,0,0,1))
   if pose==last:continue
   last=pose;x,y,z,s=pose
   ob.location=(x,468-y,z);ob.scale=(s,s,1)
   ob.keyframe_insert('location',frame=t);ob.keyframe_insert('scale',frame=t)
  for l in ob.animation_data.action.layers:
   for strip in l.strips:
    for bag in strip.channelbags:
     for fc in bag.fcurves:
      for pt in fc.keyframe_points:pt.interpolation='CONSTANT'
 scene.frame_set(1)
 active.clear()
def finish():
 for screen in b.data.screens:
  for area in screen.areas:
   if area.type=='VIEW_3D':
    v=area.spaces.active;v.region_3d.view_perspective='CAMERA';v.overlay.show_overlays=False;v.shading.type='RENDERED'
 dest=str(out/'Midnight-Regent.blend')
 b.context.preferences.filepaths.save_version=0
 b.ops.wm.save_as_mainfile(filepath=dest)
 b.ops.wm.open_mainfile(filepath=dest)
 print('PACKED',sum(bool(i.packed_file) for i in b.data.images),b.context.scene.name,flush=True)
 for nm,d in [('Contingency','passive'),('Checkmate | Future','future'),('Midnight Regent | Final','main')]:
  scene=b.data.scenes[nm];scene.render.filepath=str(wd/d/'f');scene.render.image_settings.file_format='PNG'
  b.ops.render.render(animation=True,scene=nm)

