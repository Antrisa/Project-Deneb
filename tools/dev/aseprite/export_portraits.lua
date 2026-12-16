-- Run from the game root. Use --script-param name=ana,kit for selected documents.
-- Godot reads one horizontal strip at a time, in DialogueBox.EMOTES order.
local root = app.params.root or "."
local source = root .. "/artwork/portraits"
local art = app.params.out or root .. "/art"
local special = {ana = "Chernog", maren = "Weekend", sara = "Solid"}
local count = 7
local alpha = app.pixelColor.rgbaA
local output, ids = {}, {}

local function check(frame, label)
  local side = frame.height
  local bounds = frame:shrinkBounds()
  assert(bounds.height > 0 and bounds.y + bounds.height == side, label .. " must reach the lower edge")
  assert(bounds.x > 0 and bounds.y > 0 and bounds.x + bounds.width < side, label .. " is cropped")
  for pixel in frame:pixels() do
    local a = alpha(pixel())
    if a ~= 0 and a ~= 255 then
      error(label .. " has partial transparency at " .. pixel.x .. "," .. pixel.y)
    end
    if side == 256 and (pixel.x % 2 == 1 or pixel.y % 2 == 1) then
      local top = frame:getPixel(pixel.x - pixel.x % 2, pixel.y - pixel.y % 2)
      if top ~= pixel() then
        error(label .. " splits a 2x2 pixel at " .. pixel.x .. "," .. pixel.y)
      end
    end
  end
end

local function collect(id)
  assert(id:match("^[a-z]+$") and not ids[id], "Invalid or repeated portrait ID " .. id)
  ids[id] = true
  local filename = source .. "/" .. id .. ".aseprite"
  local doc = assert(app.open(filename), filename)
  local side = doc.height
  assert((side == 128 or side == 256) and doc.width == side and doc.colorMode == ColorMode.RGB, filename)
  local file = "portrait_" .. id
  local sets = {Spring = file, Summer = "summer/" .. file, Winter = "winter/" .. file}
  if special[id] then sets[special[id]] = file .. "_" .. special[id]:lower() end
  local expected = special[id] and 4 or 3
  assert(#doc.tags == expected and #doc.frames == expected * count, "Check outfit count for " .. id)
  local seen, frames = {}, {}
  for _, tag in ipairs(doc.tags) do
    local label = id .. " " .. tag.name
    local dest = assert(sets[tag.name], "Unknown tag " .. label) .. ".png"
    local first = tag.fromFrame.frameNumber
    assert(not output[dest], "Duplicate tag " .. label)
    assert(tag.toFrame.frameNumber - first + 1 == count, "Expected seven poses for " .. label)
    local strip = Image(side * count, side, ColorMode.RGB)
    for i = 0, count - 1 do
      local key = first + i
      assert(not frames[key], "Overlapping tags in " .. label)
      frames[key] = true
      local pose = Image(side, side, ColorMode.RGB)
      pose:drawSprite(doc, key)
      local title = label .. " frame " .. key
      check(pose, title)
      local bytes = pose.bytes
      assert(not seen[bytes], title .. " repeats frame " .. tostring(seen[bytes]))
      seen[bytes] = key
      strip:drawImage(pose, Point(side * i, 0))
    end
    output[dest] = strip
  end
  doc:close()
end

-- Validate the entire selection before replacing any strips.
local names = {}
if app.params.name then
  for id in app.params.name:gmatch("[^,]+") do names[#names + 1] = id end
else
  for _, path in ipairs(app.fs.listFiles(source)) do
    if app.fs.fileExtension(path) == "aseprite" then names[#names + 1] = app.fs.fileTitle(path) end
  end
end
assert(#names > 0, "No portrait documents found in " .. source)
table.sort(names)
for _, id in ipairs(names) do collect(id) end
for _, dir in ipairs({art, art .. "/summer", art .. "/winter"}) do
  if not app.fs.isDirectory(dir) then app.fs.makeAllDirectories(dir) end
end
local written = 0
for dest, strip in pairs(output) do
  local path = art .. "/" .. dest
  assert(strip:saveAs(path), path)
  written = written + 1
end
print(#names, "portraits", written, "outfits", written * count, "expressions")
