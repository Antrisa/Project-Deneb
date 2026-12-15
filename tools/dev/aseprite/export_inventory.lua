-- Run in batch mode from the project root. With no name, export all
-- documents in artwork/inventory. Otherwise supply a comma-separated list.
local root = app.params.root or "."
local dir = root .. "/artwork/inventory"
local list, slots, ids = {}, {}, {}
local atlasPath = root .. "/art/items.png"
local side = 24

if app.params.name then
  for category in app.params.name:gmatch("[^,]+") do
    assert(category:match("^[a-z_]+$"))
    list[#list+1] = dir .. "/" .. category .. ".aseprite"
  end
else
  for _, path in ipairs(app.fs.listFiles(dir)) do
    if app.fs.fileExtension(path) == "aseprite" then list[#list+1] = path end
  end
end
assert(#list > 0, "No inventory documents selected")
table.sort(list)

local count, highest = 0, -1
local function collect(path)
  local spr = assert(app.open(path), path)
  assert(spr.colorMode == ColorMode.RGB and spr.width == side and spr.height == side, path)
  local seen = {}
  for _, tag in ipairs(spr.tags) do
    local number, id = tag.name:match("^(%d+) ([a-z0-9_]+)$")
    local idx = assert(tonumber(number), "Check the tag " .. tag.name)
    local n = tag.fromFrame.frameNumber
    assert(n == tag.toFrame.frameNumber and not seen[n], "One tagged frame per item in " .. path)
    assert(not slots[idx] and not ids[id], "Duplicate slot or item " .. tag.name)
    seen[n] = true
    local img = Image(side, side, ColorMode.RGB)
    img:drawSprite(spr, n)
    local box = img:shrinkBounds()
    assert(box.width >= 4 and box.height >= 4, "Empty frame " .. tag.name)
    for px in img:pixels() do
      local opacity = app.pixelColor.rgbaA(px())
      assert(opacity == 0 or opacity == 255, "Soft pixel in " .. tag.name)
    end
    slots[idx], ids[id] = img, idx
    count, highest = count+1, math.max(idx, highest)
  end
  for i = 1, #spr.frames do
    assert(seen[i], "Missing tag on frame " .. i .. " of " .. path)
  end
  spr:close()
end
for _, path in ipairs(list) do collect(path) end

-- Preserve the other shelves in a partial export. Replacing the whole
-- rectangle clears any pixels outside the new item's outline.
local existing = assert(Image{fromFile=atlasPath})
assert(existing.height == side and existing.width % side == 0)
local total = math.max(existing.width // side, highest + 1)
local atlas = Image(side * total, side, ColorMode.RGB)
for idx = 0, total - 1 do
  if not slots[idx] then
    assert(idx * side < existing.width, "Unfilled slot " .. idx)
    slots[idx] = Image(existing, Rectangle(side * idx, 0, side, side))
  end
  atlas:drawImage(slots[idx], Point(idx * side, 0))
end
for id, idx in pairs(ids) do
  local path = root .. "/art/items/" .. id .. ".png"
  assert(slots[idx]:saveAs(path), path)
end
assert(atlas:saveAs(atlasPath), atlasPath)
print(#list, "documents", count, "icons", atlas.width // side, "atlas entries")
