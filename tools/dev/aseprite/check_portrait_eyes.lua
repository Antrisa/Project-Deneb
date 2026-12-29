-- Run in Aseprite with --batch --noinapp --script tools/dev/aseprite/check_portrait_eyes.lua
-- This is an optional check for the current portrait style. It never edits a document.
local source = (app.params.root or ".") .. "/artwork/portraits"
local p = app.pixelColor
local side = 256
local count = 0

local function light(c, dialogue)
  -- The dialogue palette uses cool ivory in the sclera and near white in the pupils.
  if dialogue then
    return p.rgbaA(c) > 0 and p.rgbaR(c) == 255 and p.rgbaG(c) >= 250 and p.rgbaB(c) >= 238
  end
  return p.rgbaA(c) > 0 and p.rgbaR(c) >= 250 and p.rgbaG(c) >= 240 and p.rgbaB(c) >= 200
end

-- Group by eye first. A three-quarter view can put the far eye slightly higher.
local function check_lights(cel, composite, pose, label, dialogue)
  local spots = {}
  for pixel in cel.image:pixels() do
    local color = pixel()
    if p.rgbaA(color) > 0 then
      local x, y = pixel.x + cel.position.x, pixel.y + cel.position.y
      local bright = light(color, dialogue)
      if dialogue or bright then
        assert(composite:getPixel(x, y) == color, label .. " obscured eye pixel at " .. x .. "," .. y)
      end
      if bright then spots[#spots + 1] = Point(x, y) end
    end
  end
  if pose == 2 or (dialogue and pose == 5) then
    assert(#spots == 0, label .. " has a highlight on a closed eye")
    return
  end
  assert(#spots == 32, label .. " needs two complete 4 by 4 highlights")
  table.sort(spots, function(a, b)
    if a.x == b.x then return a.y < b.y end
    return a.x < b.x
  end)
  local anchors = {spots[1], spots[17]}
  assert(anchors[2].x - anchors[1].x >= 20, label .. " highlights too close")
  assert(math.abs(anchors[2].y - anchors[1].y) <= (dialogue and 10 or 0), label .. " uneven eye line")
  for eye, origin in ipairs(anchors) do
    assert(origin.x % 2 == 0 and origin.y % 2 == 0, label .. " off grid")
    for i = 0, 15 do
      local pos = spots[(eye - 1) * 16 + i + 1]
      assert(pos.x == origin.x + i // 4 and pos.y == origin.y + i % 4, label .. " split highlight")
    end
  end
  return anchors
end

-- The 128 px documents use one-pixel catchlights only on selected faces.
-- Slit pupils and the extra eyes of the arachnids have their own palettes.
local function check_native(name, doc, eyes)
  local poses, ink = {}, p.rgba(255, 252, 241, 255)
  local cast = Image(128, 128, ColorMode.RGB)
  local face = Image(128, 128, ColorMode.RGB)
  local eye_count = {}
  for _, tag in ipairs(doc.tags) do
    local start = tag.fromFrame.frameNumber
    assert(tag.toFrame.frameNumber == start + 7, name .. " needs eight poses")
    for pos = 1, 8 do
      local frame = start + pos - 1
      local label = name .. " " .. tag.name .. " " .. pos
      local cel = assert(eyes:cel(frame), label .. " missing expression")
      face:clear()
      face:drawImage(cel.image, cel.position)
      cast:clear()
      cast:drawSprite(doc, frame)
      local lights = {}
      for xy in cel.image:pixels() do
        local color = xy()
        if p.rgbaA(color) > 0 then
          local x, y = cel.position.x + xy.x, cel.position.y + xy.y
          assert(cast:getPixel(x, y) == color, label .. " obscured expression")
          if color == ink then lights[#lights + 1] = Point(x, y) end
        end
      end
      assert(#lights == 0 or #lights == 2, label .. " unpaired catchlight")
      if #lights == 2 then
        assert(math.abs(lights[1].x - lights[2].x) >= 10 and
               math.abs(lights[1].y - lights[2].y) <= 5, label .. " check the gaze")
      end
      if pos == 2 then assert(#lights == 0, label .. " highlight on a closed lid") end
      if tag.name == "Solid" then
        assert(#lights == eye_count[pos], label .. " changed catchlight count")
      elseif poses[pos] then
        assert(poses[pos] == face.bytes, label .. " eyes moved between outfits")
      else
        poses[pos], eye_count[pos] = face.bytes, #lights
      end
      count = count + 1
    end
  end
  for i = 1, 8 do
    for j = 1, i - 1 do
      assert(poses[i] ~= poses[j], name .. " duplicate expression " .. i .. " and " .. j)
    end
  end
end
local function check(name)
  assert(name:match("^[a-z]+$"), "Invalid portrait ID")
  local path = source .. "/" .. name .. ".aseprite"
  if not app.fs.isFile(path) then path = source .. "/visitors/" .. name .. ".aseprite" end
  local doc = assert(app.open(path), name)
  local native = doc.data == "Echo Landing | 128 Dialogue"
  local grid = native and 128 or side
  assert(doc.width == grid and doc.height == grid and doc.colorMode == ColorMode.RGB, name)
  local dialogue = doc.data == "Echo Landing | Dialogue"
  local eyes
  for _, layer in ipairs(doc.layers) do
    if layer.name == "Expression" then
      assert(not eyes and layer.isVisible, name .. " needs one visible Expression layer")
      eyes = layer
    end
  end
  assert(eyes, name .. " is missing the Expression layer")
  if native then
    check_native(name, doc, eyes)
    doc:close()
    return
  end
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
      local points = check_lights(cel, composite, pose, label, dialogue)
      below:clear()
      for _, layer in ipairs(doc.layers) do
        if layer ~= eyes and layer.isVisible and layer.isImage then
          local other = layer:cel(idx)
          if other then below:drawImage(other.image, other.position) end
        end
      end
      for pos in pairs(eye_area) do
        assert(not light(below:getPixel(pos % side, pos // side), dialogue), label .. " leftover highlight outside Expression")
      end
      if points then
        anchors = anchors or points
        for j = 1, 2 do
          assert(math.abs(points[j].y - anchors[j].y) <= 8, label .. " eye height drift")
          assert(math.abs(points[j].x - anchors[j].x) <= 2, label .. " gaze drift")
        end
        local tilt = points[2].y - points[1].y
        local neutral = anchors[2].y - anchors[1].y
        assert(math.abs(tilt - neutral) <= 2, label .. " change in eye line")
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
