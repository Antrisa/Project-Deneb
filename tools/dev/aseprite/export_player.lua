-- Run in the project root. See artwork/README.md.
-- Both documents play in animation order. Godot stores the two contact
-- keys together, followed by the two passing keys, for save compatibility.
local root = app.params.root or "."
local channels = dofile(root .. "/tools/dev/aseprite/inks.lua").channels
local width, height = 24, 48
local walk = {0, 1, 3, 2, 4}
local actions = {0, 1, 3, 2, 4, 5, 6, 7, 16, 9, 10, 11, 12, 13, 14, 15, 17, 18, 19, 8}
local water = {17, 18, 19, 8}
local sheets = {}

local function open(name, frames)
  local path = root .. "/artwork/crew/" .. name .. ".aseprite"
  local spr = assert(app.open(path), "Missing " .. path)
  assert(spr.width == width and spr.height == height and spr.colorMode == ColorMode.RGB
         and #spr.frames == frames, "Check size, colour mode and animation length in " .. name)
  local loop = name == "player" and {1, 4} or {1, 4, 4, 3, 2, 2, 4}
  local start = 1
  assert(#spr.tags == #loop * 4, "Missing animation tag in " .. name)
  for i, tag in ipairs(spr.tags) do
    local finish = start + loop[(i - 1) % #loop + 1] - 1
    assert(tag.fromFrame.frameNumber == start and tag.toFrame.frameNumber == finish,
           "Check the frame range for " .. tag.name)
    start = finish + 1
  end
  return spr
end

local function parts(spr, group, count, first)
  first = first or 1
  for _, g in ipairs(spr.layers) do
    if g.isGroup and g.name == group then
      local layers = {}
      for _, l in ipairs(g.layers) do
        local id = tonumber(l.name:match("^(%d+)"))
        assert(id and id >= first and id < first + count and not layers[id],
               "Check layer number in " .. group .. ": " .. l.name)
        layers[id] = l
      end
      assert(#g.layers == count, "Missing choice in " .. group)
      return layers
    end
  end
  error("Missing group " .. group)
end

local function draw(im, layer, n, col, row, optional)
  local c = layer:cel(n)
  if not c and optional then return end
  assert(c, "Missing cel in " .. layer.name .. " on frame " .. n)
  local p = c.position
  assert(p.x >= 0 and p.y >= 0 and p.x + c.image.width <= width and p.y + c.image.height <= height,
         "Cel outside canvas in " .. layer.name .. " on frame " .. n)
  im:drawImage(c.image, Point(col * width + p.x, row * height + p.y))
end

local function blank(cols, rows)
  return Image(cols * width, rows * height, ColorMode.RGB)
end

-- A dye swatch encodes both the painted shade and the Godot dye channel.
-- Any other colour remains a fixed detail, such as a buckle or boot.
local function encode(name, im, role)
  local lut = {}
  for _, values in ipairs(channels[role]) do lut[values[1]] = values end
  local mask = Image(im.width, im.height, ColorMode.RGB)
  for it in im:pixels() do
    local values = lut[it()]
    if values then
      it(values[2])
      mask:drawPixel(it.x, it.y, values[3])
    end
  end
  sheets[name], sheets[name .. "_mask"] = im, mask
end

local function export_walk()
  local spr = open("player", 4 * #walk)
  for _, info in ipairs{
    {"Skin", "faces", 1}, {"Hair", "hair", 14},
    {"Trousers", "bottoms", 10}, {"Outfit", "tops", 10}
  } do
    local group, name, count = table.unpack(info)
    local layers = parts(spr, group, count)
    -- The shared head occupies all ten legacy face slots.
    local slots = name == "faces" and 10 or count
    local im = blank(4, slots * #walk)
    for i = 0, slots - 1 do
      for d = 0, 3 do
        for k, r in ipairs(walk) do
          draw(im, layers[i % count + 1], d * #walk + k, d, i * #walk + r)
        end
      end
    end
    encode(name, im, name)
  end
  local gear = blank(4, 10 * #walk)
  for _, info in ipairs{{"Accessories", 6}, {"Boots", 4, 7}} do
    local layers = parts(spr, table.unpack(info))
    for id, layer in pairs(layers) do
      for d = 0, 3 do
        for k, r in ipairs(walk) do
          draw(gear, layer, d * #walk + k, d, (id - 1) * #walk + r, true)
        end
      end
    end
  end
  sheets.gear = gear
  spr:close()
end

local function export_actions()
  local spr = open("player_actions", 4 * #actions)
  local back, sleeve = parts(spr, "Outfit", 10), parts(spr, "Forearm", 10)
  local im, front = blank(40, #actions), blank(40, #actions)
  for i = 1, 10 do
    for d = 0, 3 do
      for k, r in ipairs(actions) do
        local n, col = d * #actions + k, (i - 1) * 4 + d
        draw(im, back[i], n, col, r)
        draw(front, sleeve[i], n, col, r, d == 1)
      end
    end
  end
  im:drawImage(front)
  local white = app.pixelColor.rgba(255, 255, 255, 255)
  for it in front:pixels() do
    if app.pixelColor.rgbaA(it()) > 0 then it(white) end
  end
  encode("action_tops", im, "tops")
  -- Preserve space for legacy packs with a second body.
  local can = blank(40, 2 * #water)
  for i, row in ipairs(water) do
    local stencil = Image(front, Rectangle(0, row * height, front.width, height))
    can:drawImage(stencil, Point(0, (i - 1) * height))
  end
  sheets.action_front_mask, sheets.watering_arm_mask = front, can
  spr:close()
end

export_walk()
export_actions()
for name, im in pairs(sheets) do
  local path = root .. "/art/player/" .. name .. ".png"
  assert(im:saveAs(path), "Could not save " .. path)
  print(path, im.width, im.height)
end
