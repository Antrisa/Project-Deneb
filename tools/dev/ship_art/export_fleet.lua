-- Run from the Godot project root with Aseprite -b --script tools/dev/ship_art/export_fleet.lua
-- Optional before --script: --script-param id=starter
local fs, pc = app.fs, app.pixelColor
local src = "artwork/ships"
local function image_at(sprite, index)
  local image = Image(sprite.width, sprite.height)
  image:drawSprite(sprite, index)
  return image
end

local dark = pc.rgba(39,32,51,255)
local copper = pc.rgba(160,85,62,255)
local spark = pc.rgba(255,194,93,255)
-- Partition a hull along offset seams. The first few pixels of a fracture expose
-- conduit, then the deck. Detached pieces stay on the original sprite canvas.
local function fracture(path, hull, deck, count, rescue)
  local w, h = hull.width, hull.height
  local parts, cells = {}, {}
  for i = 1, count do parts[i] = Image(w,h) end
  local function section(x,y)
    local a = x + ((y//6)*19%13) + ((y//27)*5%9) - 10
    local b = y + ((x//7)*7%11) - 6
    if rescue then
      if b < h*.09 + a*.024 then return 1 end
      if b > h*.82 + a*.064 then return 2 end
      if a > w*.91 + math.abs(b-h*.5)*.32 then return 3 end
      return 4
    end
    if a > w*.69 + (b-h*.5)*.18 then return count end
    if count == 3 then return b < h*.44 + a*.08 and 1 or 2 end
    if a < w*.31 - (b-h*.5)*.19 then
      return (count == 5 and b > h*.5) and 4 or 1
    end
    return b < h*.6 - a*.13 and 2 or 3
  end
  for it in hull:pixels() do
    if pc.rgbaA(it()) > 0 then cells[it.y*w+it.x] = section(it.x,it.y) end
  end
  local function different(i, idx)
    return cells[i] and cells[i] ~= idx
  end
  for it in hull:pixels() do
    local x,y = it.x,it.y
    local i = y*w+x
    local k = cells[i]
    if k then
      local c = it()
      for d=1,8 do
        if (x>=d and different(i-d,k)) or (x+d<w and different(i+d,k))
          or different(i-w*d,k) or different(i+w*d,k) then
          if d<=2 then c = (x+y*7)%41==0 and spark or dark
          elseif (x//2+y//3)%11==0 then c = copper
          elseif d<=4 then c = dark
          else c = deck:getPixel(x,y) end
          break
        end
      end
      parts[k]:drawPixel(x,y,c)
    end
  end
  for k,image in ipairs(parts) do
    assert(not image:isEmpty(), "Empty piece "..path..k)
    local name = path..k..".png"
    if rescue and k==4 then name = "art/ships/starter/interior_broken.png" end
    image:saveAs(name)
  end
end

local function export(id)
  local s = app.open(fs.joinPath(src,id..".aseprite"))
  if id=="pirate_stronghold" or id=="rabble_nest" then
    -- Asteroid sources contain only the cutaway. Preserve the separate rock and gun covers.
    image_at(s,1):saveAs("art/ships/"..id.."/interior.png")
  elseif id=="shuttle_bay" then
    local out=Image(s.width*4,s.height)
    for i=1,4 do out:drawImage(image_at(s,i),Point((i-1)*s.width,0)) end
    out:saveAs("art/lunar/player_ship.png")
  else
    local root = "art/ships/"..id.."/"
    local rim = s.layers[#s.layers]
    assert(rim.name:find("Rim"), id.." must have its rim on top")
    for i=1,#s.frames,2 do
      local suffix = i==1 and "" or "_rabble"
      local hull, deck = image_at(s,i), image_at(s,i+1)
      local cel = rim:cel(i+1)
      local frame = Image(s.width,s.height)
      frame:drawImage(cel.image,cel.position)
      hull:saveAs(root.."hull"..suffix..".png")
      deck:saveAs(root.."interior"..suffix..".png")
      frame:saveAs(root.."frame"..suffix..".png")
      local count = id=="ervani_courier" and 3 or (s.width>=528 and 5 or 4)
      if id=="glass_warden" or id=="ivan_flagship" then count=5 end
      fracture(root.."gib"..suffix.."_",hull,deck,count,false)
      if id=="starter" then fracture(root.."chip_",deck,deck,4,true) end
    end
  end
  s:close()
  print("Exported "..id)
end
if app.params.id then
  export(app.params.id)
else
  for _,file in ipairs(fs.listFiles(src)) do
    if fs.fileExtension(file)=="aseprite" then export(fs.fileTitle(file)) end
  end
end
