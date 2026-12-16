-- Run in Aseprite with --batch --noinapp --script tools/dev/aseprite/check_portrait_eyes.lua
-- This is an optional check for the current portrait style. It never edits a document.
local source = (app.params.root or ".") .. "/artwork/portraits"
local p = app.pixelColor
local side = 256
local count = 0

local function light(c)
  return p.rgbaA(c) > 0 and p.rgbaR(c) >= 250 and p.rgbaG(c) >= 240 and p.rgbaB(c) >= 200
end

-- Track both catchlights on the final composite. The happy pose closes both eyes.
local function check_lights(cel, composite, pose, label)
  local spots = {}
  for pixel in cel.image:pixels() do
    if light(pixel()) then
      local x, y = pixel.x + cel.position.x, pixel.y + cel.position.y
      assert(composite:getPixel(x, y) == pixel(), label .. " covered eye highlight")
      spots[#spots + 1] = Point(x, y)
    end
  end
  if pose == 2 then
    assert(#spots == 0, label .. " has a highlight on a closed eye")
    return
  end
  assert(#spots == 32, label .. " needs two complete 4 by 4 highlights")
  local left, top = spots[1].x, spots[1].y
  local right = spots[5].x
  assert(left % 2 == 0 and right % 2 == 0 and top % 2 == 0, label .. " off grid")
  assert(right - left >= 20, label .. " highlights too close")
  for i, pos in ipairs(spots) do
    local column = (i - 1) % 8
    local x = (column < 4 and left or right) + column % 4
    assert(pos.x == x and pos.y == top + (i - 1) // 8, label .. " split or uneven eye highlights")
  end
  return {left, right, top}
end

local function check(name)
  assert(name:match("^[a-z]+$"), "Invalid portrait ID")
  local path = source .. "/" .. name .. ".aseprite"
  if not app.fs.isFile(path) then path = source .. "/visitors/" .. name .. ".aseprite" end
  local doc = assert(app.open(path), name)
  assert(doc.width == side and doc.height == side and doc.colorMode == ColorMode.RGB, name)
  local eyes
  for _, layer in ipairs(doc.layers) do
    if layer.name == "Expression" then
      assert(not eyes and layer.isVisible, name .. " needs one visible Expression layer")
      eyes = layer
    end
  end
  assert(eyes, name .. " is missing the Expression layer")
  -- Check the union of the eye silhouettes, including pixels not covered by closed lids.
  local eye_area = {}
  for _, cel in ipairs(eyes.cels) do
    for pixel in cel.image:pixels() do
      if p.rgbaA(pixel()) > 0 then
        local x, y = cel.position.x + pixel.x, cel.position.y + pixel.y
        eye_area[y * side + x] = true
      end
    end
  end
  local below = Image(side, side, ColorMode.RGB)
  local anchors, shapes = nil, {}
  local composite = Image(side, side, ColorMode.RGB)
  for _, tag in ipairs(doc.tags) do
    local first = tag.fromFrame.frameNumber
    assert(tag.toFrame.frameNumber - first == 6, name .. " expected a seven-frame outfit")
    for pose = 1, 7 do
      local idx = first + pose - 1
      local label = name .. " " .. tag.name .. " frame " .. idx
      local cel = assert(eyes:cel(idx), label .. " missing eyes")
      composite:clear()
      composite:drawSprite(doc, idx)
      local points = check_lights(cel, composite, pose, label)
      below:clear()
      for _, layer in ipairs(doc.layers) do
        if layer ~= eyes and layer.isVisible and layer.isImage then
          local other = layer:cel(idx)
          if other then below:drawImage(other.image, other.position) end
        end
      end
      for pos in pairs(eye_area) do
        assert(not light(below:getPixel(pos % side, pos // side)), label .. " leftover highlight outside Expression")
      end
      if points then
        anchors = anchors or points
        assert(math.abs(points[3] - anchors[3]) <= 8, label .. " eye height drift")
        for j = 1, 2 do
          assert(math.abs(points[j] - anchors[j]) <= 2, label .. " gaze drift")
        end
      end
      -- Permit changes in skin tone, including Sara's solid form. Test shape and position.
      local mask = {}
      for pixel in cel.image:pixels() do
        if p.rgbaA(pixel()) > 0 then
          mask[#mask + 1] = string.pack("<I2I2", cel.position.x + pixel.x, cel.position.y + pixel.y)
        end
      end
      assert(#mask > 0, label .. " empty eyes")
      local shape = table.concat(mask)
      assert(not shapes[pose] or shapes[pose] == shape, label .. " eyes moved between outfits")
      shapes[pose] = shape
      count = count + 1
    end
  end
  doc:close()
end

if app.params.name then
  for name in app.params.name:gmatch("[^,]+") do check(name) end
else
  for _, dir in ipairs({source, source .. "/visitors"}) do
    for _, path in ipairs(app.fs.listFiles(dir)) do
      if app.fs.fileExtension(path) == "aseprite" then check(app.fs.fileTitle(path)) end
    end
  end
end
assert(count > 0, "No portraits checked")
print("Portrait eyes passed", count, "poses")
