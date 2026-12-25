local Page = require("./tools/ui/preview/Page")
local Instances = require("./tools/ui/preview/Instances")
local page = Page.new()
local sprites = page:module("Battle/Sprites")
local manifests = page:module("Battle/Manifests")
local out = buffer.create(128*128*4*12)
local i=0
page:run(function()
for _,id in {"one_boom_wizard","copy_eye_sensei","cursebound_headmaster","cursebound_smudge","cursebound_pupil","cursebound_locker"} do
 for _,name in {manifests.sheetOf(id),id} do
  local sheet = sprites.get(name)
  local data = Instances.state(sheet.content.Object).pixels.data
  print(name,sheet.cell)
  for y=0,127 do buffer.copy(out,(i*128*128+y*128)*4,data,y*sheet.cell*sheet.columns*4,512) end
  i+=1
 end
end
end)
require("@lune/fs").writeFile(".mob.raw",out)
