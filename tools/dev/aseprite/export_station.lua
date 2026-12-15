-- Export the station blocks and public entrances from their editable drawings.
-- Run from the project root. A tag identifies a direction and map connection.
local root = app.params.root or "."
local source = root .. "/artwork/station/"
local art = root .. "/art/lunar/"
local names, seen = {}, {}
if app.params.name then
  for k in app.params.name:gmatch("[^,]+") do
    assert(k:match("^[%a_]+$") or k:match("^blocks/[%a_]+$"), k)
    names[#names+1] = k
  end
else
  for _, prefix in ipairs{"", "blocks/"} do
    for _, path in ipairs(app.fs.listFiles(source .. prefix)) do
      if app.fs.fileExtension(path) == "aseprite" then
        names[#names+1] = prefix .. app.fs.fileTitle(path)
      end
    end
  end
  table.sort(names)
end
assert(#names > 0, "Select at least one drawing")
app.fs.makeAllDirectories(art .. "entrances")
app.fs.makeAllDirectories(source .. "decks")

-- Apertures in the 432 x 228 frame, in pixels. See LunarPortal._draw_porch.
local aperture = {
  S = Rectangle(198,130,36,50), N = Rectangle(197,48,38,12),
  E = Rectangle(207,88,18,40), W = Rectangle(207,88,18,40)
}
local function draw(spr, i, part)
  for _, layer in ipairs(spr.layers) do
    layer.isVisible = layer.name == part
  end
  local im = Image(spr.width, spr.height, ColorMode.RGB)
  im:drawSprite(spr, i)
  assert(im:shrinkBounds().width > 0, "Empty " .. part .. " on frame " .. i)
  return im
end

local function contained(im, rect, label)
  local b = im:shrinkBounds()
  assert(b.x >= rect.x and b.y >= rect.y and b.x+b.width <= rect.x+rect.width
         and b.y+b.height <= rect.y+rect.height, label .. " extends outside its frame")
end

local blocks, doors = {}, {}
local total = 0
for _, name in ipairs(names) do
  local path = source .. name .. ".aseprite"
  local spr = assert(app.open(path), path)
  local key = name:match("^blocks/(%a+)$")
  local w,h = 432,228
  if key then
    w,h = 768,648
    assert(#spr.frames == 1, path)
  end
  assert(spr.colorMode == ColorMode.RGB and spr.width == w and spr.height == h, path)
  local required = {Entrance=true, ["Sliding panels"]=true}
  if key then required.Structure = true end
  for _, layer in ipairs(spr.layers) do
    assert(required[layer.name], "Unexpected top level layer " .. layer.name .. " in " .. path)
    required[layer.name] = nil
  end
  assert(not next(required), "Missing layers in " .. path)
  local frames = {}
  for _, tag in ipairs(spr.tags) do
    local dir,id = tag.name:match("^([NSEW]) (%a+_[%w]+)$")
    local i = tag.fromFrame.frameNumber
    assert(id and not seen[id] and not frames[i] and tag.toFrame.frameNumber == i,
           "Check entrance tag " .. tag.name)
    frames[i], seen[id] = true, true
    local origin = Point(0,0)
    if key then
      assert(id == "main_" .. key and dir ~= "N", tag.name)
      -- The door tile is centred at (384,444). The side locks are recessed
      -- 30 px into the block, which keeps their inner edge off the walkway.
      origin = dir == "S" and Point(168,252) or Point(dir == "W" and 198 or 138,336)
      blocks[key] = draw(spr,i,"Structure")
    end
    local frame = Rectangle(origin.x,origin.y,432,228)
    local front = draw(spr,i,"Entrance")
    contained(front,frame,id)
    local cut = aperture[dir]
    local pos = Rectangle(origin.x+cut.x,origin.y+cut.y,cut.width,cut.height)
    local leaves = draw(spr,i,"Sliding panels")
    contained(leaves,pos,id .. " shutters")
    local panel = Image(leaves,pos)
    for px in panel:pixels() do
      assert(app.pixelColor.rgbaA(px()) == 255, "Hole in " .. id .. " shutters")
    end
    local atlas = Image(480,228,ColorMode.RGB)
    atlas:drawImage(Image(front,frame))
    atlas:drawImage(panel,Point(436,0))
    doors[id] = atlas
    total = total + 1
  end
  assert(#spr.tags == #spr.frames, "Missing door tag in " .. path)
  spr:close()
end
if not app.params.name then assert(total == 16, "Expected all 16 concourse blocks") end
for key, image in pairs(blocks) do
  assert(image:saveAs(source .. "decks/" .. key .. ".png"))
end
for id, image in pairs(doors) do
  assert(image:saveAs(art .. "entrances/" .. id .. ".png"))
end
print(#names, "station drawings",total,"doorways")
