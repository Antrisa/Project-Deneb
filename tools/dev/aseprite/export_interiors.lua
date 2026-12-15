-- Source plates for the room bake. Work on the 24-pixel grid.
local root = app.params.root or "."
local src = root .. "/artwork/station/rooms/"
local function plates(name, w, h, labels, check)
  if app.params.name and app.params.name ~= name then return end
  local doc = assert(app.open(src .. name .. ".aseprite"))
  local seen, valid = {}, {}
  for _, id in ipairs(labels) do valid[id] = true end
  assert(doc.width == w and doc.height == h and doc.colorMode == ColorMode.RGB)
  assert(#doc.frames == #labels and #doc.tags == #labels)
  for _, tag in ipairs(doc.tags) do
    local id, frame = tag.name, tag.fromFrame.frameNumber
    assert(valid[id] and not seen[id] and not seen[frame] and tag.toFrame.frameNumber == frame, id)
    seen[id], seen[frame] = true, true
    local img = Image(w, h, ColorMode.RGB)
    img:drawSprite(doc, frame)
    if check(img, id) ~= false then
      assert(img:saveAs(src .. id .. ".png"))
    end
  end
  doc:close()
  print(name, #labels, "plates")
end

local function filled(img, id, x, y, w, h)
  for p in img:pixels(Rectangle(x, y, w, h)) do
    assert(app.pixelColor.rgbaA(p()) == 255, "Gap in " .. id)
  end
end

plates("cabins", 192, 96, {
  "berth", "cloud", "lilac", "meridian", "market", "velvet",
  "cedar", "clinic", "forge", "stacks", "lounge", "tide",
}, function(img, id)
  filled(img, id, 0, 0, 96, 96)
  for _, box in ipairs({{96,0,48}, {144,0,48}, {96,48,96}}) do
    local tile = Image(img, Rectangle(box[1], box[2], box[3], 48))
    local b = tile:shrinkBounds()
    assert(b.width > 0 and b.height > 0 and b.x > 0 and b.x + b.width < tile.width and
           b.y > 0 and b.y + b.height < 48, "Keep room for the fittings on " .. id)
  end
end)

plates("looms", 168, 120, {
  "astral", "harbor", "orchard", "honey", "tulip", "transit",
}, function(img, id)
  filled(img, id, 4, 2, 160, 114)
end)

plates("fittings", 288, 96, {
  "berth_trim", "cloud_trim", "lilac_trim", "meridian_trim", "market_trim", "velvet_trim",
  "cedar_trim", "clinic_trim", "forge_trim", "stacks_trim", "lounge_trim", "tide_trim", "locker_trim",
}, function(img, id)
  filled(img, id, 0, 48, 288, 48)
  for x = 0, 240, 48 do
    local tile = Image(img, Rectangle(x, 0, 48, 48))
    local b = tile:shrinkBounds()
    assert(b.width > 0 and b.height > 0 and b.x > 0 and b.x + b.width < 48 and
           b.y > 0 and b.y + b.height < 48, "Keep room for the fittings on " .. id)
  end
end)

if not app.params.name or app.params.name == "gloak" then
  -- This order is the shader index in scripts/home_style_data.gd.
  local sheets = {
    "gloak_panelling", "moonquilt_paper", "gloak_leaf_paper", "nightfall_stripe",
    "gloak_boards", "gloak_herringbone", "nightstone_pavers", "gloak_chip_path",
  }
  local atlas = Image(192, 48, ColorMode.RGB)
  app.fs.makeAllDirectories(root .. "/art/lunar")
  app.fs.makeAllDirectories(root .. "/art/decor")
  plates("gloak", 48, 48, sheets, function(img, id)
    local idx
    for i, name in ipairs(sheets) do if name == id then idx = i end end
    if idx <= 4 then
      filled(img, id, 0, 0, 48, 48)
      atlas:drawImage(img, Point((idx - 1) * 48, 0))
    else
      filled(img, id, 0, 0, 24, 24)
      local b = img:shrinkBounds()
      assert(b.width == 24 and b.height == 24, id .. " needs a single floor tile")
      local floor = Image(img, Rectangle(0, 0, 24, 24))
      assert(floor:saveAs(root .. "/art/decor/" .. id .. ".png"))
    end
    return false
  end)
  assert(atlas:saveAs(root .. "/art/lunar/wallpapers.png"))
end
