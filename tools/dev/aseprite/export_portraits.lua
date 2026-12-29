-- Run from the game root. Use --script-param name=ana,kit for selected documents.
-- Columns match DialogueBox.EMOTES. Only animated signals use multiple rows.
local root = app.params.root or "."
local source = root .. "/artwork/portraits"
local art = app.params.out or root .. "/art"
local special = {ana = "Chernog", maren = "Weekend", sara = "Solid"}
local signal_count = 7
local alpha = app.pixelColor.rgbaA
local output, ids = {}, {}

local function check(frame, label, signal)
  local side = frame.height
  if not signal then
    local bounds = frame:shrinkBounds()
    assert(bounds.height > 0 and bounds.y + bounds.height == side, label .. " must reach the lower edge")
    assert(bounds.x > 0 and bounds.y > 0 and bounds.x + bounds.width < side, label .. " is cropped")
  end
  for pixel in frame:pixels() do
    local a = alpha(pixel())
    if (signal or a ~= 0) and a ~= 255 then
      error(label .. " has invalid transparency at " .. pixel.x .. "," .. pixel.y)
    end
    if side == 256 and (pixel.x % 2 == 1 or pixel.y % 2 == 1) then
      local top = frame:getPixel(pixel.x - pixel.x % 2, pixel.y - pixel.y % 2)
      if top ~= pixel() then
        error(label .. " splits a 2x2 pixel at " .. pixel.x .. "," .. pixel.y)
      end
    end
  end
end

-- Mood tags run left to right. Within a tag time advances down the column.
-- The durations here must match the dialogue clock (scripts/dialogue_box.gd).
local moods = {"Neutral", "Happy", "Sad", "Surprised", "Love", "Angry", "Shocked"}
local seconds = {0.20, 0.16, 0.27, 0.15, 0.22, 0.13, 0.14}
local phases = 8
local in_relics = {sovereign=true, chancellor=true, forgemaster=true,
                   harbinger=true, shepherd=true, warden=true}

local function collect_signal(id, doc)
  local side = 256
  assert(doc.height == side and #doc.frames == phases * signal_count and #doc.tags == signal_count, id)
  local atlas = Image(side * signal_count, side * phases, ColorMode.RGB)
  local seen = {}
  for col, tag in ipairs(doc.tags) do
    local first = (col - 1) * phases + 1
    local label = id .. " " .. tag.name
    assert(tag.name == moods[col] and tag.fromFrame.frameNumber == first and
           tag.toFrame.frameNumber == first + phases - 1, "Unexpected mood or range for " .. label)
    for row = 0, phases - 1 do
      local idx = first + row
      assert(math.abs(doc.frames[idx].duration - seconds[col]) < .001, label .. " timing")
      local cel = Image(side, side, ColorMode.RGB)
      cel:drawSprite(doc, idx)
      local title = label .. " frame " .. idx
      check(cel, title, true)
      assert(not seen[cel.bytes], title .. " repeats an earlier frame")
      seen[cel.bytes] = true
      atlas:drawImage(cel, Point((col - 1) * side, row * side))
    end
  end
  output["portrait_" .. id .. ".png"] = atlas

  -- A transparent emblem keeps small Relics cards readable without importing the whole animation.
  if in_relics[id] then
    local emblem = Image(side, side, ColorMode.RGB)
    local found = {}
    for _, layer in ipairs(doc.layers) do
      if layer.name == "Crystal" or layer.name == "Core" then
        assert(layer.isVisible and not found[layer.name], id .. " emblem layers")
        local cel = assert(layer:cel(1), id .. " missing emblem cel")
        emblem:drawImage(cel.image, cel.position)
        found[layer.name] = true
      end
    end
    assert(found.Crystal and found.Core, id .. " needs Crystal and Core layers")
    local box = emblem:shrinkBounds()
    assert(box.width > 0 and box.x > 36 and box.x + box.width < 220 and
           box.y > 0 and box.y + box.height < side, id .. " clipped emblem")
    output["lunar/custodians/mark_" .. id .. ".png"] = Image(emblem, Rectangle(36, 0, 184, side))
  end
end

local function collect(id, filename, group)
  assert(id:match("^[a-z]+$") and not ids[id], "Invalid or repeated portrait ID " .. id)
  ids[id] = true
  local doc = assert(app.open(filename), filename)
  local side = doc.height
  assert((side == 128 or side == 256) and doc.width == side and doc.colorMode == ColorMode.RGB, filename)
  if group == "/signals" then
    collect_signal(id, doc)
    doc:close()
    return
  end
  local current = doc.data == "Echo Landing | 128 Dialogue"
  local count = current and 8 or 7
  if current then assert(side == 128, id .. " requires a 128 px canvas") end
  local file = "portrait_" .. id
  local sets = {Spring = file, Summer = "summer/" .. file, Winter = "winter/" .. file}
  if special[id] then sets[special[id]] = file .. "_" .. special[id]:lower() end
  local expected = special[id] and 4 or 3
  if group == "/visitors" then
    sets, expected = {Story = file}, 1
  elseif current and id == "sara" then
    sets, expected = {Spring = file, Solid = file .. "_solid"}, 2
  end
  assert(#doc.tags == expected and #doc.frames == expected * count, "Check outfit count for " .. id)
  local seen, frames = {}, {}
  for _, tag in ipairs(doc.tags) do
    local label = id .. " " .. tag.name
    local dest = assert(sets[tag.name], "Unknown tag " .. label) .. ".png"
    local first = tag.fromFrame.frameNumber
    assert(not output[dest], "Duplicate tag " .. label)
    assert(tag.toFrame.frameNumber - first + 1 == count, "Expected " .. count .. " poses for " .. label)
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
    -- Preserve the seasonal resource paths without maintaining duplicate cels.
    if current and id == "sara" and tag.name == "Spring" then
      output["summer/" .. dest] = strip
      output["winter/" .. dest] = strip
    end
  end
  doc:close()
end

-- Validate the entire selection before replacing any strips.
-- Discover all three collections before decoding the selected documents.
local names, documents = {}, {}
for _, group in ipairs({"", "/visitors", "/signals"}) do
  local dir = source .. group
  if app.fs.isDirectory(dir) then
    for _, path in ipairs(app.fs.listFiles(dir)) do
      if app.fs.fileExtension(path) == "aseprite" then
        local id = app.fs.fileTitle(path)
        assert(not documents[id], "Repeated portrait ID " .. id)
        documents[id] = {dir .. "/" .. id .. ".aseprite", group}
        if not app.params.name then names[#names + 1] = id end
      end
    end
  end
end
if app.params.name then
  for id in app.params.name:gmatch("[^,]+") do names[#names + 1] = id end
end
assert(#names > 0, "No portrait documents found in " .. source)
table.sort(names)
for _, id in ipairs(names) do
  local entry = assert(documents[id], "Unknown portrait ID " .. id)
  collect(id, entry[1], entry[2])
end
local written = 0
for dest, strip in pairs(output) do
  local path = art .. "/" .. dest
  local dir = app.fs.filePath(path)
  if not app.fs.isDirectory(dir) then app.fs.makeAllDirectories(dir) end
  assert(strip:saveAs(path), path)
  written = written + 1
end
print(#names, "portrait documents", written, "PNG exports")
